import 'dart:math' as math;
import 'dart:typed_data';

import 'geometry/geometry.dart';

/// A reference glyph rasterised into the lesson frame's 64² grid, with its
/// skeleton and the derived data the verifier needs. Pure Dart; produced by
/// `ReferenceMaskRenderer` (Flutter) or directly from a mask in tests.
class ReferenceMask {
  ReferenceMask._(this.glyph, this.styleKey, this.mask, this.skeleton)
    : skeletonDt = distanceTransform(skeleton),
      maskDt = distanceTransform(mask),
      dots = countDots(mask),
      inkBounds = mask.bounds,
      skeletonBounds = skeleton.bounds,
      strokeWidth = skeleton.isEmpty ? 0 : math.max(1.0, mask.count / skeleton.count);

  /// Builds the reference from a binary glyph mask (thinned here).
  factory ReferenceMask.fromMask(String glyph, String styleKey, Mask mask) =>
      ReferenceMask._(glyph, styleKey, mask, zhangSuenThin(mask));

  final String glyph;
  final String styleKey;

  /// Filled glyph ink in the lesson frame grid.
  final Mask mask;

  /// One-pixel Zhang-Suen skeleton of [mask].
  final Mask skeleton;
  final Float64List skeletonDt;
  final Float64List maskDt;

  /// Number of small separate components (dots, nuqta, dakuten …).
  final int dots;
  final Bounds? inkBounds;
  final Bounds? skeletonBounds;

  /// Estimated stroke thickness in grid pixels (ink area / skeleton length).
  final double strokeWidth;

  bool get isEmpty => mask.isEmpty;

  // Shape-frame data, computed lazily: the skeleton itself is the shape-frame
  // reference (attempts are fitted onto its bounds).
  List<P2>? _skeletonPoints;
  List<P2> get skeletonPoints => _skeletonPoints ??= skeleton.points;
}
