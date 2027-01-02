/// The small ballpoint drawings of a scribble's page (`r4-page` D1, D4): what
/// kind of text it is, and the tools under the sentence.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../notebook_ui/sketch.dart';
import '../notebook_ui/theme.dart';

/// What a kind of sentence is called on the page (null: nothing to say).
String? kindName(String kind) => switch (kind) {
  'tongue_twister' => 'tongue twister',
  'riddle' || 'fact' || 'joke' || 'pun' || 'saying' || 'proverb' || 'story' || 'diary' || 'reminder' || 'dialogue' || 'sign' || 'haiku' || 'poem' || 'email' || 'list' || 'recipe' => kind,
  _ => null,
};

/// The drawing of a kind, on a square of 40.
class KindDoodlePainter extends CustomPainter {
  const KindDoodlePainter(this.kind, {this.color = NotebookPalette.ink});

  final String kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => _drawn(canvas, size, color, (draw, dot) {
    final p = Path();
    switch (kind) {
      case 'tongue_twister':
        // A tongue with a knot in it.
        draw(Path()
          ..moveTo(4, 13)
          ..cubicTo(11, 5, 28, 5, 36, 13));
        draw(Path()
          ..moveTo(12, 12)
          ..cubicTo(10, 22, 29, 20, 27, 28)
          ..cubicTo(25, 36, 13, 34, 14, 27)
          ..cubicTo(15, 20, 31, 24, 28, 12));
      case 'riddle':
        draw(Path()
          ..moveTo(11, 13)
          ..cubicTo(11, 3, 29, 3, 29, 14)
          ..cubicTo(29, 21, 20, 20, 20, 28), 1.3);
        dot(const Offset(20, 35), 2);
      case 'fact':
        // A globe.
        draw(p..addOval(const Rect.fromLTRB(5, 5, 35, 35)));
        draw(Path()
          ..addOval(const Rect.fromLTRB(13, 5, 27, 35))
          ..moveTo(5, 20)
          ..quadraticBezierTo(20, 22, 35, 20));
      case 'joke':
        // A laughing face.
        draw(p..addOval(const Rect.fromLTRB(4, 4, 36, 36)));
        draw(Path()
          ..moveTo(11, 17)
          ..quadraticBezierTo(14, 12, 17, 17)
          ..moveTo(23, 17)
          ..quadraticBezierTo(26, 12, 29, 17)
          ..moveTo(10, 22)
          ..quadraticBezierTo(20, 24, 30, 22)
          ..cubicTo(28, 34, 12, 34, 10, 22));
      case 'pun':
        // Two bubbles that say the same and are not.
        draw(p
          ..addOval(const Rect.fromLTRB(3, 4, 25, 22))
          ..moveTo(8, 21)
          ..lineTo(6, 28)
          ..lineTo(14, 22));
        draw(Path()
          ..moveTo(24, 15)
          ..cubicTo(40, 13, 41, 31, 29, 31)
          ..lineTo(34, 37)
          ..lineTo(25, 31)
          ..cubicTo(16, 31, 15, 26, 16, 22));
        draw(Path()
          ..moveTo(9, 11)
          ..lineTo(19, 11)
          ..moveTo(9, 15)
          ..lineTo(19, 15));
      case 'saying' || 'proverb':
        // Quotation marks; a proverb is an old one, on a scroll.
        if (kind == 'proverb') {
          draw(p
            ..moveTo(9, 9)
            ..lineTo(33, 9)
            ..lineTo(33, 31)
            ..lineTo(9, 31)
            ..close()
            ..addOval(const Rect.fromLTRB(5, 6, 11, 12))
            ..addOval(const Rect.fromLTRB(31, 28, 37, 34)));
        }
        final k = kind == 'proverb' ? 0.55 : 1.0, o = kind == 'proverb' ? const Offset(10.5, 11) : const Offset(1, 2);
        for (final x in const [4.0, 21.0]) {
          Offset at(double a, double b) => o + Offset(x + a, b) * k;
          final a = at(3, 26), b = at(12, 20), c = at(13, 8), d = at(0, 14), e = at(8, 18);
          draw(Path()
            ..moveTo(a.dx, a.dy)
            ..quadraticBezierTo(b.dx, b.dy, c.dx, c.dy)
            ..quadraticBezierTo(d.dx, d.dy - 8 * k, d.dx, d.dy)
            ..quadraticBezierTo(d.dx, e.dy + 2 * k, e.dx, e.dy), 1.2);
        }
      case 'story':
        draw(p
          ..moveTo(20, 11)
          ..quadraticBezierTo(12, 5, 4, 9)
          ..lineTo(4, 31)
          ..quadraticBezierTo(12, 27, 20, 33)
          ..quadraticBezierTo(28, 27, 36, 31)
          ..lineTo(36, 9)
          ..quadraticBezierTo(28, 5, 20, 11)
          ..lineTo(20, 33));
      case 'diary':
        draw(p..addRRect(RRect.fromRectAndRadius(const Rect.fromLTRB(8, 4, 32, 36), const Radius.circular(2))));
        draw(Path()
          ..moveTo(13, 4)
          ..lineTo(13, 36)
          ..addRect(const Rect.fromLTRB(28, 17, 36, 24)));
        draw(Path()
          ..moveTo(22, 15)
          ..cubicTo(19, 10, 15, 14, 21, 19)
          ..cubicTo(27, 14, 25, 10, 22, 15));
      case 'reminder':
        // A string round a finger says it on paper: a bell.
        draw(p
          ..moveTo(7, 29)
          ..cubicTo(13, 25, 9, 9, 20, 8)
          ..cubicTo(31, 9, 27, 25, 33, 29)
          ..close()
          ..moveTo(16, 30)
          ..quadraticBezierTo(20, 37, 24, 30)
          ..moveTo(20, 8)
          ..lineTo(20, 4));
      case 'dialogue':
        draw(p
          ..addOval(const Rect.fromLTRB(3, 4, 29, 21))
          ..moveTo(9, 20)
          ..lineTo(7, 27)
          ..lineTo(15, 21));
        draw(Path()
          ..moveTo(29, 15)
          ..cubicTo(39, 17, 39, 29, 31, 30)
          ..lineTo(33, 36)
          ..lineTo(25, 31)
          ..cubicTo(18, 31, 15, 28, 16, 24));
      case 'sign':
        draw(p
          ..moveTo(19, 36)
          ..lineTo(19, 22)
          ..moveTo(22, 36)
          ..lineTo(22, 22)
          ..addRect(const Rect.fromLTRB(5, 6, 35, 21)));
        draw(Path()
          ..moveTo(10, 11)
          ..lineTo(30, 11)
          ..moveTo(10, 16)
          ..lineTo(24, 16));
      case 'haiku' || 'poem':
        // A feather that writes.
        draw(p
          ..moveTo(7, 35)
          ..cubicTo(12, 24, 18, 14, 34, 5)
          ..cubicTo(36, 18, 27, 28, 13, 27)
          ..moveTo(18, 27)
          ..lineTo(24, 20)
          ..moveTo(14, 23)
          ..cubicTo(13, 15, 20, 8, 34, 5));
      case 'email':
        draw(p
          ..addRect(const Rect.fromLTRB(4, 9, 36, 32))
          ..moveTo(4, 9)
          ..lineTo(20, 23)
          ..lineTo(36, 9));
      case 'list':
        for (final y in const [9.0, 20.0, 31.0]) {
          draw(Path()
            ..moveTo(5, y)
            ..lineTo(8, y + 3)
            ..lineTo(13, y - 4)
            ..moveTo(18, y)
            ..lineTo(35, y));
        }
      case 'recipe':
        // A pot, and steam over it.
        draw(p
          ..moveTo(6, 19)
          ..lineTo(8, 33)
          ..lineTo(31, 33)
          ..lineTo(33, 19)
          ..close()
          ..moveTo(2, 22)
          ..lineTo(7, 22)
          ..moveTo(32, 22)
          ..lineTo(38, 22));
        for (final x in const [14.0, 24.0]) {
          draw(Path()
            ..moveTo(x, 15)
            ..cubicTo(x - 5, 11, x + 5, 8, x, 4));
        }
      default:
    }
  });

