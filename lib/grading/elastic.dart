/// Elastic matching of a letter against letters real people wrote
/// (openspec change `nf-latin-letters`, D3). Pure Dart: no model, no
/// runtime.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry/geometry.dart';

/// The numbers of the elastic judge. Chosen by `tool/uji/limits.dart` on the
/// writers of the templates, each judged without their own letters.
abstract final class ElasticConfig {
  /// Points a letter is resampled to.
  static const points = 40;

  /// How far the matching may run ahead on one side, in points.
  static const band = 8;

  /// Cost of two points moving in opposite directions, beside their distance.
  static const direction = 0.25;

  /// The asked letter may be this much farther than the nearest letter.
  static const ratio = 1.2;

  /// …and no farther than this: beyond it the ink is no letter at all.
  static const absolute = 0.2;
}

/// An ink prepared for matching: x, y and the direction of movement of each
/// point, one after the other.
typedef ElasticInk = Float64List;

/// [strokes] joined in the order written, centred and fitted into a box of
/// side 1, at [ElasticConfig.points] points equally far apart (null: no
/// ink). The box takes half of the letter's proportions away: a narrow n and
/// a wide one are the same letter, an l and a loop are not.
ElasticInk? prepareElastic(List<List<P2>> strokes) {
  const n = ElasticConfig.points;
  final all = [for (final s in strokes) ...s];
  final b = Bounds.of(all);
  if (b == null) return null;
  final m = math.max(b.width, b.height);
  if (m <= 0) return null;
  double scale(double side) => side > 0.15 * m ? 1 / math.sqrt(side * m) : 1 / m;
  final sx = scale(b.width), sy = scale(b.height);
  final pts = resample([for (final p in all) P2((p.x - b.centerX) * sx, (p.y - b.centerY) * sy)], n);
  return withDirections(n, (i) => pts[i].x, (i) => pts[i].y);
}

/// Points from [x] and [y], with the direction of movement worked out.
ElasticInk withDirections(int n, double Function(int) x, double Function(int) y) {
  final out = Float64List(n * 4);
  for (var i = 0; i < n; i++) {
    final a = math.max(0, i - 1), b = math.min(n - 1, i + 1);
    final dx = x(b) - x(a), dy = y(b) - y(a);
    final d = math.sqrt(dx * dx + dy * dy);
    out[i * 4] = x(i);
    out[i * 4 + 1] = y(i);
    out[i * 4 + 2] = d < 1e-9 ? 0 : dx / d;
    out[i * 4 + 3] = d < 1e-9 ? 0 : dy / d;
  }
  return out;
}

final _prev = Float64List(ElasticConfig.points + 1), _cur = Float64List(ElasticConfig.points + 1);

/// Dynamic time warping of [a] and the points of [b] from [at], per point;
/// infinite as soon as it cannot come under [limit].
double elasticDistance(ElasticInk a, Float64List b, {int at = 0, double limit = double.infinity}) {
  const n = ElasticConfig.points, band = ElasticConfig.band;
  final stop = limit * n;
  var prev = _prev, cur = _cur;
  prev.fillRange(0, n + 1, double.infinity);
  prev[0] = 0;
  for (var i = 1; i <= n; i++) {
    final lo = math.max(1, i - band), hi = math.min(n, i + band);
    cur[lo - 1] = double.infinity;
    final ax = a[i * 4 - 4], ay = a[i * 4 - 3], au = a[i * 4 - 2], av = a[i * 4 - 1];
    var least = double.infinity;
    var left = double.infinity;
    var q = at + (lo - 1) * 4;
    for (var j = lo; j <= hi; j++, q += 4) {
      final dx = ax - b[q], dy = ay - b[q + 1];
      final cost = math.sqrt(dx * dx + dy * dy) + ElasticConfig.direction * (1 - au * b[q + 2] - av * b[q + 3]);
      var best = prev[j - 1];
      if (prev[j] < best) best = prev[j];
      if (left < best) best = left;
      left = cur[j] = cost + best;
      if (left < least) least = left;
    }
    if (hi < n) cur[hi + 1] = double.infinity;
    if (least > stop) return double.infinity;
    final t = prev;
    prev = cur;
    cur = t;
  }
  return prev[n] > stop ? double.infinity : prev[n] / n;
}
