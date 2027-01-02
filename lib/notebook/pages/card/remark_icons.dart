import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/remarks.dart' show RemarkIcon;
import '../../../notebook_ui/notebook_ui.dart';
import '../../../scribbles/hint_icons.dart' show HintIconPainter;

/// The small ballpoint drawing at the head of a remark, on a square of 40 as
/// the icons of the card's kinds are, and the stars that come with it: drawn
/// once as [stars] goes from 0 to 1, then still.
class RemarkIconPainter extends CustomPainter {
  const RemarkIconPainter(this.icon, {this.stars = 1});

  final RemarkIcon icon;
  final double stars;

  static const double side = 40;
  static const ink = HintIconPainter.ink;

  @override
  void paint(Canvas canvas, Size size) {
    final k = math.min(size.width, size.height) / side;
    canvas
      ..save()
      ..translate((size.width - side * k) / 2, (size.height - side * k) / 2)
      ..scale(k);
    final width = math.max(2.1, 1.25 / k);
    void draw(Path p, double w, [double alpha = 1]) {
      canvas.drawPath(p, penPaint(ink.withValues(alpha: alpha), width: width * w));
      // The pen goes over its own line once more, not quite in place.
      canvas.drawPath(p.shift(const Offset(0.5, -0.35)), penPaint(ink.withValues(alpha: 0.35 * alpha), width: width * w * 0.7));
    }

    final d = _drawings[icon]!;
    for (final l in d.lines) {
      draw(_through(l), 1);
    }
    for (final l in d.thin) {
      draw(_through(l), 0.7, 0.75);
    }
    for (final (i, (x, y, r)) in d.dots.indexed) {
      // The dots that are left out grow fainter.
      final faint = icon == RemarkIcon.fadingDots ? 1 - 0.38 * i : 1.0;
      canvas.drawCircle(Offset(x, y), r, Paint()..color = ink.withValues(alpha: faint));
    }
    for (final (x, y, r) in d.rings) {
      draw(Path()..addOval(Rect.fromCenter(center: Offset(x, y), width: 2 * r, height: 1.92 * r)), 1);
    }
    for (final (i, (x, y, r)) in const [(36.0, 5.0, 4.2), (3.6, 8.0, 2.8), (37.0, 33.0, 2.6)].indexed) {
      final t = ((stars * 3 - i) / 1).clamp(0.0, 1.0);
      if (t > 0) canvas.drawPath(_star(Offset(x, y), r * t), Paint()..color = NotebookPalette.orange);
    }
    canvas.restore();
  }

  static Path _star(Offset c, double r) {
    final p = Path()..moveTo(c.dx, c.dy - r);
    for (var i = 1; i <= 4; i++) {
      final a = -math.pi / 2 + i * math.pi / 2, half = a - math.pi / 4;
      final waist = c + Offset(math.cos(half), math.sin(half)) * r * 0.16, tip = c + Offset(math.cos(a), math.sin(a)) * r;
      p.quadraticBezierTo(waist.dx, waist.dy, tip.dx, tip.dy);
    }
    return p..close();
  }

  /// A round line through the points; a point given twice is a corner.
  static Path _through(List<(double, double)> l) {
    final p = Path()..moveTo(l.first.$1, l.first.$2);
    for (var i = 1; i < l.length; i++) {
      final b = l[i - 1], c = l[i];
      if (b == c) continue;
      final a = i > 1 ? l[i - 2] : b, d = i + 1 < l.length ? l[i + 1] : c;
      // At a corner the neighbour beyond it does not pull.
      p.cubicTo(b.$1 + (a == b ? 0 : (c.$1 - a.$1) / 6), b.$2 + (a == b ? 0 : (c.$2 - a.$2) / 6), c.$1 - (d == c ? 0 : (d.$1 - b.$1) / 6), c.$2 - (d == c ? 0 : (d.$2 - b.$2) / 6), c.$1, c.$2);
    }
    return p;
  }

