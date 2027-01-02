/// Why an attempt was refused, proven by repair (`r4-feedback` D2): measure
/// what is off, undo exactly that on a copy of the ink, and grade the copy. If
/// the copy passes, that was the cause. Nothing here changes a verdict. Pure
/// Dart.
library;

import 'dart:async';
import 'dart:math' as math;

import 'assessment.dart';
import 'detail.dart';
import 'geometry/geometry.dart';
import 'reading.dart' show Look, LookOver;
import 'teacher_note.dart' show NoteContext, NoteLimits;

enum CauseId { marksHigh, marksLow, narrow, wide, tooHigh, tooLow }

/// One proven cause.
class Cause {
  const Cause(this.id, {required this.by, this.gain = 0, this.rival, this.letter, this.at, this.ink = const [], this.goal = const []});

  final CauseId id;

  /// The measured deviation: in letter sizes, and for the width the logarithm
  /// of the ratio.
  final double by;

  /// Match of the repaired copy minus the match as written.
  final double gain;

  /// [CauseId.tooHigh], [CauseId.tooLow]: the look-alike that won there.
  final String? rival;

  /// Of a word: the letter, and its place in the word.
  final String? letter;
  final int? at;

  /// The strokes it is about, and the same where they belong.
  final List<List<P2>> ink, goal;
}

abstract final class CauseLimits {
  /// Below these a deviation is not worth a word: of marks in letter sizes,
  /// of the width as a logarithm, of the place in letter sizes.
  static const marks = 0.12, width = 0.25, place = 0.15;

  /// Marks further off than this belong to another letter.
  static const marksMost = 0.55;

  /// Copies graded for one attempt, at most.
  static const copies = 8;

  /// The search is given up after this: the note is then the plain one.
  static const time = Duration(milliseconds: 150);

  /// Where a cause was right in nine of ten cases or more when it was measured
  /// (`tool/feedback/causes_test.dart`, `r4-feedback` design D11). Everywhere
  /// else it stays silent, also where it was met too seldom to tell.
  static const speaksIn = <CauseId, Set<String>>{
    CauseId.marksHigh: {'arab', 'grek'},
    CauseId.marksLow: {'arab', 'grek', 'latn'},
    CauseId.narrow: {'cyrl', 'grek', 'hebr', 'hang'},
  };

  /// Of these it is silent for a letter by itself, and for a word.
  static const silentAlone = <CauseId, Set<String>>{
    CauseId.marksHigh: {'arab'},
  };
  static const silentInWords = <CauseId, Set<String>>{
    CauseId.narrow: {'cyrl', 'grek'},
  };

  static bool speaks(String script, CauseId id, {bool word = false}) =>
      (speaksIn[id]?.contains(script) ?? false) && !((word ? silentInWords : silentAlone)[id]?.contains(script) ?? false);
}

/// Grades other ink (canvas coordinates) as the attempt was graded.
typedef Regrade = FutureOr<Assessment> Function(List<List<P2>> ink);

/// Every cause of the refusal [a] that is proven, those that helped most
/// first. Gives up when [look] is over. [all]: also those that are silent
/// (measuring).
Future<List<Cause>> findCauses(Assessment a, NoteContext c, Regrade grade, {Look? look, bool all = false}) async {
  if (a.legible || a.byEye || a.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) return const [];
  final l = look ?? Look(limit: CauseLimits.time);
  final ink = [for (final s in c.ink) if (s.isNotEmpty) s];
  final out = <Cause>[];
  var copies = 0;
  Future<void> prove(_Suspect s, Assessment of, List<List<P2>> Function(List<List<P2>> repaired) whole, bool Function(Assessment) passes, {String? letter, int? at}) async {
    if (!all && !CauseLimits.speaks(c.script, s.id, word: c.isWord) || copies >= CauseLimits.copies) return;
    copies++;
    await l.rest();
    final b = await grade(whole(s.repaired));
    if (!passes(b)) return;
    final match = at == null ? b.scores.match : b.detail.letters.elementAtOrNull(at)?.assessment.scores.match ?? b.scores.match;
    // Marks put back where they fit worse than before were not out of place: it
    // is another letter.
    if (s.marks.isNotEmpty && match < of.scores.match) return;
    out.add(Cause(s.id, by: s.by, gain: match - of.scores.match, rival: s.rival, letter: letter, at: at, ink: s.ink, goal: s.goal));
  }

  try {
    if (a.detail.letters.isEmpty) {
      for (final s in _suspects(a, ink, word: c.isWord)) {
        await prove(s, a, (x) => x, (b) => b.legible);
      }
      // The dots of two letters are off: neither alone is the cause, both are.
      final marks = [for (final s in _suspects(a, ink, word: c.isWord)) if (s.marks.isNotEmpty) s]..sort((x, y) => y.by.abs().compareTo(x.by.abs()));
      if (out.isEmpty && marks.length > 1) {
        await prove(marks.first, a, (_) => [
          for (final (i, s) in ink.indexed) marks.where((m) => m.marks.contains(i)).firstOrNull?.repaired[i] ?? s,
        ], (b) => b.legible);
      }
    } else {
      final off = [for (final (i, x) in a.detail.letters.indexed) if (!x.assessment.legible && x.ink.isNotEmpty) (i, x)];
      if (off.length > NoteLimits.places) return const [];
      for (final (i, x) in off) {
        final own = {for (final s in x.ink) if (s.isNotEmpty) _key(s)};
        final rest = [for (final s in ink) if (!own.contains(_key(s))) s];
        // What is off in it is undone in its place in the word.
        for (final s in _suspects(x.assessment, [for (final s in x.ink) if (s.isNotEmpty) s], word: false)) {
          await prove(
            s,
            x.assessment,
            (repaired) => [...rest, ...repaired],
            (b) => b.legible || b.detail.letters.length == a.detail.letters.length && b.detail.letters[i].assessment.legible,
            letter: x.letter,
            at: i,
          );
        }
      }
    }
  } on LookOver {
    return const [];
  } finally {
    l.done();
  }
  return out..sort((x, y) => y.gain.compareTo(x.gain));
}

