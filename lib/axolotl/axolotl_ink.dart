/// The axolotl in the learner's pen: written ink, and how it comes alive
/// (`openspec/changes/r4-axolotl/design.md` D3, D6).
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../ink/model.dart';
import '../ink/render/brushes.dart' show Brush, PointedBrush;
import '../ink/render/pen.dart' show PenSettings;
import 'figure.dart';

/// The learner's pen for a figure in a box [side] wide.
Brush axolotlBrush(PenSettings pen, double side) =>
    pen.brushOn(unit: side * axolotlEm, nibWidth: 0.075, nibAngle: -0.61);

/// [strokes] (in the box's space) written into [box] by an even hand.
List<InkStroke> writtenInto(Rect box, [List<List<Offset>>? strokes]) => [
  for (final s in strokes ?? axolotlStrokes)
    InkStroke(
      InkPointerKind.synthetic,
      samples: [
        for (final (i, p) in _dense(s).indexed)
          InkSample(x: box.left + p.dx * box.width, y: box.top + p.dy * box.height, tMicros: i * 9000, pressure: 0.5),
      ],
    ),
];

List<Offset> _dense(List<Offset> s) {
  if (s.isEmpty) return s;
  final out = [s.first];
  for (var i = 1; i < s.length; i++) {
    final n = math.max(1, ((s[i] - s[i - 1]).distance / 0.012).round());
    for (var k = 1; k <= n; k++) {
      out.add(Offset.lerp(s[i - 1], s[i], k / n)!);
    }
  }
  return out;
}

/// Draws [samples] with [brush]. A brush that tapers leaves nothing of a dot,
/// and an eye must be seen.
void paintInk(Canvas canvas, Brush brush, List<InkSample> samples, {bool complete = true}) {
  if (brush is PointedBrush && samples.isNotEmpty) {
    final b = boundsOf([[for (final s in samples) Offset(s.x, s.y)]]);
    if (b.longestSide < brush.size * 2) {
      canvas.drawOval(Rect.fromCenter(center: b.center, width: brush.size * 0.9, height: brush.size * 1.3), Paint()..color = brush.color);
      return;
    }
  }
  brush.paintStroke(canvas, samples, complete: complete);
}

/// Draws strokes up to a share of their whole length.
class AxolotlWriting extends CustomPainter {
  AxolotlWriting(this.strokes, this.brush, {this.shown = 1});

  final List<InkStroke> strokes;
  final Brush brush;
  final double shown;

  @override
  void paint(Canvas canvas, Size size) {
    var left = (shown * strokes.fold<int>(0, (n, s) => n + s.samples.length)).round();
    for (final s in strokes) {
      if (left <= 0) return;
      final n = math.min(left, s.samples.length);
      paintInk(canvas, brush, n == s.samples.length ? s.samples : s.samples.sublist(0, n), complete: n == s.samples.length);
      left -= n;
    }
  }

  @override
  bool shouldRepaint(AxolotlWriting old) =>
      old.shown != shown || !identical(old.strokes, strokes) || old.brush.color != brush.color || old.brush.size != brush.size || old.brush != brush;
}
