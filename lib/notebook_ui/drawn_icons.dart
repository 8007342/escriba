import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'rabbit.dart';
import 'sketch.dart';
import 'theme.dart';

/// The small ballpoint drawings of the settings tabs.
enum DrawnIcon { pen, hand, mouth, eye, bulb, book, sliders, rabbit }

/// [icon] drawn in ballpoint on a square of [size].
class DrawnIconView extends StatelessWidget {
  const DrawnIconView(this.icon, {super.key, this.size = 30, this.color = NotebookPalette.ink});

  final DrawnIcon icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: DrawnIconPainter(icon, color));
}

class DrawnIconPainter extends CustomPainter {
  const DrawnIconPainter(this.icon, this.color);

  final DrawnIcon icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a sheet 32 by 32.
    canvas
      ..save()
      ..scale(size.width / 32, size.height / 32);
    final line = penPaint(color, width: 1.7), thin = penPaint(color, width: 1);
    switch (icon) {
      case DrawnIcon.pen:
        _pen(canvas, line, thin);
      case DrawnIcon.hand:
        _hand(canvas, line, thin);
      case DrawnIcon.mouth:
        _mouth(canvas, line, thin);
      case DrawnIcon.eye:
        _eye(canvas, line, thin);
      case DrawnIcon.bulb:
        _bulb(canvas, line, thin);
      case DrawnIcon.book:
        _book(canvas, line, thin);
      case DrawnIcon.sliders:
        _sliders(canvas, line);
      case DrawnIcon.rabbit:
        paintRabbit(canvas, RabbitPose.face, color);
    }
    canvas.restore();
  }

  Paint _fill(Color c) => Paint()..color = c;

  void _pen(Canvas canvas, Paint line, Paint thin) {
    // The line it writes, then the pen, leaning from its point.
    canvas.drawPath(
      Path()
        ..moveTo(6, 29)
        ..cubicTo(10, 25.5, 12, 32, 16, 28.8)
        ..cubicTo(19, 26.6, 21, 31, 25.5, 28.4),
      thin,
    );
    canvas
      ..save()
      ..translate(5.4, 27.6)
      ..rotate(-math.pi / 4);
    final nib = Path()
      ..moveTo(0, 0)
      ..cubicTo(3.5, -1, 5.5, -4.4, 10, -4)
      ..lineTo(10, 4)
      ..cubicTo(5.5, 4.4, 3.5, 1, 0, 0);
    final barrel = Path()
      ..moveTo(10, -3.6)
      ..lineTo(13.5, -5)
      ..lineTo(28, -4.6)
      ..cubicTo(32, -4, 32, 4, 28, 4.6)
      ..lineTo(13.5, 5)
      ..lineTo(10, 3.6);
    canvas
      ..drawPath(barrel, _fill(const Color(0x55FFFFFF)))
      ..drawPath(barrel, _fill(color.withValues(alpha: 0.2)))
      ..drawPath(nib, _fill(const Color(0xAAFFFFFF)))
      ..drawPath(nib, line)
      ..drawPath(barrel, line)
      ..drawLine(const Offset(1, 0), const Offset(6, 0), thin)
      ..drawCircle(const Offset(7, 0), 1, thin)
      ..drawLine(const Offset(16.4, -4.9), const Offset(16.4, 4.9), thin)
      ..restore();
  }

  void _hand(Canvas canvas, Paint line, Paint thin) {
    // A hand pointing up, as on old signs: the finger that writes.
    final hand = Path()
      ..moveTo(12.2, 18.5)
      ..lineTo(11.9, 5.2)
      ..cubicTo(11.9, 1.9, 16.5, 1.9, 16.5, 5.2)
      ..lineTo(16.6, 13.2)
      ..cubicTo(17, 11, 20.8, 11.2, 20.8, 14)
      ..cubicTo(21.4, 12.2, 24.7, 12.6, 24.7, 15.2)
      ..cubicTo(25.4, 13.9, 28.2, 14.4, 28.1, 17)
      ..cubicTo(28.2, 22, 27.4, 24.4, 25.2, 27)
      ..lineTo(25, 30)
      ..moveTo(12.2, 18.5)
      ..cubicTo(10, 15.6, 7.2, 14.4, 5.6, 16.2)
      ..cubicTo(4.8, 17.4, 6.4, 18.6, 8.2, 21.4)
      ..cubicTo(10.2, 24.6, 11.6, 26, 13.4, 27.4)
      ..lineTo(13.4, 30);
    final skin = Path()
      ..moveTo(12.2, 18.5)
      ..lineTo(11.9, 5.2)
      ..cubicTo(11.9, 1.9, 16.5, 1.9, 16.5, 5.2)
      ..lineTo(16.6, 13.2)
      ..lineTo(26, 14.4)
      ..lineTo(28.1, 17)
      ..cubicTo(28.2, 22, 27.4, 24.4, 25.2, 27)
      ..lineTo(25, 30)
      ..lineTo(13.4, 30)
      ..lineTo(13.4, 27.4)
      ..cubicTo(11.6, 26, 10.2, 24.6, 8.2, 21.4)
      ..lineTo(5.6, 16.2)
      ..close();
    canvas
      ..drawPath(skin, _fill(const Color(0x88FFFFFF)))
      ..drawPath(hand, line)
      ..drawLine(const Offset(16.6, 13.2), const Offset(16.6, 17.6), thin)
      ..drawLine(const Offset(20.8, 14), const Offset(20.7, 17.8), thin)
      ..drawLine(const Offset(24.7, 15.2), const Offset(24.4, 18.2), thin)
      ..drawLine(const Offset(13.2, 5.4), const Offset(15.2, 5.2), thin);
  }

  void _mouth(Canvas canvas, Paint line, Paint thin) {
    // Open lips, speaking.
    final outer = Path()
      ..moveTo(1.6, 15.6)
      ..cubicTo(5, 11.2, 8.4, 7.4, 11, 7.6)
      ..cubicTo(12.6, 7.8, 13, 9, 14, 9)
      ..cubicTo(15, 9, 15.4, 7.8, 17, 7.6)
      ..cubicTo(19.6, 7.4, 22, 11.2, 25, 15.6)
      ..cubicTo(21.4, 22.6, 18, 25.4, 13.6, 25.4)
      ..cubicTo(9, 25.4, 5, 22.4, 1.6, 15.6)
      ..close();
    final inner = Path()
      ..moveTo(4.6, 15.4)
      ..cubicTo(8.4, 12.4, 11.4, 12.6, 13.6, 13)
      ..cubicTo(16, 12.6, 19, 12.4, 22.2, 15.4)
      ..cubicTo(19, 19.6, 16.4, 21, 13.5, 21)
      ..cubicTo(10.4, 21, 7.8, 19.4, 4.6, 15.4)
      ..close();
    canvas
      ..drawPath(outer, _fill(const Color(0x99E2637B)))
      ..drawPath(inner, _fill(const Color(0xFFFFFDF8)))
      ..drawPath(outer, line)
      ..drawPath(inner, thin)
      ..drawLine(const Offset(6.4, 16.6), const Offset(20.6, 16.6), thin)
      ..drawPath(
        Path()
          ..moveTo(26.6, 9.4)
          ..quadraticBezierTo(28.6, 7.6, 29.4, 5.2)
          ..moveTo(27.8, 15.4)
          ..lineTo(31, 15.6)
          ..moveTo(26.6, 21.4)
          ..quadraticBezierTo(28.8, 23, 29.8, 25.2),
        thin,
      );
  }

  void _eye(Canvas canvas, Paint line, Paint thin) {
    final lids = Path()
      ..moveTo(1.8, 18)
      ..cubicTo(7, 10.4, 12, 8.6, 16.2, 8.6)
      ..cubicTo(21, 8.6, 26, 11.4, 30.4, 18)
      ..cubicTo(25.6, 24.2, 20.6, 26, 16, 26)
      ..cubicTo(11.4, 26, 6.4, 24, 1.8, 18)
      ..close();
    const at = Offset(16.2, 17);
    canvas
      ..drawPath(lids, _fill(const Color(0xCCFFFFFF)))
      ..drawCircle(at, 6.2, _fill(const Color(0xFF7DBDE0)))
      ..drawCircle(at, 6.2, line)
      ..drawCircle(at, 2.7, _fill(color))
      ..drawCircle(const Offset(18.4, 14.8), 1.4, _fill(const Color(0xFFFFFFFF)))
      ..drawPath(lids, line)
      ..drawPath(
        Path()
          ..moveTo(5.6, 11.6)
          ..lineTo(3.8, 8.6)
          ..moveTo(10.6, 8.4)
          ..lineTo(9.6, 4.8)
          ..moveTo(16.3, 7)
          ..lineTo(16.5, 3.4)
          ..moveTo(21.8, 8.2)
          ..lineTo(23.2, 4.8)
          ..moveTo(26.6, 11.4)
          ..lineTo(28.8, 8.6),
        thin,
      );
  }

  void _bulb(Canvas canvas, Paint line, Paint thin) {
    final glass = Path()
      ..moveTo(12.4, 22.6)
      ..cubicTo(12.2, 18.8, 7.4, 17.4, 7.6, 11.8)
      ..cubicTo(7.8, 6.8, 11.6, 4, 16, 4)
      ..cubicTo(20.6, 4, 24.4, 7, 24.4, 11.8)
      ..cubicTo(24.4, 17.4, 19.8, 18.8, 19.6, 22.6)
      ..close();
    canvas
      ..drawPath(glass, _fill(const Color(0xFFFFF3A6)))
      ..drawPath(glass, line)
      ..drawPath(
        Path()
          ..moveTo(14, 22)
          ..lineTo(13, 14)
          ..quadraticBezierTo(14.6, 11.6, 15.4, 14)
          ..quadraticBezierTo(16.2, 16, 16.8, 13.8)
          ..quadraticBezierTo(17.8, 11.6, 19, 14)
          ..lineTo(18, 22),
        thin,
      )
      ..drawLine(const Offset(12.4, 25.2), const Offset(19.8, 24.8), line)
      ..drawLine(const Offset(13, 27.8), const Offset(19.2, 27.4), line)
      ..drawLine(const Offset(15, 30), const Offset(17.2, 29.9), line)
      ..drawPath(
        Path()
          ..moveTo(4.6, 11.8)
          ..lineTo(1.8, 11.6)
          ..moveTo(6.6, 5.2)
          ..lineTo(4.4, 3.2)
          ..moveTo(25.8, 5.2)
          ..lineTo(28, 3)
          ..moveTo(27.4, 11.8)
          ..lineTo(30.2, 11.8),
        thin,
      );
  }

  /// An open book: an A on one page, a small star on the other.
  void _book(Canvas canvas, Paint line, Paint thin) {
    final left = Path()
      ..moveTo(16, 9)
      ..cubicTo(12.4, 5.8, 7.4, 5.4, 2.4, 6.8)
      ..lineTo(2.2, 25)
      ..cubicTo(7.6, 23.8, 12.6, 24.2, 16, 27.4);
    final right = Path()
      ..moveTo(16, 9)
      ..cubicTo(19.8, 5.6, 24.8, 5.2, 29.8, 6.6)
      ..lineTo(29.6, 24.8)
      ..cubicTo(24.4, 23.8, 19.4, 24.4, 16, 27.4);
    final star = Path();
    for (var i = 0; i <= 5; i++) {
      final p = const Offset(22.8, 15.4) + Offset.fromDirection(-math.pi / 2 + i * 4 * math.pi / 5, 4.4);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas
      ..drawPath(left, _fill(const Color(0xCCFFFFFF)))
      ..drawPath(right, _fill(const Color(0xCCFFFFFF)))
      ..drawPath(star, _fill(const Color(0xFFFFE45C)))
      ..drawPath(star, thin)
      ..drawPath(
        Path()
          ..moveTo(5.8, 19.6)
          ..lineTo(9.3, 10.4)
          ..lineTo(12.6, 20)
          ..moveTo(7.2, 16.6)
          ..lineTo(11.6, 16.8),
        line,
      )
      ..drawPath(left, line)
      ..drawPath(right, line)
      ..drawLine(const Offset(16, 9), const Offset(16, 27.2), thin);
  }

  /// Three sliders: all the settings pages behind one tab.
  void _sliders(Canvas canvas, Paint line) {
    for (final (y, x, fill) in const [(8.0, 21.0, Color(0xFFFFC98A)), (16.4, 10.0, Color(0xFFFFA8C8)), (24.8, 18.0, Color(0xFF9FD8F5))]) {
      canvas
        ..drawLine(Offset(3, y + 0.3), Offset(29.2, y - 0.3), line)
        ..drawCircle(Offset(x, y), 3.4, _fill(fill))
        ..drawCircle(Offset(x, y), 3.4, line);
    }
  }

  @override
  bool shouldRepaint(DrawnIconPainter old) => old.icon != icon || old.color != color;
}
