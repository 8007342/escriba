/// What the app draws by itself on a scribble: the papers and frames under the
/// text, the marks of the pen, and what must line up or be counted (a month, a
/// stave). Seeded, so every painting of a page is the same.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../notebook_ui/sketch.dart';
import 'spec.dart';

/// Paints [s] on a canvas whose origin is the middle of its place, unturned.
void paintSketch(Canvas canvas, SpecSketch s) {
  final hand = Hand(s.seed);
  final r = Rect.fromCenter(center: Offset.zero, width: s.place.size.width, height: s.place.size.height);
  final u = s.unit;
  final pen = penPaint(s.ink.withValues(alpha: 0.92), width: math.max(1.1, u * 0.055));
  final felt = penPaint(s.ink.withValues(alpha: 0.9), width: math.max(1.6, u * 0.1));
  switch (s.kind) {
    // ------------------------------------------------------------- papers
    case 'sticky':
      final curl = r.shortestSide * 0.13;
      final p = Path()
        ..moveTo(r.left, r.top)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right, r.bottom - curl)
        ..quadraticBezierTo(r.right - curl * 0.35, r.bottom - curl * 0.25, r.right - curl, r.bottom)
        ..lineTo(r.left, r.bottom)
        ..close();
      _shadow(canvas, p, u);
      canvas.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(s.paper, const Color(0xFF8A7A40), 0.09)!, s.paper!, s.paper!],
            stops: const [0, 0.16, 1],
          ).createShader(r),
      );
      final flap = Path()
        ..moveTo(r.right, r.bottom - curl)
        ..quadraticBezierTo(r.right - curl * 0.35, r.bottom - curl * 0.25, r.right - curl, r.bottom)
        ..quadraticBezierTo(r.right - curl * 0.85, r.bottom - curl * 0.8, r.right, r.bottom - curl)
        ..close();
      canvas.drawPath(flap, Paint()..color = Color.lerp(s.paper, const Color(0xFF6B5A20), 0.16)!);
    case 'card':
      final p = Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(u * 0.18)));
      _paper(canvas, p, s.paper!, u);
      final line = u * 1.15;
      canvas.drawLine(
        Offset(r.left, r.top + line),
        Offset(r.right, r.top + line),
        Paint()
          ..color = const Color(0xCCE57373)
          ..strokeWidth = 1.2,
      );
      final blue = Paint()
        ..color = const Color(0x55A9C8EC)
        ..strokeWidth = 1;
      for (var y = r.top + 2 * line; y < r.bottom - line * 0.4; y += line) {
        canvas.drawLine(Offset(r.left, y), Offset(r.right, y), blue);
      }
    case 'graph':
      final p = Path()..addRect(r);
      _paper(canvas, p, s.paper!, u);
      final line = Paint()
        ..color = const Color(0x4D7FB2DE)
        ..strokeWidth = 0.8;
      final d = u * 0.62;
      for (var x = r.left + d; x < r.right; x += d) {
        canvas.drawLine(Offset(x, r.top), Offset(x, r.bottom), line);
      }
      for (var y = r.top + d; y < r.bottom; y += d) {
        canvas.drawLine(Offset(r.left, y), Offset(r.right, y), line);
      }
      _tape(canvas, Offset(0, r.top), u, hand);
    case 'torn':
      _paper(canvas, _ragged(r, hand, u, left: true, right: true, top: true, bottom: true), s.paper!, u);
      _tape(canvas, Offset(r.width * 0.3 * (hand.j(1) > 0 ? 1 : -1), r.top + u * 0.1), u, hand);
    case 'receipt':
      _paper(canvas, _ragged(r, hand, u, top: true, bottom: true, zigzag: true), s.paper!, u);
      final dash = penPaint(const Color(0x66666666), width: 1.1);
      for (final y in [r.top + u * 0.72, r.bottom - u * 0.8]) {
        for (var x = r.left + u * 0.4; x < r.right - u * 0.5; x += u * 0.32) {
          canvas.drawLine(Offset(x, y), Offset(x + u * 0.16, y), dash);
        }
      }
    case 'board':
      final outer = RRect.fromRectAndRadius(r, Radius.circular(u * 0.12));
      _shadow(canvas, Path()..addRRect(outer), u);
      canvas.drawRRect(outer, Paint()..color = const Color(0xFFB98650));
      final inner = r.deflate(u * 0.26);
      canvas.drawRect(inner, Paint()..color = s.paper!);
      final dust = penPaint(const Color(0x0DFFFFFF), width: u * 0.7);
      for (var i = 0; i < 4; i++) {
        final y = inner.top + inner.height * (0.15 + 0.23 * i);
        final p = Path();
        hand.line(p, Offset(inner.left + u, y), Offset(inner.right - u, y - u * 0.5), wobble: 6);
        canvas.drawPath(p, dust);
      }
    case 'sign':
      final post = Paint()..color = const Color(0xFFC79A62);
      for (final x in [r.left + r.width * 0.2, r.right - r.width * 0.2]) {
        canvas.drawRect(Rect.fromLTRB(x - u * 0.16, r.bottom - 1, x + u * 0.16, r.bottom + u * 0.55), post);
      }
      final p = Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(u * 0.22)));
      _paper(canvas, p, s.paper!, u);
      canvas.save();
      canvas.clipPath(p);
      final grain = penPaint(const Color(0x33A06A2C), width: 1.1);
      for (var i = 1; i < 7; i++) {
        final y = r.top + r.height * i / 7;
        final g = Path();
        hand.line(g, Offset(r.left, y + hand.j(u * 0.2)), Offset(r.right, y + hand.j(u * 0.2)), wobble: u * 0.2);
        canvas.drawPath(g, grain);
      }
      canvas.restore();
      canvas.drawPath(hand.box(r, wobble: u * 0.05), penPaint(const Color(0xFF7A5326), width: math.max(1.4, u * 0.07)));
      for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
        canvas.drawCircle(Offset(c.dx - u * 0.32 * c.dx.sign, c.dy - u * 0.32 * c.dy.sign), u * 0.08, Paint()..color = const Color(0xFF7A5326));
      }
    case 'photo':
      final p = Path()..addRect(r);
      _paper(canvas, p, s.paper!, u);
      final side = r.width * 0.09 / 1.18;
      canvas.drawPath(
        hand.box(Rect.fromLTRB(r.left + side, r.top + side, r.right - side, r.bottom - side * 2.3), wobble: u * 0.04),
        penPaint(const Color(0x66777777), width: 1.1),
      );
      _tape(canvas, Offset(hand.j(r.width * 0.1), r.top), u, hand);

    // ------------------------------------------------------------- frames
    case 'window':
      final p = Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(u * 0.3)));
      canvas.drawPath(p, pen);
      final bar = Path();
      final y = r.top + u * 0.95;
      hand.line(bar, Offset(r.left, y), Offset(r.right, y), wobble: u * 0.03);
      canvas.drawPath(bar, pen);
      for (var i = 0; i < 3; i++) {
        canvas.drawOval(Rect.fromCenter(center: Offset(r.left + u * (0.55 + 0.52 * i), r.top + u * 0.5), width: u * 0.27, height: u * 0.25), pen);
      }
      final e = Rect.fromLTWH(r.right - u * 1.15, r.top + u * 0.24, u * 0.78, u * 0.5);
      canvas.drawPath(hand.box(e, wobble: u * 0.02), pen);
      canvas.drawPath(
        Path()
          ..moveTo(e.left, e.top)
          ..lineTo(e.center.dx, e.center.dy + u * 0.06)
          ..lineTo(e.right, e.top),
        pen,
      );
    case 'boxed':
      canvas.drawPath(hand.box(r.deflate(u * 0.1), wobble: u * 0.07), pen);
    case 'double':
      canvas.drawPath(hand.box(r.deflate(u * 0.06), wobble: u * 0.05), pen);
      canvas.drawPath(hand.box(r.deflate(u * 0.24), wobble: u * 0.05), pen);
    case 'tapebox':
      canvas.drawPath(hand.box(r.deflate(u * 0.1), wobble: u * 0.05), pen);
      for (final (c, a) in [(r.topLeft, -0.75), (r.bottomRight, -0.75)]) {
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(a);
        _tape(canvas, Offset.zero, u, hand);
        canvas.restore();
      }
    case 'cloudy':
      canvas.drawPath(_scallops(r.deflate(u * 0.32), u * 0.62), pen);
    case 'thought':
      final body = Rect.fromLTRB(r.left, r.top, r.right, r.bottom - u * 0.9);
      canvas.drawPath(_scallops(body.deflate(u * 0.4), u * 0.95), pen);
      canvas.drawOval(Rect.fromCenter(center: Offset(r.left + u * 1.5, r.bottom - u * 0.72), width: u * 0.55, height: u * 0.42), pen);
      canvas.drawOval(Rect.fromCenter(center: Offset(r.left + u * 0.95, r.bottom - u * 0.28), width: u * 0.32, height: u * 0.25), pen);
    case 'bubble' || 'bubble2':
      final left = s.kind == 'bubble';
      final b = Rect.fromLTRB(r.left + 1, r.top + 1, r.right - 1, r.bottom - u * 0.62);
      final k = math.min(b.height * 0.42, u * 1.1);
      final x = left ? b.left + k + u * 0.4 : b.right - k - u * 0.4, d = left ? 1.0 : -1.0;
      Path side(double w) => Path()
        ..moveTo(b.left + k, b.top)
        ..quadraticBezierTo(b.center.dx, b.top - u * w, b.right - k, b.top)
        ..quadraticBezierTo(b.right, b.top, b.right, b.top + k)
        ..quadraticBezierTo(b.right + u * w * 0.5, b.center.dy, b.right, b.bottom - k)
        ..quadraticBezierTo(b.right, b.bottom, b.right - k, b.bottom)
        ..lineTo(left ? x + u * 0.8 : x, b.bottom)
        ..lineTo(x - d * u * 0.25 + (left ? 0 : 0), r.bottom)
        ..lineTo(left ? x : x - u * 0.8, b.bottom)
        ..lineTo(b.left + k, b.bottom)
        ..quadraticBezierTo(b.left, b.bottom, b.left, b.bottom - k)
        ..quadraticBezierTo(b.left - u * w * 0.4, b.center.dy, b.left, b.top + k)
        ..quadraticBezierTo(b.left, b.top, b.left + k, b.top)
        ..close();
      canvas.drawPath(side(0.04), Paint()..color = const Color(0xF2FFFEFB));
      canvas.drawPath(side(0.08), pen);
    case 'shout':
      final p = Path();
      const n = 26;
      for (var i = 0; i <= n * 2; i++) {
        final a = i * math.pi / n;
        final out = i.isEven ? 1.0 + hand.j(0.03) : 0.86;
        final at = _onBox(r, a, out);
        i == 0 ? p.moveTo(at.dx, at.dy) : p.lineTo(at.dx, at.dy);
      }
      canvas.drawPath(p, felt);
    case 'brackets':
      for (final d in [-1.0, 1.0]) {
        final x = d < 0 ? r.left : r.right;
        final p = Path()
          ..moveTo(x - d * u * 0.5, r.top)
          ..quadraticBezierTo(x, r.top, x, r.top + u * 0.5)
          ..lineTo(x + hand.j(1.5), r.bottom - u * 0.5)
          ..quadraticBezierTo(x, r.bottom, x - d * u * 0.5, r.bottom);
        canvas.drawPath(p, felt);
      }
    case 'bar' || 'bar2':
      final p = Path();
      final x = s.kind == 'bar' ? r.left + u * 0.2 : r.right - u * 0.36;
      hand.line(p, Offset(x, r.top), Offset(x + hand.j(2), r.bottom), wobble: u * 0.08);
      hand.line(p, Offset(x + u * 0.16, r.top + u * 0.2), Offset(x + u * 0.16, r.bottom + u * 0.1), wobble: u * 0.08);
      canvas.drawPath(p, pen);
    case 'quotes':
      _quote(canvas, Offset(r.left + u * 0.1, r.top), u * 0.95, s.ink, 1);
      _quote(canvas, Offset(r.right - u * 0.1, r.bottom), u * 0.95, s.ink, -1);
    case 'banner':
      final fold = u * 0.45;
      final p = Path()
        ..moveTo(r.left, r.top + u * 0.05)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right - fold, r.center.dy)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.left, r.bottom - u * 0.05)
        ..lineTo(r.left + fold, r.center.dy)
        ..close();
      canvas.drawPath(p, Paint()..color = s.paper!.withValues(alpha: 0.75));
      canvas.drawPath(p, pen);

    // -------------------------------------------------------------- marks
    case 'swash':
      canvas.drawPath(
        hand.swash(r),
        Paint()
          ..color = s.paper!.withValues(alpha: 0.72)
          ..blendMode = BlendMode.multiply,
      );
    case 'underline':
      final p = Path();
      _stroke(p, hand, r, 0.45, u);
      canvas.drawPath(p, felt);
    case 'underline2':
      final p = Path();
      _stroke(p, hand, r, 0.2, u);
      _stroke(p, hand, Rect.fromLTRB(r.left + r.width * 0.05, r.top, r.right - r.width * 0.03, r.bottom), 0.95, u);
      canvas.drawPath(p, felt);
    case 'wavy' || 'zigzag':
      final p = Path()..moveTo(r.left, r.center.dy);
      final n = math.max(4, (r.width / (u * 0.34)).round());
      for (var i = 1; i <= n; i++) {
        final x = r.left + r.width * i / n, y = r.center.dy + (i.isOdd ? -1 : 1) * r.height * 0.3 + hand.j(r.height * 0.08);
        final mid = r.left + r.width * (i - 0.5) / n;
        s.kind == 'wavy'
            ? p.quadraticBezierTo(mid, y + (i.isOdd ? -1 : 1) * r.height * 0.3, x, r.center.dy)
            : p.lineTo(x, y);
      }
      canvas.drawPath(p, s.kind == 'wavy' ? pen : felt);
    case 'ring':
      canvas.drawPath(_ring(r, hand), felt..strokeWidth = math.max(1.4, u * 0.07));
    case 'rays':
      final p = Path();
      for (var i = 0; i < 13; i++) {
        final a = math.pi + math.pi * (i + 0.5) / 13;
        final from = _onBox(r, a, 0.9), to = _onBox(r, a, 1.0 + hand.j(0.03));
        hand.line(p, from, to, wobble: 0.6, overshoot: 0.5);
      }
      canvas.drawPath(p, felt);
    case 'star':
      canvas.drawPath(_star(r, hand), felt..strokeWidth = r.width * 0.075);
    case 'bang':
      for (final (i, dx) in const [-0.24, 0.06, 0.34].indexed) {
        final x = r.center.dx + dx * r.width, h = r.height * (0.62 - 0.07 * i);
        canvas.drawLine(Offset(x + h * 0.14, r.center.dy - h * 0.7), Offset(x, r.center.dy + h * 0.22), felt..strokeWidth = r.width * 0.13);
        canvas.drawCircle(Offset(x - h * 0.06, r.center.dy + h * 0.56), r.width * 0.08, Paint()..color = s.ink);
      }
    case 'ticked' || 'unticked':
      final box = r.deflate(r.width * 0.08);
      canvas.drawPath(hand.box(box, wobble: u * 0.03), pen);
      if (s.kind == 'ticked') canvas.drawPath(hand.tick(box), felt);
    case 'dash':
      final p = Path();
      hand.line(p, Offset(r.left + r.width * 0.12, 0), Offset(r.right - r.width * 0.2, hand.j(2)), wobble: 1);
      canvas.drawPath(p, felt);
    case 'dot':
      canvas.drawPath(_star(r.deflate(r.width * 0.16), hand), pen);
    case final k when k.startsWith('number'):
      final t = TextPainter(
        text: TextSpan(
          text: k.substring(6),
          style: TextStyle(fontFamily: 'Caveat', fontWeight: FontWeight.w700, fontSize: u * 0.95, height: 1, color: s.ink),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(canvas, -t.size.center(Offset.zero));
      canvas.drawPath(_ring(Rect.fromCircle(center: Offset.zero, radius: u * 0.44), hand), pen);

    // -------------------------------------------------------------- props
    case 'divider':
      switch (s.seed % 4) {
        case 0:
          for (var i = 0; i < 5; i++) {
            final d = r.height * (i == 2 ? 1.25 : 0.8);
            canvas.drawPath(_star(Rect.fromCenter(center: Offset(r.left + r.width * (0.1 + 0.2 * i), hand.j(2)), width: d, height: d), hand), pen);
          }
        case 1:
          paintSketch(canvas, SpecSketch(Turned(Offset.zero, Size(r.width, r.height * 0.7)), 'wavy', ink: s.ink, seed: s.seed, unit: u));
        case 2:
          final p = Path();
          hand.line(p, r.centerLeft, Offset(-u * 0.6, 0), wobble: 2);
          hand.line(p, Offset(u * 0.6, 0), r.centerRight, wobble: 2);
          canvas.drawPath(p, pen);
          canvas.drawPath(_heart(Rect.fromCenter(center: Offset.zero, width: u * 0.62, height: u * 0.58)), felt);
        default:
          final p = Path()..moveTo(r.left, 0);
          final n = (r.width / (u * 0.62)).round();
          for (var i = 0; i < n; i++) {
            final x = r.left + r.width * (i + 1) / n, w = r.width / n;
            p.cubicTo(x + w * 0.3, -r.height * 0.9, x - w * 1.1, -r.height * 0.9, x, 0);
          }
          canvas.drawPath(p, pen);
      }
    case 'stars':
      for (var i = 0; i < 4; i++) {
        final d = r.height * (0.55 + hand.j(0.3).abs());
        final c = Offset(r.left + r.width * (0.12 + 0.25 * i), hand.j(r.height * 0.2));
        canvas.drawPath(_star(Rect.fromCenter(center: c, width: d, height: d), hand), i.isEven ? felt : pen);
      }
    case 'stave':
      final d = r.height / 8;
      final p = Path();
      for (var i = 0; i < 5; i++) {
        final y = r.top + d * (2 + i);
        hand.line(p, Offset(r.left, y), Offset(r.right, y), wobble: 1);
      }
      canvas.drawPath(p, pen);
      final fill = Paint()..color = s.ink;
      for (var i = 0; i < 6; i++) {
        final c = Offset(r.left + r.width * (0.2 + 0.135 * i), r.top + d * (3.2 + (hand.j(1.6))));
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(-0.35);
        canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: d * 1.35, height: d * 0.95), fill);
        canvas.restore();
        final up = c.dy > r.top + d * 3.6;
        final x = c.dx + (up ? d * 0.6 : -d * 0.6), y = c.dy + (up ? -d * 2.7 : d * 2.7);
        canvas.drawLine(Offset(x, c.dy), Offset(x, y), pen);
        if (i % 3 == 1) {
          canvas.drawPath(
            Path()
              ..moveTo(x, y)
              ..quadraticBezierTo(x + d, y + (up ? d * 0.6 : -d * 0.6), x + d * 0.9, y + (up ? d * 1.5 : -d * 1.5)),
            felt,
          );
        }
      }
      // A treble clef, as one curl.
      final x = r.left + r.width * 0.07, y = r.top + d * 4.6;
      canvas.drawPath(
        Path()
          ..moveTo(x, y)
          ..cubicTo(x + d * 0.9, y - d * 0.9, x + d * 1.3, y + d * 1.1, x, y + d * 1.2)
          ..cubicTo(x - d * 1.7, y + d * 1.1, x - d * 1.4, y - d * 1.0, x + d * 0.1, y - d * 2.2)
          ..cubicTo(x + d * 1.0, y - d * 3.2, x + d * 0.5, y - d * 4.4, x - d * 0.05, y - d * 3.6)
          ..cubicTo(x - d * 0.5, y - d * 2.4, x + d * 0.4, y + d * 1.0, x + d * 0.35, y + d * 2.4)
          ..cubicTo(x + d * 0.3, y + d * 3.2, x - d * 0.7, y + d * 3.1, x - d * 0.6, y + d * 2.4),
        felt,
      );
    case 'calendar':
      final head = r.height * 0.17;
      canvas.drawPath(hand.box(r, wobble: 1.4), pen);
      final p = Path();
      hand.line(p, Offset(r.left, r.top + head), Offset(r.right, r.top + head), wobble: 1);
      const cols = 7, rows = 5;
      final w = r.width / cols, h = (r.height - head) / rows;
      for (var i = 1; i < cols; i++) {
        hand.line(p, Offset(r.left + w * i, r.top + head), Offset(r.left + w * i, r.bottom), wobble: 0.8, overshoot: 1);
      }
      for (var i = 1; i < rows; i++) {
        hand.line(p, Offset(r.left, r.top + head + h * i), Offset(r.right, r.top + head + h * i), wobble: 0.8, overshoot: 1);
      }
      canvas.drawPath(p, penPaint(s.ink.withValues(alpha: 0.75), width: math.max(0.9, u * 0.035)));
      final day = 9 + s.seed % 17;
      Rect cell(int i) => Rect.fromLTWH(r.left + w * (i % cols), r.top + head + h * (i ~/ cols), w, h);
      for (var i = 0; i < day; i++) {
        if ((s.seed >> (i % 13)) & 3 != 0) canvas.drawPath(hand.cross(cell(i).deflate(math.min(w, h) * 0.16)), penPaint(s.ink.withValues(alpha: 0.55), width: 1.1));
      }
      canvas.drawRect(cell(day).deflate(1), Paint()..color = s.paper!.withValues(alpha: 0.8));
      canvas.drawPath(_ring(cell(day).inflate(w * 0.16), hand), penPaint(const Color(0xFFC62828), width: math.max(1.5, u * 0.07)));
      for (final x in [0.25, 0.75]) {
        canvas.drawOval(Rect.fromCenter(center: Offset(r.left + r.width * x, r.top), width: w * 0.34, height: head * 0.95), pen);
      }
    case 'question' || 'exclaim':
      final t = TextPainter(
        text: TextSpan(
          text: s.kind == 'question' ? '?' : '!!',
          style: TextStyle(fontFamily: 'Caveat', fontWeight: FontWeight.w700, fontSize: r.height * 1.25, height: 1),
        ),
        textDirection: TextDirection.ltr,
      );
      final at = -Offset(0, r.height * 0.02);
      for (final paint in [
        Paint()..color = s.paper!.withValues(alpha: 0.85),
        penPaint(s.ink, width: math.max(1.6, u * 0.09)),
      ]) {
        t.text = TextSpan(
          text: (t.text! as TextSpan).text,
          style: TextStyle(fontFamily: 'Caveat', fontWeight: FontWeight.w700, fontSize: r.height * 1.25, height: 1, foreground: paint),
        );
        t.layout();
        t.paint(canvas, at - t.size.center(Offset.zero));
      }
    case 'tictactoe':
      final p = Path();
      for (final k in [1 / 3, 2 / 3]) {
        hand.line(p, Offset(r.left + r.width * k, r.top), Offset(r.left + r.width * k, r.bottom), wobble: 2);
        hand.line(p, Offset(r.left, r.top + r.height * k), Offset(r.right, r.top + r.height * k), wobble: 2);
      }
      canvas.drawPath(p, felt);
      for (final (i, k) in const [1, 0, 2, 0, 1, 0, 2, 0, 1].indexed) {
        final c = Rect.fromLTWH(r.left + r.width / 3 * (i % 3), r.top + r.height / 3 * (i ~/ 3), r.width / 3, r.height / 3).deflate(r.width * 0.07);
        if (k == 1) canvas.drawPath(hand.cross(c.inflate(3)), felt);
        if (k == 2) canvas.drawPath(_ring(c, hand), pen);
      }
      final win = Path();
      hand.line(win, r.topLeft, r.bottomRight, wobble: 3, overshoot: 8);
      canvas.drawPath(win, penPaint(const Color(0xFFC62828), width: math.max(1.6, u * 0.08)));
    case 'clouds':
      for (final (x, y, w) in const [(-0.3, 0.1, 0.42), (0.22, -0.12, 0.5)]) {
        final c = Rect.fromCenter(center: Offset(x * r.width, y * r.height), width: w * r.width, height: w * r.width * 0.4);
        canvas.drawPath(_scallops(c.deflate(u * 0.25), u * 0.8), pen);
      }
    default:
      assert(false, 'no sketch ${s.kind}');
  }
}

