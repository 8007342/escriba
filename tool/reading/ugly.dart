/// Ugly writing made of tidy writing (`r3-reading` D3): letters of wandering
/// size on a wandering line, crushed, leaning, shaking, with round corners,
/// and run together without lifting the pen.
library;

import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';

/// [ink] written carelessly; [amount] 0 leaves it alone, 1 is untidy, 2 is
/// what its writer may fail to read. [unit] is the size of the letters.
List<GradingStroke> ugly(List<GradingStroke> ink, double unit, double amount, math.Random r, {bool rtl = false}) {
  if (amount == 0 || ink.isEmpty) return ink;
  double u(double a) => (r.nextDouble() * 2 - 1) * a * amount;
  final all = Bounds.of([for (final s in ink) for (final p in s.points) P2(p.x, p.y)])!;
  double wave() => (1.1 + r.nextDouble()) * unit;
  final waves = [for (var i = 0; i < 6; i++) (2 * math.pi / wave(), r.nextDouble() * 6.28)];
  double sin(int k, double x) => math.sin(x * waves[k].$1 + waves[k].$2);
  final size = .13 * amount, drop = .07 * amount * unit, squeeze = .07 * amount * unit, lean = u(.17), sway = .07 * amount;
  final wide = math.exp(u(.14)), climb = u(.05), shake = .01 * amount * unit;
  final q1 = 6.28 / ((.14 + .1 * r.nextDouble()) * unit), q2 = 6.28 / ((.14 + .1 * r.nextDouble()) * unit);
  P2 move(P2 p) {
    final x = p.x - all.minX, y = p.y - all.maxY;
    final k = math.exp(size * sin(0, x)), l = lean + sway * sin(1, x);
    final h = y * k + drop * sin(2, x) + shake * math.sin(x * q1 + y * q2) + climb * x;
    return P2(all.minX + x * wide + squeeze * sin(3, x) - l * y + shake * math.sin(y * q1 - x * q2), all.maxY + h);
  }

  List<P2> rounded(List<P2> s) {
    if (s.length < 3 || pathLength(s) < .2 * unit) return s;
    var out = resample(s, math.max(8, (pathLength(s) / (.045 * unit)).round()));
    for (var t = 0; t < (1.5 * amount).round(); t++) {
      out = [out.first, for (var i = 1; i < out.length - 1; i++) (out[i - 1] + out[i] * 2 + out[i + 1]) * .25, out.last];
    }
    return out;
  }

  final lines = [
    for (final s in ink) if (s.points.isNotEmpty) [for (final p in rounded([for (final p in s.points) P2(p.x, p.y)])) move(p)],
  ];
  final out = <List<P2>>[];
  for (final s in lines) {
    final last = out.lastOrNull;
    final long = pathLength(s) > .25 * unit && last != null && pathLength(last) > .25 * unit;
    if (long && (s.first.distanceTo(last.last)) < .45 * unit && r.nextDouble() < .3 * amount) {
      out.last = [...last, for (var t = 1; t < 5; t++) last.last + (s.first - last.last) * (t / 5), ...s];
    } else {
      out.add(s);
    }
  }
  var t = 0;
  return [for (final s in out) GradingStroke([for (final p in s) GPoint(p.x, p.y, tMicros: t += 8000)])];
}

/// [ink] given up before its end: the last [share] of the way is missing.
List<GradingStroke> cutShort(List<GradingStroke> ink, double share) {
  final full = ink.fold(0.0, (a, s) => a + pathLength([for (final p in s.points) P2(p.x, p.y)]));
  var left = full * (1 - share);
  final out = <GradingStroke>[];
  for (final s in ink) {
    final pts = <GPoint>[];
    for (final p in s.points) {
      if (pts.isNotEmpty) left -= P2(p.x, p.y).distanceTo(P2(pts.last.x, pts.last.y));
      if (left <= 0) break;
      pts.add(p);
    }
    if (pts.length > 1) out.add(GradingStroke(pts));
    if (left <= 0) break;
  }
  return out;
}

/// Lines to and fro over the place of [ink].
List<GradingStroke> scrawl(List<GradingStroke> ink, math.Random r) {
  final b = Bounds.of([for (final s in ink) for (final p in s.points) P2(p.x, p.y)])!;
  P2 at() => P2(b.minX + r.nextDouble() * b.width, b.minY + r.nextDouble() * b.height);
  final pts = [for (var i = 0; i < 8; i++) at()];
  var t = 0;
  return [
    GradingStroke([
      for (var i = 1; i < pts.length; i++)
        for (var k = 0; k < 10; k++) () {
          final p = pts[i - 1] + (pts[i] - pts[i - 1]) * (k / 10);
          return GPoint(p.x, p.y, tMicros: t += 8000);
        }(),
    ]),
  ];
}
