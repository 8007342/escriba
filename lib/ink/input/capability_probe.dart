// Measures what the input device actually delivers, per attempt.
//
// Capabilities are measured, never assumed: constant pressure must not be
// presented as expressive input (docs/research/stylus-and-grading.md §2.2).
// Pure Dart.

import 'dart:math' as math;

import '../model.dart';

abstract final class CapabilityProbe {
  /// Pressure ranges below this count as "does not vary".
  static const pressureEpsilon = 0.02;

  /// Builds a capability snapshot from recorded strokes.
  ///
  /// [hoverSeen] reports pen hover observed outside the strokes' own
  /// `hoverBefore` lists. The remaining fields are copied into the result.
  static DeviceCaps measure(
    Iterable<InkStroke> strokes, {
    bool hoverSeen = false,
    double devicePixelRatio = 1,
    double surfaceWidth = 0,
    double surfaceHeight = 0,
    String userAgent = '',
    String renderer = '',
  }) {
    final list = strokes.toList();
    final rate = estimateSampleRateHz(list.map((s) => s.samples));
    var hasPressure = false, varies = false, hasTilt = false, hover = hoverSeen;
    for (final s in list) {
      if (s.hoverBefore.isNotEmpty) hover = true;
      if (pressureVaries(s.samples)) varies = true;
      for (final p in s.samples) {
        if (p.pressure != null) hasPressure = true;
        if ((p.tilt != null && p.tilt != 0) || p.azimuth != null) hasTilt = true;
      }
    }
    return DeviceCaps(
      sampleRateHz: rate,
      hasPressure: hasPressure,
      pressureVaries: varies,
      hasTilt: hasTilt,
      hasHover: hover,
      // Inferred: more samples than a 60 Hz frame can carry one-per-frame
      // means the platform delivered coalesced samples.
      hasCoalesced: rate > 75,
      devicePixelRatio: devicePixelRatio,
      surfaceWidth: surfaceWidth,
      surfaceHeight: surfaceHeight,
      userAgent: userAgent,
      renderer: renderer,
    );
  }

  /// Estimates the sample rate from the median positive interval between
  /// consecutive samples of each run. Returns 0 with fewer than 3 intervals.
  static double estimateSampleRateHz(Iterable<List<InkSample>> runs) {
    final dts = <int>[];
    for (final run in runs) {
      for (var i = 1; i < run.length; i++) {
        final dt = run[i].tMicros - run[i - 1].tMicros;
        if (dt > 0) dts.add(dt);
      }
    }
    if (dts.length < 3) return 0;
    dts.sort();
    final mid = dts.length ~/ 2;
    final median = dts.length.isOdd ? dts[mid].toDouble() : (dts[mid - 1] + dts[mid]) / 2;
    return 1e6 / median;
  }

  /// Whether the pressure over [samples] spans at least [pressureEpsilon].
  static bool pressureVaries(List<InkSample> samples) {
    double lo = double.infinity, hi = double.negativeInfinity;
    for (final s in samples) {
      final p = s.pressure;
      if (p == null) continue;
      lo = math.min(lo, p);
      hi = math.max(hi, p);
    }
    return hi - lo >= pressureEpsilon;
  }
}
