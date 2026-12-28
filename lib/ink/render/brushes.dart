// Ink models: each script/style picks one (design D3).
//
// - MonolineBrush: constant-width round pen (Latin, Cyrillic, Devanagari).
// - PressurePenBrush: perfect-freehand outline, width from pressure
//   (simulated from speed when the device has none).
// - BroadNibBrush: a swept nib rectangle at a fixed angle (Arabic, Hebrew,
//   Latin italic); width emerges from direction: W·|sin(dir − θ)|.
// - PointedBrush: strong thinning with tapered entry and exit (Han, kana).
//
// arabiya (GPL-3.0, lib/src/ink/ink_canvas.dart) drew per-segment
// round-capped lines with width W·(.25 + 1.8·|sin(dir − θ)|); here the nib
// is swept as a true Minkowski sum, so corners are sharp and nothing beads.

import 'dart:math' as math;
import 'dart:ui';

import 'package:perfect_freehand/perfect_freehand.dart';

import '../model.dart';
import 'filters.dart';

abstract class Brush {
  const Brush({required this.color, required this.size, this.smooth = true});

  final Color color;

  /// Nominal stroke width in logical pixels.
  final double size;

  /// Apply the display-only 1€ filter.
  final bool smooth;

  /// A fill path (non-zero winding) covering the stroke through [points].
  /// [complete] is false while the stroke is still being drawn.
  Path outline(List<InkPoint> points, {bool complete = true});

  /// Draws [samples] (raw) onto [canvas].
  void paintStroke(Canvas canvas, List<InkSample> samples, {bool complete = true}) {
    if (samples.isEmpty) return;
    final path = outline(displayPoints(samples, smooth: smooth), complete: complete);
    canvas.drawPath(path, Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true);
  }
}

/// Shared perfect_freehand plumbing.
abstract class _FreehandBrush extends Brush {
  const _FreehandBrush({required super.color, required super.size, super.smooth});

  StrokeOptions options(bool complete);

  @override
  Path outline(List<InkPoint> points, {bool complete = true}) {
    final path = Path();
    if (points.isEmpty) return path;
    final pv = [for (final p in points) PointVector(p.x, p.y, p.pressure)];
    final poly = getStroke(pv, options: options(complete));
    if (poly.isEmpty) return path;
    return path..addPolygon(poly, true);
  }
}

class MonolineBrush extends _FreehandBrush {
  const MonolineBrush({super.color = const Color(0xFF1A2F6B), super.size = 4, super.smooth});

  @override
  StrokeOptions options(bool complete) => StrokeOptions(
        size: size,
        thinning: 0,
        smoothing: 0.5,
        streamline: 0.2,
        simulatePressure: false,
        isComplete: complete,
      );
}

class PressurePenBrush extends _FreehandBrush {
  const PressurePenBrush({
    super.color = const Color(0xFF1A2F6B),
    super.size = 6,
    super.smooth,
    this.thinning = 0.6,
    this.gamma = 0.7,
  });

  /// How much pressure changes width (0 = none, 1 = from zero to [size]).
  final double thinning;

  /// Pressure response curve p^gamma; below 1 feels lighter.
  final double gamma;

  @override
  StrokeOptions options(bool complete) => StrokeOptions(
        size: size,
        thinning: thinning,
        smoothing: 0.5,
        streamline: 0.2,
        // Pressure is real, or simulated from speed by displayPoints.
        simulatePressure: false,
        easing: (p) => math.pow(p.clamp(0.0, 1.0), gamma).toDouble(),
        isComplete: complete,
      );
}

class PointedBrush extends _FreehandBrush {
  const PointedBrush({
    super.color = const Color(0xFF111111),
    super.size = 12,
    super.smooth,
    this.thinning = 0.8,
  });

  final double thinning;

  @override
  StrokeOptions options(bool complete) => StrokeOptions(
        size: size,
        thinning: thinning,
        smoothing: 0.6,
        streamline: 0.25,
        simulatePressure: false,
        easing: (p) => math.sin(p.clamp(0.0, 1.0) * math.pi / 2),
        start: StrokeEndOptions.start(taperEnabled: true, customTaper: size * 0.8),
        end: StrokeEndOptions.end(taperEnabled: complete, customTaper: complete ? size * 2.5 : 0),
        isComplete: complete,
      );
}

class BroadNibBrush extends Brush {
  const BroadNibBrush({
    super.color = const Color(0xFF111111),
    super.size = 12,
    super.smooth,
    this.nibAngle = math.pi / 4,
    this.hairline = 1,
    this.pressureEffect = 0.3,
    this.squareDots = false,
  });

  /// Nib edge angle in radians, measured like stroke direction (x right,
  /// y down). Configure per style; values must be validated by a
  /// calligrapher, not hard-coded folklore.
  final double nibAngle;

