import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'sketch.dart';

/// The rabbit of "pace" (`r4-journeys` §8): in ballpoint, round, with the dot
/// eyes and the smile of our axolotl. [face] stands on the tab; the others
/// run beside the example, to the right.
enum RabbitPose { face, sit, hop, dash }

const _white = Color(0xFFFFFFFF), _rose = Color(0xFFFFB3C7);

/// Draws it on a sheet 32 by 32, its feet on 30.
void paintRabbit(Canvas canvas, RabbitPose pose, Color color) => switch (pose) {
  RabbitPose.face => _face(canvas, color),
  RabbitPose.sit => _sit(canvas, color),
  RabbitPose.hop => _run(canvas, color, dash: false),
  RabbitPose.dash => _run(canvas, color, dash: true),
};

void _part(Canvas canvas, Path p, Paint line, [Color fill = _white]) => canvas
  ..drawPath(p, Paint()..color = fill)
  ..drawPath(p, line);

/// An ear from [root], [long] and [wide], leaning by [lean] from upright.
void _ear(Canvas canvas, Offset root, double long, double wide, double lean, Paint line) {
  Path leaf(double l, double w, double from) => Path()
    ..moveTo(-w * 0.32, -from)
    ..cubicTo(-w * 0.8, -l * 0.5, -w * 0.5, -l, 0, -l)
    ..cubicTo(w * 0.5, -l, w * 0.8, -l * 0.5, w * 0.32, -from);
  canvas
    ..save()
    ..translate(root.dx, root.dy)
    ..rotate(lean);
  _part(canvas, leaf(long, wide, 0), line);
  canvas
    ..drawPath(leaf(long * 0.82, wide * 0.42, long * 0.2), Paint()..color = _rose)
    ..restore();
}

/// From the front: two long ears close together, full cheeks, a small nose.
void _face(Canvas canvas, Color color) {
  final line = penPaint(color, width: 1.7), thin = penPaint(color, width: 1.2), dot = Paint()..color = color;
  _ear(canvas, const Offset(12.4, 16), 15, 6.6, -0.16, line);
  _ear(canvas, const Offset(19.6, 16), 15, 6.6, 0.2, line);
  final head = Path()
    ..moveTo(16, 13.2)
    ..cubicTo(21.6, 13, 26.4, 17.4, 26.2, 22.6)
    ..cubicTo(26, 28, 21.4, 30.2, 16, 30.2)
    ..cubicTo(10.4, 30.2, 6, 28, 5.8, 22.6)
    ..cubicTo(5.6, 17.4, 10.4, 13, 16.6, 13.3);
  _part(canvas, head, line);
  for (final x in const [9.4, 22.6]) {
    canvas.drawOval(Rect.fromCenter(center: Offset(x, 25), width: 3.8, height: 2.6), Paint()..color = _rose);
  }
  canvas
    ..drawCircle(const Offset(12, 20.8), 1.5, dot)
    ..drawCircle(const Offset(20, 20.8), 1.5, dot)
    ..drawOval(Rect.fromCenter(center: const Offset(16, 23.4), width: 2.6, height: 1.9), dot)
    ..drawPath(
      Path()
        ..moveTo(13, 25.2)
        ..quadraticBezierTo(14.4, 27.4, 16, 25.4)
        ..quadraticBezierTo(17.6, 27.4, 19, 25.2),
      thin,
    );
}

/// The head from the side, without its ears.
void _head(Canvas canvas, Offset c, double r, Paint line, Color color) {
  final dot = Paint()..color = color;
  _part(canvas, Path()..addOval(Rect.fromCenter(center: c, width: r * 2.2, height: r * 1.9)), line);
  canvas
    ..drawOval(Rect.fromCenter(center: c + Offset(r * 0.1, r * 0.38), width: r * 0.6, height: r * 0.4), Paint()..color = _rose)
    ..drawCircle(c + Offset(r * 0.3, -r * 0.2), 1.25, dot)
    ..drawCircle(c + Offset(r * 1.04, r * 0.06), 0.95, dot)
    ..drawPath(
      Path()
        ..moveTo(c.dx + r * 0.9, c.dy + r * 0.36)
        ..quadraticBezierTo(c.dx + r * 0.66, c.dy + r * 0.62, c.dx + r * 0.42, c.dy + r * 0.44),
      penPaint(color, width: 1),
    );
}

