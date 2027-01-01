import 'dart:math' as math;

import 'assessment.dart';
import 'config.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'ref_strokes.dart';

/// Stroke count, order and direction matcher (design D5).
///
/// Each learner stroke is assigned to a reference stroke by a Hungarian
/// assignment over DTW costs (min of forward and reversed). Inversions in
/// the assignment give order errors; strokes whose reversed comparison fits
/// clearly better give direction errors. Each assigned pair is also checked
/// with a port of hanzi-writer's `strokeMatches`.
class StrokeOrderMatcher {
  const StrokeOrderMatcher([this.t = const StrokeOrderThresholds()]);

  final StrokeOrderThresholds t;

  StrokeOrderResult match(List<GradingStroke> strokes, GradingFrame frame, RefGlyph ref) {
    final learner = toRefBox(strokes, frame, ref);
    final n = ref.strokes.length, m = learner.length;
    final refPts = [for (final s in ref.strokes) resample(s.median, t.resamplePoints)];
    final lPts = [for (final s in learner) resample(s, t.resamplePoints)];
    final fwd = List.generate(m, (_) => List<double>.filled(n, 0));
    final rev = List.generate(m, (_) => List<double>.filled(n, 0));
    final cost = List.generate(m, (_) => List<double>.filled(n, 0));
    for (var i = 0; i < m; i++) {
      final reversed = lPts[i].reversed.toList();
      for (var j = 0; j < n; j++) {
        fwd[i][j] = dtw(lPts[i], refPts[j], band: t.dtwBand);
        rev[i][j] = dtw(reversed, refPts[j], band: t.dtwBand);
        cost[i][j] = math.min(fwd[i][j], rev[i][j]);
      }
    }
    final assignment = m == 0 || n == 0 ? List<int>.filled(m, -1) : hungarian(cost);

    // Direction and per-stroke acceptance.
    final directionErrors = <int>[];
    final matches = <StrokeMatch?>[];
    for (var i = 0; i < m; i++) {
      final j = assignment[i];
      if (j < 0) {
        matches.add(null);
        continue;
      }
      final r = ref.strokes[j];
      if (r.length > 0.05 && rev[i][j] < fwd[i][j] * t.reversedRatio) directionErrors.add(i);
      matches.add(strokeMatches(learner[i], r.median, t));
    }

    // Order against the closest accepted order.
    final seqIdx = [for (var i = 0; i < m; i++) if (assignment[i] >= 0) i];
    final seq = [for (final i in seqIdx) assignment[i]];
    var bestErrors = <int>[];
    var bestInv = -1;
    var bestOrder = 0;
    ({int stroke, int number})? late;
    final orders = ref.allOrders;
    for (var o = 0; o < orders.length; o++) {
      final rank = {for (var k = 0; k < orders[o].length; k++) orders[o][k]: k};
      final assigned = seq.toSet();
      final expected = orders[o].where(assigned.contains).toList();
      final errs = <int>[
        for (var k = 0; k < seq.length; k++)
          if (seq[k] != expected[k]) seqIdx[k],
      ];
      var inv = 0;
      for (var a = 0; a < seq.length; a++) {
        for (var b = a + 1; b < seq.length; b++) {
          if (rank[seq[a]]! > rank[seq[b]]!) inv++;
        }
      }
      if (bestInv < 0 || inv < bestInv || (inv == bestInv && errs.length < bestErrors.length)) {
        bestInv = inv;
        bestErrors = errs;
        bestOrder = o;
        final first = [for (var k = 0; k < seq.length; k++) k].where((k) => seq[k] != expected[k]).firstOrNull;
        late = first == null
            ? null
            : (stroke: seqIdx[seq.indexOf(expected[first])], number: rank[expected[first]]! + 1);
      }
    }

    final mergeable = ref.strokes.where((s) => s.mayMerge).length;
    final countOk = m == n || (m < n && n - m <= mergeable);
    return StrokeOrderResult(
      expectedCount: n,
      actualCount: m,
      countOk: countOk,
      assignment: assignment,
      orderErrors: bestErrors,
      directionErrors: directionErrors,
      strokeMatches: matches,
      inversions: math.max(0, bestInv),
      matchedOrder: bestOrder,
      late: late,
    );
  }

  /// Feedback keys for an order result (count, order, direction).
  static List<String> feedbackFor(StrokeOrderResult r) => [
    if (!r.countOk) FeedbackKeys.strokeCount,
    if (r.orderErrors.isNotEmpty) FeedbackKeys.strokeOrder,
    if (r.directionErrors.isNotEmpty) FeedbackKeys.strokeDirection,
  ];

