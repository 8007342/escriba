import 'dart:math' as math;

/// An immutable 2-D point / vector used throughout the geometry code.
class P2 {
  const P2(this.x, this.y);

  final double x;
  final double y;

  P2 operator +(P2 o) => P2(x + o.x, y + o.y);
  P2 operator -(P2 o) => P2(x - o.x, y - o.y);
  P2 operator *(double k) => P2(x * k, y * k);

  double dot(P2 o) => x * o.x + y * o.y;
  double get length => math.sqrt(x * x + y * y);
  double distanceTo(P2 o) {
    final dx = x - o.x, dy = y - o.y;
    return math.sqrt(dx * dx + dy * dy);
  }

  /// Rotates around the origin by [theta] radians.
  P2 rotate(double theta) {
    final c = math.cos(theta), s = math.sin(theta);
    return P2(x * c - y * s, x * s + y * c);
  }

  @override
  bool operator ==(Object other) => other is P2 && other.x == x && other.y == y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => 'P2(${x.toStringAsFixed(3)}, ${y.toStringAsFixed(3)})';
}

/// Axis-aligned bounds of a point set.
class Bounds {
  const Bounds(this.minX, this.minY, this.maxX, this.maxY);

  final double minX, minY, maxX, maxY;

  double get width => maxX - minX;
  double get height => maxY - minY;
  double get centerX => (minX + maxX) / 2;
  double get centerY => (minY + maxY) / 2;

  static Bounds? of(Iterable<P2> pts) {
    double? x0, y0, x1, y1;
    for (final p in pts) {
      x0 = x0 == null ? p.x : math.min(x0, p.x);
      y0 = y0 == null ? p.y : math.min(y0, p.y);
      x1 = x1 == null ? p.x : math.max(x1, p.x);
      y1 = y1 == null ? p.y : math.max(y1, p.y);
    }
    if (x0 == null) return null;
    return Bounds(x0, y0!, x1!, y1!);
  }
}
