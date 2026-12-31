/// Every grading threshold lives here (pure Dart).
library;

/// Stage-0 thresholds. Distances are in 64²-grid pixels.
class Stage0Thresholds {
  const Stage0Thresholds({
    this.minInkLength = 6,
    this.matchThreshold = 0.7,
    this.minCoverage = 0.65,
    this.maxExtraInk = 0.3,
    this.confusableMargin = 0,
    this.marginAspect = 0,
    this.indistinctChamfer = 0.8,
    this.chamferScale = 6,
    this.tolerance = 3,
    this.dotMismatchFactor = 0.8,
    this.scribbleExtraInk = 0.4,
    this.shapeSize = 40,
    this.aspectFreedom = 0.5,
    this.competitorLead = 0.05,
    this.slants = const [-0.15, 0.15],
    this.placementWeight = 0.15,
    this.requireDots = false,
    this.wordWindowMatch = 0.6,
    this.wordWindowCoverage = 0.55,
    this.fitToLines = false,
  });

  /// Total centreline length below which the attempt is "too little ink" (a tap).
  final double minInkLength;

  /// Minimum combined match for the target.
  final double matchThreshold;

  /// Minimum fraction of the reference skeleton near the learner's ink.
  final double minCoverage;

  /// Maximum fraction of learner ink farther than [tolerance] from the skeleton.
  final double maxExtraInk;

  /// A listed confusable rejects the attempt when its match exceeds the
  /// target's by more than this; a negative value makes the target lead by
  /// its absolute value. Near-identical pairs (ר/ד, ו/ז) are within a hand's
  /// natural variation of each other, so the default rejects only when the
  /// confusable is the better fit.
  final double confusableMargin;

  /// Width over height from which a target gets [confusableMargin]. Narrow
  /// letters (ו ז ן) have so little shape that it lets their look-alikes in.
  /// Not in words, where it costs many right ones and stops few wrong ones.
  final double marginAspect;

  /// Shape comparison size: a reference whose skeleton is smaller than this
  /// (grid pixels, larger side) is compared enlarged to it (at most 2×), so
  /// [tolerance] and [chamferScale] are relative to the letter, not to the
  /// box (a small x-height letter is not judged more loosely than a capital).
  /// 0 compares in the grid as rendered.
  final double shapeSize;

  /// How far the attempt's width and height are fitted to the reference
  /// independently (0: one uniform scale; 1: each side on its own). Half
  /// way tolerates a narrower or wider hand without erasing the shape; the
  /// proportion score still reports the aspect.
  final double aspectFreedom;

  /// Another letter of the script (not a listed confusable) rejects the
  /// attempt when its match exceeds the target's by more than this.
  final double competitorLead;

  /// Shears (x += k·(centre − y)) also tried when fitting an attempt to a
  /// reference, best fit kept: a slanted hand (about ±8.5°) is not a
  /// different letter. Applied to the target and every confusable alike.
  final List<double> slants;

  /// Weight of where the ink sits in the box (its top and bottom against
  /// each reference's) when the target is weighed against confusables:
  /// ו and ן, ר and ך, o and ° share a shape and differ in placement.
  final double placementWeight;

  /// A reference with dots is legible only with the same number of dots:
  /// in Arabic the dots carry the letter's identity (ب ت ث ن ي differ only
  /// in them), whether or not the letter they would make is a listed
  /// confusable. On by default for Arabic only: elsewhere small marks are
  /// accents and ticks whose dot count the font does not tell reliably.
  final bool requireDots;

  /// Words: the weakest letter-wide stretch must still match this well, and
  /// have this share of the model under ink (a wrong or missing letter
  /// fails there while the rest of the word is fine).
  final double wordWindowMatch;
  final double wordWindowCoverage;

  /// Ink is fitted to the extent of the reference's fine centrelines, the
  /// shape it is compared with, and not to that of the 64² skeleton, which
  /// moves by a whole pixel when a system draws the letter a little thinner.
  /// Hebrew only: the limits of the other scripts were measured with the
  /// skeleton, and Latin words lose 5 to 8% with the lines.
  final bool fitToLines;

  /// Confusables whose own skeleton chamfer to the target is below this are
  /// treated as indistinguishable by shape (for example へ/ヘ) and skipped.
  final double indistinctChamfer;

  /// Symmetric chamfer (px) at which the shape score reaches 0.
  final double chamferScale;

  /// Distance (px) within which ink counts as on the skeleton.
  final double tolerance;

  /// Match multiplier when the attempt's dot count differs from the reference's.
  final double dotMismatchFactor;

  /// Extra-ink fraction above which a failing attempt is reported as a scribble.
  final double scribbleExtraInk;

