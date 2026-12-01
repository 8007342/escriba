/// Per-style expert data for stage-1 quality (pure Dart). Content packs may
/// supply these as JSON; [StyleProfile.defaultFor] gives per-script defaults.
library;

/// Stage-1 feature names (also the stage-2 preference feature order).
abstract final class QualityFeature {
  static const size = 'size';
  static const aspect = 'aspect';
  static const baseline = 'baseline';
  static const slant = 'slant';
  static const fluency = 'fluency';
  static const smoothness = 'smoothness';
  static const width = 'width';

  static const all = [size, aspect, baseline, slant, fluency, smoothness, width];
}

class StyleProfile {
  const StyleProfile({
    required this.id,
    required this.script,
    required this.weights,
    this.sizeSigma = 0.2,
    this.aspectSigma = 0.3,
    this.baselineSigma = 0.12,
    this.slantSigma = 0.2,
    this.expectedPeaksPerStroke = 2.0,
    this.ldljGood = -6.5,
    this.ldljBad = -14.0,
    this.widthCvTarget = 0.12,
    this.widthCvSigma = 0.15,
  });

  factory StyleProfile.fromJson(Map<String, dynamic> j) {
    final d = StyleProfile.defaultFor(j['script'] as String? ?? 'latn');
    double g(String k, double v) => (j[k] as num?)?.toDouble() ?? v;
    return StyleProfile(
      id: j['id'] as String? ?? d.id,
      script: j['script'] as String? ?? d.script,
      weights: j['weights'] == null
          ? d.weights
          : {for (final e in (j['weights'] as Map).entries) e.key as String: (e.value as num).toDouble()},
      sizeSigma: g('sizeSigma', d.sizeSigma),
      aspectSigma: g('aspectSigma', d.aspectSigma),
      baselineSigma: g('baselineSigma', d.baselineSigma),
      slantSigma: g('slantSigma', d.slantSigma),
      expectedPeaksPerStroke: g('expectedPeaksPerStroke', d.expectedPeaksPerStroke),
      ldljGood: g('ldljGood', d.ldljGood),
      ldljBad: g('ldljBad', d.ldljBad),
      widthCvTarget: g('widthCvTarget', d.widthCvTarget),
      widthCvSigma: g('widthCvSigma', d.widthCvSigma),
    );
  }

  /// Hand-aware profile for [styleId] within [script]: handwritten and cursive
  /// hands allow natural forward slant (15–25°) and slight width modulation
  /// without emitting print uprightness hints.
  factory StyleProfile.forStyle(String styleId, String script) {
    final base = StyleProfile.defaultFor(script);
    final cursive =
        styleId.endsWith('-hand') ||
        styleId.endsWith('-quick') ||
        styleId.endsWith('-cursive') ||
        styleId.endsWith('-school');
    if (!cursive) {
      return StyleProfile(
        id: styleId,
        script: base.script,
        weights: base.weights,
        sizeSigma: base.sizeSigma,
        aspectSigma: base.aspectSigma,
        baselineSigma: base.baselineSigma,
        slantSigma: base.slantSigma,
        expectedPeaksPerStroke: base.expectedPeaksPerStroke,
        ldljGood: base.ldljGood,
        ldljBad: base.ldljBad,
        widthCvTarget: base.widthCvTarget,
        widthCvSigma: base.widthCvSigma,
      );
    }
    return StyleProfile(
      id: styleId,
      script: base.script,
      weights: {...base.weights, QualityFeature.slant: 0.05, QualityFeature.width: 0.08},
      sizeSigma: base.sizeSigma,
      aspectSigma: 0.38,
      baselineSigma: base.baselineSigma,
      slantSigma: 0.45,
      expectedPeaksPerStroke: base.expectedPeaksPerStroke,
      ldljGood: base.ldljGood,
      ldljBad: base.ldljBad,
      widthCvTarget: 0.22,
      widthCvSigma: base.widthCvSigma,
    );
  }

  /// Defaults per script id (`latn`, `cyrl`, `arab`, `hebr`, `hani`, `jpan`, `deva`, `hang`).
  factory StyleProfile.defaultFor(String script) => switch (script) {
    'arab' => const StyleProfile(
      id: 'arab-naskh',
      script: 'arab',
      weights: {'size': .15, 'aspect': .15, 'baseline': .25, 'slant': .05, 'fluency': .15, 'smoothness': .15, 'width': .10},
      baselineSigma: 0.1,
      widthCvTarget: 0.3,
    ),
    'hebr' => const StyleProfile(
      id: 'hebr-block',
      script: 'hebr',
      weights: {'size': .2, 'aspect': .2, 'baseline': .2, 'slant': .1, 'fluency': .1, 'smoothness': .1, 'width': .1},
      widthCvTarget: 0.3,
    ),
    'hani' || 'jpan' => StyleProfile(
      id: '$script-kai',
      script: script,
      weights: const {'size': .2, 'aspect': .2, 'baseline': .1, 'slant': .05, 'fluency': .15, 'smoothness': .15, 'width': .15},
      expectedPeaksPerStroke: 2.5,
      widthCvTarget: 0.25,
    ),
    'hang' => const StyleProfile(
      id: 'hang-print',
      script: 'hang',
      weights: {'size': .2, 'aspect': .2, 'baseline': .1, 'slant': .1, 'fluency': .15, 'smoothness': .15, 'width': .1},
    ),
    'deva' => const StyleProfile(
      id: 'deva-print',
      script: 'deva',
      weights: {'size': .2, 'aspect': .15, 'baseline': .2, 'slant': .1, 'fluency': .15, 'smoothness': .15, 'width': .05},
    ),
    _ => StyleProfile(
      id: '$script-print',
      script: script,
      weights: const {'size': .25, 'aspect': .15, 'baseline': .2, 'slant': .1, 'fluency': .15, 'smoothness': .15, 'width': 0},
    ),
  };

  final String id;
  final String script;

  /// Expert weights per [QualityFeature] (need not sum to 1).
  final Map<String, double> weights;
  final double sizeSigma;
  final double aspectSigma;

  /// Baseline offset tolerance, in reference glyph sizes.
  final double baselineSigma;

  /// Slant tolerance, radians.
  final double slantSigma;
  final double expectedPeaksPerStroke;

  /// Log dimensionless jerk mapped to 1 at [ldljGood] and 0 at [ldljBad].
  final double ldljGood;
  final double ldljBad;

  /// Expected coefficient of variation of pen pressure (broad nib/brush > monoline).
  final double widthCvTarget;
  final double widthCvSigma;

  Map<String, Object> toJson() => {
    'id': id,
    'script': script,
    'weights': weights,
    'sizeSigma': sizeSigma,
    'aspectSigma': aspectSigma,
    'baselineSigma': baselineSigma,
    'slantSigma': slantSigma,
    'expectedPeaksPerStroke': expectedPeaksPerStroke,
    'ldljGood': ldljGood,
    'ldljBad': ldljBad,
    'widthCvTarget': widthCvTarget,
    'widthCvSigma': widthCvSigma,
  };
}