  /// Thickness of the nib's narrow side (the thinnest possible line).
  final double hairline;

  /// How much pressure modulates the nib width (kept small).
  final double pressureEffect;

  /// Whether a finished tap or tiny stroke becomes a full nib-square dot, as
  /// a calligrapher's short pull does, instead of a sliver of the nib's edge.
  final bool squareDots;

  /// The stroke width the nib makes moving in [direction] (radians), at
  /// nominal pressure: W·|sin(dir − θ)| + h·|cos(dir − θ)|.
  double widthFor(double direction) {
    final a = direction - nibAngle;
    return size * math.sin(a).abs() + hairline * math.cos(a).abs();
  }

  /// The nib footprint (a W x h rectangle at the nib angle) centred at p.
  List<Offset> _footprint(InkPoint p) {
    final w = size * (1 - pressureEffect / 2 + pressureEffect * p.pressure) / 2;
    final h = hairline / 2;
    final c = math.cos(nibAngle), s = math.sin(nibAngle);
    final nx = c * w, ny = s * w; // along the nib edge
    final mx = -s * h, my = c * h; // across it
    return [
      Offset(p.x + nx + mx, p.y + ny + my),
      Offset(p.x + nx - mx, p.y + ny - my),
      Offset(p.x - nx - mx, p.y - ny - my),
      Offset(p.x - nx + mx, p.y - ny + my),
    ];
  }

  @override
  Path outline(List<InkPoint> points, {bool complete = true}) {
    final path = Path()..fillType = PathFillType.nonZero;
    if (points.isEmpty) return path;
    if (squareDots && complete) {
      var reach = 0.0;
      for (final p in points) {
        reach = math.max(reach, math.max((p.x - points.first.x).abs(), (p.y - points.first.y).abs()));
      }
      if (reach < size / 2) {
        final a = points.first, b = points.last;
        final cx = (a.x + b.x) / 2, cy = (a.y + b.y) / 2;
        final dx = -math.sin(nibAngle) * (size - hairline) / 2, dy = math.cos(nibAngle) * (size - hairline) / 2;
        return path
          ..addPolygon(
            convexHull([
              ..._footprint(InkPoint(cx - dx, cy - dy, a.tMicros, 0.5)),
              ..._footprint(InkPoint(cx + dx, cy + dy, a.tMicros, 0.5)),
            ]),
            true,
          );
      }
    }
    if (points.length == 1) return path..addPolygon(_footprint(points.first), true);
    // Each segment sweeps the footprint: the convex hull of the footprints
    // at both ends is the exact Minkowski sum. All hulls share one winding,
    // so non-zero fill unions them without seams.
    var prev = _footprint(points.first);
    for (var i = 1; i < points.length; i++) {
      final next = _footprint(points[i]);
      path.addPolygon(convexHull([...prev, ...next]), true);
      prev = next;
    }
    return path;
  }
}

/// Andrew's monotone chain; returns the hull counter-clockwise (in y-down
/// screen coordinates: consistently oriented).
List<Offset> convexHull(List<Offset> pts) {
  final p = [...pts]..sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  if (p.length < 3) return p;
  double cross(Offset o, Offset a, Offset b) => (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  final lower = <Offset>[];
  for (final q in p) {
    while (lower.length >= 2 && cross(lower[lower.length - 2], lower.last, q) <= 0) {
      lower.removeLast();
    }
    lower.add(q);
  }
  final upper = <Offset>[];
  for (final q in p.reversed) {
    while (upper.length >= 2 && cross(upper[upper.length - 2], upper.last, q) <= 0) {
      upper.removeLast();
    }
    upper.add(q);
  }
  lower.removeLast();
  upper.removeLast();
  return [...lower, ...upper];
}

/// Built-in ink models by id, for style configuration.
enum BrushKind { monoline, pressurePen, broadNib, pointedBrush }

Brush brushFor(BrushKind kind, {Color? color, double? size, double? nibAngle}) {
  switch (kind) {
    case BrushKind.monoline:
      return MonolineBrush(color: color ?? const Color(0xFF1A2F6B), size: size ?? 4);
    case BrushKind.pressurePen:
      return PressurePenBrush(color: color ?? const Color(0xFF1A2F6B), size: size ?? 6);
    case BrushKind.broadNib:
      return BroadNibBrush(
        color: color ?? const Color(0xFF111111),
        size: size ?? 12,
        nibAngle: nibAngle ?? math.pi / 4,
        hairline: math.max(1, (size ?? 12) * 0.2),
        squareDots: true,
      );
    case BrushKind.pointedBrush:
      return PointedBrush(color: color ?? const Color(0xFF111111), size: size ?? 12);
  }
}