  Stage0Thresholds copyWith({
    double? matchThreshold,
    double? minCoverage,
    double? maxExtraInk,
    double? confusableMargin,
    double? marginAspect,
    double? tolerance,
    double? shapeSize,
    double? aspectFreedom,
    double? competitorLead,
    List<double>? slants,
    double? placementWeight,
    bool? requireDots,
  }) => Stage0Thresholds(
    minInkLength: minInkLength,
    matchThreshold: matchThreshold ?? this.matchThreshold,
    minCoverage: minCoverage ?? this.minCoverage,
    maxExtraInk: maxExtraInk ?? this.maxExtraInk,
    confusableMargin: confusableMargin ?? this.confusableMargin,
    marginAspect: marginAspect ?? this.marginAspect,
    indistinctChamfer: indistinctChamfer,
    chamferScale: chamferScale,
    tolerance: tolerance ?? this.tolerance,
    dotMismatchFactor: dotMismatchFactor,
    scribbleExtraInk: scribbleExtraInk,
    shapeSize: shapeSize ?? this.shapeSize,
    aspectFreedom: aspectFreedom ?? this.aspectFreedom,
    competitorLead: competitorLead ?? this.competitorLead,
    slants: slants ?? this.slants,
    placementWeight: placementWeight ?? this.placementWeight,
    requireDots: requireDots ?? this.requireDots,
    wordWindowMatch: wordWindowMatch,
    wordWindowCoverage: wordWindowCoverage,
    fitToLines: fitToLines,
  );
}

/// Stroke-order matcher thresholds (hanzi-writer constants rescaled from the
/// 1024² MMAH space to the 0..1 reference box).
class StrokeOrderThresholds {
  const StrokeOrderThresholds({
    this.leniency = 1.0,
    this.avgDist = 350 / 1024,
    this.startEndDist = 250 / 1024,
    this.frechet = 0.4,
    this.minLengthRatio = 0.35,
    this.cosine = 0.0,
    this.lengthPad = 25 / 1024,
    this.reversedRatio = 0.75,
    this.resamplePoints = 32,
    this.dtwBand = 8,
  });

  final double leniency;
  final double avgDist;
  final double startEndDist;
  final double frechet;
  final double minLengthRatio;
  final double cosine;
  final double lengthPad;

  /// A stroke is reversed when its reversed DTW cost is below this fraction of the forward cost.
  final double reversedRatio;
  final int resamplePoints;
  final int dtwBand;
}

/// Grading configuration: default thresholds plus per-script overrides.
class GradingConfig {
  const GradingConfig({
    this.stage0 = const Stage0Thresholds(),
    this.stage0PerScript = const {
      'arab': Stage0Thresholds(requireDots: true),
      'jpan': Stage0Thresholds(requireDots: true),
      // Right letters leaning a little lost to the look-alike whose foot
      // sticks out on that side (ח to ת, ם to ס), always for some words
      // where the system draws letters thinner (iOS, macOS).
      'hebr': Stage0Thresholds(
        fitToLines: true,
        confusableMargin: 0.03,
        marginAspect: 0.75,
        slants: [-0.25, -0.15, -0.07, 0.07, 0.15, 0.25],
      ),
      'cyrl': Stage0Thresholds(wordWindowMatch: 0.66, wordWindowCoverage: 0.6),
      // Allow narrower handwritten forms under the headline. The same
      // fit applies to competing letters, with all pass thresholds intact.
      'deva': Stage0Thresholds(aspectFreedom: 0.85, wordWindowMatch: 0.66, wordWindowCoverage: 0.6),
    },
    this.strokeOrder = const StrokeOrderThresholds(),
    this.preferenceBlend = 0.35,
    this.maxFeedback = 2,
  });

  final Stage0Thresholds stage0;

  /// Keyed by ISO 15924-ish script id (`arab`, `cyrl`, `hani`, `jpan`, `hebr`, `deva`, `latn`).
  final Map<String, Stage0Thresholds> stage0PerScript;
  final StrokeOrderThresholds strokeOrder;

  /// Maximum weight of the personal preference in the final beauty score.
  final double preferenceBlend;

  /// Maximum number of "to improve" feedback keys returned.
  final int maxFeedback;

  Stage0Thresholds stage0For(String? script) => stage0PerScript[script] ?? stage0;

  /// This configuration for the letters of a word in [script].
  GradingConfig forLettersOf(String script) {
    final t = stage0For(script);
    if (t.marginAspect == 0) return this;
    return GradingConfig(
      stage0: stage0,
      stage0PerScript: {...stage0PerScript, script: t.copyWith(marginAspect: 0)},
      strokeOrder: strokeOrder,
      preferenceBlend: preferenceBlend,
      maxFeedback: maxFeedback,
    );
  }
}
