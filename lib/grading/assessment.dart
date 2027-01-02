/// Assessment result types. Pure Dart.
library;

import 'detail.dart';
import 'highlight.dart';
import 'latin_word.dart' show LetterReading;

/// Version of the grading pipeline; stored with every assessment so attempts
/// can be re-graded when the grader improves.
const String kGraderVersion = 'escriba-grader/1.2.0';

/// Stage-0 per-criterion scores, all 0..1 (extraInk: 0 = none, 1 = all ink stray).
class Stage0Scores {
  const Stage0Scores({
    required this.shape,
    required this.proportion,
    required this.position,
    required this.coverage,
    required this.extraInk,
    this.iou = 0,
    this.match = 0,
  });

  static const zero = Stage0Scores(shape: 0, proportion: 0, position: 0, coverage: 0, extraInk: 1);

  final double shape;
  final double proportion;
  final double position;
  final double coverage;
  final double extraInk;
  final double iou;

  /// Combined shape match used for the confusable comparison.
  final double match;

  Map<String, double> toJson() => {
    'shape': shape,
    'proportion': proportion,
    'position': position,
    'coverage': coverage,
    'extraInk': extraInk,
    'iou': iou,
    'match': match,
  };
}

/// Per-stroke result of the hanzi-writer-style matcher.
class StrokeMatch {
  const StrokeMatch({
    required this.isMatch,
    required this.avgDistance,
    required this.startEndOk,
    required this.directionOk,
    required this.shapeOk,
    required this.lengthOk,
    required this.frechet,
  });

  final bool isMatch;
  final double avgDistance;
  final bool startEndOk;
  final bool directionOk;
  final bool shapeOk;
  final bool lengthOk;
  final double frechet;

  Map<String, Object> toJson() => {
    'isMatch': isMatch,
    'avgDistance': avgDistance,
    'startEndOk': startEndOk,
    'directionOk': directionOk,
    'shapeOk': shapeOk,
    'lengthOk': lengthOk,
    'frechet': frechet,
  };
}

/// Stroke count / order / direction result (only for glyphs with reference strokes).
class StrokeOrderResult {
  const StrokeOrderResult({
    required this.expectedCount,
    required this.actualCount,
    required this.countOk,
    required this.assignment,
    required this.orderErrors,
    required this.directionErrors,
    required this.strokeMatches,
    required this.inversions,
    required this.matchedOrder,
    this.late,
  });

  final int expectedCount;
  final int actualCount;
  final bool countOk;

  /// For each learner stroke (drawing order), the reference stroke index or -1.
  final List<int> assignment;

  /// Learner stroke indices (0-based) that are out of order.
  final List<int> orderErrors;

  /// Learner stroke indices (0-based) written in the wrong direction.
  final List<int> directionErrors;

  /// hanzi-writer-style acceptance per learner stroke (null when unassigned).
  final List<StrokeMatch?> strokeMatches;

  /// Kendall inversions in the assignment against the closest accepted order.
  final int inversions;

  /// Index into the reference's accepted orders that fitted best (0 = canonical).
  final int matchedOrder;

  /// The first stroke that came too late: its learner stroke index, and the
  /// number (from 1) it should have had.
  final ({int stroke, int number})? late;

  double get countScore => expectedCount == 0
      ? 1
      : (1 - (expectedCount - actualCount).abs() / expectedCount).clamp(0.0, 1.0);

  double get orderScore {
    final n = assignment.where((a) => a >= 0).length;
    final maxInv = n * (n - 1) / 2;
    return maxInv == 0 ? 1 : 1 - inversions / maxInv;
  }

  double get directionScore => actualCount == 0 ? 0 : 1 - directionErrors.length / actualCount;

  double get strokeShapeScore {
    final ms = strokeMatches.whereType<StrokeMatch>().toList();
    return ms.isEmpty ? 0 : ms.where((m) => m.isMatch).length / ms.length;
  }

  Map<String, Object> toJson() => {
    'expectedCount': expectedCount,
    'actualCount': actualCount,
    'countOk': countOk,
    'assignment': assignment,
    'orderErrors': orderErrors,
    'directionErrors': directionErrors,
    'inversions': inversions,
    'matchedOrder': matchedOrder,
    'strokeMatches': [for (final m in strokeMatches) m?.toJson()],
  };
}

/// Stage-1 quality result.
class QualityResult {
  const QualityResult({required this.features, required this.scores, required this.beauty, required this.feedbackKeys});

  /// Raw feature values (units documented in `quality.dart`).
  final Map<String, double> features;

  /// Feature scores 0..1 (missing features are absent, e.g. width without pressure).
  final Map<String, double> scores;

  /// Expert-weighted combination 0..1.
  final double beauty;
  final List<String> feedbackKeys;

  Map<String, Object> toJson() => {'features': features, 'scores': scores, 'beauty': beauty, 'feedbackKeys': feedbackKeys};
}

/// The full assessment of one attempt.
class Assessment {
  const Assessment({
    this.graderVersion = kGraderVersion,
    required this.legible,
    required this.scores,
    required this.feedbackKeys,
    this.confusedWith,
    this.otherHand,
    this.confusableMatches = const {},
    this.order,
    this.quality,
    this.preference,
    this.beauty,
    this.highlight = InkHighlight.none,
    this.detail = AssessmentDetail.none,
    this.letters,
    this.letterQualities,
    this.reading,
    this.judge,
    this.ownShape = false,
    this.measures = const {},
    this.otherCase = const [],
    bool? readable,
  }) : readable = readable ?? legible;

