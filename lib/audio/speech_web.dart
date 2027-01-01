/// Speech in the browser: a downloaded Piper voice (`web/workers/
/// tts_worker.js`), else the browser's own ([BrowserSpeech]). Here is only
/// what touches the page; what can go wrong is handled, and tested, in
/// `browser_speech.dart` and `voice_library.dart`.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

import 'browser_speech.dart';
import 'piper_voices.dart';
import 'speech_service.dart';
import 'speech_text.dart';
import 'spoken.dart';
import 'spoken_tracker.dart';
import 'voice_choice.dart';
import 'voice_library.dart';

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
  external set onboundary(JSFunction? handler);
}

JSObject? _object(JSObject of, String name) {
  final v = of.getProperty<JSAny?>(name.toJS);
  return v != null && v.isA<JSObject>() ? v as JSObject : null;
}

String _string(JSObject of, String name) {
  final v = of.getProperty<JSAny?>(name.toJS);
  return v != null && v.isA<JSString>() ? (v as JSString).toDart : '';
}

double? _number(JSObject of, String name) {
  final v = of.getProperty<JSAny?>(name.toJS);
  return v != null && v.isA<JSNumber>() ? (v as JSNumber).toDartDouble : null;
}

bool _flag(JSObject of, String name) {
  final v = of.getProperty<JSAny?>(name.toJS);
  return v != null && v.isA<JSBoolean>() && (v as JSBoolean).toDart;
}

void _listen(JSObject on, String event, void Function() f, {bool capture = false}) =>
    on.callMethod<JSAny?>('addEventListener'.toJS, event.toJS, ((JSAny? _) => f()).toJS, capture.toJS);

/// `window.speechSynthesis`.
class _WindowSynth implements BrowserSynth {
  _WindowSynth(this._synth);

  static _WindowSynth? find() => switch (_object(_window, 'speechSynthesis')) {
    final s? => _WindowSynth(s),
    null => null,
  };

  final JSObject _synth;
  _JsUtterance? _kept;

  @override
  bool get wantsGesture {
    final nav = _object(_window, 'navigator');
    return nav != null && _string(nav, 'vendor').startsWith('Apple');
  }

  @override
  bool get speaking => _flag(_synth, 'speaking');
  @override
  bool get pending => _flag(_synth, 'pending');

  @override
  List<BrowserVoice> get voices {
    final v = _synth.callMethod<JSAny?>('getVoices'.toJS);
    if (v == null || !v.isA<JSArray>()) return const [];
    return [
      for (final x in (v as JSArray).toDart)
        if (x != null && x.isA<JSObject>())
          if (x as JSObject case final o)
            BrowserVoice(
              name: _string(o, 'name'),
              lang: _string(o, 'lang'),
              local: _flag(o, 'localService'),
              uri: _string(o, 'voiceURI'),
              isDefault: _flag(o, 'default'),
              handle: o,
            ),
    ];
  }

  @override
  void speak(BrowserUtterance u) {
    final js = _JsUtterance(u.text)
      ..rate = u.rate
      ..pitch = u.pitch
      ..volume = u.volume
      ..onstart = ((JSAny? _) => u.onStart?.call()).toJS
      ..onend = ((JSAny? _) => u.onEnd?.call()).toJS
      ..onerror = ((JSObject e) => u.onError?.call(_string(e, 'error'))).toJS
      ..onboundary = ((JSObject e) => u.onBoundary?.call(_string(e, 'name'), _number(e, 'charIndex')?.toInt() ?? -1)).toJS;
    if (u.lang.isNotEmpty) js.lang = u.lang;
    if (u.voice?.handle case final JSObject v) js.voice = v;
    if (u.volume > 0) _kept = js;
    _synth.callMethod<JSAny?>('speak'.toJS, js);
  }

  @override
  void cancel() {
    _kept = null;
    _synth.callMethod<JSAny?>('cancel'.toJS);
  }

  @override
  void resume() {
    if (_flag(_synth, 'paused')) _synth.callMethod<JSAny?>('resume'.toJS);
  }

  /// The utterance being spoken: it must not be collected.
  bool get keeps => _kept != null;
}

