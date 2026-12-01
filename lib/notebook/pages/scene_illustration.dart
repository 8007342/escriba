/// Hand-sketched notebook illustrations of Tlatoani & Macron for progressive
/// cloze fill-in-the-blank scenes (cafe, library, garden).
///
/// Static vector ink + watercolor wash: zero raster bloat, zero idle frames.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../notebook_ui/notebook_ui.dart';

/// Compact hand-sketched vignette for a curated scene (`cafe`, `library`, `garden`).
class TlatoaniMacronScene extends StatelessWidget {
  const TlatoaniMacronScene({
    super.key,
    required this.sceneKey,
    this.title = '',
    this.height = 96,
  });

  final String sceneKey;
  final String title;
  final double height;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Container(
      key: Key('scene-$sceneKey'),
      height: height,
      decoration: BoxDecoration(
        color: NotebookPalette.paper.withValues(alpha: 0.85),
        border: Border.all(color: NotebookPalette.pencil.withValues(alpha: 0.45), width: 1.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: TlatoaniMacronScenePainter(sceneKey)),
          ),
          if (title.isNotEmpty)
            Positioned(
              left: 8,
              top: 4,
              child: Text(
                title,
                style: HandStyles.small(m, color: NotebookPalette.pencil),
              ),
            ),
        ],
      ),
    );
  }
}

class TlatoaniMacronScenePainter extends CustomPainter {
  const TlatoaniMacronScenePainter(this.sceneKey);

  final String sceneKey;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()
      ..color = NotebookPalette.ink.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final washWarm = Paint()
      ..color = const Color(0x28D49A4A)
      ..style = PaintingStyle.fill;
    final washSage = Paint()
      ..color = const Color(0x284C9B6A)
      ..style = PaintingStyle.fill;
    final washSky = Paint()
      ..color = const Color(0x243E6FB0)
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;
    final groundY = h * 0.84;