  /// Maps learner strokes into the reference's 0..1 box: first the lesson
  /// box (uniform scale), then a bounding-box fit onto the reference medians
  /// so that size and placement (graded elsewhere) do not disturb matching.
  List<List<P2>> toRefBox(List<GradingStroke> strokes, GradingFrame frame, RefGlyph ref) {
    final b = frame.box;
    final s = math.max(b.width, b.height);
    final boxed = [
      for (final st in strokes)
        if (st.points.isNotEmpty) [for (final p in st.points) P2((p.x - b.centerX) / s + 0.5, (p.y - b.centerY) / s + 0.5)],
    ];
    final from = Bounds.of(boxed.expand((x) => x));
    final to = Bounds.of(ref.strokes.expand((x) => x.median));
    if (from == null || to == null) return boxed;
    return fitBounds(boxed, from, to);
  }
}

// ---------------------------------------------------------------------------
// Port of hanzi-writer's stroke matcher (src/strokeMatches.ts and
// src/geometry.ts), MIT License, Copyright (c) 2014 David Chanin.
// https://github.com/chanind/hanzi-writer
// Distances are rescaled from the 1024² MMAH space to the 0..1 box; the
// average distance is measured to the median polyline rather than to its
// vertices (the ported data is resampled, so the two agree closely).
// ---------------------------------------------------------------------------

const List<double> _shapeFitRotations = [math.pi / 16, math.pi / 32, 0, -math.pi / 32, -math.pi / 16];

/// hanzi-writer's per-stroke acceptance test for [points] against a
/// reference [median], both in the 0..1 box.
StrokeMatch strokeMatches(List<P2> points, List<P2> median, StrokeOrderThresholds t) {
  final pts = _stripDuplicates(points);
  final avgDist = pts.isEmpty
      ? double.infinity
      : pts.map((p) => _distanceToPolyline(p, median)).reduce((a, b) => a + b) / pts.length;
  if (pts.length < 2 || avgDist > t.avgDist * t.leniency) {
    return StrokeMatch(
      isMatch: false,
      avgDistance: avgDist,
      startEndOk: false,
      directionOk: false,
      shapeOk: false,
      lengthOk: false,
      frechet: double.infinity,
    );
  }
  final startEnd =
      median.first.distanceTo(pts.first) <= t.startEndDist * t.leniency &&
      median.last.distanceTo(pts.last) <= t.startEndDist * t.leniency;
  final direction = _directionMatches(pts, median, t.cosine);
  final fr = _shapeFit(pts, median);
  final shape = fr <= t.frechet * t.leniency;
  final lengthOk = t.leniency * (pathLength(pts) + t.lengthPad) / (pathLength(median) + t.lengthPad) >= t.minLengthRatio;
  return StrokeMatch(
    isMatch: startEnd && direction && shape && lengthOk,
    avgDistance: avgDist,
    startEndOk: startEnd,
    directionOk: direction,
    shapeOk: shape,
    lengthOk: lengthOk,
    frechet: fr,
  );
}

List<P2> _stripDuplicates(List<P2> pts) {
  final out = <P2>[];
  for (final p in pts) {
    if (out.isEmpty || out.last != p) out.add(p);
  }
  return out;
}

double _distanceToPolyline(P2 p, List<P2> line) {
  if (line.length == 1) return p.distanceTo(line.first);
  var best = double.infinity;
  for (var i = 1; i < line.length; i++) {
    final a = line[i - 1], b = line[i];
    final ab = b - a;
    final l2 = ab.dot(ab);
    final tt = l2 == 0 ? 0.0 : ((p - a).dot(ab) / l2).clamp(0.0, 1.0);
    final d = p.distanceTo(a + ab * tt);
    if (d < best) best = d;
  }
  return best;
}

List<P2> _edgeVectors(List<P2> pts) => [for (var i = 1; i < pts.length; i++) pts[i] - pts[i - 1]];

double _cosine(P2 a, P2 b) {
  final l = a.length * b.length;
  return l == 0 ? 0 : a.dot(b) / l;
}

bool _directionMatches(List<P2> pts, List<P2> median, double threshold) {
  final edges = _edgeVectors(pts);
  final strokeVectors = _edgeVectors(median);
  if (edges.isEmpty || strokeVectors.isEmpty) return false;
  var sum = 0.0;
  for (final e in edges) {
    var best = -1.0;
    for (final s in strokeVectors) {
      best = math.max(best, _cosine(s, e));
    }
    sum += best;
  }
  return sum / edges.length > threshold;
}

/// hanzi-writer `normalizeCurve`: resample to 30 points, centre on the mean,
/// scale by the RMS distance of the two end points, subdivide.
List<P2> _normalizeCurve(List<P2> curve) {
  final outlined = resample(curve, 30);
  final mean = centroid(outlined);
  final tr = [for (final p in outlined) p - mean];
  final scale = math.sqrt((tr.first.dot(tr.first) + tr.last.dot(tr.last)) / 2);
  final k = scale > 1e-9 ? 1 / scale : 1.0;
  return resample([for (final p in tr) p * k], 60);
}

double _shapeFit(List<P2> a, List<P2> b) {
  final na = _normalizeCurve(a), nb = _normalizeCurve(b);
  var best = double.infinity;
  for (final theta in _shapeFitRotations) {
    final d = frechet(na, [for (final p in nb) p.rotate(theta)]);
    if (d < best) best = d;
  }
  return best;
}