class WebSpeechService implements SpeechService {
  WebSpeechService() {
    try {
      if (_WindowSynth.find() case final s?) {
        _browser = BrowserSpeech(
          s,
          _tracker,
          cutter: _segmenter(),
          online: () {
            final nav = _object(_window, 'navigator')!;
            return !nav.has('onLine') || _flag(nav, 'onLine');
          },
        );
        // Asking makes the browser load them.
        _loaded = s.voices.isNotEmpty;
      }
    } catch (_) {}
    try {
      _startWorker();
      _watchPage();
    } catch (_) {}
  }

  final ValueNotifier<bool> _speaking = ValueNotifier(false);
  @override
  ValueListenable<bool> get isSpeaking => _speaking;

  @override
  final ValueNotifier<SpokenRange?> spokenRange = ValueNotifier(null);
  late final SpokenTracker _tracker = SpokenTracker(spokenRange);

  BrowserSpeech? _browser;
  bool _loaded = false;
  int _seq = 0;

  // ------------------------------------------------------------- the worker

  _JsWorker? _worker;
  final Map<int, Completer<JSObject>> _pending = {};
  int _asked = 0;

  void _startWorker() {
    if (!_window.has('Worker')) return;
    final w = _JsWorker('workers/tts_worker.js');
    w.onmessage = ((JSObject event) {
      final data = _object(event, 'data');
      if (data != null) _pending.remove(_number(data, 'id')?.toInt())?.complete(data);
    }).toJS;
    w.onerror = ((JSObject _) {
      // It failed to load, and never answers.
      _worker = null;
      for (final c in _pending.values) {
        c.completeError('tts_worker');
      }
      _pending.clear();
    }).toJS;
    _worker = w;
  }

  /// The answer, or null when it is "no", or late.
  Future<JSObject?> _ask(Map<String, Object> msg, Duration within) async {
    final w = _worker;
    if (w == null) return null;
    final id = ++_asked;
    final c = _pending[id] = Completer<JSObject>();
    try {
      w.postMessage({...msg, 'id': id}.jsify());
      final res = await c.future.timeout(within);
      return _flag(res, 'ok') ? res : null;
    } catch (_) {
      return null;
    } finally {
      _pending.remove(id);
    }
  }

  // ------------------------------------------------------------- the voices

  final Set<String> _ready = {};
  late final VoiceLibrary _library = VoiceLibrary(
    _PageStore(this),
    onReady: _arrived,
    needs: (l) => !(_browser?.readsWell(l) ?? false),
  );

  /// Opening a voice takes a second or two: done before the first word asks
  /// for it, for the language practised now.
  bool _opened = false;
  Future<void> _arrived(PiperVoice v) async {
    _ready.add(v.id);
    if (_opened) return;
    _opened = true;
    await _PageStore(this).idle();
    await _ask({'type': 'prefetch', 'voice': v.id, 'text': 'a', 'rate': 1.0}, const Duration(seconds: 30));
  }

  PiperVoice? _piper(String locale, [String text = '']) {
    final v = PiperVoice.of(locale);
    return v != null && _ready.contains(v.id) && PiperVoice.canSay(text) ? v : null;
  }

  @override
  ValueListenable<VoiceOffer?> get voiceOffer => _library.offer;

  @override
  void wantVoices(List<String> locales) => _library.want(locales);

  @override
  void fetchVoices([String? locale]) => _library.accept(locale);

  @override
  VoiceStatus voiceStatus(String locale) => VoiceStatus(
    locale: locale,
    cached: _piper(locale) != null,
    backend: _piper(locale) != null
        ? SpeechBackend.piper
        : ((_browser?.reads(locale) ?? false) ? SpeechBackend.webSpeech : SpeechBackend.none),
  );

  // --------------------------------------------------------------- the page

  /// Milliseconds since the page began when the pen or a finger last moved.
  double _touched = -1e9;
  static double get _now => _object(_window, 'performance')!.callMethod<JSNumber>('now'.toJS).toDartDouble;

  bool get _hidden => _string(_object(_window, 'document')!, 'visibilityState') == 'hidden';

  void _watchPage() {
    final document = _object(_window, 'document')!;
    _listen(document, 'visibilitychange', () {
      if (_hidden) {
        // The voice would be cut off, or go on unseen.
        cancel();
      } else {
        _back();
      }
    });
    _listen(_window, 'pageshow', _back);
    for (final e in ['pointerdown', 'pointermove']) {
      _listen(_window, e, () => _touched = _now, capture: true);
    }
    final navigator = _object(_window, 'navigator')!;
    if (_object(navigator, 'connection') case final c?) _listen(c, 'change', () => unawaited(_library.run()));
    _listen(_window, 'online', () => unawaited(_library.run()));
  }