    // Soft background wash + horizon line.
    if (sceneKey == 'garden') {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, groundY), washSky);
      canvas.drawRect(Rect.fromLTWH(0, groundY, w, h - groundY), washSage);
    } else if (sceneKey == 'library') {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), washWarm);
    } else {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, groundY), washWarm);
    }
    canvas.drawLine(Offset(10, groundY), Offset(w - 10, groundY), ink);

    // Scene props.
    if (sceneKey == 'library') {
      _drawLibraryProps(canvas, w, h, groundY, ink, washSky);
    } else if (sceneKey == 'garden') {
      _drawGardenProps(canvas, w, h, groundY, ink, washSage);
    } else {
      _drawCafeProps(canvas, w, h, groundY, ink, washSky);
    }

    // Draw our two notebook companions: Tlatoani (left) & Macron (right).
    _drawTlatoani(canvas, Offset(w * 0.28, groundY), h * 0.44, ink, washSage);
    _drawMacron(canvas, Offset(w * 0.72, groundY), h * 0.42, ink, washSky);
  }

  void _drawTlatoani(Canvas canvas, Offset base, double scale, Paint ink, Paint featherFill) {
    final headCenter = Offset(base.dx, base.dy - scale * 0.82);
    final r = scale * 0.22;
    // Tunic body
    final body = Path()
      ..moveTo(base.dx - r * 1.1, base.dy)
      ..lineTo(base.dx - r * 0.8, base.dy - scale * 0.58)
      ..lineTo(base.dx + r * 0.8, base.dy - scale * 0.58)
      ..lineTo(base.dx + r * 1.1, base.dy)
      ..close();
    canvas.drawPath(body, featherFill);
    canvas.drawPath(body, ink);
    // Head + cheerful smile
    canvas.drawCircle(headCenter, r, ink);
    canvas.drawCircle(Offset(headCenter.dx - r * 0.3, headCenter.dy - r * 0.1), 1.2, ink);
    canvas.drawCircle(Offset(headCenter.dx + r * 0.3, headCenter.dy - r * 0.1), 1.2, ink);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy + r * 0.15), width: r * 0.8, height: r * 0.5),
      0.2,
      math.pi - 0.4,
      false,
      ink,
    );
    // Feathered penache (copilli)
    for (var i = -2; i <= 2; i++) {
      final angle = -math.pi / 2 + i * 0.28;
      final p0 = Offset(headCenter.dx + math.cos(angle) * r, headCenter.dy + math.sin(angle) * r);
      final p1 = Offset(headCenter.dx + math.cos(angle) * (r * 2.0), headCenter.dy + math.sin(angle) * (r * 2.0));
      canvas.drawLine(p0, p1, ink);
    }
    // Holding a little calligraphy quill
    canvas.drawLine(
      Offset(base.dx + r * 0.85, base.dy - scale * 0.35),
      Offset(base.dx + r * 1.7, base.dy - scale * 0.72),
      ink,
    );
  }

  void _drawMacron(Canvas canvas, Offset base, double scale, Paint ink, Paint scarfFill) {
    final headCenter = Offset(base.dx, base.dy - scale * 0.8);
    final r = scale * 0.22;
    // Coat + little scarf
    final body = Path()
      ..moveTo(base.dx - r * 1.0, base.dy)
      ..lineTo(base.dx - r * 0.75, base.dy - scale * 0.55)
      ..lineTo(base.dx + r * 0.75, base.dy - scale * 0.55)
      ..lineTo(base.dx + r * 1.0, base.dy)
      ..close();
    canvas.drawPath(body, scarfFill);
    canvas.drawPath(body, ink);
    canvas.drawCircle(headCenter, r, ink);
    canvas.drawCircle(Offset(headCenter.dx - r * 0.3, headCenter.dy - r * 0.1), 1.2, ink);
    canvas.drawCircle(Offset(headCenter.dx + r * 0.3, headCenter.dy - r * 0.1), 1.2, ink);
    canvas.drawArc(
      Rect.fromCenter(center: Offset(headCenter.dx, headCenter.dy + r * 0.15), width: r * 0.75, height: r * 0.45),
      0.2,
      math.pi - 0.4,
      false,
      ink,
    );
    // Beret / cap tilted slightly
    final beret = Path()
      ..moveTo(headCenter.dx - r * 1.1, headCenter.dy - r * 0.75)
      ..quadraticBezierTo(headCenter.dx, headCenter.dy - r * 1.75, headCenter.dx + r * 1.15, headCenter.dy - r * 0.65)
      ..close();
    canvas.drawPath(beret, scarfFill);
    canvas.drawPath(beret, ink);
    // Open notebook in hand
    canvas.drawRect(
      Rect.fromLTWH(base.dx - r * 1.65, base.dy - scale * 0.48, r * 0.9, r * 0.65),
      ink,
    );
  }

  void _drawCafeProps(Canvas canvas, double w, double h, double groundY, Paint ink, Paint fill) {
    // Center cafe bistro table with two steaming cups
    final cx = w * 0.5;
    final tableY = groundY - h * 0.26;
    canvas.drawLine(Offset(cx - 24, tableY), Offset(cx + 24, tableY), ink);
    canvas.drawLine(Offset(cx, tableY), Offset(cx, groundY), ink);
    canvas.drawLine(Offset(cx - 12, groundY), Offset(cx + 12, groundY), ink);
    // Two cups + steam wisps
    for (final dx in [-11.0, 9.0]) {
      final cup = Rect.fromLTWH(cx + dx - 4, tableY - 8, 8, 8);
      canvas.drawRect(cup, fill);
      canvas.drawRect(cup, ink);
      canvas.drawLine(Offset(cx + dx, tableY - 11), Offset(cx + dx + 2, tableY - 17), ink);
    }
  }

  void _drawLibraryProps(Canvas canvas, double w, double h, double groundY, Paint ink, Paint fill) {
    // Bookshelf in the middle + stacked books
    final shelf = Rect.fromLTWH(w * 0.41, h * 0.22, w * 0.18, groundY - h * 0.22);
    canvas.drawRect(shelf, ink);
    for (var row = 1; row <= 2; row++) {
      final y = shelf.top + shelf.height * row / 3;
      canvas.drawLine(Offset(shelf.left, y), Offset(shelf.right, y), ink);
      for (var b = 0; b < 4; b++) {
        final bx = shelf.left + 4 + b * ((shelf.width - 10) / 4);
        canvas.drawRect(Rect.fromLTWH(bx, y - 12, 6, 12), fill);
        canvas.drawRect(Rect.fromLTWH(bx, y - 12, 6, 12), ink);
      }
    }
  }

  void _drawGardenProps(Canvas canvas, double w, double h, double groundY, Paint ink, Paint fill) {
    // Sun + flowering courtyard tree in center
    canvas.drawCircle(Offset(w * 0.88, h * 0.22), 9, ink);
    final cx = w * 0.5;
    canvas.drawLine(Offset(cx, groundY), Offset(cx, h * 0.44), ink);
    canvas.drawCircle(Offset(cx, h * 0.36), h * 0.18, fill);
    canvas.drawCircle(Offset(cx, h * 0.36), h * 0.18, ink);
    canvas.drawCircle(Offset(cx - 12, h * 0.42), h * 0.12, fill);
    canvas.drawCircle(Offset(cx + 12, h * 0.42), h * 0.12, fill);
  }

  @override
  bool shouldRepaint(covariant TlatoaniMacronScenePainter oldDelegate) => oldDelegate.sceneKey != sceneKey;
}
