import 'dart:math' as math;
import 'dart:ui' show Offset, Rect;

/// Moves and scales reference strokes onto the letter as the model font draws
/// it: the stroke data (KanjiVG, Make Me a Hanzi) comes from other drawings,
/// and would run beside the grey letter. Order, direction and shape stay.
///
/// [ink]: the middle lines of the model letter, in the space of [strokes]. A
/// side is scaled by at most a third; a flat letter (一) is only moved along
/// its short side.
List<List<Offset>> fitStrokes(List<List<Offset>> strokes, Rect ink) {
  final all = [for (final s in strokes) ...s];
  if (all.isEmpty || ink.isEmpty && ink.width + ink.height == 0) return strokes;
  final l = all.map((p) => p.dx).reduce(math.min), r = all.map((p) => p.dx).reduce(math.max);
  final t = all.map((p) => p.dy).reduce(math.min), b = all.map((p) => p.dy).reduce(math.max);
  double scale(double from, double to) => from < 0.12 || to < 0.12 ? 1 : (to / from).clamp(0.75, 1.33);
  final kx = scale(r - l, ink.width), ky = scale(b - t, ink.height);
  final c = Offset((l + r) / 2, (t + b) / 2);
  return [
    for (final s in strokes)
      [for (final p in s) Offset(ink.center.dx + (p.dx - c.dx) * kx, ink.center.dy + (p.dy - c.dy) * ky)],
  ];
}
