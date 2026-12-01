/// Web implementation of [SpeechService]:
/// 1. Primary tier: Piper ONNX/WASM voices in `web/workers/tts_worker.js` cached
///    in OPFS (defaulting to small `low` voices <25 MiB, with optional direct
///    Hugging Face `medium` upgrades).
/// 2. Immediate zero-download fallback: `window.speechSynthesis` gated by exact
///    `voice.lang` prefix match, synchronous user-gesture unlock, `<180`-char
///    chunking (in `SpeechScheduler`), and 20 ms WebAudio gain fade on cancel.
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'speech_service.dart';

SpeechService createPlatformSpeechService() => WebSpeechService();

@JS('window')
external JSObject get _window;

@JS('Worker')
extension type _JsWorker._(JSObject _) implements JSObject {
  external factory _JsWorker(String scriptUrl);
  external void postMessage(JSAny? message);
  external void terminate();
  external set onmessage(JSFunction? handler);
  external set onerror(JSFunction? handler);
}

@JS('SpeechSynthesisUtterance')
extension type _JsUtterance._(JSObject _) implements JSObject {
  external factory _JsUtterance(String text);
  external set lang(String value);
  external set rate(double value);
  external set pitch(double value);
  external set voice(JSAny? value);
  external set onend(JSFunction? handler);
  external set onerror(JSFunction? handler);
}

class WebSpeechService implements SpeechService {
  WebSpeechService() {
    _initWorker();
  }

  final ValueNotifier<bool> _speaking = ValueNotifier<bool>(false);
  final Map<String, VoiceStatus> _statuses = {};
  final Map<int, Completer<JSObject>> _pending = {};
  _JsWorker? _worker;
  JSObject? _audioCtx;
  JSObject? _activeSource;
  JSObject? _activeGain;
  int _reqId = 0;
  int _speakSeq = 0;
  bool _unlocked = false;

  @override
  ValueListenable<bool> get isSpeaking => _speaking;

  void _initWorker() {
    try {
      if (!_window.has('Worker')) return;
      final w = _JsWorker('workers/tts_worker.js');
      w.onmessage = ((JSObject event) {
        final data = event.getProperty<JSAny?>('data'.toJS);
        if (data == null || !data.isA<JSObject>()) return;
        final obj = data as JSObject;
        final idVal = obj.getProperty<JSAny?>('id'.toJS);
        if (idVal != null && idVal.isA<JSNumber>()) {
          final id = (idVal as JSNumber).toDartInt;
          final c = _pending.remove(id);
          if (c != null && !c.isCompleted) c.complete(obj);
        }
        final typeVal = obj.getProperty<JSAny?>('type'.toJS);
        if (typeVal != null && typeVal.isA<JSString>() && (typeVal as JSString).toDart == 'status') {
          _updateStatusFromJs(obj);
        }
      }).toJS;
      w.onerror = ((JSObject _) {
        for (final c in _pending.values) {
          if (!c.isCompleted) c.completeError('tts_worker error');
        }
        _pending.clear();
      }).toJS;
      _worker = w;
    } catch (_) {
      _worker = null;
    }
  }

  void _updateStatusFromJs(JSObject obj) {
    final loc = (obj.getProperty<JSAny?>('locale'.toJS) as JSString?)?.toDart;
    if (loc == null || loc.isEmpty) return;
    final cached = (obj.getProperty<JSAny?>('cached'.toJS) as JSBoolean?)?.toDart ?? false;
    final tierStr = (obj.getProperty<JSAny?>('tier'.toJS) as JSString?)?.toDart ?? 'low';
    final model = (obj.getProperty<JSAny?>('model'.toJS) as JSString?)?.toDart;
    _statuses[loc] = VoiceStatus(
      locale: loc,
      cached: cached,
      tier: tierStr == 'medium' ? VoiceTier.medium : VoiceTier.low,
      backend: cached ? SpeechBackend.piper : SpeechBackend.webSpeech,
      huggingFaceModel: model,
    );
  }

