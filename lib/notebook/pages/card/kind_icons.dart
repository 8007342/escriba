import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../notebook_ui/notebook_ui.dart';
import 'card_theme.dart';

/// The icon of a kind of card, drawn with a ballpoint on a square of [side].
/// Marker goes under it where it is used.
class KindIconPainter extends CustomPainter {
  const KindIconPainter(this.kind, {this.color = NotebookPalette.ink});

  final CardTheme kind;
  final Color color;

  /// The drawing's own units.
  static const double side = 40;

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width, size.height) / side;
    canvas.save();
    canvas.translate((size.width - side * k) / 2, (size.height - side * k) / 2);
    canvas.scale(k);
    final hand = Hand.of('kind-${kind.name}');
    // Thin enough for a ballpoint, never under a pixel and a bit.
    final width = math.max(1.9, 1.25 / k);
    void draw(Path p, {double w = 1, bool filled = false}) {
      if (filled) canvas.drawPath(p, Paint()..color = NotebookPalette.paper);
      canvas.drawPath(p, penPaint(color, width: width * w));
      // The pen goes over its own line once more, not quite in place.
      canvas.drawPath(p.shift(const Offset(0.5, -0.35)), penPaint(color.withValues(alpha: 0.35 * color.a), width: width * w * 0.7));
    }

    switch (kind) {
      case CardTheme.copy:
        // The same line twice: once there, once under the pencil.
        Path wave(double y) => Path()
          ..moveTo(4, y + 5)
          ..cubicTo(7, y - 7, 11, y - 7, 12, y + 1)
          ..cubicTo(13, y + 9, 18, y + 7, 19, y)
          ..cubicTo(20, y - 5, 24, y - 4, 25, y + 2);
        draw(wave(9));
        final path = wave(29).computeMetrics().first;
        draw(path.extractPath(0, path.length * 0.8));
        _pencil(canvas, draw, hand, const Offset(21.5, 27.5));
      case CardTheme.sound:
        // An open mouth, and what comes out of it.
        final lips = Path()
          ..moveTo(3, 20)
          ..cubicTo(6, 13, 10, 10, 13, 12)
          ..cubicTo(16, 10, 20, 13, 23, 20)
          ..cubicTo(20, 29, 6, 29, 3, 20)
          ..close();
        draw(lips, filled: true);
        final open = Path()
          ..moveTo(6.5, 20)
          ..quadraticBezierTo(13, 14.5, 19.5, 20)
          ..quadraticBezierTo(13, 26, 6.5, 20)
          ..close();
        canvas.drawPath(open, Paint()..color = color);
        canvas.drawPath(
          Path()
            ..moveTo(9.5, 18.2)
            ..quadraticBezierTo(13, 16.4, 16.5, 18.2)
            ..lineTo(15.8, 19.4)
            ..lineTo(10.2, 19.4)
            ..close(),
          Paint()..color = NotebookPalette.paper,
        );
        for (final (a, b, c) in const [(Offset(26.5, 15), Offset(29, 20), Offset(26.5, 25)), (Offset(30.5, 11.5), Offset(34.5, 20), Offset(30.5, 28.5)), (Offset(34.8, 8.5), Offset(40, 20), Offset(34.8, 31.5))]) {
          draw(Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(b.dx, b.dy, c.dx, c.dy));
        }
      case CardTheme.hear:
        final ear = Path()
          ..moveTo(15, 25)
          ..cubicTo(11, 20, 11, 6, 23, 5)
          ..cubicTo(34, 4.5, 37, 15, 32, 22)
          ..cubicTo(29, 26, 27, 28, 26.5, 31)
          ..cubicTo(25.5, 37, 17, 37.5, 16, 31.5);
        draw(ear, filled: true);
        draw(Path()
          ..moveTo(17.5, 17)
          ..cubicTo(17.5, 9, 28.5, 8, 29, 15)
          ..cubicTo(29.2, 19, 25, 20, 23.5, 23)
          ..cubicTo(22.8, 25, 24, 27, 21.5, 28.5));
        draw(Path()
          ..moveTo(21, 17.5)
          ..quadraticBezierTo(23, 14, 25, 16));
        // Sound coming in.
        for (final (x, h) in const [(7.5, 6.0), (3.0, 10.0)]) {
          draw(Path()
            ..moveTo(x + 2, 17 - h)
            ..quadraticBezierTo(x - 2.4, 17, x + 2, 17 + h));
        }
      case CardTheme.name:
        // A luggage tag on its string.
        canvas.save();
        canvas.translate(22, 23);
        canvas.rotate(-0.22);
        final tag = Path()
          ..moveTo(-8, -9)
          ..lineTo(16, -9.4)
          ..lineTo(16.4, 9)
          ..lineTo(-8, 9.3)
          ..lineTo(-15, 3.5)
          ..lineTo(-15, -3.5)
          ..close();
        draw(tag, filled: true);
        draw(Path()..addOval(Rect.fromCircle(center: const Offset(-9.6, 0), radius: 2)));
        final lines = Path();
        hand.line(lines, const Offset(-3, -3), const Offset(12, -3), wobble: 0.5, overshoot: 0.4);
        hand.line(lines, const Offset(-3, 3.4), const Offset(7, 3.4), wobble: 0.5, overshoot: 0.4);
        draw(lines);
        canvas.restore();
        draw(Path()
          ..moveTo(12.6, 25)
          ..cubicTo(2, 24, 1, 10, 9, 6)
          ..cubicTo(14, 3.5, 17, 8, 12, 11));
      case CardTheme.meaning:
        // What one thinks of: "=" in a thought cloud.
        const bumps = [Offset(10, 21), Offset(5.5, 14), Offset(10.5, 7), Offset(19, 4.5), Offset(28, 5.5), Offset(34.5, 11), Offset(34, 19), Offset(26, 23.5), Offset(17.5, 24.5)];
        final cloud = Path()..moveTo(bumps.first.dx, bumps.first.dy);
        for (var i = 0; i < bumps.length; i++) {
          final a = bumps[i], b = bumps[(i + 1) % bumps.length];
          cloud.arcToPoint(b, radius: Radius.circular((b - a).distance * 0.62));
        }
        draw(cloud..close(), filled: true);
        final equals = Path();
        hand.line(equals, const Offset(14, 12), const Offset(26, 11.6), wobble: 0.4, overshoot: 0.4);
        hand.line(equals, const Offset(14, 17.4), const Offset(26, 17), wobble: 0.4, overshoot: 0.4);
        draw(equals, w: 1.25);
        draw(Path()..addOval(Rect.fromCircle(center: const Offset(11.5, 30), radius: 2.6)), filled: true);
        draw(Path()..addOval(Rect.fromCircle(center: const Offset(6.5, 36), radius: 1.5)), filled: true);
      case CardTheme.missing:
        // A word of three signs, the middle one still to be written.
        for (final (x, y) in const [(1.0, 1.0), (28.5, -1.0)]) {
          draw(Path()
            ..moveTo(x, 17)
            ..cubicTo(x + 2, 11, x + 6, 12, x + 5, 20)
            ..cubicTo(x + 4.4, 27, x + 1, 33, x + 5, 32.5 + y)
            ..cubicTo(x + 8, 32, x + 9, 27, x + 10, 24), w: 1.15);
        }
        final gap = Path()..addRect(const Rect.fromLTWH(13, 13, 13, 21));
        canvas.drawPath(gap, Paint()..color = NotebookPalette.paper);
        for (final m in gap.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 5.6) {
            draw(m.extractPath(d, math.min(d + 3.2, m.length)));
          }
        }
        // Where the letter goes.
        final arrow = Path();
        hand.line(arrow, const Offset(19.5, 1), const Offset(19.5, 9.4), wobble: 0.3, overshoot: 0.2);
        hand.line(arrow, const Offset(19.5, 10), const Offset(16, 6.2), wobble: 0.2, overshoot: 0.2);
        hand.line(arrow, const Offset(19.5, 10), const Offset(23, 6.2), wobble: 0.2, overshoot: 0.2);
        draw(arrow);
      case CardTheme.reading:
        final book = Path()
          ..moveTo(20, 11)
          ..cubicTo(15, 6.5, 8, 6.5, 3, 9)
          ..lineTo(3, 31)
          ..cubicTo(8, 28.5, 15, 28.5, 20, 33)
          ..cubicTo(25, 28.5, 32, 28.5, 37, 31)
          ..lineTo(37, 9)
          ..cubicTo(32, 6.5, 25, 6.5, 20, 11)
          ..close();
        draw(book, filled: true);
        final inside = Path();
        hand.line(inside, const Offset(20, 11), const Offset(20, 33), wobble: 0.3, overshoot: 0);
        for (final y in const [14.0, 19.0, 24.0]) {
          hand.line(inside, Offset(7, y), Offset(16, y + 1.6), wobble: 0.4, overshoot: 0.3);
          hand.line(inside, Offset(24, y + 1.6), Offset(33, y), wobble: 0.4, overshoot: 0.3);
        }
        draw(inside, w: 0.85);
    }
    canvas.restore();
  }

  static void _pencil(Canvas canvas, void Function(Path, {double w, bool filled}) draw, Hand hand, Offset tip) {
    canvas.save();
    canvas.translate(tip.dx, tip.dy);
    canvas.rotate(math.pi / 4.6);
    draw(
      Path()
        ..moveTo(0, 0)
        ..lineTo(-3.6, -7)
        ..lineTo(-3.6, -24)
        ..lineTo(3.6, -24)
        ..lineTo(3.6, -7)
        ..close(),
      filled: true,
    );
    final p = Path();
    hand.line(p, const Offset(-3.6, -7), const Offset(3.6, -7), wobble: 0.3, overshoot: 0);
    hand.line(p, const Offset(-3.6, -20), const Offset(3.6, -20), wobble: 0.3, overshoot: 0);
    draw(p, w: 0.8);
    canvas.restore();
  }

  @override
  bool shouldRepaint(KindIconPainter old) => old.kind != kind || old.color != color;
}