  @override
  bool shouldRepaint(KindDoodlePainter old) => old.kind != kind || old.color != color;
}

void _drawn(Canvas canvas, Size size, Color color, void Function(void Function(Path p, [double w]) draw, void Function(Offset at, double r) dot) paint) {
  final k = size.shortestSide / 40, width = math.max(1.9, 1.25 / k);
  canvas
    ..save()
    ..translate((size.width - 40 * k) / 2, (size.height - 40 * k) / 2)
    ..scale(k);
  paint((p, [w = 1]) {
    canvas
      ..drawPath(p, penPaint(color, width: width * w))
      ..drawPath(p.shift(const Offset(0.5, -0.35)), penPaint(color.withValues(alpha: 0.35 * color.a), width: width * w * 0.7));
  }, (at, r) => canvas.drawCircle(at, r, Paint()..color = color));
  canvas.restore();
}

/// How the words sound in Latin letters: a letter of [lang], and over it a
/// small "a".
class SoundsIconPainter extends CustomPainter {
  const SoundsIconPainter(this.lang, this.family, {this.color = NotebookPalette.ink});

  final String lang, family;
  final Color color;

  static const _letter = {'ar': 'ع', 'he': 'א', 'ja': 'あ', 'ko': '가'};

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 40;
    canvas
      ..save()
      ..translate((size.width - 40 * k) / 2, (size.height - 40 * k) / 2)
      ..scale(k);
    void text(String t, String family, double px, Offset at, Color c) {
      final p = TextPainter(
        text: TextSpan(text: t, style: TextStyle(fontFamily: family, fontFamilyFallback: NotebookFonts.fallback, fontSize: px, height: 1, color: c)),
        textDirection: TextDirection.ltr,
      )..layout();
      p.paint(canvas, at - Offset(p.width / 2, p.height / 2));
      p.dispose();
    }

