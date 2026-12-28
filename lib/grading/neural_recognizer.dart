/// Pure-Dart client-side neural handwriting recognizer interface + local
/// quantized-ONNX prototype & CTC sequence recognizer.
///
/// On Web, `createPlatformNeuralRecognizer()` wraps `web/workers/ml_worker.js`
/// (`onnxruntime-web` with WASM SIMD default + automatic WebGPU/WebNN upgrade
/// and OPFS model caching) with instant fallback to [LocalNeuralRecognizer].
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'input.dart';
import 'stroke_features.dart';

/// Active execution backend of a [NeuralRecognizer].
enum NeuralBackend { webgpu, webnn, wasmSimd, localDart, none }

/// One ranked recognition candidate from the neural model.
class RecognitionCandidate {
  const RecognitionCandidate({
    required this.glyph,
    required this.score,
    this.margin = 0.0,
  });

  final String glyph;

  /// Normalized confidence score (`0..1`).
  final double score;

  /// Margin above the next-best competing candidate (`0..1`).
  final double margin;
}

/// Aligned character span in a CTC word/phrase recognition pass.
class CharAlignmentSpan {
  const CharAlignmentSpan({
    required this.expected,
    required this.decoded,
    required this.confidence,
    required this.xStart,
    required this.xEnd,
    required this.matched,
  });

  final String expected;
  final String decoded;
  final double confidence;

  /// Horizontal ink coordinates in the learner's writing slot.
  final double xStart;
  final double xEnd;
  final bool matched;
}

/// Output of a neural recognition pass (glyph or word/phrase).
class RecognitionResult {
  const RecognitionResult({
    required this.topK,
    required this.confidence,
    required this.backend,
    this.decodedText = '',
    this.spans = const [],
    this.latencyMs = 0,
  });

  final List<RecognitionCandidate> topK;
  final double confidence;
  final NeuralBackend backend;
  final String decodedText;
  final List<CharAlignmentSpan> spans;
  final int latencyMs;

  RecognitionCandidate? get best => topK.isEmpty ? null : topK.first;
}

/// Scripts whose bundled model was built from real stroke data. The others'
/// (Arabic, Cyrillic, Devanagari, Hebrew) were built from placeholder curves
/// that have nothing to do with the letters (`tool/ml/train_export_onnx.lua`,
/// `synthetic_strokes_for`), so they must never pass or fail anything.
const trainedScripts = {'hani', 'hans', 'hant', 'jpan', 'hang'};

/// Abstract client-side neural handwriting recognizer.
abstract class NeuralRecognizer {
  NeuralBackend get activeBackend;

  /// Whether this recogniser has learned [script]; its word counts only then.
  bool canRead(String script);

  Future<void> warmUp(String script);

  Future<RecognitionResult?> recognizeGlyph({
    required String script,
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    List<String> candidates = const [],
  });

  Future<RecognitionResult?> recognizeWord({
    required String script,
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String expectedWord,
    bool rtl = false,
  });

  /// Registers a strictly on-device personal-hand prototype for [glyph] in [script]
  /// (Group 8 local adaptation; never leaves the device).
  void addPersonalPrototype(String script, String glyph, List<GradingStroke> strokes) {}

  void dispose();
}

/// Compact decoded quantized INT8 linear-cosine weights loaded from
/// `assets/models/<script>.onnx`.
class DecodedOnnxLinear {
  const DecodedOnnxLinear({
    required this.classes,
    required this.inDim,
    required this.weights,
    required this.scale,
  });

  final List<String> classes;
  final int inDim;

  /// Quantized INT8 matrix `[inDim * classes.length]`, row-major.
  final Int8List weights;
  final double scale;

  /// Scores L2-normalized [feat] against all classes (cosine similarity in -1..1).
  List<double> logits(Float32List feat) {
    final cCount = classes.length;
    final out = List<double>.filled(cCount, 0.0);
    for (var d = 0; d < inDim; d++) {
      final fv = feat[d] * scale;
      final row = d * cCount;
      for (var c = 0; c < cCount; c++) {
        out[c] += fv * weights[row + c];
      }
    }
    return out;
  }