  /// It can be read: complete, and the right letter or word, however ugly
  /// (`r3-reading`). Judged only when it was graded for reading; else the same
  /// as [legible]. A readable answer that is not [legible] still has its marks.
  final bool readable;

  /// The letters (places in the word, spaces not counted) that surely were
  /// written big where a small one is asked, or small where a big one is
  /// (`r4-capitals`). They do not change the verdict on a word.
  final List<int> otherCase;

  /// What the verdict rests on, for the pen bench and its replay: numbers, and
  /// under `nearest` what the ink resembles most. Not stored.
  final Map<String, Object> measures;

  /// Words judged letter by letter: the quality of each letter, in reading
  /// order (`nf-ink-and-bling`; null: not measured apart).
  final List<QualityResult?>? letterQualities;

  /// Latin words read letter by letter (`r2-latin-words`): for each letter of
  /// the word, in reading order, its ink, whether it was read, and what it
  /// looks like instead (null: another judge).
  final List<LetterReading>? reading;

  /// Who gave the verdict, when it was not stage 0: "elastic"
  /// (`nf-latin-letters`), "line" (`nf-latin-words`), or [eye].
  final String? judge;

  /// [judge] of joined writing nothing here can read: it is no pass and no
  /// failure either, and counts for nothing.
  static const eye = 'eye';
  bool get byEye => judge == eye && !readable;

  /// The right letter in a shape of the learner's own, unlike every model:
  /// only the model-free qualities were measured (`nf-latin-letters`).
  final bool ownShape;

  /// Words judged letter by letter: whether each letter is legible, in
  /// reading order (null: the word was judged as a whole).
  final List<bool>? letters;

  final String graderVersion;

  /// Stage-0 legibility verdict. Nothing downstream may change it.
  final bool legible;
  final Stage0Scores scores;

  /// At most two "things to improve", highest priority first.
  final List<String> feedbackKeys;

  /// The confusable glyph the attempt resembles more than the target, if any.
  /// Set on a legible Latin letter too, when it is only nearly the nearest one.
  final String? confusedWith;

  /// The hand this attempt was written in, when that is not the hand of the
  /// model shown. It is right all the same, and measured against that hand.
  final String? otherHand;

  /// Match score per confusable glyph.
  final Map<String, double> confusableMatches;

  /// Stroke order/direction (null when the glyph has no reference strokes).
  final StrokeOrderResult? order;

  /// Stage-1 quality (null when not legible).
  final QualityResult? quality;

  /// Stage-2 personal preference probability (null when not legible or no model).
  final double? preference;

  /// Final beauty score: stage-1 beauty blended with preference (null when not legible).
  final double? beauty;

  /// Where the ink departs from the model, and the model on the ink (shown
  /// after a check; not stored: it is recomputed from the strokes).
  final InkHighlight highlight;

  /// What the teacher's sentence is chosen from (not stored).
  final AssessmentDetail detail;

  Assessment copyWith({
    String? otherHand,
    List<String>? feedbackKeys,
    StrokeOrderResult? order,
    QualityResult? quality,
    double? preference,
    double? beauty,
    InkHighlight? highlight,
    AssessmentDetail? detail,
    Map<String, Object>? measures,
    List<int>? otherCase,
    bool? readable,
  }) => Assessment(
    graderVersion: graderVersion,
    legible: legible,
    scores: scores,
    feedbackKeys: feedbackKeys ?? this.feedbackKeys,
    confusedWith: confusedWith,
    otherHand: otherHand ?? this.otherHand,
    confusableMatches: confusableMatches,
    order: order ?? this.order,
    quality: quality ?? this.quality,
    preference: preference ?? this.preference,
    beauty: beauty ?? this.beauty,
    highlight: highlight ?? this.highlight,
    detail: detail ?? this.detail,
    letters: letters,
    letterQualities: letterQualities,
    reading: reading,
    judge: judge,
    ownShape: ownShape,
    measures: measures ?? this.measures,
    otherCase: otherCase ?? this.otherCase,
    readable: readable ?? this.readable,
  );

  Map<String, Object?> toJson() => {
    'graderVersion': graderVersion,
    'legible': legible,
    'scores': {...scores.toJson(), if (ownShape) 'match': null},
    'feedbackKeys': feedbackKeys,
    'confusedWith': confusedWith,
    if (otherHand != null) 'otherHand': otherHand,
    'confusableMatches': confusableMatches,
    'order': order?.toJson(),
    'quality': quality?.toJson(),
    'preference': preference,
    'beauty': beauty,
    'judge': ?judge,
    if (ownShape) 'ownShape': true,
    if (otherCase.isNotEmpty) 'otherCase': otherCase,
    if (readable != legible) 'readable': readable,
  };
}

/// Feedback keys emitted by the grader (localised by the UI).
abstract final class FeedbackKeys {
  static const tooLittleInk = 'grading.tooLittleInk';
  static const scribble = 'grading.scribble';
  static const shape = 'grading.shape';
  static const missingParts = 'grading.missingParts';
  static const extraInk = 'grading.extraInk';
  static const confusable = 'grading.confusable';
  static const confusableDots = 'grading.confusable.dots';
  static const writeLarger = 'grading.size.larger';
  static const writeSmaller = 'grading.size.smaller';
  static const aspect = 'grading.aspect';
  static const baseline = 'grading.baseline';
  static const moveIntoBox = 'grading.position';
  static const strokeCount = 'grading.order.count';
  static const strokeOrder = 'grading.order.sequence';
  static const strokeDirection = 'grading.order.direction';
  static const slant = 'grading.quality.slant';
  static const fluency = 'grading.quality.fluency';
  static const smoothness = 'grading.quality.smoothness';
  static const widthRhythm = 'grading.quality.width';
}