void _shadow(Canvas canvas, Path p, double u) => canvas.drawPath(
  p.shift(Offset(u * 0.05, u * 0.1)),
  Paint()
    ..color = const Color(0x33000000)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(1.5, u * 0.1)),
);

void _paper(Canvas canvas, Path p, Color colour, double u) {
  _shadow(canvas, p, u);
  canvas.drawPath(p, Paint()..color = colour);
  canvas.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = const Color(0x26000000),
  );
}

void _tape(Canvas canvas, Offset at, double u, Hand hand) {
  canvas.save();
  canvas.translate(at.dx, at.dy);
  canvas.rotate(hand.j(0.12));
  final r = Rect.fromCenter(center: Offset.zero, width: u * 2.1, height: u * 0.62);
  final p = Path()..moveTo(r.left, r.top);
  p.lineTo(r.right, r.top);
  for (var i = 1; i <= 5; i++) {
    p.lineTo(r.right - (i.isOdd ? u * 0.07 : 0), r.top + r.height * i / 5);
  }
  p.lineTo(r.left, r.bottom);
  for (var i = 4; i >= 0; i--) {
    p.lineTo(r.left + (i.isOdd ? u * 0.07 : 0), r.top + r.height * i / 5);
  }
  canvas.drawPath(p..close(), Paint()..color = const Color(0x99E9DDB4));
  canvas.restore();
}

