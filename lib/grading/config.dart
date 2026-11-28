/// Every grading threshold lives here (pure Dart).
library;

/// Stage-0 thresholds. Distances are in 64²-grid pixels.
class Stage0Thresholds {
  const Stage0Thresholds({
    this.minInkLength = 6,
    this.matchThreshold = 0.6,
    this.minCoverage = 0.6,
    this.maxExtraInk = 0.35,
    this.confusableMargin = 0.03,
    this.indistinctChamfer = 0.8,
    this.chamferScale = 6,
    this.tolerance = 3,
    this.dotMismatchFactor = 0.8,
    this.scribbleExtraInk = 0.55,
  });

  /// Total centreline length below which the attempt is "too little ink" (a tap).
  final double minInkLength;

  /// Minimum combined match for the target.
  final double matchThreshold;

  /// Minimum fraction of the reference skeleton near the learner's ink.
  final double minCoverage;

  /// Maximum fraction of learner ink farther than [tolerance] from the skeleton.
  final double maxExtraInk;

  /// The target's match must exceed every confusable's match by this much.
  final double confusableMargin;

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
    double? tolerance,
  }) => Stage0Thresholds(
    minInkLength: minInkLength,
    matchThreshold: matchThreshold ?? this.matchThreshold,
    minCoverage: minCoverage ?? this.minCoverage,
    maxExtraInk: maxExtraInk ?? this.maxExtraInk,
    confusableMargin: confusableMargin ?? this.confusableMargin,
    indistinctChamfer: indistinctChamfer,
    chamferScale: chamferScale,
    tolerance: tolerance ?? this.tolerance,
    dotMismatchFactor: dotMismatchFactor,
    scribbleExtraInk: scribbleExtraInk,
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
    this.stage0PerScript = const {},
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
}