    text('a', NotebookFonts.hand, 21, const Offset(13, 9), color.withValues(alpha: 0.75));
    text(_letter[lang] ?? 'A', family, 27, const Offset(25, 25), color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(SoundsIconPainter old) => old.lang != lang || old.color != color || old.family != family;
}

/// What it all means: a slip of paper, folded, with a word looking out.
class FoldedSlipPainter extends CustomPainter {
  const FoldedSlipPainter({this.color = NotebookPalette.ink, this.open = false});

  final Color color;
  final bool open;

  @override
  void paint(Canvas canvas, Size size) => _drawn(canvas, size, color, (draw, dot) {
    final paper = Path()
      ..moveTo(5, 8)
      ..lineTo(35, 6)
      ..lineTo(35, open ? 34 : 22)
      ..lineTo(5, open ? 35 : 24)
      ..close();
    canvas.drawPath(paper, Paint()..color = const Color(0xFFFFF6CF));
    draw(paper);
    draw(Path()
      ..moveTo(10, 13)
      ..lineTo(30, 12)
      ..moveTo(10, 18)
      ..lineTo(23, 17.4));
    if (open) {
      draw(Path()
        ..moveTo(10, 24)
        ..lineTo(29, 23)
        ..moveTo(10, 29)
        ..lineTo(21, 28.6));
    } else {
      // The flap, and an arrow down: there is more.
      draw(Path()
        ..moveTo(5, 24)
        ..lineTo(8, 29)
        ..lineTo(33, 27.5)
        ..lineTo(35, 22));
      draw(Path()
        ..moveTo(20, 30.5)
        ..lineTo(20, 38)
        ..moveTo(16.5, 35)
        ..lineTo(20, 38.5)
        ..lineTo(23.5, 35));
    }
  });

  @override
  bool shouldRepaint(FoldedSlipPainter old) => old.color != color || old.open != open;
}