  void _back() {
    try {
      if (!_speaking.value) _browser?.back();
      _wakeAudio();
    } catch (_) {}
  }

  static WordCutter? _segmenter() {
    final intl = _object(_window, 'Intl');
    final make = intl?.getProperty<JSAny?>('Segmenter'.toJS);
    if (make == null || !make.isA<JSFunction>()) return null;
    final byLang = <String, JSObject>{};
    return (run) {
      final lang = run.contains(RegExp('[\u3040-\u30ff]')) ? 'ja' : 'zh';
      final s = byLang[lang] ??= (make as JSFunction).callAsConstructor<JSObject>(lang.toJS, {'granularity': 'word'}.jsify());
      final all = _object(_window, 'Array')!.callMethod<JSArray>('from'.toJS, s.callMethod<JSAny?>('segment'.toJS, run.toJS));
      return [
        for (final x in all.toDart)
          if (x as JSObject case final o)
            if (_flag(o, 'isWordLike'))
              (start: _number(o, 'index')!.toInt(), end: _number(o, 'index')!.toInt() + _string(o, 'segment').length),
      ];
    };
  }

  // ------------------------------------------------------------- the sound

  JSObject? _audio;

  /// The app's one audio context (null before the first touch).
  JSObject? get audioContext => _audio;
  JSObject? _source;
  JSObject? _gain;

  /// It is suspended again by another app or a locked screen (Safari says
  /// "interrupted").
  void _wakeAudio() {
    if (_audio case final a? when _string(a, 'state') != 'running') a.callMethod<JSAny?>('resume'.toJS);
  }

  @override
  void unlockFromGesture() {
    try {
      if (_audio == null) {
        final make = _window.getProperty<JSAny?>('AudioContext'.toJS) ?? _window.getProperty<JSAny?>('webkitAudioContext'.toJS);
        if (make != null && make.isA<JSFunction>()) _audio = (make as JSFunction).callAsConstructor<JSObject>();
      }
      _wakeAudio();
    } catch (_) {}
    try {
      _browser?.unlock();
    } catch (_) {}
  }

  @override
  Future<bool> speak(SpeechRequest request) async {
    cancel();
    final seq = _seq;
    _speaking.value = true;
    _library.use(request.locale);
    try {
      if (_piper(request.locale, request.text) case final v?) {
        if (await _speakPiper(request, v, seq)) return _seq == seq;
        if (_seq != seq) return false;
      }
      return await _browser?.speak(request) ?? false;
    } catch (_) {
      return false;
    } finally {
      if (_seq == seq) _speaking.value = false;
    }
  }

  static Map<String, Object> _order(String type, SpeechRequest r, PiperVoice v) {
    final text = SpeechText(r.text).spoken;
    return {
      'type': type,
      'voice': v.id,
      'text': text,
      'rate': BrowserSpeech.naturalRate(r.rate, wordsOf(text).length),
    };
  }

