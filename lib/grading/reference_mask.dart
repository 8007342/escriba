import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry/geometry.dart';

/// Oversampling factor of the optional high-resolution mask (4 → 256²).
const int kHiResFactor = 4;

/// A reference glyph rasterised into the lesson frame's 64² grid, with its
/// skeleton and the derived data the verifier needs. Pure Dart; produced by
/// `ReferenceMaskRenderer` (Flutter) or directly from a mask in tests.
///
/// Small marks (Arabic nuqta, dakuten) often merge at 64², so dots are
/// counted on an optional [hiRes] mask (64·[kHiResFactor] pixels a side).
class ReferenceMask {
  ReferenceMask._(this.glyph, this.styleKey, this.mask, this.skeleton, this.hiRes)
    : skeletonDt = distanceTransform(skeleton),
      maskDt = distanceTransform(mask),
      skeletonBounds = skeleton.bounds,
      strokeWidth = skeleton.isEmpty ? 0 : math.max(1.0, mask.count / skeleton.count) {
    final src = hiRes ?? mask;
    final f = hiRes != null ? kHiResFactor : 1;
    final comps = connectedComponents(src, eight: false);
    final total = comps.fold<int>(0, (s, c) => s + c.length);
    var n = 0;
    var body = 0;
    for (final c in comps) {
      if (comps.length < 2 || c.length > total * 0.2 || c.length > 60 * f * f) {
        // Specks from anti-aliasing are not parts the learner must write.
        if (c.length > 2 * f * f) body++;
        continue;
      }
      final k = dotsInComponent([for (final i in c) P2(i % src.width + 0.5, i ~/ src.width + 0.5)]);
      dotComponents.add(DotComponent(c, k, src.width));
      n += k;
    }
    dots = n;
    bodyComponents = math.max(1, body);
  }

  /// Builds the reference from a binary 64² glyph mask (thinned here), and
  /// optionally the same glyph at [kHiResFactor]× resolution.
  factory ReferenceMask.fromMask(String glyph, String styleKey, Mask mask, {Mask? hiRes}) =>
      ReferenceMask._(glyph, styleKey, mask, zhangSuenThin(mask), hiRes);

  final String glyph;
  final String styleKey;

  /// Filled glyph ink in the lesson frame grid.
  final Mask mask;

  /// One-pixel Zhang-Suen skeleton of [mask].
  final Mask skeleton;
  final Float64List skeletonDt;
  final Float64List maskDt;

  /// Optional high-resolution mask (same frame, [kHiResFactor]× pixels).
  final Mask? hiRes;

  /// Number of dots (nuqta, dakuten …). Fonts often draw a dot pair as one
  /// shape, so each small component is counted by [dotsInComponent].
  late final int dots;

  /// Connected non-dot components (Ы: 2, ب: 1): each needs at least one
  /// stroke, since a learner cannot draw two disconnected pieces at once.
  late final int bodyComponents;

  /// The small components (in [hiRes] pixels when present) and their dot counts.
  final List<DotComponent> dotComponents = [];
  final Bounds? skeletonBounds;

  /// Estimated stroke thickness in grid pixels (ink area / skeleton length).
  final double strokeWidth;

  bool get isEmpty => mask.isEmpty;

  List<P2>? _skeletonPoints;

  /// Skeleton pixel centres (grid coordinates).
  List<P2> get skeletonPoints => _skeletonPoints ??= skeleton.points;

  Mask? _hiSkeleton;

  /// Skeleton of [hiRes] (or [skeleton] when absent), for tracing demo or
  /// synthetic strokes that keep the dots apart.
  Mask get detailSkeleton => hiRes == null ? skeleton : (_hiSkeleton ??= zhangSuenThin(hiRes!));

  /// Grid pixels per [detailSkeleton] pixel.
  double get detailScale => hiRes == null ? 1 : 1 / kHiResFactor;
}

/// How many touching dots a small component holds: its elongation (extent
/// along the principal axis over the extent across it), or its area over
/// that of a single dot of the same width (≈ 0.6·width², between a diamond
/// and a disc), whichever is larger.
int dotsInComponent(List<P2> pts) {
  if (pts.length < 4) return 1;
  final c = centroid(pts);
  final a = principalAxisAngle(pts) ?? 0;
  final u = P2(math.cos(a), math.sin(a)), v = P2(-math.sin(a), math.cos(a));
  var u0 = 0.0, u1 = 0.0, v0 = 0.0, v1 = 0.0;
  for (final p in pts) {
    final d = p - c;
    u0 = math.min(u0, d.dot(u));
    u1 = math.max(u1, d.dot(u));
    v0 = math.min(v0, d.dot(v));
    v1 = math.max(v1, d.dot(v));
  }
  final major = u1 - u0 + 1, minor = v1 - v0 + 1;
  final byShape = (major / minor).round();
  final byArea = (pts.length / (0.6 * minor * minor)).round();
  return math.max(1, math.max(byShape, byArea));
}

/// A small component of a reference glyph: [pixels] (row-major indices into a
/// mask [width] wide) standing for [count] dots.
class DotComponent {
  DotComponent(this.pixels, this.count, this.width);
  final List<int> pixels;
  final int count;
  final int width;

  List<P2> get points => [for (final i in pixels) P2(i % width + 0.5, i ~/ width + 0.5)];
}

/// Dot count of attempt strokes (grid coordinates), rasterised at
/// [kHiResFactor]× with a pen of [penWidth] grid pixels.
int countStrokeDots(List<List<P2>> grid, double penWidth) {
  final hi = rasterizeStrokes(
    [for (final s in grid) [for (final p in s) p * kHiResFactor.toDouble()]],
    penWidth: penWidth * kHiResFactor,
    size: kGridSize * kHiResFactor,
  );
  return countDots(hi, maxFraction: 0.2, maxPixels: 60 * kHiResFactor * kHiResFactor);
}