  Future<JSObject?> _askWorker(Map<String, Object?> msg, {Duration timeout = const Duration(seconds: 12)}) async {
    final w = _worker;
    if (w == null) return null;
    final id = ++_reqId;
    final c = Completer<JSObject>();
    _pending[id] = c;
    final jsObj = JSObject();
    jsObj.setProperty('id'.toJS, id.toJS);
    for (final e in msg.entries) {
      final v = e.value;
      if (v is String) {
        jsObj.setProperty(e.key.toJS, v.toJS);
      } else if (v is num) {
        jsObj.setProperty(e.key.toJS, v.toJS);
      } else if (v is bool) {
        jsObj.setProperty(e.key.toJS, v.toJS);
      }
    }
    try {
      w.postMessage(jsObj);
      return await c.future.timeout(timeout);
    } catch (_) {
      _pending.remove(id);
      return null;
    }
  }

  @override
  void unlockFromGesture() {
    if (_unlocked) return;
    _unlocked = true;
    try {
      final ctor = _window.getProperty<JSAny?>('AudioContext'.toJS) ??
          _window.getProperty<JSAny?>('webkitAudioContext'.toJS);
      if (ctor != null && ctor.isA<JSFunction>()) {
        _audioCtx ??= (ctor as JSFunction).callAsConstructor<JSObject>();
        final state = (_audioCtx!.getProperty<JSAny?>('state'.toJS) as JSString?)?.toDart;
        if (state == 'suspended') {
          _audioCtx!.callMethod<JSAny?>('resume'.toJS);
        }
      }
      final synth = _window.getProperty<JSAny?>('speechSynthesis'.toJS);
      if (synth != null && synth.isA<JSObject>()) {
        (synth as JSObject).callMethod<JSAny?>('getVoices'.toJS);
      }
    } catch (_) {}
  }

  @override
  Future<bool> speak(SpeechRequest request) async {
    cancel();
    final seq = ++_speakSeq;
    _speaking.value = true;
    try {
      // 1. Primary tier: try OPFS-cached Piper ONNX/WASM worker.
      final workerRes = await _askWorker({
        'type': 'synthesize',
        'text': request.text,
        'locale': request.locale,
        'rate': request.rate,
      }, timeout: const Duration(seconds: 4));
      if (_speakSeq != seq) return false;
      if (workerRes != null) {
        final ok = (workerRes.getProperty<JSAny?>('ok'.toJS) as JSBoolean?)?.toDart ?? false;
        final pcm = workerRes.getProperty<JSAny?>('pcm'.toJS);
        final sr = (workerRes.getProperty<JSAny?>('sampleRate'.toJS) as JSNumber?)?.toDartInt ?? 22050;
        if (ok && pcm != null && pcm.isA<JSFloat32Array>()) {
          final played = await _playPcm(pcm as JSFloat32Array, sr, seq);
          if (played) return true;
        }
      }
      if (_speakSeq != seq) return false;
      // 2. Zero-download immediate fallback: Web Speech API gated by exact voice.lang prefix.
      return await _speakWebSpeech(request, seq);
    } finally {
      if (_speakSeq == seq) _speaking.value = false;
    }
  }

