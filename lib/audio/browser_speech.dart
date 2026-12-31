/// Speaks with the browser's own voices, which fail in many ways: they load
/// late, drop a word that follows a cancel, claim to speak and do not, forget
/// to say that they ended, and stay stuck after the page was away. In plain
/// Dart, so that all of it is tested (`test/audio/browser_speech_test.dart`).
library;

import 'dart:async';

import 'package:clock/clock.dart';

import 'speech_service.dart' show SpeechRequest;
import 'speech_text.dart';
import 'spoken_tracker.dart';
import 'voice_choice.dart';

/// One text handed to the synthesizer.
class BrowserUtterance {
  BrowserUtterance(this.text, {this.lang = '', this.voice, this.rate = 1, this.pitch = 1, this.volume = 1});

  final String text;
  final String lang;
  final BrowserVoice? voice;
  final double rate;
  final double pitch;
  final double volume;
  void Function()? onStart;
  void Function()? onEnd;
  void Function(String code)? onError;

  /// [name] is `word` or `sentence`; browsers differ.
  void Function(String name, int charIndex)? onBoundary;
}

/// `window.speechSynthesis`.
abstract class BrowserSynth {
  List<BrowserVoice> get voices;
  bool get speaking;
  bool get pending;
  void speak(BrowserUtterance u);
  void cancel();
  void resume();

  /// iOS and Safari: silent until something was spoken inside a gesture.
  bool get wantsGesture;
}

enum _Said { done, dropped, failed, blocked, over }

class BrowserSpeech {
  BrowserSpeech(this.synth, this.tracker, {this.cutter, this.online});

  final BrowserSynth synth;
  final SpokenTracker tracker;
  final WordCutter? cutter;

  /// Whether voices that speak on a server (Chrome's "Google", Edge's
  /// "Online") may be used now, as the last choice. They are sent the text, so
  /// only the app's own lessons may be spoken; null: never.
  final bool Function()? online;

  /// WebKit drops a word spoken in the same moment as a cancel.
  static const afterCancel = Duration(milliseconds: 120);
  static const startWithin = Duration(milliseconds: 2500);
  static const _look = Duration(milliseconds: 250);
  static const _betweenParts = Duration(milliseconds: 220);

  int _seq = 0;
  bool _unlocked = false;
  bool _spokeNow = false;
  BrowserUtterance? _silent;

  /// Kept: Chrome forgets an utterance nobody refers to, and its `onend`.
  BrowserUtterance? _active;
  void Function(_Said)? _finish;
  Stopwatch? _cancelled;
  final Set<String> _bad = {};

  /// Milliseconds a letter takes, per voice, at rate 1.
  final Map<String, double> _pace = {};

  /// Languages this browser had no voice for after waiting: not waited for
  /// again until its list changes.
  final Set<String> _none = {};
  int _voicesThen = -1;

  /// Inside a gesture. A word spoken in the same moment unlocks the voice by
  /// itself; only without one a silent word does.
  void unlock() {
    if (_unlocked || !synth.wantsGesture) return;
    _unlocked = true;
    _spokeNow = false;
    scheduleMicrotask(() {
      if (_spokeNow || _active != null) return;
      final u = _silent = BrowserUtterance(' ', volume: 0);
      void over() {
        if (identical(_silent, u)) _silent = null;
      }

      u
        ..onEnd = over
        ..onError = (_) => over();
      synth.speak(u);
      Timer(const Duration(seconds: 1), over);
    });
  }

  bool get _busy => synth.speaking || synth.pending;

  BrowserVoice? _choose(List<String> locales) =>
      chooseVoice(synth.voices, locales, skip: _bad, online: online?.call() ?? false);

  /// Whether a voice here reads [locale].
  bool reads(String locale) => _choose([locale]) != null;

  /// Whether a voice on the device reads [locale] so well that none need be fetched.
  bool readsWell(String locale) {
    final v = _choose([locale]);
    return v != null && v.local && voiceQuality(v).index <= VoiceQuality.natural.index && regionRank(v.lang, [locale]) == 0;
  }

  Future<bool> speak(SpeechRequest request) async {
    cancel();
    final seq = _seq;
    final text = SpeechText(request.text);
    final locales = [request.locale, ...request.fallbackLocales];
    if (text.spoken.isEmpty) return false;
    tracker.begin(request.text, wordsOf(request.text, cutter: cutter));
    try {
      // Nothing is awaited before the first word if it can be helped: only
      // then it is still inside the tap that asked for it.
      final voice = _choose(locales) ?? await _late(locales, seq);
      if (voice == null || _seq != seq) return false;
      final parts = partsOf(text.spoken);
      for (final (i, p) in parts.indexed) {
        if (i > 0) await _wait(_betweenParts);
        if (_seq != seq) return false;
        if (!await _say(request, text, p, locales, seq)) return false;
      }
      return _seq == seq;
    } finally {
      if (_seq == seq) tracker.end();
    }
  }

  /// Browsers load their voices after the page, some in two batches.
  Future<BrowserVoice?> _late(List<String> locales, int seq) async {
    final n = synth.voices.length;
    if (n != _voicesThen) _none.clear();
    _voicesThen = n;
    if (_none.contains(locales.first)) return null;
    for (var i = 0; i < 15; i++) {
      await _wait(const Duration(milliseconds: 100));
      if (_seq != seq) return null;
      if (_choose(locales) case final v?) return v;
    }
    // Every voice of the language failed once: they get another chance.
    if (_bad.isNotEmpty) {
      _bad.clear();
      if (_choose(locales) case final v?) return v;
    }
    _voicesThen = synth.voices.length;
    _none.add(locales.first);
    return null;
  }

