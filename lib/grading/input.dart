/// Minimal, self-contained input types for the grader.
///
/// The grader does not depend on `lib/ink`; an adapter converts ink attempts
/// into these types. Pure Dart (no Flutter).
library;

/// One pen sample in canvas coordinates (logical pixels, y down).
class GPoint {
  const GPoint(this.x, this.y, {this.tMicros = 0, this.pressure});

  final double x;
  final double y;

  /// Timestamp in microseconds (any epoch, monotonic within an attempt).
  final int tMicros;

  /// Normalised pressure 0..1, or null when the device reports none.
  final double? pressure;

  @override
  String toString() => 'GPoint($x, $y, t=$tMicros)';
}

/// One pen-down → pen-up stroke.
class GradingStroke {
  const GradingStroke(this.points);

  final List<GPoint> points;

  bool get hasPressure {
    final ps = points.map((p) => p.pressure).whereType<double>().toList();
    if (ps.length < 2) return false;
    var lo = ps.first, hi = ps.first;
    for (final p in ps) {
      if (p < lo) lo = p;
      if (p > hi) hi = p;
    }
    return hi - lo > 1e-3;
  }
}

/// Axis-aligned rectangle (pure Dart; mirrors `dart:ui` Rect where needed).
class GRect {
  const GRect.fromLTWH(this.left, this.top, this.width, this.height);

  final double left;
  final double top;
  final double width;
  final double height;

  double get right => left + width;
  double get bottom => top + height;
  double get centerX => left + width / 2;
  double get centerY => top + height / 2;

  @override
  String toString() => 'GRect($left, $top, $width × $height)';
}

/// The lesson frame the learner wrote into, in canvas coordinates.
///
/// * [box] is the writing slot (the guide box the learner saw).
/// * [baselineY] is the ruled baseline.
/// * [unit] is the style's font size (em) in canvas units: the reference glyph
///   is rendered at this size with its alphabetic baseline on [baselineY],
///   horizontally centred in [box]. For CJK, place the baseline at about
///   `box.top + 0.88 * unit` so the em square fills the cell.
class GradingFrame {
  const GradingFrame({required this.box, required this.baselineY, required this.unit});

  final GRect box;
  final double baselineY;
  final double unit;
}
