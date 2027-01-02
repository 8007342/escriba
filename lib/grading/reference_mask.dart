import 'dart:math' as math;
import 'dart:typed_data';

import 'arabic_dots.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'marks_apart.dart';

/// Oversampling factor of the optional high-resolution mask (4 → 256²).
const int kHiResFactor = 4;

/// A reference glyph rasterised into the lesson frame's 64² grid, with its
/// skeleton and the derived data the verifier needs. Pure Dart; produced by
/// `ReferenceMaskRenderer` (Flutter) or directly from a mask in tests.
///
/// Small marks (Arabic nuqta, dakuten) often merge at 64², so dots are
/// counted on an optional [hiRes] mask (64·[kHiResFactor] pixels a side).
class ReferenceMask {
  ReferenceMask._(this.glyph, this.styleKey, this.mask, this.skeleton, this.hiRes, [this._lines, this.em])
    : _medians = _lines,
      skeletonDt = distanceTransform(skeleton),
      maskDt = distanceTransform(mask),
      skeletonBounds = skeleton.bounds,
      strokeWidth = skeleton.isEmpty ? 0 : math.max(1.0, mask.count / skeleton.count) {
    final src = hiRes ?? mask;
    final f = hiRes != null ? kHiResFactor : 1;
    final comps = connectedComponents(src, eight: false);
    final total = comps.fold<int>(0, (s, c) => s + c.length);
    final spelled = em == null ? null : kArabicDots[glyph];
    if (spelled != null && comps.length > 1) {
      // The spelling says how many, and the largest part is the letter: the
      // dots of ة are half as large as it is.
      comps.sort((a, b) => b.length - a.length);
      final small = [for (final c in comps.skip(1)) if (c.length > 2 * f * f) c];
      // A pair drawn as one part is the largest of them.
      for (final (i, c) in small.indexed) {
        dotComponents.add(DotComponent(c, i == 0 ? math.max(1, spelled.$1 - small.length + 1) : 1, src.width));
      }
      dots = small.isEmpty ? 0 : spelled.$1;
      bodyComponents = 1;
      return;
    }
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
  /// optionally the same glyph at [kHiResFactor]× resolution. [em]: the letter
  /// size in grid pixels, with which Arabic dots are read by their size.
  factory ReferenceMask.fromMask(String glyph, String styleKey, Mask mask, {Mask? hiRes, double? em}) =>
      ReferenceMask._(glyph, styleKey, mask, zhangSuenThin(mask), hiRes, null, em);

  /// The glyph as written by reference strokes ([medians] in a 0..1 em box,
  /// y down) placed on the em square of [frame]: the shape a learner who
  /// follows the stroke-order demo writes, which a brush or textbook font can
  /// differ from (人's sweep, 口's corners). Drawn with a pen of
  /// [strokeWidth] grid pixels; its centrelines are the medians themselves.
  factory ReferenceMask.fromStrokes(
    String glyph,
    List<List<P2>> medians,
    GradingFrame frame, {
    double strokeWidth = 3,
    String styleKey = 'strokes',
    bool cellSpace = false,
  }) {
    final m = GridMapping(frame);
    final emTop = frame.baselineY - 0.88 * frame.unit;
    final lines = [
      for (final s in medians)
        [
          for (final p in s)
            cellSpace
                ? m.toGrid(frame.box.left + p.x * frame.box.width, frame.box.top + p.y * frame.box.height)
                : m.toGrid(frame.box.centerX + (p.x - 0.5) * frame.unit, emTop + p.y * frame.unit),
        ],
    ];
    final hiLines = [
      for (final s in lines) [for (final p in s) p * kHiResFactor.toDouble()],
    ];
    final hi = rasterizeStrokes(hiLines, penWidth: strokeWidth * kHiResFactor, size: kGridSize * kHiResFactor);
    final mask = downsample(hi, kHiResFactor);
    return ReferenceMask._(glyph, styleKey, mask, zhangSuenThin(mask), hi, lines);
  }

  final String glyph;
  final String styleKey;

  /// Filled glyph ink in the lesson frame grid.
  final Mask mask;

  /// One-pixel Zhang-Suen skeleton of [mask].
  final Mask skeleton;
  final Float64List skeletonDt;
  final Float64List maskDt;

  /// The letter size in grid pixels (null: not known).
  final double? em;

  /// An Arabic letter without its dots (null: it has none, or they were not
  /// found).
  late final ReferenceMask? letter = () {
    if (em == null || dotComponents.isEmpty || !kArabicDots.containsKey(glyph)) return null;
    final bare = (hiRes ?? mask).copy();
    for (final d in dotComponents) {
      for (final i in d.pixels) {
        bare.data[i] = 0;
      }
    }
    final low = hiRes == null ? bare : downsample(bare, kHiResFactor);
    return ReferenceMask._('', '$styleKey/letter', low, zhangSuenThin(low), hiRes == null ? null : bare);
  }();

  /// The reference strokes this was drawn from (null: a font).
  final List<List<P2>>? _medians;

  /// The letter and its marks, in a letter whose marks stand apart (null: it
  /// has none). Arabic letters have [letter] instead.
  late final MarksApart? apart = () {
    if (_medians case final m?) {
      final last = lastMarks(glyph);
      if (last == 0 || m.length <= last) return null;
      Bounds of(Iterable<List<P2>> l) => Bounds.of(l.expand((s) => s))!;
      return (body: of(m.take(m.length - last)), marks: of(m.skip(m.length - last)), lean: 0.0, last: last);
    }
    if (em == null || !hasMarksApart(glyph)) return null;
    final src = hiRes ?? mask;
    final comps = [for (final c in connectedComponents(src, eight: false)) if (c.length > 20) c]..sort((a, b) => b.length - a.length);
    if (comps.length < 2) return null;
    Bounds of(List<int> c) => Bounds.of([for (final i in c) P2(i % src.width + 0.5, i ~/ src.width + 0.5) * detailScale])!;
    final small = <P2>[], rest = <P2>[], ink = <P2>[];
    for (final (i, c) in comps.indexed) {
      final b = of(c), corners = [P2(b.minX, b.minY), P2(b.maxX, b.maxY)];
      (i > 0 && math.max(b.width, b.height) < 0.45 * em! ? small : rest).addAll(corners);
      if (corners.every(small.contains)) ink.addAll([for (final j in c) P2(j % src.width + 0.5, j ~/ src.width + 0.5)]);
    }
    if (small.isEmpty) return null;
    // The pen's way, not the edge of its ink.
    final b = Bounds.of(rest)!, pen = strokeWidth / 2, x = math.min(pen, b.width / 2), y = math.min(pen, b.height / 2);
    return (body: Bounds(b.minX + x, b.minY + y, b.maxX - x, b.maxY - y), marks: Bounds.of(small)!, lean: leanOf(ink), last: 0);
  }();

  /// The letter size for [apart], in grid pixels.
  double get markEm => em ?? math.max(apart!.body.width, apart!.body.height);

  /// The middle of the dots, in grid pixels.
  late final P2 dotCentre = centroid(dotComponents.expand((d) => d.points)) * detailScale;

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

  /// Longest extent (grid pixels) of a learner stroke that can stand for
  /// one of this reference's marks: 12% of the grid, or 1.3× its largest
  /// mark (Amiri's dot pair is a dash longer than 12% of the grid).
  late final double markExtent = () {
    var m = 0.0;
    for (final d in dotComponents) {
      final b = Bounds.of(d.points);
      if (b != null) m = math.max(m, (math.max(b.width, b.height) + 1) * detailScale);
    }
    return math.max(kGridSize * 0.12, 1.3 * m);
  }();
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

  List<List<P2>>? _lines;

  /// The reference's centrelines in grid coordinates: the traced, lightly
  /// smoothed [detailSkeleton] (or the reference strokes' medians). Used for
  /// the shape frame and to show missing parts and the model on the ink.
  List<List<P2>> get centrelines => _lines ??= [
    for (final s in traceSkeleton(detailSkeleton))
      if (s.length > 1) smoothPolyline([for (final p in s) p * detailScale]),
  ];

  final Map<double, ShapeFrame> _frames = {};

  /// This reference in the stage-0 shape frame for a comparison [size].
  ShapeFrame shapeFrame(double size) => _frames.putIfAbsent(size, () => ShapeFrame.of(this, size));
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

/// A reference in the stage-0 shape frame: grid → shape is
/// `(p - centre) * k + (32, 32)`; with `k == 1` the frame is the grid.
class ShapeFrame {
  ShapeFrame._(this.k, this.centre, this.skeleton, this.dt, this.bounds);

  /// Builds the frame of [ref] for a comparison size of [size] grid pixels
  /// (see `Stage0Thresholds.shapeSize`): references smaller than [size] are
  /// enlarged (at most 2×), larger ones are compared as rendered.
  factory ShapeFrame.of(ReferenceMask ref, double size) {
    final b = ref.skeletonBounds;
    final side = b == null ? 0.0 : math.max(b.width, b.height) - 1;
    final k = size <= 0 || side <= 0 ? 1.0 : (size / side).clamp(1.0, 2.0);
    // Skeleton bounds are cell bounds; centreline bounds use pixel centres.
    Bounds centres(Bounds b) => Bounds(b.minX + 0.5, b.minY + 0.5, b.maxX - 0.5, b.maxY - 0.5);
    if (k == 1.0) {
      return ShapeFrame._(1, const P2(kGridSize / 2, kGridSize / 2), ref.skeleton, ref.skeletonDt, b == null ? null : centres(b));
    }
    final c = P2(b!.centerX, b.centerY);
    P2 to(P2 p) => P2((p.x - c.x) * k + kGridSize / 2, (p.y - c.y) * k + kGridSize / 2);
    final lines = [
      for (final l in ref.centrelines) [for (final p in l) to(p)],
    ];
    final sk = rasterizeStrokes(lines, penWidth: 1.2);
    final cb = centres(b), lo = to(P2(cb.minX, cb.minY)), hi = to(P2(cb.maxX, cb.maxY));
    return ShapeFrame._(k, c, sk, distanceTransform(sk), Bounds.of(lines.expand((l) => l)) ?? Bounds(lo.x, lo.y, hi.x, hi.y));
  }

  final double k;
  final P2 centre;

  /// The reference skeleton in the shape frame, and its distance transform.
  final Mask skeleton;
  final Float64List dt;

  /// The extent of [skeleton]'s own lines (see `Stage0Thresholds.fitToLines`).
  final Bounds? bounds;

  P2 toShape(P2 p) => P2((p.x - centre.x) * k + kGridSize / 2, (p.y - centre.y) * k + kGridSize / 2);
  P2 toGrid(P2 q) => P2((q.x - kGridSize / 2) / k + centre.x, (q.y - kGridSize / 2) / k + centre.y);
}

/// Dots among attempt strokes (grid coordinates): each stroke under 12% of
/// the grid is a tap or a short dash, one dot per tap and two or three for
/// a dash standing for a pair or a triple (by its length in [dotSize]s).
int dotsOfStrokes(List<List<P2>> grid, double dotSize, {double maxExtent = kGridSize * 0.12}) {
  var n = 0;
  final d = math.max(2.0, dotSize);
  for (final s in grid) {
    final b = Bounds.of(s);
    if (b == null || math.max(b.width, b.height) >= maxExtent) continue;
    final l = pathLength(s);
    n += l <= d * 1.2 ? 1 : (l <= d * 3 ? 2 : 3);
  }
  return n;
}

/// Small marks among attempt strokes (grid coordinates): strokes under 12%
/// of the grid, one mark each (an accent, a tick, a dot, a dash for a pair).
int marksOfStrokes(List<List<P2>> grid, {double maxExtent = kGridSize * 0.12}) {
  var n = 0;
  for (final s in grid) {
    final b = Bounds.of(s);
    if (b != null && math.max(b.width, b.height) < maxExtent) n++;
  }
  return n;
}
