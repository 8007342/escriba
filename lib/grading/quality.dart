import 'dart:math' as math;

import 'assessment.dart';
import 'config.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'reference_mask.dart';
import 'stage0.dart' show Stage0Verifier, gaussLog;
import 'style_profile.dart';

/// Stage-1 calligraphy quality (design D6). Run only on legible attempts.
///
/// Raw features (in `QualityResult.features`):
/// * `size`: attempt size / reference size (max side, lesson frame).
/// * `aspect`: attempt aspect / reference aspect (height / width).
/// * `baseline`: (attempt bottom − reference bottom) / reference size.
/// * `slant`: principal-axis angle difference, radians (absent for round glyphs).
/// * `fluency`: velocity peaks per stroke (absent without timestamps).
/// * `smoothness`: mean log dimensionless jerk (absent without timestamps).
/// * `width`: coefficient of variation of pressure (absent without pressure).
class QualityScorer {
  const QualityScorer();

  /// [ownShape]: the letter is right but unlike [ref], so its proportions and
  /// slant cannot be measured against it and are left out.
  QualityResult score(
    List<GradingStroke> strokes,
    GradingFrame frame,
    ReferenceMask ref,
    StyleProfile style, {
    bool ownShape = false,
  }) {
    final mapping = GridMapping(frame);
    final grid = mapping.strokes(strokes).where((s) => s.isNotEmpty).toList();
    final f = <String, double>{};
    final s = <String, double>{};
    final a = Bounds.of(grid.expand((x) => x));
    final rb = ref.skeletonBounds;
    if (a != null && rb != null) {
      final r = Bounds(rb.minX + 0.5, rb.minY + 0.5, rb.maxX - 0.5, rb.maxY - 0.5);
      final sw = math.max(1.0, ref.strokeWidth);
      final sizeR = math.max(r.width, r.height) + sw;
      f[QualityFeature.size] = (math.max(a.width, a.height) + sw) / sizeR;
      s[QualityFeature.size] = gaussLog(f[QualityFeature.size]!, style.sizeSigma);
      if (!ownShape) {
        f[QualityFeature.aspect] = ((a.height + sw) / (a.width + sw)) / ((r.height + sw) / (r.width + sw));
        s[QualityFeature.aspect] = gaussLog(f[QualityFeature.aspect]!, style.aspectSigma);
      }
      f[QualityFeature.baseline] = (a.maxY - r.maxY) / sizeR;
      s[QualityFeature.baseline] = math.exp(-math.pow(f[QualityFeature.baseline]! / style.baselineSigma, 2));
    }
    final slant = ownShape ? null : slantDifference(grid, ref);
    if (slant != null) {
      f[QualityFeature.slant] = slant;
      s[QualityFeature.slant] = math.exp(-math.pow(slant / style.slantSigma, 2));
    }
    final peaks = velocityPeaksPerStroke(strokes);
    if (peaks != null) {
      f[QualityFeature.fluency] = peaks;
      s[QualityFeature.fluency] = math.exp(-math.max(0, peaks - style.expectedPeaksPerStroke) / 2);
    }
    final ldlj = meanLogDimensionlessJerk(strokes);
    if (ldlj != null) {
      f[QualityFeature.smoothness] = ldlj;
      s[QualityFeature.smoothness] = ((ldlj - style.ldljBad) / (style.ldljGood - style.ldljBad)).clamp(0.0, 1.0);
    }
    final cv = pressureVariation(strokes);
    if (cv != null) {
      f[QualityFeature.width] = cv;
      s[QualityFeature.width] = math.exp(-math.pow((cv - style.widthCvTarget) / style.widthCvSigma, 2));
    }

    final beauty = weightedBeauty(s, style.weights);
    final fb = <MapEntry<String, double>>[
      for (final e in s.entries)
        if (e.value < 0.5 && (style.weights[e.key] ?? 0) > 0) e,
    ]..sort((x, y) => x.value.compareTo(y.value));
    String key(String feature) => switch (feature) {
      QualityFeature.size => f[feature]! < 1 ? FeedbackKeys.writeLarger : FeedbackKeys.writeSmaller,
      QualityFeature.aspect => FeedbackKeys.aspect,
      QualityFeature.baseline => FeedbackKeys.baseline,
      QualityFeature.slant => FeedbackKeys.slant,
      QualityFeature.fluency => FeedbackKeys.fluency,
      QualityFeature.smoothness => FeedbackKeys.smoothness,
      _ => FeedbackKeys.widthRhythm,
    };
    return QualityResult(features: f, scores: s, beauty: beauty, feedbackKeys: [for (final e in fb) key(e.key)]);
  }
}

/// Weighted mean of the available feature scores.
double weightedBeauty(Map<String, double> scores, Map<String, double> weights) {
  var sw = 0.0, sum = 0.0;
  scores.forEach((k, v) {
    final w = weights[k] ?? 0;
    sw += w;
    sum += w * v;
  });
  return sw == 0 ? 0 : sum / sw;
}

/// |Δ principal axis| between attempt ink and reference skeleton, or null
/// when the reference is too round for a meaningful axis.
double? slantDifference(List<List<P2>> grid, ReferenceMask ref) {
  final refPts = ref.skeletonPoints;
  if (_anisotropy(refPts) < 0.25) return null;
  final pts = [for (final s in grid) ...resample(s, math.max(2, (pathLength(s) / 1.5).ceil()))];
  final a = principalAxisAngle(pts), r = principalAxisAngle(refPts);
  if (a == null || r == null) return null;
  var d = (a - r).abs() % math.pi;
  if (d > math.pi / 2) d = math.pi - d;
  return d;
}

