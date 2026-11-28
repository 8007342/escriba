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
      dots = hiRes != null ? countHiResDots(hiRes) : countDots(mask),
      skeletonBounds = skeleton.bounds,
      strokeWidth = skeleton.isEmpty ? 0 : math.max(1.0, mask.count / skeleton.count);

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

  /// Number of small separate components (dots, nuqta, dakuten …).
  final int dots;
  final Bounds? skeletonBounds;

  /// Estimated stroke thickness in grid pixels (ink area / skeleton length).
  final double strokeWidth;

  bool get isEmpty => mask.isEmpty;

  Mask? _hiSkeleton;

  /// Skeleton of [hiRes] (or [skeleton] when absent), for tracing demo or
  /// synthetic strokes that keep the dots apart.
  Mask get detailSkeleton => hiRes == null ? skeleton : (_hiSkeleton ??= zhangSuenThin(hiRes!));

  /// Grid pixels per [detailSkeleton] pixel.
  double get detailScale => hiRes == null ? 1 : 1 / kHiResFactor;
}

/// Dot count on a [kHiResFactor]× mask.
int countHiResDots(Mask hiRes) =>
    countDots(hiRes, maxPixels: 40 * kHiResFactor * kHiResFactor);

/// Dot count of attempt strokes (grid coordinates), rasterised at
/// [kHiResFactor]× with a pen of [penWidth] grid pixels.
int countStrokeDots(List<List<P2>> grid, double penWidth) {
  final hi = rasterizeStrokes(
    [for (final s in grid) [for (final p in s) p * kHiResFactor.toDouble()]],
    penWidth: penWidth * kHiResFactor,
    size: kGridSize * kHiResFactor,
  );
  return countHiResDots(hi);
}