  /// Minimal protobuf extractor for the `W_q` (INT8) and `W_scale` (FLOAT32)
  /// initializers emitted by `tool/ml/train_export_onnx.lua`.
  static DecodedOnnxLinear? parseOnnx(Uint8List bytes, List<String> classes, {int inDim = 64}) {
    Int8List? wq;
    double? wScale;

    void walkGraph(Uint8List data) {
      var i = 0;
      while (i < data.length) {
        final (tag, next) = _readVarint(data, i);
        i = next;
        final field = tag >> 3;
        final wire = tag & 7;
        if (wire == 0) {
          final (_, n2) = _readVarint(data, i);
          i = n2;
        } else if (wire == 2) {
          final (len, n2) = _readVarint(data, i);
          final slice = data.sublist(n2, math.min(data.length, n2 + len));
          i = n2 + len;
          if (field == 5) {
            // GraphProto.initializer (TensorProto)
            final t = _parseTensor(slice);
            if (t.name == 'W_q' && t.raw != null && t.raw!.length == inDim * classes.length) {
              wq = Int8List.view(t.raw!.buffer, t.raw!.offsetInBytes, t.raw!.length);
            } else if (t.name == 'W_scale' && t.raw != null && t.raw!.length >= 4) {
              wScale = ByteData.sublistView(t.raw!).getFloat32(0, Endian.little);
            }
          }
        } else {
          break;
        }
      }
    }

    var i = 0;
    while (i < bytes.length) {
      final (tag, next) = _readVarint(bytes, i);
      i = next;
      final field = tag >> 3;
      final wire = tag & 7;
      if (wire == 0) {
        final (_, n2) = _readVarint(bytes, i);
        i = n2;
      } else if (wire == 2) {
        final (len, n2) = _readVarint(bytes, i);
        final slice = bytes.sublist(n2, math.min(bytes.length, n2 + len));
        i = n2 + len;
        if (field == 7) walkGraph(slice); // ModelProto.graph
      } else {
        break;
      }
    }
    if (wq == null || wScale == null) return null;
    return DecodedOnnxLinear(classes: classes, inDim: inDim, weights: wq!, scale: wScale!);
  }

  static (int, int) _readVarint(Uint8List b, int offset) {
    var result = 0;
    var shift = 0;
    var i = offset;
    while (i < b.length) {
      final byte = b[i++];
      result |= (byte & 0x7f) << shift;
      if ((byte & 0x80) == 0) break;
      shift += 7;
    }
    return (result, i);
  }

  static ({String? name, Uint8List? raw}) _parseTensor(Uint8List b) {
    String? name;
    Uint8List? raw;
    var i = 0;
    while (i < b.length) {
      final (tag, next) = _readVarint(b, i);
      i = next;
      final field = tag >> 3;
      final wire = tag & 7;
      if (wire == 0) {
        final (_, n2) = _readVarint(b, i);
        i = n2;
      } else if (wire == 2) {
        final (len, n2) = _readVarint(b, i);
        final slice = b.sublist(n2, math.min(b.length, n2 + len));
        i = n2 + len;
        if (field == 8) {
          name = utf8.decode(slice, allowMalformed: true);
        } else if (field == 9) {
          raw = slice;
        }
      } else {
        break;
      }
    }
    return (name: name, raw: raw);
  }
}

/// Pure-Dart neural recognizer running directly over the bundled INT8 ONNX
/// weights (`assets/models/<script>.onnx`) + local personal prototypes + CTC
/// sequence decoding across spatial/stroke slices.
class LocalNeuralRecognizer implements NeuralRecognizer {
  @override
  bool canRead(String script) => trainedScripts.contains(script);

  LocalNeuralRecognizer({
    AssetBundle? bundle,
    Future<String> Function(String path)? readString,
    Future<Uint8List> Function(String path)? readBytes,
  }) : _bundle = bundle ?? rootBundle,
       readStringFn = readString,
       readBytesFn = readBytes;