/// How far [grid] leans to the right of [ref] (the shift of its top per
/// height; negative: to the left): the shear that has to be taken out for the
/// best fit, or null when none fits clearly better than standing still.
double? leanAgainst(List<List<P2>> grid, ReferenceMask ref, [GradingConfig config = const GradingConfig()]) {
  final ink = [for (final s in grid) if (s.isNotEmpty) s];
  final b = Bounds.of(ink.expand((s) => s));
  if (b == null || b.height <= 0) return null;
  final t = config.stage0.copyWith(slants: const []);
  double fit(double lean) => Stage0Verifier(config).compare([
    for (final s in ink) [for (final p in s) P2(p.x - lean * (b.centerY - p.y), p.y)],
  ], ref, t).match;
  final still = fit(0);
  var best = 0.0, top = still;
  for (var k = 1; k <= 12; k++) {
    for (final lean in [k * 0.05, -k * 0.05]) {
      final m = fit(lean);
      if (m > top) {
        top = m;
        best = lean;
      }
    }
  }
  return top - still < 0.02 ? null : best;
}

double _anisotropy(List<P2> pts) {
  if (pts.length < 3) return 0;
  final c = centroid(pts);
  var sxx = 0.0, syy = 0.0, sxy = 0.0;
  for (final p in pts) {
    final dx = p.x - c.x, dy = p.y - c.y;
    sxx += dx * dx;
    syy += dy * dy;
    sxy += dx * dy;
  }
  final tr = sxx + syy;
  final det = sxx * syy - sxy * sxy;
  final disc = math.sqrt(math.max(0, tr * tr / 4 - det));
  final l1 = tr / 2 + disc, l2 = tr / 2 - disc;
  return l1 <= 0 ? 0 : 1 - l2 / l1;
}

/// Uniformly time-resampled positions of a stroke (dt in seconds), lightly
/// smoothed; null when timestamps are missing.
List<P2>? _timeResample(GradingStroke s, double dt) {
  final p = s.points;
  if (p.length < 4) return null;
  final t0 = p.first.tMicros, t1 = p.last.tMicros;
  if (t1 <= t0) return null;
  final out = <P2>[];
  var j = 0;
  for (var t = t0.toDouble(); t <= t1; t += dt * 1e6) {
    while (j < p.length - 2 && p[j + 1].tMicros < t) {
      j++;
    }
    final a = p[j], b = p[j + 1];
    final span = (b.tMicros - a.tMicros).toDouble();
    final u = span <= 0 ? 0.0 : ((t - a.tMicros) / span).clamp(0.0, 1.0);
    out.add(P2(a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u));
  }
  if (out.length < 5) return null;
  // 5-point moving average (display-independent, removes digitiser jitter).
  return [
    for (var i = 0; i < out.length; i++)
      centroid([for (var k = math.max(0, i - 2); k <= math.min(out.length - 1, i + 2); k++) out[k]]),
  ];
}

const double _dt = 0.005;

/// Mean number of velocity peaks per stroke (NVP), counting local speed
/// maxima above 20 % of the stroke's peak speed; null without timestamps.
double? velocityPeaksPerStroke(List<GradingStroke> strokes) {
  var total = 0, n = 0;
  for (final s in strokes) {
    final pts = _timeResample(s, _dt);
    if (pts == null) continue;
    final v = [for (var i = 1; i < pts.length; i++) pts[i].distanceTo(pts[i - 1]) / _dt];
    final vmax = v.fold<double>(0, math.max);
    if (vmax <= 0) continue;
    var peaks = 0;
    for (var i = 1; i < v.length - 1; i++) {
      if (v[i] > v[i - 1] && v[i] >= v[i + 1] && v[i] > 0.2 * vmax) peaks++;
    }
    total += math.max(1, peaks);
    n++;
  }
  return n == 0 ? null : total / n;
}

/// Mean log dimensionless jerk (velocity formulation, Balasubramanian et al.):
/// LDLJ = −ln( T³ / v_peak² · ∫ |d²v/dt²|² dt ). Higher (closer to 0) is smoother.
double? meanLogDimensionlessJerk(List<GradingStroke> strokes) {
  var sum = 0.0;
  var n = 0;
  for (final s in strokes) {
    final pts = _timeResample(s, _dt);
    if (pts == null || pts.length < 6) continue;
    final v = [for (var i = 1; i < pts.length; i++) (pts[i] - pts[i - 1]) * (1 / _dt)];
    final vpeak = v.map((x) => x.length).fold<double>(0, math.max);
    if (vpeak <= 0) continue;
    var integral = 0.0;
    for (var i = 1; i < v.length - 1; i++) {
      final j = (v[i + 1] - v[i] * 2 + v[i - 1]) * (1 / (_dt * _dt));
      integral += j.dot(j) * _dt;
    }
    final duration = (pts.length - 1) * _dt;
    final dlj = math.pow(duration, 3) / (vpeak * vpeak) * integral;
    if (dlj <= 0) continue;
    sum += -math.log(dlj);
    n++;
  }
  return n == 0 ? null : sum / n;
}

/// Coefficient of variation of pressure over strokes that report varying
/// pressure; null when none does.
double? pressureVariation(List<GradingStroke> strokes) {
  final ps = <double>[
    for (final s in strokes)
      if (s.hasPressure) ...s.points.map((p) => p.pressure).whereType<double>(),
  ];
  if (ps.length < 4) return null;
  final mean = ps.reduce((a, b) => a + b) / ps.length;
  if (mean <= 0) return null;
  final varc = ps.map((p) => (p - mean) * (p - mean)).reduce((a, b) => a + b) / ps.length;
  return math.sqrt(varc) / mean;
}
