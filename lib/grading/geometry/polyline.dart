import 'dart:math' as math;

import 'point.dart';

/// Total length of a polyline.
double pathLength(List<P2> pts) {
  var l = 0.0;
  for (var i = 1; i < pts.length; i++) {
    l += pts[i].distanceTo(pts[i - 1]);
  }
  return l;
}

/// Resamples [pts] to exactly [n] points spaced equally along the path
/// ($1-recogniser style). A single point (or zero-length path) is repeated.
List<P2> resample(List<P2> pts, int n) {
  assert(n >= 2);
  if (pts.isEmpty) return const [];
  final total = pathLength(pts);
  if (pts.length == 1 || total == 0) return List.filled(n, pts.first);
  final interval = total / (n - 1);
  final out = <P2>[pts.first];
  var acc = 0.0;
  var prev = pts.first;
  var i = 1;
  while (i < pts.length) {
    final cur = pts[i];
    final d = prev.distanceTo(cur);
    if (d > 0 && acc + d >= interval) {
      final t = (interval - acc) / d;
      final q = P2(prev.x + t * (cur.x - prev.x), prev.y + t * (cur.y - prev.y));
      out.add(q);
      prev = q;
      acc = 0;
      if (out.length == n - 1) break;
    } else {
      acc += d;
      prev = cur;
      i++;
    }
  }
  while (out.length < n) {
    out.add(pts.last);
  }
  out[n - 1] = pts.last;
  return out;
}

/// Centroid of a point set.
P2 centroid(Iterable<P2> pts) {
  var sx = 0.0, sy = 0.0;
  var n = 0;
  for (final p in pts) {
    sx += p.x;
    sy += p.y;
    n++;
  }
  return n == 0 ? const P2(0, 0) : P2(sx / n, sy / n);
}

/// Shape-frame normalisation: centroid to the origin, scaled so the RMS
/// radius is 1. Applied jointly to every stroke of a glyph.
List<List<P2>> normalizeShape(List<List<P2>> strokes) {
  final all = strokes.expand((s) => s).toList();
  if (all.isEmpty) return strokes;
  final c = centroid(all);
  var ss = 0.0;
  for (final p in all) {
    final d = p - c;
    ss += d.dot(d);
  }
  final rms = math.sqrt(ss / all.length);
  final k = rms > 1e-9 ? 1 / rms : 1.0;
  return [
    for (final s in strokes) [for (final p in s) (p - c) * k],
  ];
}

/// Maps every stroke from [from] bounds into [to] bounds with a uniform scale
/// (by the larger side) and centres it — "bounding-box" shape frame.
List<List<P2>> fitBounds(List<List<P2>> strokes, Bounds from, Bounds to) {
  final sFrom = math.max(from.width, from.height);
  final sTo = math.max(to.width, to.height);
  final k = sFrom > 1e-9 ? sTo / sFrom : 1.0;
  return [
    for (final s in strokes)
      [
        for (final p in s) P2(to.centerX + (p.x - from.centerX) * k, to.centerY + (p.y - from.centerY) * k),
      ],
  ];
}

/// Angle (radians, in (-π/2, π/2]) of the principal axis of a point set,
/// measured from the +x axis (y down). Returns null for < 2 distinct points.
double? principalAxisAngle(List<P2> pts) {
  if (pts.length < 2) return null;
  final c = centroid(pts);
  var sxx = 0.0, syy = 0.0, sxy = 0.0;
  for (final p in pts) {
    final dx = p.x - c.x, dy = p.y - c.y;
    sxx += dx * dx;
    syy += dy * dy;
    sxy += dx * dy;
  }
  if (sxx + syy < 1e-12) return null;
  return 0.5 * math.atan2(2 * sxy, sxx - syy);
}

/// A 3-point moving average (ends kept), to take the pixel steps out of a
/// traced skeleton.
List<P2> smoothPolyline(List<P2> pts, {int passes = 2}) {
  var cur = pts;
  for (var k = 0; k < passes && cur.length > 2; k++) {
    cur = [
      cur.first,
      for (var i = 1; i < cur.length - 1; i++) (cur[i - 1] + cur[i] * 2 + cur[i + 1]) * 0.25,
      cur.last,
    ];
  }
  return cur;
}