void _sit(Canvas canvas, Color color) {
  final line = penPaint(color, width: 1.5), thin = penPaint(color, width: 1.1);
  _part(canvas, Path()..addOval(Rect.fromCircle(center: const Offset(3.9, 24), radius: 2.7)), line);
  _ear(canvas, const Offset(18.4, 11.6), 11.2, 5, -0.34, line);
  _ear(canvas, const Offset(21.4, 11), 11, 5, 0.02, line);
  // A round back down to the front paw.
  final body = Path()
    ..moveTo(17, 13.6)
    ..cubicTo(9, 13.4, 4.4, 19.4, 4.8, 25)
    ..cubicTo(5, 28.6, 7, 30, 10, 30)
    ..lineTo(22.4, 30)
    ..cubicTo(25, 30, 24.6, 27.4, 22.8, 27.2)
    ..cubicTo(23.6, 24, 23.4, 21, 22.6, 18.4);
  _part(canvas, body, line);
  canvas.drawPath(
    Path()
      ..moveTo(9.6, 22.8)
      ..cubicTo(13.4, 20.4, 17.4, 23, 16.6, 27)
      ..quadraticBezierTo(18.8, 27.4, 18.4, 29.8),
    thin,
  );
  _head(canvas, const Offset(21.6, 14.6), 5.2, line, color);
}

/// In the air: round and short in a hop, long and flat in a dash.
void _run(Canvas canvas, Color color, {required bool dash}) {
  final line = penPaint(color, width: 1.5), thin = penPaint(color, width: 1.1);
  final y = dash ? 21.0 : 17.0, long = dash ? 10.6 : 8.8, high = dash ? 5.0 : 6.6, lean = dash ? 0.0 : -0.3;
  Path leg(Offset from, Offset to, double w) {
    final d = to - from, n = Offset(-d.dy, d.dx) / d.distance * w;
    return Path()
      ..moveTo(from.dx + n.dx, from.dy + n.dy)
      ..lineTo(to.dx + n.dx * 0.8, to.dy + n.dy * 0.8)
      ..quadraticBezierTo(to.dx + d.dx / d.distance * w * 1.6, to.dy + d.dy / d.distance * w * 1.6, to.dx - n.dx * 0.8, to.dy - n.dy * 0.8)
      ..lineTo(from.dx - n.dx, from.dy - n.dy);
  }

  canvas
    ..save()
    ..translate(13.4, y)
    ..rotate(lean);
  _part(canvas, Path()..addOval(Rect.fromCircle(center: Offset(-long - 0.6, -2), radius: 2.5)), line);
  _part(canvas, leg(Offset(-long * 0.6, high * 0.4), dash ? const Offset(-11.4, 7.4) : const Offset(-9.6, 10), 1.9), line);
  _part(canvas, leg(Offset(long * 0.5, high * 0.4), dash ? const Offset(12.6, 7.2) : const Offset(8.6, 9.4), 1.5), line);
  _part(canvas, Path()..addOval(Rect.fromCenter(center: Offset.zero, width: long * 2, height: high * 2)), line);
  canvas
    ..drawArc(Rect.fromCircle(center: Offset(-long * 0.42, high * 0.35), radius: high * 0.62), -2.6, 2.5, false, thin)
    ..restore();
  final head = dash ? const Offset(24.2, 16.4) : const Offset(22.6, 11.8);
  _ear(canvas, head + const Offset(-3.4, -2.4), 11.4, 4.6, dash ? -1.42 : -0.95, line);
  _ear(canvas, head + const Offset(-1.2, -3.6), 11, 4.6, dash ? -1.14 : -0.55, line);
  _head(canvas, head, 4.9, line, color);
}

/// The lines of wind behind a dash, on the same sheet.
void paintWind(Canvas canvas, Color color) {
  final thin = penPaint(color, width: 1.1);
  for (final (y, from, to) in const [(14.6, -7.0, 1.0), (20.4, -10.0, -1.6), (26.0, -6.4, 0.0)]) {
    canvas.drawLine(Offset(from, y), Offset(to, y - 0.3), thin);
  }
}

/// How high a hop is at [t] of its way, from 0 to 1.
double hopAt(double t) => math.sin(math.pi * t.clamp(0.0, 1.0));