  Future<bool> _playPcm(JSFloat32Array pcm, int sampleRate, int seq) async {
    try {
      unlockFromGesture();
      final ctx = _audioCtx;
      if (ctx == null) return false;
      final samples = pcm.toDart;
      if (samples.isEmpty) return false;
      final buf = ctx.callMethod<JSObject>(
        'createBuffer'.toJS,
        1.toJS,
        samples.length.toJS,
        sampleRate.toJS,
      );
      buf.callMethod<JSAny?>('copyToChannel'.toJS, pcm, 0.toJS);
      final src = ctx.callMethod<JSObject>('createBufferSource'.toJS);
      src.setProperty('buffer'.toJS, buf);
      final gain = ctx.callMethod<JSObject>('createGain'.toJS);
      src.callMethod<JSAny?>('connect'.toJS, gain);
      final dest = ctx.getProperty<JSObject>('destination'.toJS);
      gain.callMethod<JSAny?>('connect'.toJS, dest);

      final completer = Completer<bool>();
      src.setProperty(
        'onended'.toJS,
        ((JSAny? _) {
          if (!completer.isCompleted) completer.complete(_speakSeq == seq);
        }).toJS,
      );
      _activeSource = src;
      _activeGain = gain;
      src.callMethod<JSAny?>('start'.toJS);
      return await completer.future;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _speakWebSpeech(SpeechRequest request, int seq) async {
    try {
      final synthAny = _window.getProperty<JSAny?>('speechSynthesis'.toJS);
      if (synthAny == null || !synthAny.isA<JSObject>()) return false;
      final synth = synthAny as JSObject;
      final matchedVoice = _findMatchingVoice(synth, [request.locale, ...request.fallbackLocales]);
      if (matchedVoice == null) return false;

      final utter = _JsUtterance(request.text)
        ..lang = request.locale
        ..rate = request.rate.clamp(0.5, 2.0)
        ..pitch = request.pitch.clamp(0.5, 2.0)
        ..voice = matchedVoice;

      final completer = Completer<bool>();
      utter.onend = ((JSAny? _) {
        if (!completer.isCompleted) completer.complete(_speakSeq == seq);
      }).toJS;
      utter.onerror = ((JSAny? _) {
        if (!completer.isCompleted) completer.complete(false);
      }).toJS;
      synth.callMethod<JSAny?>('speak'.toJS, utter);
      return await completer.future.timeout(const Duration(seconds: 15), onTimeout: () => false);
    } catch (_) {
      return false;
    }
  }

  JSObject? _findMatchingVoice(JSObject synth, List<String> locales) {
    final voicesAny = synth.callMethod<JSAny?>('getVoices'.toJS);
    if (voicesAny == null || !voicesAny.isA<JSArray>()) return null;
    final list = (voicesAny as JSArray).toDart;
    for (final loc in locales) {
      final target = loc.toLowerCase();
      final prefix = target.split('-').first;
      // First pass: exact BCP-47 match.
      for (final v in list) {
        if (v == null || !v.isA<JSObject>()) continue;
        final vo = v as JSObject;
        final vLang = ((vo.getProperty<JSAny?>('lang'.toJS) as JSString?)?.toDart ?? '').toLowerCase();
        if (vLang == target) return vo;
      }
      // Second pass: exact primary-language prefix match (`ar-` for `ar-SA`).
      for (final v in list) {
        if (v == null || !v.isA<JSObject>()) continue;
        final vo = v as JSObject;
        final vLang = ((vo.getProperty<JSAny?>('lang'.toJS) as JSString?)?.toDart ?? '').toLowerCase();
        if (vLang == prefix || vLang.startsWith('$prefix-')) return vo;
      }
    }
    return null;
  }

  @override
  Future<void> prefetch(SpeechRequest request) async {
    await _askWorker({
      'type': 'prefetch',
      'text': request.text,
      'locale': request.locale,
      'rate': request.rate,
    }, timeout: const Duration(seconds: 3));
  }

  @override
  void cancel() {
    _speakSeq++;
    if (_speaking.value) _speaking.value = false;
    // 20 ms linear fade-out on active WebAudio PCM buffer to avoid clicks.
    try {
      final ctx = _audioCtx;
      final gain = _activeGain;
      final src = _activeSource;
      _activeGain = null;
      _activeSource = null;
      if (ctx != null && gain != null && src != null) {
        final now = (ctx.getProperty<JSAny?>('currentTime'.toJS) as JSNumber?)?.toDartDouble ?? 0.0;
        final param = gain.getProperty<JSObject>('gain'.toJS);
        param.callMethod<JSAny?>('cancelScheduledValues'.toJS, now.toJS);
        param.callMethod<JSAny?>('setValueAtTime'.toJS, 1.0.toJS, now.toJS);
        param.callMethod<JSAny?>('linearRampToValueAtTime'.toJS, 0.0.toJS, (now + 0.02).toJS);
        src.callMethod<JSAny?>('stop'.toJS, (now + 0.025).toJS);
      }
    } catch (_) {}
    try {
      final synth = _window.getProperty<JSAny?>('speechSynthesis'.toJS);
      if (synth != null && synth.isA<JSObject>()) {
        (synth as JSObject).callMethod<JSAny?>('cancel'.toJS);
      }
    } catch (_) {}
  }

  @override
  VoiceStatus voiceStatus(String locale) =>
      _statuses[locale] ?? VoiceStatus(locale: locale, cached: false, backend: SpeechBackend.webSpeech);

  @override
  Future<bool> upgradeVoice(String locale, {VoiceTier tier = VoiceTier.medium}) async {
    final res = await _askWorker({
      'type': 'download',
      'locale': locale,
      'tier': tier.name,
    }, timeout: const Duration(minutes: 2));
    if (res == null) return false;
    _updateStatusFromJs(res);
    return (res.getProperty<JSAny?>('ok'.toJS) as JSBoolean?)?.toDart ?? false;
  }

  @override
  void dispose() {
    cancel();
    _worker?.terminate();
    _worker = null;
    _speaking.dispose();
  }
}
