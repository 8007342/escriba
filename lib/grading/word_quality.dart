/// How finely a whole word is written (`r4-feedback` D12): what its letters
/// are measured by, over the whole word. It is never part of the assessment:
/// no verdict and no taste is learned from it. Pure Dart.
library;

import 'dart:math' as math;

import 'assessment.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'quality.dart';
import 'stage0.dart' show gaussLog;
import 'style_profile.dart';

/// The quality of the word [a] of [letters] letters, written with [strokes].
/// Where its letters were judged one by one, every letter counts as much as
/// the other, so that one that is too big is seen; a word judged as one line
/// has the proportion and the place of the whole.
QualityResult? wordQuality(Assessment a, List<GradingStroke> strokes, StyleProfile style, {required int letters}) {
  if (!a.legible || strokes.isEmpty) return null;
  final d = a.detail;
  final shapes = [
    for (final l in d.letters) (Bounds.of(l.ink.expand((s) => s)), l.assessment.detail.home),
  ];
  final size = <double>[], aspect = <double>[], foot = <double>[];
  for (final (ink, home) in shapes) {
    if (ink == null || home == null) continue;
    final big = math.max(home.width, home.height), pen = 0.08 * big;
    if (big <= 0) continue;
    size.add(gaussLog((math.max(ink.width, ink.height) + pen) / (big + pen), style.sizeSigma));
    aspect.add(gaussLog(((ink.height + pen) / (ink.width + pen)) / ((home.height + pen) / (home.width + pen)), style.aspectSigma));
    foot.add(math.exp(-math.pow((ink.maxY - home.maxY) / big / style.baselineSigma, 2)));
  }
  double mean(List<double> l) => l.reduce((x, y) => x + y) / l.length;
  final peaks = velocityPeaksPerStroke(strokes), jerk = meanLogDimensionlessJerk(strokes), press = pressureVariation(strokes);
  // A line through several letters turns as often as they do.
  final joined = letters / strokes.length;
  final scores = {
    if (size.isNotEmpty) QualityFeature.size: mean(size),
    QualityFeature.aspect: aspect.isNotEmpty ? mean(aspect) : a.scores.proportion,
    QualityFeature.baseline: foot.isNotEmpty ? mean(foot) : a.scores.position,
    if (peaks != null) QualityFeature.fluency: math.exp(-math.max(0, peaks / math.max(1, joined) - style.expectedPeaksPerStroke) / 2),
    // Jerk grows with the length of a line: only strokes like those of single
    // letters can be compared.
    if (jerk != null && joined <= 1.2) QualityFeature.smoothness: ((jerk - style.ldljBad) / (style.ldljGood - style.ldljBad)).clamp(0.0, 1.0),
    if (press != null) QualityFeature.width: math.exp(-math.pow((press - style.widthCvTarget) / style.widthCvSigma, 2)).toDouble(),
  };
  return QualityResult(features: const {}, scores: scores, beauty: weightedBeauty(scores, style.weights), feedbackKeys: const []);
}
