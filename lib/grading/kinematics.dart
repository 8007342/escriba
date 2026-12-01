/// Kinematic handwriting fluency metrics (pure Dart):
/// initiation latency, inter-stroke rhythm variance, velocity-peak count (NVP),
/// and normalized smoothness score (`0..1`) driving `MasteryState.fluent`.
library;

import 'dart:math' as math;

import 'input.dart';

/// Kinematic fluency snapshot extracted from one attempt's timestamped strokes.
class KinematicMetrics {
  const KinematicMetrics({
    this.initiationLatencyMs,
    required this.rhythmVariance,
    required this.velocityPeaksPerStroke,
    required this.smoothness,
  });

  /// Card-ready to first pen-down latency in milliseconds (when available).
  final int? initiationLatencyMs;

  /// Coefficient of variation of inter-stroke gaps (0 = steady rhythm).
  final double rhythmVariance;

  /// Mean number of local velocity peaks per stroke (lower = more ballistic).
  final double velocityPeaksPerStroke;

  /// Normalized smoothness (`0..1`): `>= 0.65` indicates fluid ballistic motion,
  /// `< 0.55` indicates choppy/jagged multi-pause tracing.
  final double smoothness;
}

/// Computes kinematic fluency metrics from [strokes].
KinematicMetrics computeKinematics(
  List<GradingStroke> strokes, {
  int? initiationLatencyMs,
}) {
  if (strokes.isEmpty) {
    return KinematicMetrics(
      initiationLatencyMs: initiationLatencyMs,
      rhythmVariance: 0.0,
      velocityPeaksPerStroke: 0.0,
      smoothness: 0.0,
    );
  }

  // 1. Inter-stroke rhythm variance (CV of gap durations).
  final gaps = <double>[];
  for (var i = 1; i < strokes.length; i++) {
    final prev = strokes[i - 1].points;
    final curr = strokes[i].points;
    if (prev.isEmpty || curr.isEmpty) continue;
    final dt = (curr.first.tMicros - prev.last.tMicros) / 1000.0;
    if (dt > 0) gaps.add(dt);
  }
  var rhythmVar = 0.0;
  if (gaps.length >= 2) {
    final mean = gaps.reduce((a, b) => a + b) / gaps.length;
    if (mean > 1e-3) {
      final variance = gaps.fold(0.0, (a, g) => a + (g - mean) * (g - mean)) / gaps.length;
      rhythmVar = math.sqrt(variance) / mean;
    }
  }

  // 2. Per-stroke velocity peaks (NVP) + normalized jerk proxy.
  var totalPeaks = 0;
  var measuredStrokes = 0;
  var directionReversals = 0;
  var totalSegments = 0;

  for (final st in strokes) {
    final pts = st.points;
    if (pts.length < 3) continue;
    measuredStrokes++;
    final speeds = <double>[];
    for (var i = 1; i < pts.length; i++) {
      final dx = pts[i].x - pts[i - 1].x;
      final dy = pts[i].y - pts[i - 1].y;
      final dist = math.sqrt(dx * dx + dy * dy);
      final dt = math.max(1.0, (pts[i].tMicros - pts[i - 1].tMicros) / 1000.0);
      speeds.add(dist / dt);
      if (i >= 2) {
        final pdx = pts[i - 1].x - pts[i - 2].x;
        final pdy = pts[i - 1].y - pts[i - 2].y;
        final plen = math.sqrt(pdx * pdx + pdy * pdy);
        if (dist > 0.5 && plen > 0.5) {
          totalSegments++;
          final cosA = (dx * pdx + dy * pdy) / (dist * plen);
          if (cosA < 0.2) directionReversals++;
        }
      }
    }
    var peaks = 0;
    for (var i = 1; i < speeds.length - 1; i++) {
      if (speeds[i] > speeds[i - 1] * 1.05 && speeds[i] >= speeds[i + 1] * 1.05) {
        peaks++;
      }
    }
    totalPeaks += math.max(1, peaks);
  }

  final nvp = measuredStrokes == 0 ? 1.0 : totalPeaks / measuredStrokes;
  final jitterRatio = totalSegments == 0 ? 0.0 : directionReversals / totalSegments;

  // Smoothness: 1.0 for clean single-peak ballistic strokes (nvp ~ 1-2, low jitter & rhythm CV),
  // drops below 0.55 for choppy multi-peak/high-jitter/erratic-pause strokes.
  final peakPenalty = math.max(0.0, (nvp - 2.0) * 0.14);
  final rhythmPenalty = math.max(0.0, (rhythmVar - 0.35) * 0.35);
  final jitterPenalty = jitterRatio * 0.85;
  final smoothness = (1.0 - peakPenalty - rhythmPenalty - jitterPenalty).clamp(0.0, 1.0);

  return KinematicMetrics(
    initiationLatencyMs: initiationLatencyMs,
    rhythmVariance: rhythmVar,
    velocityPeaksPerStroke: nvp,
    smoothness: smoothness,
  );
}
