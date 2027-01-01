/// The little drawings that lead to the hints (`r3-scribble-flow` D3):
/// ballpoint doodles on a dab of highlighter, which no other doodle has.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../notebook_ui/sketch.dart';
import '../notebook_ui/theme.dart';
import 'mulberry.dart';
import 'spec.dart';

enum HintDoodle { bulb, question, magnifier, key, signpost, lantern }

/// The least side of an icon, which is its touch area.
const double kHintTap = 48;

/// A hint icon at its place.
@immutable
class PlacedIcon {
  const PlacedIcon(this.doodle, this.place, this.seed, {required this.toFull});

  final HintDoodle doodle;
  final Turned place;
  final int seed;

  /// It leads from Low to Full; else from Off to Low.
  final bool toFull;
}

/// The drawings of a page: two for Low, which may both be used, and another
/// for Full.
List<HintDoodle> doodlesFor(int seed) => Mulberry32.stream(seed, 'hint icons').shuffled(HintDoodle.values).take(3).toList();

class HintIconPainter extends CustomPainter {
  const HintIconPainter(this.doodle, this.seed);

  final HintDoodle doodle;
  final int seed;

  static const ink = Color(0xFF2F4FA8);

  @override
  void paint(Canvas canvas, Size size) {
    final hand = Hand(seed), s = size.shortestSide;
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(hand.j(0.2))
      ..scale(s / 100);
    // The dab: two quick strokes of the highlighter.
    final dab = Paint()
      ..color = NotebookPalette.yellow.withValues(alpha: 0.75)
      ..blendMode = BlendMode.multiply;
    canvas
      ..drawPath(hand.swash(const Rect.fromLTRB(-35, -21, 31, 4)), dab)
      ..drawPath(hand.swash(const Rect.fromLTRB(-29, 2, 36, 27)), dab);
    final pen = penPaint(ink, width: 4.2), thin = penPaint(ink, width: 3);
    // A few rays round it.
    for (final a in const [-152, -118, -62, -28]) {
      final t = (a + hand.j(5)) * math.pi / 180, u = Offset(math.cos(t), math.sin(t));
      final p = Path();
      hand.line(p, u * 42, u * (50 + hand.j(3)), wobble: 0.8, overshoot: 0);
      canvas.drawPath(p, thin);
    }
    final p = Path(), q = Path();
    switch (doodle) {
      case HintDoodle.bulb:
        p
          ..moveTo(-9, 15)
          ..cubicTo(-10, 6, -23, 1, -22, -13)
          ..cubicTo(-21, -28, -9, -34, 1, -33)
          ..cubicTo(14, -32, 23, -22, 22, -10)
          ..cubicTo(21, 2, 10, 6, 10, 16);
        q
          ..moveTo(-10, 17)
          ..quadraticBezierTo(0, 20, 11, 16)
          ..moveTo(-9, 23)
          ..quadraticBezierTo(1, 27, 10, 22)
          ..moveTo(-5, 29)
          ..quadraticBezierTo(0, 34, 6, 28)
          ..moveTo(-4, 14)
          ..cubicTo(-4, 2, -11, -9, -5, -11)
          ..cubicTo(-1, -12, -2, -3, 1, -3)
          ..cubicTo(4, -3, 2, -12, 7, -11)
          ..cubicTo(11, -9, 5, 2, 5, 14);
      case HintDoodle.question:
        // In a cloud of thought.
        p
          ..moveTo(-24, 13)
          ..cubicTo(-40, 10, -37, -9, -25, -9)
          ..cubicTo(-28, -27, -8, -33, -2, -23)
          ..cubicTo(6, -36, 28, -29, 24, -12)
          ..cubicTo(39, -9, 38, 11, 23, 12)
          ..cubicTo(18, 23, 3, 23, -2, 16)
          ..cubicTo(-9, 23, -21, 22, -25, 12);
        q
          ..moveTo(-8, -9)
          ..cubicTo(-7, -19, 10, -19, 9, -8)
          ..cubicTo(8, -1, 0, -1, 0, 6)
          ..moveTo(0, 11.5)
          ..lineTo(0.4, 12)
          ..addOval(const Rect.fromLTWH(-25, 24, 7, 6))
          ..addOval(const Rect.fromLTWH(-33, 33, 4, 4));
      case HintDoodle.magnifier:
        p
          ..addOval(const Rect.fromLTWH(-25, -31, 39, 38))
          ..moveTo(10, 3)
          ..lineTo(28, 24)
          ..moveTo(13, 0)
          ..lineTo(32, 21)
          ..moveTo(28, 24)
          ..quadraticBezierTo(33, 26, 32, 21);
        q
          ..moveTo(-18, -12)
          ..quadraticBezierTo(-16, -23, -5, -25);
      case HintDoodle.key:
        p
          ..addOval(const Rect.fromLTWH(-34, -18, 29, 28))
          ..moveTo(-6, -7)
          ..lineTo(33, 3)
          ..moveTo(-7, -1)
          ..lineTo(32, 9)
          ..lineTo(33, 3)
          ..moveTo(28, 9)
          ..lineTo(25, 21)
          ..lineTo(19, 19)
          ..lineTo(21, 8)
          ..moveTo(14, 6)
          ..lineTo(12, 15)
          ..lineTo(7, 14)
          ..lineTo(8, 4);
        q.addOval(const Rect.fromLTWH(-28, -8, 9, 9));
      case HintDoodle.signpost:
        p
          ..moveTo(-3, -32)
          ..lineTo(-4, 31)
          ..moveTo(3, -32)
          ..lineTo(3, 31)
          ..moveTo(-22, -24)
          ..lineTo(20, -26)
          ..lineTo(33, -16)
          ..lineTo(21, -6)
          ..lineTo(-22, -7)
          ..lineTo(-22, -25);
        q
          ..moveTo(-14, -15)
          ..lineTo(18, -16)
          ..moveTo(11, -20.5)
          ..lineTo(18, -16)
          ..lineTo(12, -11)
          ..moveTo(-15, 32)
          ..lineTo(-10, 25)
          ..lineTo(-6, 32)
          ..lineTo(5, 31)
          ..lineTo(9, 25)
          ..lineTo(13, 32);
      case HintDoodle.lantern:
        p
          ..moveTo(-17, 24)
          ..lineTo(-20, -11)
          ..lineTo(19, -12)
          ..lineTo(17, 24)
          ..lineTo(-18, 24)
          ..moveTo(-22, -11)
          ..quadraticBezierTo(-10, -25, 0, -25)
          ..quadraticBezierTo(12, -25, 21, -12)
          ..moveTo(-7, -25)
          ..cubicTo(-8, -38, 8, -38, 7, -25);
        q
          ..moveTo(0, 18)
          ..cubicTo(-10, 12, -5, 3, 0, -5)
          ..cubicTo(6, 3, 10, 12, 0, 18)
          ..moveTo(-20, 29)
          ..lineTo(20, 28);
    }
    canvas
      ..drawPath(p, pen)
      ..drawPath(q, thin)
      ..restore();
  }

  @override
  bool shouldRepaint(HintIconPainter old) => old.doodle != doodle || old.seed != seed;
}
