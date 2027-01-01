/// Whether ink can be read as what was asked, however ugly (openspec change
/// `r3-reading`, D3): all of it is there, and it looks like nothing else more.
/// Pure Dart.
library;

import 'dart:math' as math;

import 'assessment.dart';
import 'config.dart';

/// What speaks for one letter, or for a word seen as one shape. Shares of 1;
/// [lead] is how much better the asked one fits than the best of its rivals.
class Likeness {
  const Likeness({required this.match, required this.worst, required this.coverage, required this.extra, required this.lead, this.dots = true});

  /// From a letter's assessment under [ReadingConfig.grading].
  factory Likeness.of(Assessment a) => Likeness(
    match: a.scores.match,
    worst: a.scores.match,
    coverage: a.scores.coverage,
    extra: a.scores.extraInk,
    lead: a.scores.match - a.confusableMatches.values.fold(0.0, math.max),
    dots: a.confusedWith == null && !a.feedbackKeys.contains(FeedbackKeys.confusableDots),
  );

  final double match, worst, coverage, extra, lead;

  /// The dots are right, and nothing it is taken for stands nearer its place.
  final bool dots;

  bool passes(ReadingLimits l) =>
      dots && match >= l.match && worst >= l.worst && coverage >= l.coverage && extra <= l.extra && lead >= l.lead;

  Map<String, Object> measures(String name) => {
    '$name.match': match,
    '$name.worst': worst,
    '$name.coverage': coverage,
    '$name.extra': extra,
    '$name.lead': lead,
    '$name.dots': dots ? 1 : 0,
  };
}

/// The least a [Likeness] must have.
class ReadingLimits {
  const ReadingLimits({required this.match, this.worst = 0, required this.coverage, required this.extra, this.lead = 0});
  final double match, worst, coverage, extra, lead;
}

abstract final class ReadingConfig {
  /// Chosen with `tool/reading/reads_test.dart` (design D3): a letter by
  /// itself, the weakest character of a word in cells, and a word as one shape.
  static const letter = ReadingLimits(match: 0.62, coverage: 0.8, extra: 0.35);
  static const cell = ReadingLimits(match: 0.62, coverage: 0.7, extra: 0.35);
  static ReadingLimits word(String? script) => script == 'deva' ? _hindi : _line;
  static const _line = ReadingLimits(match: 0.62, worst: 0.5, coverage: 0.7, extra: 0.35, lead: -0.02);

  /// Under one headline its letters are too much alike for any doubt.
  static const _hindi = ReadingLimits(match: 0.62, worst: 0.5, coverage: 0.7, extra: 0.35);

  /// Latin letters: as in [ElasticConfig].
  static const absolute = 0.3, ratio = 1.2;

  /// Latin words: as `WordConfig.rightMargin`, for another letter in the place
  /// of one.
  static const margin = 3.5;

  /// [c] for reading: ink is fitted more freely, and everything found is told.
  static GradingConfig grading(GradingConfig c, String? script) {
    final t = c.stage0For(script);
    final loose = t.copyWith(
      tolerance: 4,
      aspectFreedom: 1,
      slants: const [-0.4, -0.25, -0.12, 0.12, 0.25, 0.4],
      placementWeight: t.placementWeight,
    );
    return GradingConfig(stage0: loose, stage0PerScript: {?script: loose}, strokeOrder: c.strokeOrder, maxFeedback: 9);
  }
}

extension Readable on Assessment {
  /// The same verdict, readable: nothing is missing and it is no other word.
  Assessment get asReadable => Assessment(
    graderVersion: graderVersion,
    legible: legible,
    readable: true,
    scores: scores,
    feedbackKeys: [
      if (feedbackKeys.isNotEmpty) FeedbackKeys.shape,
    ],
    otherHand: otherHand,
    order: order,
    quality: quality,
    preference: preference,
    beauty: beauty,
    highlight: highlight,
    letters: letters,
    letterQualities: letterQualities,
    reading: reading,
    judge: judge,
    ownShape: ownShape,
    measures: measures,
  );
}
