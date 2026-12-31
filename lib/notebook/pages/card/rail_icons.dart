import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../notebook_ui/notebook_ui.dart';

/// The icons beside the writing box.
enum RailIcon { tick, arrow, eraser, shape, closedEye, openEye, pencil, back }

/// One icon, drawn by hand and centred: 26 px of a 44 px tap area.
class RailIconPainter extends CustomPainter {
  const RailIconPainter(this.icon, this.color, {this.rtl = false});

  final RailIcon icon;
  final Color color;

  /// The arrow points left.
  final bool rtl;

  static const double side = 26;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    final hand = Hand.of(icon.name);
    final pen = penPaint(color, width: 2);
    switch (icon) {
      case RailIcon.tick:
        canvas.drawPath(hand.tick(const Rect.fromLTWH(2, 5, 20, 18)), pen..strokeWidth = 2.6);
      case RailIcon.arrow:
        if (rtl) {
          canvas.translate(side, 0);
          canvas.scale(-1, 1);
        }
        final p = Path();
        hand.line(p, const Offset(2, 13), const Offset(23, 13), wobble: 0.7, overshoot: 0.5);
        hand.line(p, const Offset(24, 13), const Offset(15.5, 5.5), wobble: 0.6, overshoot: 0.5);
        hand.line(p, const Offset(24, 13), const Offset(15.5, 20.5), wobble: 0.6, overshoot: 0.5);
        canvas.drawPath(p, pen..strokeWidth = 2.6);
      case RailIcon.back:
        final p = Path()
          ..moveTo(5, 9)
          ..cubicTo(14, 3, 25, 8, 21.5, 16)
          ..cubicTo(19, 21.5, 13, 22, 9, 20.5);
        hand.line(p, const Offset(4, 9.5), const Offset(11.5, 3), wobble: 0.4, overshoot: 0.4);
        hand.line(p, const Offset(4, 9.5), const Offset(12.5, 13), wobble: 0.4, overshoot: 0.4);
        canvas.drawPath(p, pen..strokeWidth = 2.4);
      case RailIcon.eraser:
        _eraser(canvas, hand, pen);
      case RailIcon.shape:
        _shape(canvas, hand, pen);
      case RailIcon.closedEye:
        final p = Path()
          ..moveTo(2, 11)
          ..quadraticBezierTo(13, 21, 24, 11);
        for (final (x, y, dx, dy) in const [(5.0, 14.0, -2.6, 4.2), (10.0, 16.2, -1.2, 4.6), (16.0, 16.2, 1.2, 4.6), (21.0, 14.0, 2.6, 4.2)]) {
          hand.line(p, Offset(x, y), Offset(x + dx, y + dy), wobble: 0.3, overshoot: 0.3);
        }
        canvas.drawPath(p, pen);
      case RailIcon.openEye:
        final p = Path()
          ..moveTo(1.5, 13)
          ..quadraticBezierTo(13, 1.5, 24.5, 13)
          ..quadraticBezierTo(13, 24.5, 1.5, 13)
          ..addOval(Rect.fromCircle(center: const Offset(13, 12.8), radius: 4.4));
        canvas.drawPath(p, pen);
        canvas.drawCircle(const Offset(13.4, 12.6), 1.9, Paint()..color = color);
      case RailIcon.pencil:
        canvas.translate(13, 13);
        canvas.rotate(math.pi / 4);
        final p = hand.box(const Rect.fromLTRB(-3.4, -13, 3.4, 6), wobble: 0.4);
        hand.line(p, const Offset(-3.4, -9), const Offset(3.4, -9), wobble: 0.2, overshoot: 0);
        p
          ..moveTo(-3.4, 6)
          ..lineTo(0, 14)
          ..lineTo(3.4, 6);
        canvas.drawPath(p, pen..strokeWidth = 1.8);
        canvas.drawCircle(const Offset(0, 12.6), 1.4, Paint()..color = color);
    }
    canvas.restore();
  }

  /// A grey shape to write over, dotted: a wave, no
  /// letter of any script.
  void _shape(Canvas canvas, Hand hand, Paint pen) {
    final curve = Path()
      ..moveTo(4, 19)
      ..cubicTo(6, 1, 13, 1, 13.5, 13)
      ..cubicTo(14, 25, 20.5, 25, 22.5, 7);
    canvas.drawPath(curve, penPaint(color.withValues(alpha: 0.28 * color.a), width: 6));
    final path = curve.computeMetrics().first;
    final dot = Paint()..color = color;
    for (var d = 0.0; d <= path.length; d += 5.2) {
      canvas.drawCircle(path.getTangentForOffset(d)!.position, 1.15, dot);
    }
  }

  void _eraser(Canvas canvas, Hand hand, Paint pen) {
    canvas.translate(13, 12);
    canvas.rotate(-0.6);
    const rubber = Rect.fromLTRB(-11, -6, 11, 6);
    canvas.drawRect(const Rect.fromLTRB(-11, -6, -2, 6), Paint()..color = NotebookPalette.pink.withValues(alpha: 0.75 * color.a));
    final p = hand.box(rubber, wobble: 0.5);
    hand.line(p, const Offset(-2, -6), const Offset(-2, 6), wobble: 0.3, overshoot: 0);
    canvas.drawPath(p, pen..strokeWidth = 1.8);
    canvas.rotate(0.6);
    final crumbs = Path();
    hand.line(crumbs, const Offset(-3, 13), const Offset(12, 13), wobble: 0.6, overshoot: 0.6);
    canvas.drawPath(crumbs, pen..strokeWidth = 1.4);
  }

  @override
  bool shouldRepaint(RailIconPainter old) => old.icon != icon || old.color != color || old.rtl != rtl;
}

/// An eighth note: it can be heard.
class NotePainter extends CustomPainter {
  const NotePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final stem = Path()
      ..moveTo(w * 0.52, h * 0.78)
      ..lineTo(w * 0.55, h * 0.06)
      ..quadraticBezierTo(w * 0.62, h * 0.30, w * 0.86, h * 0.46);
    canvas.drawPath(stem, penPaint(color, width: math.max(1.2, w * 0.09)));
    canvas.save();
    canvas.translate(w * 0.36, h * 0.80);
    canvas.rotate(-0.35);
    canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: w * 0.40, height: h * 0.28), Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(NotePainter old) => old.color != color;
}
