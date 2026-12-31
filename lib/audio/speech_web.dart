/// Web implementation of [SpeechService]:
/// 1. Primary tier: Piper ONNX/WASM voices in `web/workers/tts_worker.js` cached
///    in OPFS (defaulting to small `low` voices <25 MiB, with optional direct
///    Hugging Face `medium` upgrades).
/// 2. Immediate zero-download fallback: `window.speechSynthesis` gated by exact
///    language match (`pickVoice`), synchronous user-gesture unlock, `<180`-char
///    chunking (in `SpeechScheduler`), and 20 ms WebAudio gain fade on cancel.
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'speech_service.dart';
import 'spoken.dart';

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
  external set volume(double value);
  external set onstart(JSFunction? handler);
  external set onend(JSFunction? handler);
  external set onerror(JSFunction? handler);
}

class WebSpeechService implements SpeechService {
  @override
  final ValueNotifier<SpokenRange?> spokenRange = ValueNotifier(null);

  WebSpeechService() {
    _initWorker();
  }

  final ValueNotifier<bool> _speaking = ValueNotifier<bool>(false);
  final Map<String, VoiceStatus> _statuses = {};
  final Map<int, Completer<JSObject>> _pending = {};
  _JsWorker? _worker;
  JSObject? _audioCtx;

  /// The app's one audio context (null before the first touch).
  JSObject? get audioContext => _audioCtx;
  JSObject? _activeSource;
  JSObject? _activeGain;
  int _reqId = 0;
  int _speakSeq = 0;
  bool _unlocked = false;

  /// This device listed no voice at all: later words do not wait for one.
  bool _noVoices = false;

  /// The utterance being spoken. Chrome drops an utterance nobody refers to
  /// in the middle of a word, and its `onend` with it.
  // ignore: unused_field
  _JsUtterance? _utterance;

  /// Locales whose Piper voice is downloaded and can run. Every other one
  /// goes to the browser's own voices without asking the worker first.
  final Set<String> _piper = {};
  final Set<String> _piperAsked = {};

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
        // A worker that failed to load never answers: do not wait for it.
        _worker = null;
        _piper.clear();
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
    final ready = (obj.getProperty<JSAny?>('ready'.toJS) as JSBoolean?)?.toDart ?? false;
    ready ? _piper.add(loc) : _piper.remove(loc);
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
    try {
      // The context can be suspended again (another app, a locked screen).
      if (_audioCtx case final ctx?) {
        if ((ctx.getProperty<JSAny?>('state'.toJS) as JSString?)?.toDart == 'suspended') {
          ctx.callMethod<JSAny?>('resume'.toJS);
        }
      }
    } catch (_) {}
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
        // iOS speaks on its own later only once something was spoken inside
        // a gesture: a silent space.
        synth.callMethod<JSAny?>('speak'.toJS, _JsUtterance(' ')..volume = 0);
      }
    } catch (_) {}
  }

  @override
  Future<bool> speak(SpeechRequest request) async {
    cancel();
    final seq = ++_speakSeq;
    _speaking.value = true;
    try {
      // 1. A downloaded Piper voice.
      _askPiper(request.locale);
      final workerRes = !_piper.contains(request.locale) ? null : await _askWorker({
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

  /// Asks once per locale, in the background, whether its Piper voice is
  /// downloaded and can run.
  void _askPiper(String locale) {
    if (_worker == null || !_piperAsked.add(locale)) return;
    unawaited(_askWorker({'type': 'status', 'locale': locale}));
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

  JSObject? get _synth {
    final s = _window.getProperty<JSAny?>('speechSynthesis'.toJS);
    return s != null && s.isA<JSObject>() ? s as JSObject : null;
  }

  static bool _flag(JSObject o, String name) => (o.getProperty<JSAny?>(name.toJS) as JSBoolean?)?.toDart ?? false;

  static Future<void> _pause(int ms) => Future<void>.delayed(Duration(milliseconds: ms));

  List<JSObject> _voices(JSObject synth) {
    final v = synth.callMethod<JSAny?>('getVoices'.toJS);
    if (v == null || !v.isA<JSArray>()) return const [];
    return [
      for (final x in (v as JSArray).toDart)
        if (x != null && x.isA<JSObject>()) x as JSObject,
    ];
  }

  Future<bool> _speakWebSpeech(SpeechRequest request, int seq) async {
    try {
      final synth = _synth;
      if (synth == null) return false;
      // Browsers load their voices after the page: the first word would find
      // an empty list. Wait for them a moment.
      var voices = _voices(synth);
      for (var i = 0; voices.isEmpty && !_noVoices && i < 15; i++) {
        await _pause(100);
        if (_speakSeq != seq) return false;
        voices = _voices(synth);
      }
      _noVoices = voices.isEmpty;
      if (_noVoices) return false;
      // A word right after a cancel is dropped by Chrome and Safari.
      for (var i = 0; (_flag(synth, 'speaking') || _flag(synth, 'pending')) && i < 6; i++) {
        await _pause(40);
      }
      if (_speakSeq != seq) return false;
      final langs = [
        for (final v in voices)
          (lang: (v.getProperty<JSAny?>('lang'.toJS) as JSString?)?.toDart ?? '', local: _flag(v, 'localService')),
      ];
      final failed = <int>{};
      for (var attempt = 0; attempt < 2; attempt++) {
        final i = pickVoice(langs, [request.locale, ...request.fallbackLocales], skip: failed);
        // Voices are listed but none speaks the language: silence is better
        // than Arabic read by an English voice.
        if (i == null) return false;
        final spoken = await _utter(synth, request, seq, voices[i], langs[i].lang);
        if (_speakSeq != seq) return false;
        if (spoken) return true;
        failed.add(i);
        synth.callMethod<JSAny?>('cancel'.toJS);
        await _pause(80);
        if (_speakSeq != seq) return false;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Speaks [request] with [voice]; false when it failed or never started.
  Future<bool> _utter(JSObject synth, SpeechRequest request, int seq, JSObject voice, String lang) async {
    final done = Completer<bool>();
    void finish(bool ok) {
      if (!done.isCompleted) done.complete(ok);
    }

    var started = false;
    final u = _JsUtterance(request.text)
      ..lang = lang.replaceAll('_', '-')
      ..rate = request.rate.clamp(0.5, 2.0)
      ..pitch = request.pitch.clamp(0.5, 2.0)
      ..voice = voice;
    u.onstart = ((JSAny? _) {
      started = true;
    }).toJS;
    u.onend = ((JSAny? _) => finish(true)).toJS;
    u.onerror = ((JSAny? _) => finish(false)).toJS;
    _utterance = u;
    // Left paused by a hidden tab, the queue takes words and says nothing.
    synth.callMethod<JSAny?>('resume'.toJS);
    synth.callMethod<JSAny?>('speak'.toJS, u);
    final watchdog = Timer(const Duration(milliseconds: 2500), () {
      if (!started && !_flag(synth, 'speaking')) finish(false);
    });
    try {
      return await done.future.timeout(const Duration(seconds: 15), onTimeout: () => started);
    } finally {
      watchdog.cancel();
      if (_speakSeq == seq) _utterance = null;
    }
  }

  @override
  Future<void> prefetch(SpeechRequest request) async {
    // Asking for the voices now makes the browser load them.
    try {
      if (_synth case final synth?) _voices(synth);
    } catch (_) {}
    _askPiper(request.locale);
    if (!_piper.contains(request.locale)) return;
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
      final synth = _synth;
      if (synth != null && (_flag(synth, 'speaking') || _flag(synth, 'pending'))) {
        synth.callMethod<JSAny?>('cancel'.toJS);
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
