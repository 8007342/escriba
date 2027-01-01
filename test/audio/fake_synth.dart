import 'dart:async';

import 'package:escriba/audio/browser_speech.dart';
import 'package:escriba/audio/voice_choice.dart';

/// A browser's synthesizer with the faults real ones have.
class FakeSynth implements BrowserSynth {
  FakeSynth(this.list, {this.wantsGesture = false});

  List<BrowserVoice> list;

  /// Chrome: the list is empty until this long after the page.
  Duration? voicesAfter;

  /// WebKit: a word within this time of a cancel is dropped without a word.
  Duration dropAfterCancel = Duration.zero;

  /// Voices that fail at once with this code.
  Map<String, String> errors = {};

  /// Voices that say they speak and do nothing.
  Set<String> mute = {};

  /// How many words are swallowed before one is spoken.
  int swallow = 0;
  bool endIsTold = true;

  /// Offsets told while speaking a text, by milliseconds.
  List<(int, int)> Function(String text)? boundaries;
  int msPerLetter = 60;

  /// iOS: silent before something was spoken inside a gesture.
  bool inGesture = false;
  bool unlocked = false;

  final List<BrowserUtterance> asked = [];
  final List<BrowserUtterance> heard = [];
  int cancels = 0;
  bool paused = false;
  bool _speaking = false;
  Timer? _end;
  final List<Timer> _timers = [];
  BrowserUtterance? _now;

  @override
  final bool wantsGesture;
  @override
  List<BrowserVoice> get voices => voicesAfter == null ? list : const [];
  @override
  bool get speaking => _speaking;
  @override
  bool pending = false;

  void loadVoicesAfter(Duration d) {
    voicesAfter = d;
    Timer(d, () => voicesAfter = null);
  }

  bool _tooSoon = false;

  @override
  void speak(BrowserUtterance u) {
    asked.add(u);
    if (wantsGesture && !unlocked) {
      if (!inGesture) return;
      unlocked = true;
    }
    if (_tooSoon) return;
    if (swallow > 0) {
      swallow--;
      return;
    }
    if (paused) {
      pending = true;
      return;
    }
    if (_speaking) {
      // The queue.
      pending = true;
      final before = _now!;
      final told = before.onEnd;
      before.onEnd = () {
        told?.call();
        pending = false;
        _begin(u);
      };
      return;
    }
    _begin(u);
  }

  void _begin(BrowserUtterance u) {
    final code = errors[u.voice?.name];
    if (code != null) {
      _timers.add(Timer(const Duration(milliseconds: 20), () => u.onError?.call(code)));
      return;
    }
    _speaking = true;
    _now = u;
    if (mute.contains(u.voice?.name)) return;
    _timers.add(Timer(const Duration(milliseconds: 40), () {
      if (u.volume > 0) heard.add(u);
      u.onStart?.call();
      for (final (at, i) in boundaries?.call(u.text) ?? const <(int, int)>[]) {
        _timers.add(Timer(Duration(milliseconds: at), () => u.onBoundary?.call('word', i)));
      }
      _end = Timer(Duration(milliseconds: 100 + u.text.length * msPerLetter), () {
        _speaking = false;
        if (endIsTold) u.onEnd?.call();
      });
    }));
  }

  @override
  void cancel() {
    cancels++;
    _end?.cancel();
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _speaking = pending = false;
    if (dropAfterCancel > Duration.zero) {
      _tooSoon = true;
      Timer(dropAfterCancel, () => _tooSoon = false);
    }
  }

  @override
  void resume() => paused = false;
}