(P2, P2, int) _key(List<P2> s) => (s.first, s.last, s.length);

/// Something that is off, and the ink without it.
/// [marks]: the strokes that are marks, when it is about them.
typedef _Suspect = ({CauseId id, double by, String? rival, Set<int> marks, List<List<P2>> repaired, List<List<P2>> ink, List<List<P2>> goal});

List<_Suspect> _suspects(Assessment a, List<List<P2>> ink, {required bool word}) {
  final d = a.detail, out = <_Suspect>[];
  final marks = {for (final m in d.marks) ...m.strokes};
  // A wrong number of marks is a fault of its own.
  if (d.dots == null || d.dots!.fault == DotFault.misplaced) {
    for (final m in d.marks) {
      if (m.off.y.abs() < CauseLimits.marks || m.off.y.abs() > CauseLimits.marksMost || m.strokes.isEmpty) continue;
      final by = m.home - m.at;
      List<P2> back(List<P2> s) => [for (final p in s) P2(p.x, p.y + by.y)];
      out.add((
        id: m.off.y < 0 ? CauseId.marksHigh : CauseId.marksLow,
        by: m.off.y,
        rival: null,
        marks: m.strokes,
        repaired: [for (final (i, s) in ink.indexed) m.strokes.contains(i) ? back(s) : s],
        ink: [for (final i in m.strokes) ink[i]],
        goal: [for (final i in m.strokes) back(ink[i])],
      ));
    }
  }
  if (word) return out;
  final body = Bounds.of([for (final (i, s) in ink.indexed) if (!marks.contains(i)) ...s]);
  final model = (marks.isEmpty ? null : d.letterHome) ?? d.home;
  if (body != null && model != null && math.min(body.width, body.height) > 0 && math.min(model.width, model.height) > 0) {
    final big = math.max(model.width, model.height), pen = 0.08 * big;
    final thin = math.min(model.width, model.height) < 0.3 * big;
    final by = math.log((body.width + pen) / (body.height + pen)) - math.log((model.width + pen) / (model.height + pen));
    if (!thin && by.abs() >= CauseLimits.width) {
      final k = math.exp(-by);
      final goal = [for (final s in ink) [for (final p in s) P2(body.centerX + (p.x - body.centerX) * k, p.y)]];
      out.add((id: by < 0 ? CauseId.narrow : CauseId.wide, by: by, rival: null, marks: const {}, repaired: goal, ink: ink, goal: goal));
    }
  }
  final all = Bounds.of(ink.expand((s) => s));
  if (d.byPlace case final rival? when all != null && d.home != null) {
    final home = d.home!, size = math.max(home.width, home.height);
    final up = all.minY - home.minY, down = all.maxY - home.maxY;
    final by = up * down <= 0 || size <= 0 ? 0.0 : (up.abs() < down.abs() ? up : down) / size;
    if (by.abs() >= CauseLimits.place) {
      final goal = [for (final s in ink) [for (final p in s) P2(p.x, p.y - by * size)]];
      out.add((id: by < 0 ? CauseId.tooHigh : CauseId.tooLow, by: by, rival: rival, marks: const {}, repaired: goal, ink: ink, goal: goal));
    }
  }
  return out;
}
