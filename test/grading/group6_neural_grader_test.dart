import 'dart:convert';
import 'dart:io';

import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;

/// Stub neural recognizer returning controllable glyph/word outputs for
/// dual-evaluator and CTC highlight tests.
class _FakeNeural implements NeuralRecognizer {
  _FakeNeural({this.glyphResult, this.wordResult});

  RecognitionResult? glyphResult;
  RecognitionResult? wordResult;
  int glyphCalls = 0;
  int wordCalls = 0;

  @override
  bool canRead(String script) => true;

  @override
  NeuralBackend get activeBackend => NeuralBackend.wasmSimd;

  @override
  Future<void> warmUp(String script) async {}

  @override
  void addPersonalPrototype(String script, String glyph, List<GradingStroke> strokes) {}

  @override
  Future<RecognitionResult?> recognizeGlyph({
    required String script,
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    List<String> candidates = const [],
  }) async {
    glyphCalls++;
    return glyphResult;
  }

  @override
  Future<RecognitionResult?> recognizeWord({
    required String script,
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String expectedWord,
    bool rtl = false,
  }) async {
    wordCalls++;
    return wordResult;
  }

  @override
  void dispose() {}
}

List<GradingStroke> _refToStrokes(String path, {double slant = 0.0, double scale = 200.0}) {
  final doc = jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;
  return [
    for (final st in doc['strokes'] as List)
      GradingStroke([
        for (final pt in (st as Map)['median'] as List)
          GPoint(
            (pt[0] as num).toDouble() * scale + ((pt[1] as num).toDouble() - 0.5) * slant * scale,
            (pt[1] as num).toDouble() * scale,
          ),
      ]),
  ];
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    installScriptFonts();
  });

  LocalNeuralRecognizer diskRecognizer() => LocalNeuralRecognizer(
    readString: (p) => File(p).readAsString(),
    readBytes: (p) => File(p).readAsBytes(),
  );

  group('FOSS INT8 ONNX models & manifest (6.1)', () {
    test('all 8 target scripts export valid INT8 ONNX models within size budgets with FOSS licenses', () {
      final manifest = jsonDecode(File('assets/models/manifest.json').readAsStringSync()) as Map<String, dynamic>;
      final models = manifest['models'] as Map<String, dynamic>;
      final license = File('assets/models/LICENSE.txt').readAsStringSync();
      expect(license, contains('KanjiVG'));
      expect(license, contains('Make Me a Hanzi'));
      expect(license, contains('Zero non-commercial'));

      for (final script in ['hang', 'jpan', 'arab', 'cyrl', 'deva', 'hebr', 'hans', 'hant']) {
        final entry = models[script] as Map<String, dynamic>;
        final file = File('assets/models/${entry['file']}');
        expect(file.existsSync(), isTrue, reason: '$script model exists');
        final bytes = file.readAsBytesSync();
        final isCjk = script == 'hans' || script == 'hant' || script == 'jpan';
        expect(bytes.length, lessThan(isCjk ? 5 * 1024 * 1024 : 2 * 1024 * 1024), reason: '$script under budget');
        expect(entry['quantization'], 'int8');
        final classes = [for (final c in entry['classes'] as List) '$c'];
        final decoded = DecodedOnnxLinear.parseOnnx(bytes, classes);
        expect(decoded, isNotNull, reason: '$script ONNX protobuf decodes cleanly');
        expect(decoded!.classes.length, classes.length);
      }
    });
  });

  group('Pilot recognition on Hangul & Kana + cursive slant invariance (6.1–6.2)', () {
    const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 160, unit: 160);

    test('Hangul pilot recognizes ㄱ, ㅏ, 가, 한 accurately even with 16° fast cursive slant', () async {
      final rec = diskRecognizer();
      for (final (glyph, cp) in [('ㄱ', '3131'), ('ㅏ', '314f'), ('가', 'ac00'), ('한', 'd55c')]) {
        final strokes = _refToStrokes('assets/refs/hangul/$cp.json', slant: 0.16);
        final res = await rec.recognizeGlyph(script: 'hang', strokes: strokes, frame: frame);
        expect(res, isNotNull);
        expect(res!.best!.glyph, glyph, reason: 'Hangul $glyph recognized under slant');
        expect(res.confidence, greaterThan(0.85));
      }
    });

    test('Kana pilot recognizes あ, か, きゃ, シ, ツ including multi-codepoint yōon', () async {
      final rec = diskRecognizer();
      for (final (glyph, file) in [
        ('あ', '3042'),
        ('か', '304b'),
        ('きゃ', '304d_3083'),
        ('シ', '30b7'),
        ('ツ', '30c4'),
      ]) {
        final strokes = _refToStrokes('assets/refs/kana/$file.json', slant: 0.12);
        final res = await rec.recognizeGlyph(script: 'jpan', strokes: strokes, frame: frame);
        expect(res, isNotNull);
        expect(res!.best!.glyph, glyph, reason: 'Kana $glyph recognized');
        expect(res.confidence, greaterThan(0.8));
      }
    });

    test('64x64 Micro-CNN rasterizer and CTC greedy decoder produce exact character spans', () {
      final strokes = _refToStrokes('assets/refs/hangul/3131.json');
      final grid = rasterize64x64(strokes);
      expect(grid.length, 64 * 64);
      expect(grid.where((v) => v > 0).length, greaterThan(40));

      final vocab = ['_', 'ب', 'ي', 'ت'];
      final ctc = ctcGreedyDecode(
        [
          [0.05, 0.90, 0.03, 0.02], // ب
          [0.05, 0.88, 0.04, 0.03], // ب (collapsed)
          [0.92, 0.02, 0.04, 0.02], // blank
          [0.04, 0.02, 0.90, 0.04], // ي
          [0.03, 0.02, 0.04, 0.91], // ت
        ],
        vocab,
      );
      expect(ctc.text, 'بيت');
      expect(ctc.spans, hasLength(3));
      expect(ctc.spans[0].startStep, 0);
      expect(ctc.spans[0].endStep, 1);
      expect(ctc.spans[2].symbol, 'ت');
    });
  });

  group('Dual-evaluator routing & CTC word grading with per-char highlights (6.3–6.4)', () {
    const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 160, unit: 160);
    const wordFrame = GradingFrame(box: GRect.fromLTWH(0, 0, 520, 180), baselineY: 140, unit: 140);

    test('models built from placeholder curves are never asked', () {
      final n = LocalNeuralRecognizer();
      expect(['arab', 'cyrl', 'deva', 'hebr'].any(n.canRead), isFalse);
      expect(['hani', 'jpan', 'hang'].every(n.canRead), isTrue);
    });

    test('recall/cursive routing passes legibility on confident neural match while guided calligraphy stays geometric', () async {
      final neural = _FakeNeural(
        glyphResult: const RecognitionResult(
          topK: [
            RecognitionCandidate(glyph: 'а', score: 0.88, margin: 0.25),
            RecognitionCandidate(glyph: 'о', score: 0.63, margin: 0.0),
          ],
          confidence: 0.88,
          decodedText: 'а',
          backend: NeuralBackend.wasmSimd,
        ),
      );
      final grader = HandwritingGrader(neural: neural);
      // Slanted fast strokes that have plenty of ink but fail strict print Stage 0 IoU.
      final fastCursive = [
        const GradingStroke([
          GPoint(55, 155),
          GPoint(75, 115),
          GPoint(105, 60),
          GPoint(130, 110),
          GPoint(150, 155),
        ]),
        const GradingStroke([GPoint(75, 120), GPoint(105, 118), GPoint(135, 115)]),
      ];

      final guided = await grader.grade(
        strokes: fastCursive,
        frame: frame,
        glyph: 'а',
        style: const TextStyle(fontFamily: 'NotoSans', fontSize: 160),
        guidedCalligraphy: true,
        scriptId: 'cyrl',
      );
      expect(neural.glyphCalls, 0, reason: 'guided calligraphy skips neural override');
      expect(guided.legible, isFalse);

      final recall = await grader.grade(
        strokes: fastCursive,
        frame: frame,
        glyph: 'а',
        style: const TextStyle(fontFamily: 'NotoSans', fontSize: 160),
        guidedCalligraphy: false,
        scriptId: 'cyrl',
      );
      expect(neural.glyphCalls, 1);
      expect(recall.legible, isTrue, reason: 'confident neural recognition passes legibility');
    });

    test('WordGrader passes connected cursive words on strong CTC match and highlights ONLY bad spans on failure', () async {
      final strokes = [
        const GradingStroke([GPoint(30, 110), GPoint(85, 112), GPoint(140, 110), GPoint(140, 70)]),
        const GradingStroke([GPoint(180, 110), GPoint(240, 112), GPoint(300, 110), GPoint(300, 75)]),
        const GradingStroke([GPoint(340, 110), GPoint(405, 112), GPoint(470, 110), GPoint(420, 40)]),
        // The dots: no reading of the letters passes a word without them.
        for (final x in [80.0, 230.0, 250.0, 400.0, 420.0]) GradingStroke([GPoint(x, 160), GPoint(x + 1, 161)]),
      ];

      // 1) Failed middle character span -> highlight isolates ONLY the mismatched span!
      final badNeural = _FakeNeural(
        wordResult: const RecognitionResult(
          topK: [RecognitionCandidate(glyph: 'بنت', score: 0.62)],
          confidence: 0.62,
          decodedText: 'بنت',
          backend: NeuralBackend.wasmSimd,
          spans: [
            CharAlignmentSpan(expected: 'ب', decoded: 'ب', confidence: 0.90, xStart: 20, xEnd: 150, matched: true),
            CharAlignmentSpan(expected: 'ي', decoded: 'ن', confidence: 0.35, xStart: 170, xEnd: 310, matched: false),
            CharAlignmentSpan(expected: 'ت', decoded: 'ت', confidence: 0.88, xStart: 330, xEnd: 480, matched: true),
          ],
        ),
      );
      final failed = await WordGrader(neural: badNeural).grade(
        strokes: strokes,
        frame: wordFrame,
        word: 'بيت',
        style: const TextStyle(fontFamily: 'Amiri', fontSize: 140),
        script: 'arab',
        rtl: true,
      );
      expect(failed.legible, isFalse);
      expect(failed.highlight.extra, isNotEmpty, reason: 'failed word populates per-char highlight');
      for (final seg in failed.highlight.extra) {
        for (final p in seg) {
          expect(p.x, inInclusiveRange(170, 310), reason: 'highlight covers ONLY mismatched middle char span');
        }
      }

      // 2) Confident connected CTC match -> passes legibility cleanly!
      final goodNeural = _FakeNeural(
        wordResult: const RecognitionResult(
          topK: [RecognitionCandidate(glyph: 'بيت', score: 0.89)],
          confidence: 0.89,
          decodedText: 'بيت',
          backend: NeuralBackend.wasmSimd,
          spans: [
            CharAlignmentSpan(expected: 'ب', decoded: 'ب', confidence: 0.90, xStart: 20, xEnd: 150, matched: true),
            CharAlignmentSpan(expected: 'ي', decoded: 'ي', confidence: 0.87, xStart: 170, xEnd: 310, matched: true),
            CharAlignmentSpan(expected: 'ت', decoded: 'ت', confidence: 0.90, xStart: 330, xEnd: 480, matched: true),
          ],
        ),
      );
      final passed = await WordGrader(neural: goodNeural).grade(
        strokes: strokes,
        frame: wordFrame,
        word: 'بيت',
        style: const TextStyle(fontFamily: 'Amiri', fontSize: 140),
        script: 'arab',
        rtl: true,
      );
      expect(passed.legible, isTrue);
      expect(passed.highlight.extra, isEmpty);
    });
  });
}
