import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'sketch.dart';
import 'theme.dart';

/// A fountain pen drawn in ballpoint, nib to the lower left, with the line
/// it is writing: the sign of the calligraphy page.
class FountainPen extends StatelessWidget {
  const FountainPen({super.key, this.size = const Size(64, 34), this.color = NotebookPalette.ink});

  final Size size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(size: size, painter: _FountainPenPainter(color));
}

class _FountainPenPainter extends CustomPainter {
  const _FountainPenPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a sheet 64 by 34.
    canvas
      ..save()
      ..scale(size.width / 64, size.height / 34);
    final line = penPaint(color, width: 1.5), thin = penPaint(color, width: 0.8);
    // What it writes.
    canvas.drawPath(
      Path()
        ..moveTo(12.5, 29.5)
        ..cubicTo(17, 25.5, 19, 33.5, 23.5, 29.5)
        ..cubicTo(27, 26.5, 29, 33, 33, 29.8)
        ..cubicTo(36, 27.6, 39, 31, 43, 29),
      penPaint(color, width: 1.3),
    );
    // The pen lies along x from its point at 0, then leans.
    canvas
      ..translate(11, 29)
      ..rotate(-24 * math.pi / 180);
    final nib = Path()
      ..moveTo(0, 0)
      ..cubicTo(5, -1.2, 8, -4.6, 13.5, -4.2)
      ..lineTo(13.5, 4.2)
      ..cubicTo(8, 4.6, 5, 1.2, 0, 0);
    final grip = Path()
      ..moveTo(13.5, -4.2)
      ..lineTo(21, -5.4)
      ..moveTo(13.5, 4.2)
      ..lineTo(21, 5.4);
    final barrel = Path()
      ..moveTo(21, -6.2)
      ..lineTo(47, -5.6)
      ..cubicTo(52.5, -5, 52.5, 5, 47, 5.6)
      ..lineTo(21, 6.2)
      ..close();
    canvas
      ..drawPath(nib, line)
      ..drawLine(const Offset(1.5, 0), const Offset(8.2, 0), thin)
      ..drawCircle(const Offset(9.4, 0), 1.2, thin)
      ..drawPath(grip, line)
      ..drawPath(barrel, Paint()..color = color.withValues(alpha: 0.12))
      ..drawPath(barrel, line)
      // The band, the clip, and the hatching of its shaded side.
      ..drawLine(const Offset(24.4, -6), const Offset(24.4, 6), thin)
      ..drawLine(const Offset(46, -2), const Offset(31, -2.2), line);
    for (var x = 27.0; x < 47; x += 2.6) {
      canvas.drawLine(Offset(x, 5.4), Offset(x + 2.2, 1.6), thin);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FountainPenPainter old) => old.color != color;
}