  final AssetBundle _bundle;
  final Future<String> Function(String path)? readStringFn;
  final Future<Uint8List> Function(String path)? readBytesFn;

  Map<String, dynamic>? _manifest;
  final Map<String, DecodedOnnxLinear?> _models = {};

  /// Strictly local personal-hand prototypes keyed by `script|glyph`.
  final Map<String, List<Float32List>> _personal = {};

  @override
  NeuralBackend get activeBackend => NeuralBackend.localDart;

  Future<DecodedOnnxLinear?> _loadModel(String script) async {
    if (_models.containsKey(script)) return _models[script];
    try {
      _manifest ??= jsonDecode(
        readStringFn != null
            ? await readStringFn!('assets/models/manifest.json')
            : await _bundle.loadString('assets/models/manifest.json', cache: false),
      ) as Map<String, dynamic>;
      final modelsMap = _manifest!['models'] as Map<String, dynamic>?;
      final entry = modelsMap?[script] as Map<String, dynamic>?;
      if (entry == null) return _models[script] = null;
      final file = entry['file'] as String;
      final classes = [for (final c in entry['classes'] as List) '$c'];
      final path = 'assets/models/$file';
      final bytes = readBytesFn != null
          ? await readBytesFn!(path)
          : (await _bundle.load(path)).buffer.asUint8List();
      final decoded = DecodedOnnxLinear.parseOnnx(bytes, classes);
      return _models[script] = decoded;
    } catch (_) {
      return _models[script] = null;
    }
  }

  @override
  Future<void> warmUp(String script) async {
    await _loadModel(script);
  }

  @override
  void addPersonalPrototype(String script, String glyph, List<GradingStroke> strokes) {
    if (strokes.isEmpty) return;
    final feat = extractStrokeFeatures(strokes);
    final list = _personal.putIfAbsent('$script|$glyph', () => []);
    list.add(feat);
    if (list.length > 8) list.removeAt(0);
  }

  @override
  Future<RecognitionResult?> recognizeGlyph({
    required String script,
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    List<String> candidates = const [],
  }) async {
    if (strokes.isEmpty) return null;
    final sw = Stopwatch()..start();
    final model = await _loadModel(script);
    if (model == null) return null;

    final feat = extractStrokeFeatures(strokes);
    final raw = model.logits(feat);

    // Boost any class that matches a strictly local personal-hand prototype.
    final scored = <(String, double)>[];
    final restrict = candidates.isNotEmpty ? candidates.toSet() : null;
    for (var i = 0; i < model.classes.length; i++) {
      final glyph = model.classes[i];
      if (restrict != null && !restrict.contains(glyph)) continue;
      var sim = raw[i];
      final local = _personal['$script|$glyph'];
      if (local != null && local.isNotEmpty) {
        var bestLocal = -1.0;
        for (final p in local) {
          final s = cosineSimilarity(feat, p);
          if (s > bestLocal) bestLocal = s;
        }
        sim = math.max(sim, bestLocal);
      }
      // Map cosine similarity [-1, 1] -> smooth confidence [0, 1].
      final conf = ((sim + 1.0) * 0.5).clamp(0.0, 1.0);
      scored.add((glyph, conf));
    }
    if (scored.isEmpty) return null;
    scored.sort((a, b) => b.$2.compareTo(a.$2));

    final top = <RecognitionCandidate>[];
    for (var i = 0; i < math.min(5, scored.length); i++) {
      final nextScore = i + 1 < scored.length ? scored[i + 1].$2 : 0.0;
      top.add(RecognitionCandidate(
        glyph: scored[i].$1,
        score: scored[i].$2,
        margin: math.max(0.0, scored[i].$2 - nextScore),
      ));
    }
    sw.stop();
    return RecognitionResult(
      topK: top,
      confidence: top.first.score,
      decodedText: top.first.glyph,
      backend: activeBackend,
      latencyMs: sw.elapsedMilliseconds,
    );
  }