/// A paper torn off, or cut with a zigzag, at the sides asked for.
Path _ragged(Rect r, Hand hand, double u, {bool left = false, bool top = false, bool right = false, bool bottom = false, bool zigzag = false}) {
  final p = Path()..moveTo(r.left, r.top);
  void edge(Offset a, Offset b, bool torn) {
    if (!torn) return p.lineTo(b.dx, b.dy);
    final d = b - a, n = math.max(4, (d.distance / (u * (zigzag ? 0.2 : 0.3))).round());
    final out = Offset(-d.dy, d.dx) / d.distance;
    for (var i = 1; i < n; i++) {
      final q = a + d * (i / n) + out * (zigzag ? (i.isOdd ? u * 0.14 : 0) : hand.j(u * 0.06));
      p.lineTo(q.dx, q.dy);
    }
    p.lineTo(b.dx, b.dy);
  }

  edge(r.topLeft, r.topRight, top);
  edge(r.topRight, r.bottomRight, right);
  edge(r.bottomRight, r.bottomLeft, bottom);
  edge(r.bottomLeft, r.topLeft, left);
  return p..close();
}

/// A cloud: bumps of about [bump] all around [r].
Path _scallops(Rect r, double bump) {
  final p = Path()..moveTo(r.left, r.top);
  void side(Offset a, Offset b) {
    final d = b - a, n = math.max(2, (d.distance / bump).round());
    final step = d / n.toDouble();
    for (var i = 1; i <= n; i++) {
      final q = a + step * i.toDouble();
      p.arcToPoint(q, radius: Radius.circular(step.distance * 0.56), clockwise: true);
    }
  }

  side(r.topLeft, r.topRight);
  side(r.topRight, r.bottomRight);
  side(r.bottomRight, r.bottomLeft);
  side(r.bottomLeft, r.topLeft);
  return p..close();
}

