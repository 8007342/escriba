// Display-only filtering: the 1€ filter and speed-simulated pressure.
//
// Raw samples are always what is stored and graded; these functions only
// shape what is drawn (docs/research/stylus-and-grading.md §3.1).
// Pure Dart.

import 'dart:math' as math;

import '../model.dart';

/// A point as drawn: smoothed position, real or simulated pressure.
class InkPoint {
  const InkPoint(this.x, this.y, this.tMicros, this.pressure, [this.tilt = 0]);

  final double x;
  final double y;
  final int tMicros;

  /// 0..1, always present (simulated when the device has none).
  final double pressure;

  /// Radians away from upright (0 when the device does not say).
  final double tilt;

  @override
  String toString() => 'InkPoint($x, $y, t=$tMicros, p=$pressure)';
}

/// The 1€ filter (Casiez, Roussel, Vogel, CHI 2012): an adaptive low-pass
/// with little jitter at low speed and little lag at high speed.
class OneEuroFilter {
  OneEuroFilter({this.minCutoff = 2.5, this.beta = 0.05, this.dCutoff = 1.0});

  /// Hz. Lower = smoother when slow.
  final double minCutoff;

  /// Speed coefficient. Higher = less lag when fast.
  final double beta;
  final double dCutoff;

  double? _x;
  double _dx = 0;
  double? _t;

  static double _alpha(double cutoff, double dt) {
    final tau = 1 / (2 * math.pi * cutoff);
    return 1 / (1 + tau / dt);
  }

  void reset() {
    _x = null;
    _dx = 0;
    _t = null;
  }

  /// Filters [x] observed at [tSeconds].
  double filter(double x, double tSeconds) {
    final px = _x, pt = _t;
    if (px == null || pt == null) {
      _x = x;
      _t = tSeconds;
      return x;
    }
    final dt = math.max(tSeconds - pt, 1e-4);
    final dx = (x - px) / dt;
    _dx = _dx + _alpha(dCutoff, dt) * (dx - _dx);
    final cutoff = minCutoff + beta * _dx.abs();
    final v = px + _alpha(cutoff, dt) * (x - px);
    _x = v;
    _t = tSeconds;
    return v;
  }
}

/// Pressure from speed for devices without pressure: slower is heavier,
/// like ink flowing from a pen. Speed in px/s; [maxSpeed] maps to
/// [minPressure]. Smoothed with an EMA of factor [smoothing] (0 = none).
List<double> simulatedPressure(
  List<InkSample> samples, {
  double maxSpeed = 1500,
  double minPressure = 0.15,
  double smoothing = 0.6,
}) {
  final out = List<double>.filled(samples.length, 0.5);
  var p = 0.5;
  for (var i = 1; i < samples.length; i++) {
    final a = samples[i - 1], b = samples[i];
    final dt = (b.tMicros - a.tMicros) / 1e6;
    if (dt <= 0) {
      out[i] = p;
      continue;
    }
    final v = math.sqrt(math.pow(b.x - a.x, 2) + math.pow(b.y - a.y, 2)) / dt;
    final target = (1 - v / maxSpeed).clamp(minPressure, 1.0);
    p = smoothing * p + (1 - smoothing) * target;
    out[i] = p;
  }
  if (samples.length > 1) out[0] = out[1];
  return out;
}

/// Turns raw samples into points to draw: 1€-smoothed positions (when
/// [smooth]) and real pressure, or speed-simulated pressure when the
/// stroke has none.
List<InkPoint> displayPoints(
  List<InkSample> samples, {
  bool smooth = true,
  double minCutoff = 2.5,
  double beta = 0.05,
}) {
  if (samples.isEmpty) return const [];
  final hasPressure = samples.every((s) => s.pressure != null);
  final sim = hasPressure ? null : simulatedPressure(samples);
  final fx = OneEuroFilter(minCutoff: minCutoff, beta: beta);
  final fy = OneEuroFilter(minCutoff: minCutoff, beta: beta);
  final t0 = samples.first.tMicros;
  final n = samples.length;
  return [
    for (var i = 0; i < samples.length; i++)
      () {
        final s = samples[i];
        final t = (s.tMicros - t0) / 1e6;
        return InkPoint(
          // The last point snaps to the raw position so the drawn stroke
          // ends where the pen lifted.
          smooth && (i < n - 1 || n == 1) ? fx.filter(s.x, t) : s.x,
          smooth && (i < n - 1 || n == 1) ? fy.filter(s.y, t) : s.y,
          s.tMicros,
          hasPressure ? s.pressure! : sim![i],
          s.tilt ?? 0,
        );
      }(),
  ];
}
