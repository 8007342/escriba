/// What counts as the answer of a scribble (`r2-scribbles` D4).
library;

import 'dart:math' as math;

import 'model.dart';

/// Says whether writing that can be read completes the sentence. Today only
/// the seeded answer does. This is the place for a local judge that knows
/// which other words would do as well: make [completes] ask it.
abstract final class AnswerJudge {
  /// Whether [written], another word than [s] asks for, is right too.
  static bool completes(ScribbleSentence s, String written) => false;

  /// The most words tried when the asked one was not read, and for how long.
  static const tries = 40;
  static const patience = Duration(milliseconds: 350);

  /// The words of [known] the ink of a refused answer may show, the likeliest
  /// first: about as long as it is wide ([letters], guessed from its width).
  /// Those that nearly are the answer are left out: that is the answer, not
  /// written well enough.
  static List<String> others(ScribbleSentence s, Iterable<String> known, double letters) {
    if (s.task != ScribbleTask.word || s.answer.runes.length < 2) return const [];
    final asked = s.answer.toLowerCase();
    final far = asked.length > 5 ? 3 : 2;
    final l = {
      for (final w in known)
        if (!w.contains(' ') && w.runes.length > 1 && (w.runes.length - letters).abs() <= 1 + letters * 0.25 && apart(asked, w.toLowerCase()) >= far) w,
    }.toList();
    l.sort((a, b) => (a.runes.length - letters).abs().compareTo((b.runes.length - letters).abs()));
    return l.length > tries ? l.sublist(0, tries) : l;
  }

  /// How many letters must change to make [a] into [b].
  static int apart(String a, String b) {
    var row = [for (var j = 0; j <= b.length; j++) j];
    for (var i = 1; i <= a.length; i++) {
      final next = [i];
      for (var j = 1; j <= b.length; j++) {
        next.add([row[j] + 1, next[j - 1] + 1, row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)].reduce(math.min));
      }
      row = next;
    }
    return row.last;
  }
}
