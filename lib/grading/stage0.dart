import 'dart:math' as math;

import 'assessment.dart';
import 'config.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'reference_mask.dart';

/// Shape comparison of one attempt against one reference (shape frame).
class ShapeComparison {
  const ShapeComparison({
    required this.shape,
    required this.coverage,
    required this.extraInk,
    required this.iou,
    required this.chamfer,
    required this.dotsMatch,
    required this.match,
  });

  final double shape;
  final double coverage;
  final double extraInk;
  final double iou;
  final double chamfer;
  final bool dotsMatch;
  final double match;
}

/// Stage-0 legibility verifier (design D4): compare the attempt with the
/// style-font reference rendered into the same lesson frame, then make sure
/// it beats every confusable by a margin.
class Stage0Verifier {
  const Stage0Verifier([this.config = const GradingConfig()]);

  final GradingConfig config;

  /// Assesses [strokes] (canvas coordinates in [frame]) against [target].
  ///
  /// [confusables] are references rendered in the same frame and style.
  /// [script] selects per-script thresholds from the config.
  Assessment assess(
    List<GradingStroke> strokes,
    GradingFrame frame,
    ReferenceMask target,
    List<ReferenceMask> confusables, {
    String? script,
  }) {
    final t = config.stage0For(script);
    final mapping = GridMapping(frame);
    final grid = mapping.strokes(strokes).where((s) => s.isNotEmpty).toList();
    final inkLength = grid.fold<double>(0, (s, st) => s + pathLength(st));
    if (grid.isEmpty || inkLength < t.minInkLength || target.isEmpty) {
      return const Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [FeedbackKeys.tooLittleInk]);
    }

    final cmpT = compare(grid, target, t);
    final placement = _placement(grid, target);

    // Confusables.
    final matches = <String, double>{};
    ReferenceMask? winner;
    var winnerMatch = -1.0;
    for (final c in confusables) {
      if (c.isEmpty || c.glyph == target.glyph) continue;
      if (_indistinct(target, c, t)) continue;
      final m = compare(grid, c, t).match;
      matches[c.glyph] = m;
      if (m > winnerMatch) {
        winnerMatch = m;
        winner = c;
      }
    }

    final passes = cmpT.match >= t.matchThreshold && cmpT.coverage >= t.minCoverage && cmpT.extraInk <= t.maxExtraInk;
    final beatsConfusables = winner == null || cmpT.match >= winnerMatch + t.confusableMargin;
    final legible = passes && beatsConfusables;

    final feedback = <String>[];
    String? confusedWith;
    if (!beatsConfusables && winnerMatch >= cmpT.match - t.confusableMargin && winnerMatch >= t.matchThreshold * 0.8) {
      confusedWith = winner.glyph;
      feedback.add(FeedbackKeys.confusable);
      if (winner.dots != target.dots) feedback.add(FeedbackKeys.confusableDots);
    }
    if (!passes) {
      if (cmpT.extraInk > t.scribbleExtraInk && cmpT.coverage >= t.minCoverage) {
        feedback.add(FeedbackKeys.scribble);
      } else {
        if (cmpT.coverage < t.minCoverage) feedback.add(FeedbackKeys.missingParts);
        if (cmpT.extraInk > t.maxExtraInk) feedback.add(FeedbackKeys.extraInk);
        if (cmpT.match < t.matchThreshold) feedback.add(FeedbackKeys.shape);
      }
    }
    if (legible) feedback.addAll(placement.feedback);

