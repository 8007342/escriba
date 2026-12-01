/// Where an attempt departs from its model, in canvas coordinates, for the
/// highlighter shown after a check (practice-session spec, "Error
/// highlight"). Pure Dart.
library;

import 'dart:math' as math;

import 'geometry/geometry.dart';
import 'input.dart';
import 'stage0.dart' show ShapeComparison;
import 'config.dart';

/// A map of canvas coordinates: `x' = sx·x + kx·y + dx`, `y' = sy·y + dy`
/// (scale per axis, a slant, a shift).
class ModelTransform {
  const ModelTransform(this.sx, this.kx, this.sy, this.dx, this.dy);

  final double sx, kx, sy, dx, dy;

  P2 apply(P2 p) => P2(sx * p.x + kx * p.y + dx, sy * p.y + dy);
}

/// The error regions of one attempt and the model aligned to its ink.
class InkHighlight {
  const InkHighlight({
    this.extra = const [],
    this.missing = const [],
    this.model = const [],
    this.fontTransform,
    this.strokes = const [],
  });

  static const none = InkHighlight();

  /// Runs of the learner's ink farther than the tolerance from the model.
  final List<List<P2>> extra;

  /// Parts of the model with no ink near them (drawn as a dashed ghost).
  final List<List<P2>> missing;

  /// The model's centrelines placed on the learner's ink (same centre,
  /// size and aspect as the fit the grader used).
  final List<List<P2>> model;

  /// When the model is the style font: maps the reference glyph as laid out
  /// in the lesson frame onto the learner's ink (null when the best
  /// fitting model was the reference strokes).
  final ModelTransform? fontTransform;

  /// Learner strokes (drawing order) the stroke matcher could not match or
  /// found reversed.
  final List<int> strokes;

  bool get hasErrors => extra.isNotEmpty || missing.isNotEmpty || strokes.isNotEmpty;

  InkHighlight withStrokes(List<int> s) =>
      InkHighlight(extra: extra, missing: missing, model: model, fontTransform: fontTransform, strokes: s);

  /// Computes the regions from a stage-0 comparison [cmp] of [strokes]
  /// written in [frame]. [fontModel]: the compared reference is the style
  /// font's rendering (else reference strokes or another hand).
  static InkHighlight of(
    List<GradingStroke> strokes,
    GradingFrame frame,
    ShapeComparison cmp,
    Stage0Thresholds t, {
    bool fontModel = true,
  }) {
    final ref = cmp.ref, sf = cmp.frame, dtA = cmp.attemptDt;
    if (ref == null || sf == null || cmp.fit == null || dtA == null) return none;
    final m = GridMapping(frame);
    P2 canvas(P2 g) => P2(g.x / m.scale + m.originX, g.y / m.scale + m.originY);
    double at(List<double> dt, P2 q) {
      final x = q.x.floor(), y = q.y.floor();
      if (x < 0 || y < 0 || x >= kGridSize || y >= kGridSize) return double.infinity;
      return dt[y * kGridSize + x];
    }

    final tol = t.tolerance + 0.5;

    // Extra: the learner's ink far from the model's skeleton.
    final extra = <List<P2>>[];
    for (final s in strokes) {
      final pts = [for (final p in s.points) P2(p.x, p.y)];
      if (pts.isEmpty) continue;
      final shape = [for (final p in pts) cmp.toShape(m.toGrid(p.x, p.y))];
      final far = [for (final q in shape) at(sf.dt, q) > tol];
      if (pathLength(shape) < 2) {
        // A tap or a dot: all of it or nothing.
        if (far.every((f) => f)) extra.add(pts);
        continue;
      }
      extra.addAll(_runs(pts, shape, far, 2));
    }

    final fit = cmp.fit!;
    // On severely partial attempts (low coverage + extreme scale-up), fitting
    // the full reference onto the tiny ink fragment warps the overlay. Anchor
    // the model around the ink's centroid at a bounded uniform scale instead.
    final partialAnchor = cmp.coverage < 0.45 && (fit.sx > 2.2 || fit.sy > 2.2);
    final refBounds = ref.skeletonBounds;
    final clampedScale = math.min(fit.sx, fit.sy).clamp(0.74, 1.54);
    P2 mapShapeToGrid(P2 q) {
      if (!partialAnchor || refBounds == null) return cmp.fromShape(q);
      final refCenter = sf.toShape(P2(refBounds.centerX, refBounds.centerY));
      final bx = frame.box;
      final anchorX = fit.from.x.clamp(m.toGrid(bx.left + bx.width * 0.15, 0).x, m.toGrid(bx.right - bx.width * 0.15, 0).x);
      final anchorY = fit.from.y.clamp(m.toGrid(0, bx.top + bx.height * 0.15).y, m.toGrid(0, bx.bottom - bx.height * 0.15).y);
      return P2(anchorX + (q.x - refCenter.x) / clampedScale, anchorY + (q.y - refCenter.y) / clampedScale);
    }

    // Missing: the model's centrelines far from the learner's ink.
    final missing = <List<P2>>[];
    final model = <List<P2>>[];
    for (final l in ref.centrelines) {
      final shape = [for (final p in l) sf.toShape(p)];
      final onInk = [for (final q in shape) canvas(mapShapeToGrid(q))];
      model.add(onInk);
      final far = [for (final q in shape) at(dtA, q) > tol];
      final dotLike = pathLength(shape) < 2;
      if (dotLike) {
        if (far.every((f) => f)) missing.add(onInk);
        continue;
      }
      missing.addAll(_runs(onInk, shape, far, 3));
    }

    // The font glyph as laid out in the frame → on the ink.
    P2 f(P2 c) => canvas(mapShapeToGrid(sf.toShape(m.toGrid(c.x, c.y))));
    final o = f(const P2(0, 0)), ux = f(const P2(1, 0)), uy = f(const P2(0, 1));
    final transform = fontModel ? ModelTransform(ux.x - o.x, uy.x - o.x, uy.y - o.y, o.x, o.y) : null;
    return InkHighlight(extra: extra, missing: missing, model: model, fontTransform: transform);
  }

  /// Runs of consecutive flagged points of [pts] whose length in the shape
  /// frame ([shape]) is at least [minLength].
  static List<List<P2>> _runs(List<P2> pts, List<P2> shape, List<bool> flag, double minLength) {
    final out = <List<P2>>[];
    var start = -1;
    void close(int end) {
      if (start < 0) return;
      // Extend by one point each side so a highlight covers the transition.
      final a = start > 0 ? start - 1 : start, b = end < pts.length - 1 ? end + 1 : end;
      if (pathLength(shape.sublist(start, end + 1)) >= minLength || end == start && pts.length == 1) {
        out.add(pts.sublist(a, b + 1));
      }
      start = -1;
    }

    for (var i = 0; i < pts.length; i++) {
      if (flag[i]) {
        if (start < 0) start = i;
      } else {
        close(i - 1);
      }
    }
    close(pts.length - 1);
    return out;
  }
}
