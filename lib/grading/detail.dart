/// What the grader saw beside the verdict, for the teacher's one sentence
/// and its marks (`r2-feedback`). Nothing here decides whether an attempt
/// passes. Pure Dart; canvas coordinates.
library;

import 'dart:math' as math;

import 'assessment.dart';
import 'geometry/geometry.dart';

/// One letter of a word that was judged letter by letter.
class LetterDetail {
  const LetterDetail(this.letter, this.ink, this.assessment);

  final String letter;

  /// The learner's strokes of this letter.
  final List<List<P2>> ink;
  final Assessment assessment;
}

/// A letter-wide stretch of a word judged as one line that does not match.
class InkStretch {
  const InkStretch(this.x0, this.x1, this.ink, this.match);

  final double x0, x1;

  /// The learner's ink there.
  final List<List<P2>> ink;
  final double match;
}

enum DotFault {
  missing,
  extra,

  /// As many as there should be, but on another letter.
  misplaced,
}

/// The dots of a letter or a word against the model's.
class DotDetail {
  const DotDetail({required this.fault, required this.want, required this.have, this.above, this.places = const [], this.radius = 0, this.single = true});

  final DotFault fault;

  /// How many dots there should be and are, of the letter or of the place.
  final int want, have;

  /// Where they belong (null: both sides, or not known).
  final bool? above;

  /// Where a dot is missing, or the dots that are too many.
  final List<P2> places;

  /// Of the ring around a place.
  final double radius;

  /// [want] and [have] are those of the whole letter that was asked.
  final bool single;
}

/// The line over a Devanagari letter or word.
class HeadlineDetail {
  const HeadlineDetail(this.coverage, this.line);

  /// Share of it that has ink.
  final double coverage;

  /// The whole line where it belongs on the learner's ink.
  final List<P2> line;
}

/// Where the marks of a letter are and where they belong on the learner's own
/// letter (`r4-marks` D8): kept for passes and refusals.
class MarkPlace {
  const MarkPlace(this.at, this.home, this.off, {this.above, this.strokes = const {}});

  /// The middle of the marks, and of their place.
  final P2 at, home;

  /// How far [at] is from [home], in letter sizes: x to the right, y down.
  final P2 off;

  /// In an Arabic word: whether they belong over their letter.
  final bool? above;

  /// Which of the written strokes they are, empty strokes not counted.
  final Set<int> strokes;
}

class AssessmentDetail {
  const AssessmentDetail({
    this.letters = const [],
    this.stretches = const [],
    this.stretchCount = 0,
    this.dots,
    this.marks = const [],
    this.headline,
    this.lean,
    this.look,
    this.footY,
    this.home,
    this.letterHome,
    this.byPlace,
    this.inkLength = 0,
    this.modelLength = 0,
  });

  static const none = AssessmentDetail();

  /// Every letter of a word judged letter by letter, in reading order.
  final List<LetterDetail> letters;

  /// The failing stretches of a word judged as one line, of [stretchCount].
  final List<InkStretch> stretches;
  final int stretchCount;
  final DotDetail? dots;

  /// The marks by their letters (empty: none, or they could not be told), also
  /// where [dots] has nothing to say.
  final List<MarkPlace> marks;
  final HeadlineDetail? headline;

  /// How far the ink leans to the right of the model (negative: left), as
  /// the shift of its top per height.
  final double? lean;

  /// Latin letters by the judge of real letters: how much nearer the
  /// look-alike is than the letter asked (its distance over the other's, 0
  /// to 1) and how near it is by itself (0: the same, 1: just near enough).
  final ({double ratio, double distance})? look;

  /// Where the model's foot is: the line the letter should sit on.
  final double? footY;

  /// The model's box where it belongs in the lesson frame.
  final Bounds? home;

  /// The same of the letter without its marks (null: it has none, or they
  /// could not be told).
  final Bounds? letterHome;

  /// The look-alike that won by nothing but where the ink sits: the letter
  /// asked fits the ink better and would have passed (`r4-feedback` D2).
  final String? byPlace;

  /// Length of the ink and of the model laid on it.
  final double inkLength, modelLength;

  AssessmentDetail copyWith({
    List<LetterDetail>? letters,
    List<InkStretch>? stretches,
    int? stretchCount,
    DotDetail? dots,
    HeadlineDetail? headline,
    double? lean,
    ({double ratio, double distance})? look,
  }) => AssessmentDetail(
    letters: letters ?? this.letters,
    stretches: stretches ?? this.stretches,
    stretchCount: stretchCount ?? this.stretchCount,
    dots: dots ?? this.dots,
    marks: marks,
    headline: headline ?? this.headline,
    lean: lean ?? this.lean,
    look: look ?? this.look,
    footY: footY,
    home: home,
    letterHome: letterHome,
    byPlace: byPlace,
    inkLength: inkLength,
    modelLength: modelLength,
  );
}

double totalLength(Iterable<List<P2>> lines) => lines.fold(0.0, (a, l) => a + pathLength(l));

/// Which dots of a letter are missing or too many. [wanted] are the places of
/// the model's marks (each standing for so many dots) on the learner's ink,
/// [written] the learner's own; [reach] is how far a hand puts a dot from its
/// place.
({List<P2> missing, List<P2> extra}) compareDots(List<(P2, int)> wanted, List<P2> written, double reach) {
  final left = [...written];
  final missing = <P2>[];
  // The nearest pairs first, so that a dot serves its own place.
  final pairs = [
    for (final (i, w) in wanted.indexed)
      for (final p in left) (w.$1.distanceTo(p), i, p),
  ]..sort((a, b) => a.$1.compareTo(b.$1));
  final need = [for (final w in wanted) w.$2];
  for (final (d, i, p) in pairs) {
    if (d > reach || need[i] == 0 || !left.contains(p)) continue;
    need[i]--;
    left.remove(p);
  }
  for (final (i, n) in need.indexed) {
    if (n > 0) missing.add(wanted[i].$1);
  }
  return (missing: missing, extra: left);
}

/// The parts of [l] with x in [x0, x1].
List<List<P2>> clipX(List<P2> l, double x0, double x1) {
  final out = <List<P2>>[];
  var run = <P2>[];
  for (final p in l) {
    if (p.x >= x0 && p.x <= x1) {
      run.add(p);
    } else if (run.isNotEmpty) {
      out.add(run);
      run = [];
    }
  }
  if (run.isNotEmpty) out.add(run);
  return out;
}

double diagonal(Bounds b) => math.sqrt(b.width * b.width + b.height * b.height);
