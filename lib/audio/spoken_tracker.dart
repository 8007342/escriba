/// Follows a voice through a text: from what it tells, and between that by
/// how long words take.
library;

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import 'speech_text.dart';
import 'spoken.dart';

/// How long [word] takes to say, in letters of an ordinary alphabet. These
/// numbers were fitted to 1480 words of the scribbles in English, Spanish and
/// French, as Piper says them; those of other scripts are rough.
double wordLength(String word) {
  var n = 1.2;
  for (final r in word.runes) {
    n += switch (r) {
      >= 0x300 && <= 0x36F => 0, // accents
      >= 0x591 && <= 0x5C7 => 0.3, // Hebrew points
      >= 0x64B && <= 0x65F => 0.7, // Arabic vowels
      >= 0x5D0 && <= 0x5EA => 1.3,
      >= 0x620 && <= 0x6FF => 1.1,
      >= 0x900 && <= 0xD7F => 1.2,
      >= 0x3040 && <= 0x30FF => 2.5,
      >= 0x3400 && <= 0x9FFF => 4.5,
      >= 0xAC00 && <= 0xD7A3 => 3.2,
      >= 0x30 && <= 0x39 => 4.3,
      _ => 1,
    };
  }
  return n;
}

/// The silence that [between] two words stands for, in the same letters.
double pauseLength(String between) {
  if (between.contains(RegExp('[.!?…。！？؟।]'))) return 14;
  return between.contains(RegExp('[,;:،؛、，；：()–—]')) ? 5.5 : 0;
}

/// Milliseconds one letter takes at normal speed, before a voice has shown
/// its own pace.
const double letterMs = 48;

const double _tail = 10;

class SpokenTracker {
  SpokenTracker(this.range);

  final ValueNotifier<SpokenRange?> range;

  String _text = '';
  List<TextSpan16> _words = const [];
  List<double> _length = const [];
  List<double>? _starts;
  bool _sure = true;
  Timer? _next;
  int _shown = -1;
  int _last = -1;

  /// The word the voice was last known to begin, and when.
  int _anchor = 0;
  int _heard = -1;
  int _told = 0;
  int _lies = 0;
  double _ms = letterMs;
  Stopwatch _since = clock.stopwatch();
  final Stopwatch _part = clock.stopwatch();
  int _first = 0;

  /// A new text. Nothing is shown before [part] or [timedAt].
  void begin(String text, List<TextSpan16> words) {
    end();
    _text = text;
    _words = words;
    _length = [
      for (final (i, w) in words.indexed)
        wordLength(text.substring(w.start, w.end)) +
            (i + 1 < words.length ? pauseLength(text.substring(w.end, words[i + 1].start)) : 0),
    ];
  }

  /// The length of the words within [start] and [end], in letters.
  double lengthOf(int start, int end) {
    var n = 0.0;
    for (final (i, w) in _words.indexed) {
      if (w.start >= start && w.start < end) n += _length[i];
    }
    return n;
  }

  /// The voice begins what lies between [start] and [end], at [ms] a letter.
  void part(int start, int end, double ms) {
    final from = _words.indexWhere((w) => w.start >= start && w.start < end);
    if (from < 0) return;
    _last = _words.lastIndexWhere((w) => w.start < end);
    _first = from;
    _ms = ms;
    _told = _lies = 0;
    _heard = from - 1;
    _part
      ..reset()
      ..start();
    _set(from);
    _show(from, certain: false);
  }

  /// The voice says it is at [offset] of the text now.
  void heard(int offset) {
    if (_last < 0 || _starts != null || _lies > 1 || offset < 0 || offset >= _text.length) return;
    final i = _words.indexWhere((w) => offset < w.end);
    // Backwards, out of its part, or the same place again: it tells nothing.
    if (i < _first || i > _last || i <= _heard) return;
    var due = 0.0;
    for (var k = _first; k < i; k++) {
      due += _length[k] * _ms;
    }
    // Some voices tell all their words before the first is said.
    if (due > 120 && _part.elapsedMilliseconds < due * 0.25) {
      _lies++;
      return;
    }
    if (i > _anchor && i > _first) {
      var said = 0.0;
      for (var k = _anchor; k < i; k++) {
        said += _length[k];
      }
      final real = _since.elapsedMilliseconds / said;
      _ms = (_ms * 0.5 + real * 0.5).clamp(letterMs * 0.35, letterMs * 3);
    }
    _heard = i;
    _told++;
    _set(i);
    if (i >= _shown) _show(i, certain: true);
  }

  /// What the part took per letter, once it was said to its end.
  double? pace() {
    // The last word is drawn out, and silence lies around it all.
    var n = _tail;
    for (var k = _first; k <= _last; k++) {
      n += _length[k];
    }
    return _last < 0 || n < _tail + 8 ? null : (_part.elapsedMilliseconds / n).clamp(letterMs * 0.35, letterMs * 3);
  }

  /// Everything is known beforehand: at which offset the voice is when, in
  /// milliseconds from now. A word without a time of its own is said with the
  /// one before ("on the").
  void timedAt(List<(int, double)> said, {bool certain = true}) {
    if (_words.isEmpty) return;
    final starts = List.filled(_words.length, -1.0);
    var least = 0;
    for (final (offset, ms) in said) {
      final i = _words.indexWhere((w) => offset < w.end);
      if (i < least || starts[i] >= 0) continue;
      starts[i] = ms;
      least = i;
    }
    _starts = starts;
    _sure = certain;
    _last = starts.length - 1;
    _shown = -1;
    _since = clock.stopwatch()..start();
    _tick();
  }

  void _set(int word) {
    _anchor = word;
    _since = clock.stopwatch()..start();
    _tick();
  }

  /// Waits for the word after the one shown.
  void _tick() {
    _next?.cancel();
    _next = null;
    final at = _since.elapsedMilliseconds;
    if (_starts case final starts?) {
      var i = _shown + 1;
      while (i <= _last && starts[i] < 0) {
        i++;
      }
      if (i > _last) return;
      _next = Timer(Duration(milliseconds: (starts[i] - at).clamp(0, 60000).round()), () {
        _show(i, certain: _sure);
        _tick();
      });
      return;
    }
    final i = (_shown < _anchor ? _anchor : _shown) + 1;
    if (i > _last) return;
    var due = 0.0;
    for (var k = _anchor; k < i; k++) {
      due += _length[k] * _ms;
    }
    // A voice that tells its words is waited for a little.
    if (_told > 1) due = due * 1.4 + 250;
    _next = Timer(Duration(milliseconds: (due - at).clamp(0, 60000).round()), () {
      _show(i, certain: false);
      _tick();
    });
  }

  void _show(int i, {required bool certain}) {
    if (i < _shown) return;
    _shown = i;
    final w = _words[i];
    var end = w.end;
    if (_starts case final starts?) {
      for (var k = i + 1; k < starts.length && starts[k] < 0; k++) {
        end = _words[k].end;
      }
    }
    range.value = SpokenRange(_text, w.start, end, certain: certain);
  }

  /// The voice is silent.
  void end() {
    _next?.cancel();
    _next = null;
    _starts = null;
    _shown = _last = -1;
    _part.stop();
    range.value = null;
  }
}