/// The point at angle [a] on a rounded shape that fills [r].
Offset _onBox(Rect r, double a, double k) {
  final c = math.cos(a), s = math.sin(a);
  double soft(double v) => v.sign * math.pow(v.abs(), 0.62);
  return r.center + Offset(soft(c) * r.width / 2 * k, soft(s) * r.height / 2 * k);
}

/// Round [r] and a little further, inside its edges.
Path _ring(Rect r, Hand hand) {
  final p = Path();
  final start = -2.4 + hand.j(0.3), lift = 0.03 + hand.j(0.02).abs();
  const n = 52;
  for (var i = 0; i <= n; i++) {
    final t = i / n, a = start + t * math.pi * 2.14;
    final at = _onBox(r, a, 0.95 + lift * (t - 0.5) * 2);
    i == 0 ? p.moveTo(at.dx, at.dy) : p.lineTo(at.dx, at.dy);
  }
  return p;
}

void _stroke(Path p, Hand hand, Rect r, double at, double u) {
  final y = r.top + r.height * at;
  hand.line(p, Offset(r.left, y + u * 0.03), Offset(r.right, y - u * 0.03), wobble: u * 0.05, overshoot: u * 0.08);
}

/// One line through five points.
Path _star(Rect r, Hand hand) {
  final p = Path();
  final tilt = hand.j(0.25);
  for (var i = 0; i <= 5; i++) {
    final a = -math.pi / 2 + tilt + i * 4 * math.pi / 5;
    final q = r.center + Offset(math.cos(a), math.sin(a)) * (r.shortestSide / 2 * (0.94 + hand.j(0.06)));
    i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
  }
  return p;
}