  Future<bool> _speakPiper(SpeechRequest r, PiperVoice v, int seq) async {
    // Late, it is ready the next time; now the browser speaks.
    final res = await _ask(_order('synthesize', r, v), const Duration(milliseconds: 1500));
    final ctx = _audio;
    if (res == null || ctx == null || _seq != seq) return false;
    for (var i = 0; _string(ctx, 'state') != 'running' && i < 6; i++) {
      _wakeAudio();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    if (_string(ctx, 'state') != 'running' || _seq != seq) return false;
    final pcm = _object(res, 'pcm')! as JSFloat32Array;
    final samples = pcm.toDart.length, rate = _number(res, 'sampleRate')!;
    final buffer = ctx.callMethod<JSObject>('createBuffer'.toJS, 1.toJS, samples.toJS, rate.toJS);
    buffer.callMethod<JSAny?>('copyToChannel'.toJS, pcm, 0.toJS);
    final source = ctx.callMethod<JSObject>('createBufferSource'.toJS)..setProperty('buffer'.toJS, buffer);
    final gain = ctx.callMethod<JSObject>('createGain'.toJS);
    source.callMethod<JSAny?>('connect'.toJS, gain);
    gain.callMethod<JSAny?>('connect'.toJS, _object(ctx, 'destination'));
    final done = Completer<void>();
    source.setProperty(
      'onended'.toJS,
      ((JSAny? _) {
        if (!done.isCompleted) done.complete();
      }).toJS,
    );
    _source = source;
    _gain = gain;
    source.callMethod<JSAny?>('start'.toJS);
    // The loudspeaker is behind, over Bluetooth by a good part of a second.
    final behind = (_number(ctx, 'outputLatency') ?? _number(ctx, 'baseLatency') ?? 0) * 1000;
    final words = (_object(res, 'words')! as JSFloat64Array).toDart;
    _tracker.begin(r.text, wordsOf(r.text, cutter: _browser?.cutter));
    _tracker.timedAt([
      for (var i = 0; i + 1 < words.length; i += 2) (SpeechText(r.text).toOriginal(words[i].toInt()), words[i + 1] * 1000 + behind),
    ], certain: _flag(res, 'exact'));
    try {
      // A context stopped by the system never says that it ended.
      await done.future.timeout(Duration(milliseconds: (samples / rate * 1000 + behind).round() + 1500), onTimeout: () {});
    } finally {
      if (_seq == seq) _tracker.end();
    }
    return true;
  }

  @override
  Future<void> prefetch(SpeechRequest request) async {
    try {
      if (!_loaded) _loaded = _browser?.synth.voices.isNotEmpty ?? true;
      if (_piper(request.locale, request.text) case final v?) await _ask(_order('prefetch', request, v), const Duration(seconds: 20));
    } catch (_) {}
  }

  @override
  void cancel() {
    _seq++;
    _speaking.value = false;
    _tracker.end();
    try {
      final ctx = _audio, gain = _gain, source = _source;
      _gain = _source = null;
      if (ctx != null && gain != null && source != null) {
        // 20 ms down to silence, against the click.
        final now = _number(ctx, 'currentTime') ?? 0;
        _object(gain, 'gain')!
          ..callMethod<JSAny?>('setValueAtTime'.toJS, 1.toJS, now.toJS)
          ..callMethod<JSAny?>('linearRampToValueAtTime'.toJS, 0.toJS, (now + 0.02).toJS);
        source.callMethod<JSAny?>('stop'.toJS, (now + 0.025).toJS);
      }
    } catch (_) {}
    try {
      _browser?.cancel();
    } catch (_) {}
  }

  @override
  void dispose() {
    cancel();
    _library.dispose();
    _worker?.terminate();
    _worker = null;
    _speaking.dispose();
    spokenRange.dispose();
  }
}

/// The voices' files, kept by the worker.
class _PageStore implements VoiceStore {
  _PageStore(this.page);

  final WebSpeechService page;

  @override
  Fetching get fetching {
    final nav = _object(_window, 'navigator')!;
    final c = _object(nav, 'connection');
    final type = c == null ? '' : _string(c, 'type');
    return fetchingOn(
      type: type.isEmpty ? null : type,
      saveData: c != null && _flag(c, 'saveData'),
      online: !nav.has('onLine') || _flag(nav, 'onLine'),
    );
  }

  @override
  Future<({int free, Map<String, int> have})?> look() async {
    final res = await page._ask({
      'type': 'probe',
      'voices': jsonEncode([
        for (final v in PiperVoice.all.values) {'id': v.id, 'size': v.size},
      ]),
    }, const Duration(seconds: 20));
    if (res == null || !_flag(res, 'runtime')) return null;
    // Whether a better voice is needed depends on the browser's own.
    for (var i = 0; i < 20 && !(page._loaded = page._loaded || (page._browser?.synth.voices.isNotEmpty ?? true)); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    return (
      free: _number(res, 'free')!.toInt(),
      have: (jsonDecode(_string(res, 'have')) as Map<String, dynamic>).map((k, v) => MapEntry(k, (v as num).toInt())),
    );
  }

  @override
  Future<int?> piece(PiperVoice v) async {
    final res = await page._ask({
      'type': 'piece',
      'voice': v.id,
      'url': v.url,
      'size': v.size,
      'sha256': v.sha256,
    }, const Duration(minutes: 3));
    return res == null ? null : _number(res, 'have')?.toInt();
  }

  @override
  Future<void> idle() async {
    while (page._speaking.value || page._hidden || WebSpeechService._now - page._touched < 2000) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (!_window.has('requestIdleCallback')) return;
    final done = Completer<void>();
    _window.callMethod<JSAny?>(
      'requestIdleCallback'.toJS,
      ((JSAny? _) => done.complete()).toJS,
      {'timeout': 5000}.jsify(),
    );
    await done.future;
  }
}