  @override
  Future<RecognitionResult?> recognizeWord({
    required String script,
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String expectedWord,
    bool rtl = false,
  }) async {
    if (strokes.isEmpty || expectedWord.isEmpty) return null;
    final sw = Stopwatch()..start();
    final model = await _loadModel(script);
    if (model == null) return null;

    final chars = [for (final r in expectedWord.runes) String.fromCharCode(r)].where((c) => c != ' ').toList();
    if (chars.isEmpty) return null;

    // Determine horizontal ink extent for spatial CTC slicing along writing direction.
    var minX = double.infinity;
    var maxX = double.negativeInfinity;
    for (final st in strokes) {
      for (final p in st.points) {
        if (p.x < minX) minX = p.x;
        if (p.x > maxX) maxX = p.x;
      }
    }
    if (!minX.isFinite || maxX <= minX) return null;

    final n = chars.length;
    final totalW = maxX - minX;
    final sliceW = totalW / n;
    final spans = <CharAlignmentSpan>[];
    final vocab = ['', ...model.classes];
    final stepProbs = <List<double>>[];

    for (var i = 0; i < n; i++) {
      final pos = rtl ? (n - 1 - i) : i;
      final x0 = minX + pos * sliceW - sliceW * 0.12;
      final x1 = minX + (pos + 1) * sliceW + sliceW * 0.12;
      final sub = _clipStrokesX(strokes, x0, x1);
      final expected = chars[i];
      if (sub.isEmpty) {
        spans.add(CharAlignmentSpan(
          expected: expected,
          decoded: '',
          confidence: 0.0,
          xStart: math.max(minX, x0),
          xEnd: math.min(maxX, x1),
          matched: false,
        ));
        final blankRow = List<double>.filled(vocab.length, 0.0)..[0] = 1.0;
        stepProbs.add(blankRow);
        continue;
      }
      final feat = extractStrokeFeatures(sub);
      final raw = model.logits(feat);
      var bestIdx = 0;
      var bestVal = -2.0;
      var expVal = -1.0;
      final row = List<double>.filled(vocab.length, 0.0);
      for (var c = 0; c < model.classes.length; c++) {
        final conf = ((raw[c] + 1.0) * 0.5).clamp(0.0, 1.0);
        row[c + 1] = conf;
        if (conf > bestVal) {
          bestVal = conf;
          bestIdx = c;
        }
        if (model.classes[c] == expected) expVal = conf;
      }
      stepProbs.add(row);
      final decoded = model.classes[bestIdx];
      final matched = decoded == expected || (expVal >= 0.72 && (bestVal - expVal) <= 0.06);
      spans.add(CharAlignmentSpan(
        expected: expected,
        decoded: matched ? expected : decoded,
        confidence: matched ? math.max(expVal, bestVal) : bestVal,
        xStart: math.max(minX, x0),
        xEnd: math.min(maxX, x1),
        matched: matched,
      ));
    }

    final ctc = ctcGreedyDecode(stepProbs, vocab);
    final decodedWord = spans.every((s) => s.matched) ? expectedWord : (ctc.text.isEmpty ? spans.map((s) => s.decoded).join() : ctc.text);
    final avgConf = spans.fold(0.0, (a, s) => a + s.confidence) / spans.length;
    sw.stop();
    return RecognitionResult(
      topK: [RecognitionCandidate(glyph: decodedWord, score: avgConf)],
      confidence: avgConf,
      decodedText: decodedWord,
      spans: spans,
      backend: activeBackend,
      latencyMs: sw.elapsedMilliseconds,
    );
  }

  static List<GradingStroke> _clipStrokesX(List<GradingStroke> strokes, double x0, double x1) {
    final out = <GradingStroke>[];
    for (final s in strokes) {
      var run = <GPoint>[];
      for (final p in s.points) {
        if (p.x >= x0 && p.x <= x1) {
          run.add(p);
        } else if (run.isNotEmpty) {
          out.add(GradingStroke(run));
          run = [];
        }
      }
      if (run.isNotEmpty) out.add(GradingStroke(run));
    }
    return out;
  }

  @override
  void dispose() {}
}