Path _heart(Rect r) => Path()
  ..moveTo(r.center.dx, r.bottom)
  ..cubicTo(r.left - r.width * 0.25, r.center.dy, r.left + r.width * 0.05, r.top - r.height * 0.15, r.center.dx, r.top + r.height * 0.25)
  ..cubicTo(r.right - r.width * 0.05, r.top - r.height * 0.15, r.right + r.width * 0.25, r.center.dy, r.center.dx, r.bottom);

/// Two fat commas; [d] is 1 for the opening pair.
void _quote(Canvas canvas, Offset at, double u, Color ink, double d) {
  final paint = Paint()..color = ink.withValues(alpha: 0.28);
  for (var i = 0; i < 2; i++) {
    final c = at + Offset(d * (u * 0.3 + i * u * 0.72), d * u * 0.42);
    canvas.drawCircle(c, u * 0.27, paint);
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - d * u * 0.27, c.dy)
        ..quadraticBezierTo(c.dx - d * u * 0.25, c.dy - d * u * 0.55, c.dx + d * u * 0.2, c.dy - d * u * 0.62)
        ..quadraticBezierTo(c.dx - d * u * 0.02, c.dy - d * u * 0.35, c.dx, c.dy - d * u * 0.2)
        ..close(),
      paint,
    );
  }
}
