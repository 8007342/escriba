// Shimmer ink: a slow sheen through the colour, and flakes that settle in the
// line. Nothing moves: a flake's place comes from how far along the stroke it
// lies, so it stays put while the stroke goes on and an idle page is idle.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'filters.dart';

enum Shimmer {
  none('none', null),
  gold('gold', Color(0xFFF2C14E)),
  silver('silver', Color(0xFFD5DEE8)),
  rose('rose', Color(0xFFF59AB5));

  const Shimmer(this.label, this.sheen);

  final String label;

  /// The colour of the flakes (null: plain ink).
  final Color? sheen;
}

final _sheens = <(Color, Color), Shader>{};

/// The ink with bands of [sheen] across the page, always at the same places.
Shader sheenShader(Color ink, Color sheen) => _sheens[(ink, sheen)] ??= Gradient.linear(
  Offset.zero,
  const Offset(34, 21),
  [ink, ink, Color.lerp(ink, sheen, 0.42)!],
  const [0, 0.45, 1],
  TileMode.mirror,
);

/// A number in 0..1 that depends only on [n] and [salt].
double _chance(int n, int salt) {
  var h = (n * 0x9E3779B1 + salt * 0x85EBCA6B) & 0xFFFFFFFF;
  h = ((h ^ (h >> 15)) * 0x2545F49) & 0xFFFFFFFF;
  h = ((h ^ (h >> 13)) * 0x27D4EB2F) & 0xFFFFFFFF;
  return (h ^ (h >> 16)) / 0xFFFFFFFF;
}

/// Where the flakes lie along [points] for a line [size] px wide. The last
/// point is left out: it still moves while the stroke is drawn.
List<Offset> flakePlaces(List<InkPoint> points, double size) {
  if (points.isEmpty) return const [];
  final step = math.max(1.5, size * 0.28);
  final out = <Offset>[Offset(points.first.x, points.first.y)];
  var gone = 0.0, next = step;
  for (var i = 1; i < points.length - 1; i++) {
    final a = points[i - 1], b = points[i];
    final dx = b.x - a.x, dy = b.y - a.y;
    final length = math.sqrt(dx * dx + dy * dy);
    while (length > 0 && next <= gone + length) {
      final t = (next - gone) / length, n = out.length;
      out.add(
        Offset(
          a.x + dx * t + (_chance(n, 1) - 0.5) * size * 0.9,
          a.y + dy * t + (_chance(n, 2) - 0.5) * size * 0.9,
        ),
      );
      next += step;
    }
    gone += length;
  }
  return out;
}

/// Flakes of [shimmer] in the ink [path] of a stroke through [points].
void paintSparkles(Canvas canvas, Path path, List<InkPoint> points, double size, Shimmer shimmer) {
  final sheen = shimmer.sheen;
  if (sheen == null) return;
  final dust = <double>[], flakes = <double>[], glints = <Offset>[];
  for (final (n, p) in flakePlaces(points, size).indexed) {
    final c = _chance(n, 3);
    if (c > 0.955) {
      glints.add(p);
    } else {
      (c > 0.6 ? flakes : dust).addAll([p.dx, p.dy]);
    }
  }
  final grain = (size * 0.13).clamp(0.8, 1.7);
  final paint = Paint()
    ..strokeCap = StrokeCap.round
    ..isAntiAlias = true;
  canvas
    ..save()
    ..clipPath(path)
    ..drawRawPoints(
      PointMode.points,
      Float32List.fromList(dust),
      paint
        ..color = sheen.withValues(alpha: 0.55)
        ..strokeWidth = grain * 0.75,
    )
    ..drawRawPoints(
      PointMode.points,
      Float32List.fromList(flakes),
      paint
        ..color = sheen
        ..strokeWidth = grain,
    );
  paint
    ..color = Color.lerp(sheen, const Color(0xFFFFFFFF), 0.75)!
    ..strokeWidth = grain * 0.55;
  final ray = grain * 1.7;
  for (final g in glints) {
    canvas
      ..drawLine(g.translate(-ray, 0), g.translate(ray, 0), paint)
      ..drawLine(g.translate(0, -ray), g.translate(0, ray), paint);
  }
  canvas.restore();
}