  @override
  bool shouldRepaint(RemarkIconPainter old) => old.icon != icon || old.stars != stars;
}

typedef _Line = List<(double, double)>;

class _Drawing {
  const _Drawing(this.lines, {this.thin = const [], this.dots = const [], this.rings = const []});

  final List<_Line> lines, thin;
  final List<(double, double, double)> dots, rings;
}

const _base = [(4.0, 27.0), (36.0, 27.0)];

const _drawings = <RemarkIcon, _Drawing>{
  RemarkIcon.threeDots: _Drawing([], dots: [(20, 11, 4), (11, 26, 4), (29, 26, 4)]),
  RemarkIcon.toothDot: _Drawing([[(36, 27), (25, 27), (25, 27), (21, 14), (21, 14), (17, 27), (17, 27), (4, 27)]], dots: [(21, 35, 2.8)]),
  RemarkIcon.loopBack: _Drawing([[(34, 30), (8, 30), (4, 22), (12, 12), (24, 10), (31, 14)], [(25, 17), (32, 15), (32, 15), (31, 8)]]),
  RemarkIcon.penLift: _Drawing(
    [[(4, 32), (10, 28), (16, 32)], [(20, 24), (22, 17), (22, 17), (32, 5), (32, 5), (37, 9), (37, 9), (27, 21), (27, 21), (20, 24)]],
    thin: [[(18, 30), (18, 26)], [(27, 31), (31, 28), (36, 32)]],
  ),
  RemarkIcon.dotUnderLine: _Drawing([[(6, 12), (8, 19), (20, 21), (32, 19), (34, 12)]], dots: [(20, 32, 3.4)]),
  RemarkIcon.tailUnderLine: _Drawing([[(24, 10), (27, 20), (24, 30), (12, 36)]], thin: [[(4, 22), (36, 22)]]),
  RemarkIcon.tail: _Drawing([[(6, 10), (20, 10), (29, 14), (30, 24), (22, 33), (10, 31), (7, 26)]]),
  RemarkIcon.ringTwoDots: _Drawing([], dots: [(14, 8, 3), (26, 8, 3)], rings: [(20, 25, 10)]),
  RemarkIcon.arrowLeft: _Drawing([[(36, 20), (20, 19), (5, 20)], [(13, 11), (5, 20), (5, 20), (13, 29)]]),
  RemarkIcon.fadingDots: _Drawing([[(6, 14), (34, 14)]], dots: [(10, 27, 3.2), (20, 27, 3.2), (30, 27, 3.2)]),
  RemarkIcon.corner: _Drawing([[(6, 9), (31, 9), (31, 9), (31, 34)]], thin: [[(25, 4), (37, 4), (37, 4), (37, 16)]]),
  RemarkIcon.gap: _Drawing([[(6, 8), (33, 8), (33, 8), (33, 34)], [(10, 19), (10, 34)]], thin: [[(4, 12), (7, 14)], [(14, 12), (17, 15)]]),
  RemarkIcon.ruler: _Drawing(
    [[(4, 13), (36, 13), (36, 13), (36, 28), (36, 28), (4, 28), (4, 28), (4, 13)]],
    thin: [[(10, 13), (10, 20)], [(16, 13), (16, 18)], [(22, 13), (22, 20)], [(28, 13), (28, 18)]],
  ),
  RemarkIcon.washingLine: _Drawing(
    [[(3, 9), (20, 12), (37, 9)], [(9, 11), (9, 28), (9, 28), (17, 28), (17, 28), (17, 12)], [(24, 12), (24, 23), (24, 23), (32, 23), (32, 23), (32, 11)]],
  ),
  RemarkIcon.mask: _Drawing(
    [[(5, 12), (20, 15), (35, 12), (34, 24), (26, 29), (20, 23), (14, 29), (6, 24), (5, 12)]],
    thin: [[(10, 19), (13, 17), (16, 20)], [(24, 20), (27, 17), (30, 19)]],
  ),
  RemarkIcon.hat: _Drawing([[(11, 6), (20, 12), (29, 6)], [(9, 19), (9, 34), (9, 34), (30, 19), (30, 19), (30, 34)]]),
  RemarkIcon.twoDots: _Drawing([[(8, 28), (20, 31), (32, 28)]], dots: [(13, 15, 3.8), (27, 15, 3.8)]),
  RemarkIcon.feather: _Drawing(
    [[(7, 35), (16, 24), (33, 6)], [(33, 6), (17, 9), (10, 20), (12, 27), (22, 26), (31, 17), (33, 6)]],
    thin: [[(17, 23), (16, 15)], [(21, 19), (28, 18)]],
  ),
  RemarkIcon.humps: _Drawing([[(3, 28), (8, 13), (13, 27), (19, 13), (24, 27), (30, 13), (36, 28)]]),
  RemarkIcon.tick: _Drawing([[(8, 30), (18, 33), (30, 30)], [(24, 6), (17, 19)]]),
  RemarkIcon.hook: _Drawing([[(22, 8), (21, 16), (28, 22), (24, 31), (13, 31)]], dots: [(22, 4, 2)]),
  RemarkIcon.wave: _Drawing([[(5, 21), (11, 13), (20, 19), (29, 25), (35, 16)]]),
  RemarkIcon.twoTicks: _Drawing([[(11, 9), (17, 22)], [(23, 6), (29, 19)]], thin: [[(6, 32), (34, 32)]]),
  RemarkIcon.ring: _Drawing([], rings: [(20, 20, 12)]),
  RemarkIcon.topLine: _Drawing([[(3, 10), (37, 10)], [(12, 10), (12, 32)], [(28, 10), (28, 32)], [(28, 20), (20, 17), (19, 26), (27, 25)]]),
  RemarkIcon.twoArrows: _Drawing([[(10, 5), (10, 33)], [(4, 26), (10, 34), (10, 34), (16, 26)], [(19, 12), (36, 12)], [(30, 6), (37, 12), (37, 12), (30, 18)]]),
  RemarkIcon.box: _Drawing([[(8, 33), (8, 7), (8, 7), (32, 7), (32, 7), (32, 33)], [(14, 19), (26, 19)]], thin: [[(8, 34), (15, 34)], [(19, 34), (24, 34)], [(28, 34), (32, 34)]]),
  RemarkIcon.stack: _Drawing([[(11, 9), (29, 9)], [(13, 20), (27, 20)], [(5, 31), (35, 31)]]),
  RemarkIcon.square: _Drawing([[(6, 6), (34, 6), (34, 6), (34, 34), (34, 34), (6, 34), (6, 34), (6, 6)]], thin: [[(20, 8), (20, 32)], [(8, 20), (32, 20)]]),
  RemarkIcon.bigSmall: _Drawing([[(3, 12), (16, 8), (23, 15), (18, 25), (8, 28)], [(25, 24), (32, 22), (36, 26), (33, 31), (28, 33)]]),
  RemarkIcon.puff: _Drawing([[(4, 14), (20, 15), (25, 9), (20, 5), (16, 9)], [(4, 21), (30, 21), (36, 15), (31, 11)], [(4, 28), (20, 28), (25, 32), (20, 36)]]),
  RemarkIcon.bulb: _Drawing(
    [[(15, 27), (13, 21), (8, 14), (12, 6), (20, 3), (28, 6), (32, 14), (27, 21), (25, 27), (15, 27)], [(15, 31), (25, 31)], [(17, 35), (23, 35)]],
    thin: [[(17, 26), (16, 16), (20, 19), (24, 16), (23, 26)]],
  ),
  RemarkIcon.dot: _Drawing([_base], dots: [(20, 13, 4.4)]),
};