/// The form a clue stands in: a speech bubble for a sound, a tag for a name,
/// a sound wave where there is nothing to read. Drawn around and under it.
class ClueFormPainter extends CustomPainter {
  const ClueFormPainter(this.kind);

  final CardTheme kind;

  /// Room at the start and at the end of the clue, in rule spacings.
  static ({double start, double end}) roomFor(CardTheme kind) => switch (kind) {
    CardTheme.sound => (start: 0.42, end: 0.28),
    CardTheme.name => (start: 0.62, end: 0.2),
    _ => (start: 0, end: 0),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final pen = penPaint(NotebookPalette.ink, width: 1.4);
    final paper = Paint()..color = NotebookPalette.paper;
    switch (kind) {
      case CardTheme.sound:
        final r = h * 0.42, left = h * 0.2;
        final p = Path()
          ..moveTo(left + r, h * 0.02)
          ..lineTo(w - r, h * 0.02)
          ..quadraticBezierTo(w, h * 0.02, w, h * 0.46)
          ..quadraticBezierTo(w, h * 0.96, w - r, h * 0.96)
          ..lineTo(left + r, h * 0.96)
          ..quadraticBezierTo(left + h * 0.1, h * 0.94, left + h * 0.04, h * 0.7)
          // The tail, to the mouth.
          ..lineTo(0, h * 0.62)
          ..lineTo(left, h * 0.46)
          ..quadraticBezierTo(left, h * 0.04, left + r, h * 0.02)
          ..close();
        canvas
          ..drawPath(p, paper)
          ..drawPath(p, pen);
      case CardTheme.name:
        final p = Path()
          ..moveTo(h * 0.26, h * 0.04)
          ..lineTo(w, 0)
          ..lineTo(w - 1, h)
          ..lineTo(h * 0.26, h * 0.97)
          ..lineTo(0, h * 0.7)
          ..lineTo(0, h * 0.32)
          ..close();
        canvas
          ..drawPath(p, paper)
          ..drawPath(p, pen)
          ..drawCircle(Offset(h * 0.24, h * 0.5), h * 0.075, pen);
      case CardTheme.hear:
        const bars = [0.25, 0.55, 0.9, 0.5, 0.75, 1.0, 0.6, 0.35, 0.7, 0.4, 0.2];
        final hand = Hand.of('wave');
        final p = Path();
        for (final (i, b) in bars.indexed) {
          final x = w * (i + 0.5) / bars.length;
          hand.line(p, Offset(x, h * (0.5 - b * 0.38)), Offset(x, h * (0.5 + b * 0.38)), wobble: 0.4, overshoot: 0.6);
        }
        canvas.drawPath(p, penPaint(NotebookPalette.ink, width: math.max(1.6, h * 0.05)));
      default:
    }
  }

  @override
  bool shouldRepaint(ClueFormPainter old) => old.kind != kind;
}

/// "Not the same as": two lines, struck through.
class UnequalPainter extends CustomPainter {
  const UnequalPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, hand = Hand.of('unequal');
    final p = Path();
    hand.line(p, Offset(0, h * 0.38), Offset(w, h * 0.36), wobble: 0.3, overshoot: 0.3);
    hand.line(p, Offset(0, h * 0.68), Offset(w, h * 0.66), wobble: 0.3, overshoot: 0.3);
    hand.line(p, Offset(w * 0.75, h * 0.08), Offset(w * 0.25, h * 0.96), wobble: 0.3, overshoot: 0.3);
    canvas.drawPath(p, penPaint(color, width: math.max(1.3, h * 0.09)));
  }

  @override
  bool shouldRepaint(UnequalPainter old) => old.color != color;
}