  Future<bool> _say(SpeechRequest r, SpeechText text, TextSpan16 p, List<String> locales, int seq) async {
    var tries = 0;
    String? last;
    while (tries < 4) {
      final voice = _choose(locales);
      if (voice == null) return false;
      final said = await _utter(r, text, p, voice, seq);
      if (_seq != seq) return false;
      switch (said) {
        case _Said.done:
          return true;
        case _Said.blocked:
          // No gesture yet: another voice would not be let through either.
          _unlocked = false;
          return false;
        case _Said.over:
          return false;
        case _Said.failed:
          _bad.add(voice.id);
        case _Said.dropped:
          // Once can happen to any voice, twice is its own fault.
          if (last == voice.id) _bad.add(voice.id);
          last = voice.id;
      }
      _stop();
      synth.resume();
      tries++;
    }
    return false;
  }

  /// A sentence keeps its melody only near its natural speed; a single word
  /// may be stretched for a beginner.
  static double naturalRate(double rate, int words) => words >= 4 ? rate.clamp(0.85, 1.15) : rate.clamp(0.65, 1.35);

  Future<_Said> _utter(SpeechRequest r, SpeechText text, TextSpan16 p, BrowserVoice voice, int seq) async {
    // Nothing is awaited when nothing was cancelled.
    if (_cancelled case final c?) {
      final left = afterCancel - c.elapsed;
      if (left > Duration.zero) await _wait(left);
      for (var i = 0; _busy && _silent == null && i < 8; i++) {
        await _wait(const Duration(milliseconds: 40));
      }
      if (_seq != seq) return _Said.over;
      _cancelled = null;
    }
    final from = text.toOriginal(p.start), to = text.toOriginal(p.end);
    final words = wordsOf(text.spoken.substring(p.start, p.end)).length;
    final rate = naturalRate(r.rate, words);
    final ms = (_pace[voice.id] ?? letterMs) / rate;
    final done = Completer<_Said>();
    void finish(_Said s) {
      if (!done.isCompleted) done.complete(s);
    }

    final u = BrowserUtterance(
      text.spoken.substring(p.start, p.end),
      lang: voice.lang.replaceAll('_', '-'),
      voice: voice,
      rate: rate,
      pitch: r.pitch.clamp(0.5, 2.0),
    );
    final clockwork = clock.stopwatch()..start();
    Duration? started;
    void start() {
      if (started != null || done.isCompleted || _seq != seq) return;
      started = clockwork.elapsed;
      tracker.part(from, to, ms);
    }

    u
      ..onStart = start
      ..onBoundary = (name, i) {
        if (done.isCompleted || _seq != seq) return;
        start();
        if (name != 'sentence' && i < u.text.length) tracker.heard(text.toOriginal(p.start + i));
      }
      // An end without a beginning: Safari, when it swallowed the word.
      ..onEnd = (() => finish(started == null ? _Said.dropped : _Said.done))
      ..onError = (code) => finish(switch (code) {
        'not-allowed' => _Said.blocked,
        'interrupted' || 'canceled' || 'audio-busy' => _Said.dropped,
        _ => _Said.failed,
      });
    _active = u;
    _finish = finish;
    _spokeNow = true;
    // Left paused by a hidden page, the queue takes words and says nothing.
    synth.resume();
    synth.speak(u);

    final longest = Duration(milliseconds: 5000 + (tracker.lengthOf(from, to) * ms * 2.5).round());
    var quiet = 0, cut = false;
    void giveUp(_Said s) {
      cut = true;
      finish(s);
    }

    final watch = Timer.periodic(_look, (_) {
      quiet = _busy ? 0 : quiet + 1;
      final since = started;
      if (since == null) {
        // Taken from the queue unsaid, or said to be speaking and not.
        if (quiet >= 4 || clockwork.elapsed >= startWithin) giveUp(_Said.dropped);
      } else if (quiet >= 2 || clockwork.elapsed - since > longest) {
        // The end was never told.
        giveUp(_Said.done);
      }
    });
    try {
      final said = await done.future;
      if (said == _Said.done && _seq == seq && quiet == 0) {
        if (tracker.pace() case final real?) _pace[voice.id] = ((_pace[voice.id] ?? letterMs) + real * rate) / 2;
      }
      return said;
    } finally {
      watch.cancel();
      if (identical(_active, u)) {
        _active = null;
        _finish = null;
        // Still going past every limit: nothing may queue up behind it.
        if (cut && _busy) _stop();
      }
    }
  }

  void _stop() {
    synth.cancel();
    _cancelled = clock.stopwatch()..start();
  }

  void cancel() {
    _seq++;
    tracker.end();
    final active = _active;
    _active = null;
    if (active != null || (_silent == null && _busy)) _stop();
    _finish?.call(_Said.over);
    _finish = null;
  }

  /// The page is back: iOS leaves the queue paused, or stuck on a word it
  /// will never finish.
  void back() {
    if (_active != null) return;
    _silent = null;
    _stop();
    synth.resume();
  }

  static Future<void> _wait(Duration d) => Future<void>.delayed(d);
}