    return Assessment(
      legible: legible,
      scores: Stage0Scores(
        shape: cmpT.shape,
        proportion: placement.proportion,
        position: placement.position,
        coverage: cmpT.coverage,
        extraInk: cmpT.extraInk,
        iou: cmpT.iou,
        match: cmpT.match,
      ),
      feedbackKeys: feedback.take(config.maxFeedback).toList(),
      confusedWith: confusedWith,
      confusableMatches: matches,
    );
  }

  /// Shape-frame comparison: the attempt's centreline is fitted (uniform
  /// scale, centred) onto the reference skeleton's bounds, so size and
  /// placement do not affect the shape score.
  ShapeComparison compare(List<List<P2>> grid, ReferenceMask ref, Stage0Thresholds t) {
    final aBounds = Bounds.of(grid.expand((s) => s));
    final rBounds = ref.skeletonBounds;
    if (aBounds == null || rBounds == null) {
      return const ShapeComparison(
        shape: 0,
        coverage: 0,
        extraInk: 1,
        iou: 0,
        chamfer: double.infinity,
        dotsMatch: false,
        match: 0,
      );
    }
    // Skeleton bounds are cell bounds; centreline bounds use pixel centres.
    final rCentres = Bounds(rBounds.minX + 0.5, rBounds.minY + 0.5, rBounds.maxX - 0.5, rBounds.maxY - 0.5);
    final fitted = fitBounds(grid, aBounds, rCentres);
    final centre = rasterizeStrokes(fitted, penWidth: 1.5);
    final dtA = distanceTransform(centre);
    final dAR = directedChamfer(centre, ref.skeletonDt);
    final dRA = directedChamfer(ref.skeleton, dtA);
    final chamfer = (dAR + dRA) / 2;
    final shape = (1 - chamfer / t.chamferScale).clamp(0.0, 1.0);
    final coverage = fractionWithin(ref.skeleton, dtA, t.tolerance);
    final extra = 1 - fractionWithin(centre, ref.skeletonDt, t.tolerance);
    final inked = rasterizeStrokes(fitted, penWidth: math.max(1.5, ref.strokeWidth));
    final i = iou(dilate(inked, 1), dilate(ref.mask, 1, dt: ref.maskDt));
    final dotsMatch = countStrokeDots(fitted, math.max(1.0, ref.strokeWidth * 0.5)) == ref.dots;
    var match = 0.5 * shape + 0.3 * coverage + 0.2 * (1 - extra);
    if (!dotsMatch) match *= t.dotMismatchFactor;
    return ShapeComparison(
      shape: shape,
      coverage: coverage,
      extraInk: extra,
      iou: i,
      chamfer: chamfer,
      dotsMatch: dotsMatch,
      match: match,
    );
  }

  bool _indistinct(ReferenceMask a, ReferenceMask b, Stage0Thresholds t) {
    final key = '${a.glyph}|${b.glyph}|${a.styleKey}';
    return _indistinctCache.putIfAbsent(key, () {
      final sa = traceSkeleton(a.skeleton);
      if (sa.isEmpty || b.skeleton.isEmpty) return false;
      final fitted = fitBounds(sa, Bounds.of(sa.expand((s) => s))!, _centres(b.skeletonBounds!));
      final m = rasterizeStrokes(fitted, penWidth: 1.5);
      final c = (directedChamfer(m, b.skeletonDt) + directedChamfer(b.skeleton, distanceTransform(m))) / 2;
      return c < t.indistinctChamfer && a.dots == b.dots;
    });
  }

  static final Map<String, bool> _indistinctCache = {};

  static Bounds _centres(Bounds b) => Bounds(b.minX + 0.5, b.minY + 0.5, b.maxX - 0.5, b.maxY - 0.5);

  _Placement _placement(List<List<P2>> grid, ReferenceMask ref) {
    final a = Bounds.of(grid.expand((s) => s))!;
    final r = _centres(ref.skeletonBounds!);
    final sw = math.max(1.0, ref.strokeWidth);
    final sizeA = math.max(a.width, a.height) + sw, sizeR = math.max(r.width, r.height) + sw;
    final sizeRatio = sizeA / sizeR;
    final aspA = (a.height + sw) / (a.width + sw), aspR = (r.height + sw) / (r.width + sw);
    final sizeScore = gaussLog(sizeRatio, 0.3);
    final aspectScore = gaussLog(aspA / aspR, 0.45);
    final proportion = sizeScore * aspectScore;
    final dc = math.sqrt(math.pow(a.centerX - r.centerX, 2) + math.pow(a.centerY - r.centerY, 2)) / sizeR;
    final dBase = (a.maxY - r.maxY) / sizeR;
    final position = math.exp(-math.pow(dc / 0.3, 2)) * math.exp(-math.pow(dBase / 0.3, 2));
    final fb = <String>[];
    if (sizeRatio < 0.75) fb.add(FeedbackKeys.writeLarger);
    if (sizeRatio > 1.33) fb.add(FeedbackKeys.writeSmaller);
    if (aspectScore < 0.5) fb.add(FeedbackKeys.aspect);
    if (dBase.abs() > 0.15) {
      fb.add(FeedbackKeys.baseline);
    } else if (dc > 0.25) {
      fb.add(FeedbackKeys.moveIntoBox);
    }
    return _Placement(proportion, position, fb);
  }
}

/// exp(-(ln r)² / (2σ²)): 1 at r = 1, symmetric in log space.
double gaussLog(double r, double sigma) {
  if (r <= 0 || !r.isFinite) return 0;
  final l = math.log(r);
  return math.exp(-l * l / (2 * sigma * sigma));
}

class _Placement {
  const _Placement(this.proportion, this.position, this.feedback);
  final double proportion;
  final double position;
  final List<String> feedback;
}

/// Converts a reference skeleton into grading strokes in canvas coordinates
/// (inverse of [GridMapping]); used for synthetic samples and demos.
List<GradingStroke> skeletonToCanvasStrokes(ReferenceMask ref, GradingFrame frame, {P2 Function(P2 p)? perturb}) {
  final m = GridMapping(frame);
  final out = <GradingStroke>[];
  var t = 0;
  final k = ref.detailScale;
  // Dots become taps (one per dot, spread along the component), the rest is
  // traced from the skeleton with the dot components removed.
  final body = ref.detailSkeleton.copy();
  final taps = <List<P2>>[];
  for (final d in ref.dotComponents) {
    for (final i in d.pixels) {
      body.data[i] = 0;
    }
    final pts = d.points;
    final c = centroid(pts);
    final angle = principalAxisAngle(pts) ?? 0;
    final dir = P2(math.cos(angle), math.sin(angle));
    var lo = 0.0, hi = 0.0;
    for (final p in pts) {
      final t = (p - c).dot(dir);
      lo = math.min(lo, t);
      hi = math.max(hi, t);
    }
    for (var j = 0; j < d.count; j++) {
      final q = c + dir * (lo + (hi - lo) * (j + 0.5) / d.count);
      taps.add([q, q + const P2(0.3, 0.3)]);
    }
  }
  for (final s in [...traceSkeleton(body).where((s) => s.length > 2), ...taps]) {
    final pts = <GPoint>[];
    for (final p0 in s) {
      final p = p0 * k;
      final q = perturb == null ? p : perturb(p);
      pts.add(GPoint(m.originX + q.x / m.scale, m.originY + q.y / m.scale, tMicros: t));
      t += 8000;
    }
    out.add(GradingStroke(pts));
  }
  return out;
}
