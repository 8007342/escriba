/// Web neural handwriting recognizer backed by `web/workers/ml_worker.js`
/// (`onnxruntime-web` WASM SIMD default + automatic WebGPU/WebNN EP upgrade
/// and OPFS model caching), with instant fallback to [LocalNeuralRecognizer].
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'input.dart';
import 'neural_recognizer.dart';
import 'stroke_features.dart';

NeuralRecognizer createPlatformNeuralRecognizer() => WebNeuralRecognizer();

@JS('window')
external JSObject get _window;

@JS('Worker')
extension type _JsMlWorker._(JSObject _) implements JSObject {
  external factory _JsMlWorker(String url);
  external void postMessage(JSAny? msg);
  external void terminate();
  external set onmessage(JSFunction? handler);
  external set onerror(JSFunction? handler);
}

class WebNeuralRecognizer implements NeuralRecognizer {
  @override
  bool canRead(String script) => trainedScripts.contains(script);

  WebNeuralRecognizer({LocalNeuralRecognizer? fallback}) : _fallback = fallback ?? LocalNeuralRecognizer() {
    _initWorker();
  }

  final LocalNeuralRecognizer _fallback;
  final Map<int, Completer<JSObject>> _pending = {};
  _JsMlWorker? _worker;
  NeuralBackend _backend = NeuralBackend.localDart;
  int _reqId = 0;

  @override
  NeuralBackend get activeBackend => _backend;

  void _initWorker() {
    try {
      if (!_window.has('Worker')) return;
      final w = _JsMlWorker('workers/ml_worker.js');
      w.onmessage = ((JSObject event) {
        final data = event.getProperty<JSAny?>('data'.toJS);
        if (data == null || !data.isA<JSObject>()) return;
        final obj = data as JSObject;
        final ep = (obj.getProperty<JSAny?>('backend'.toJS) as JSString?)?.toDart;
        if (ep == 'webgpu') _backend = NeuralBackend.webgpu;
        if (ep == 'webnn') _backend = NeuralBackend.webnn;
        if (ep == 'wasm') _backend = NeuralBackend.wasmSimd;
        final idVal = obj.getProperty<JSAny?>('id'.toJS);
        if (idVal != null && idVal.isA<JSNumber>()) {
          final id = (idVal as JSNumber).toDartInt;
          final c = _pending.remove(id);
          if (c != null && !c.isCompleted) c.complete(obj);
        }
      }).toJS;
      w.onerror = ((JSObject _) {
        for (final c in _pending.values) {
          if (!c.isCompleted) c.completeError('ml_worker error');
        }
        _pending.clear();
      }).toJS;
      _worker = w;
    } catch (_) {
      _worker = null;
    }
  }

  Future<JSObject?> _askWorker(
    Map<String, Object?> payload, {
    JSAny? features,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final w = _worker;
    if (w == null) return null;
    final id = ++_reqId;
    final c = Completer<JSObject>();
    _pending[id] = c;
    final obj = JSObject();
    obj.setProperty('id'.toJS, id.toJS);
    for (final e in payload.entries) {
      final v = e.value;
      if (v is String) {
        obj.setProperty(e.key.toJS, v.toJS);
      } else if (v is bool) {
        obj.setProperty(e.key.toJS, v.toJS);
      } else if (v is num) {
        obj.setProperty(e.key.toJS, v.toJS);
      }
    }
    if (features != null) {
      obj.setProperty('features'.toJS, features);
    }
    try {
      w.postMessage(obj);
      return await c.future.timeout(timeout);
    } catch (_) {
      _pending.remove(id);
      return null;
    }
  }

  @override
  Future<void> warmUp(String script) async {
    await _askWorker({'type': 'warmUp', 'script': script}, timeout: const Duration(seconds: 6));
    await _fallback.warmUp(script);
  }

  @override
  void addPersonalPrototype(String script, String glyph, List<GradingStroke> strokes) {
    _fallback.addPersonalPrototype(script, glyph, strokes);
  }

  @override
  Future<RecognitionResult?> recognizeGlyph({
    required String script,
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    List<String> candidates = const [],
  }) async {
    if (strokes.isEmpty) return null;
    final feat = extractStrokeFeatures(strokes);
    final res = await _askWorker(
      {'type': 'classify', 'script': script},
      features: feat.toJS,
    );
    if (res != null) {
      final ok = (res.getProperty<JSAny?>('ok'.toJS) as JSBoolean?)?.toDart ?? false;
      if (ok) {
        final glyphsJs = res.getProperty<JSAny?>('glyphs'.toJS);
        final scoresJs = res.getProperty<JSAny?>('scores'.toJS);
        if (glyphsJs != null && glyphsJs.isA<JSArray>() && scoresJs != null && scoresJs.isA<JSArray>()) {
          final glyphs = (glyphsJs as JSArray).toDart;
          final scores = (scoresJs as JSArray).toDart;
          final topK = <RecognitionCandidate>[];
          for (var i = 0; i < glyphs.length && i < scores.length; i++) {
            final g = (glyphs[i] as JSString?)?.toDart ?? '';
            final sc = (scores[i] as JSNumber?)?.toDartDouble ?? 0.0;
            final nextSc = (i + 1 < scores.length) ? ((scores[i + 1] as JSNumber?)?.toDartDouble ?? 0.0) : 0.0;
            if (candidates.isNotEmpty && !candidates.contains(g)) continue;
            topK.add(RecognitionCandidate(glyph: g, score: sc, margin: sc > nextSc ? sc - nextSc : 0.0));
          }
          if (topK.isNotEmpty) {
            return RecognitionResult(
              topK: topK,
              confidence: topK.first.score,
              decodedText: topK.first.glyph,
              backend: _backend,
              latencyMs: (res.getProperty<JSAny?>('latencyMs'.toJS) as JSNumber?)?.toDartInt ?? 0,
            );
          }
        }
      }
    }
    return _fallback.recognizeGlyph(script: script, strokes: strokes, frame: frame, candidates: candidates);
  }

  @override
  Future<RecognitionResult?> recognizeWord({
    required String script,
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String expectedWord,
    bool rtl = false,
  }) => _fallback.recognizeWord(
    script: script,
    strokes: strokes,
    frame: frame,
    expectedWord: expectedWord,
    rtl: rtl,
  );

  @override
  void dispose() {
    _worker?.terminate();
    _worker = null;
    _fallback.dispose();
  }
}
