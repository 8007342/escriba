import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/theme.dart';

/// The teacher's marks on a checked attempt (practice-session spec, "Error
/// highlight"): in thin red pen what went wrong, a line around stray ink,
/// dashes where a part is missing, a dashed ring and an arrow to where a mark
/// belongs, a line under a letter; in a broad
/// highlighter what could be better (yellow) or is right again (green). When
/// shown, the model itself in faint green pen, placed on the learner's ink
/// (same centre, size and aspect as the grader's fit). Static: it repaints
/// only when the highlight or the toggle changes.
class ErrorHighlightPainter extends CustomPainter {
  ErrorHighlightPainter({
    required this.highlight,
    required this.box,
    required this.unit,
    required this.baselineY,
    this.showModel = true,
    this.faint = false,
    this.modelFont,
    this.direction = TextDirection.ltr,
  });

  final InkHighlightView highlight;

  /// The lesson box, its em size and baseline (the grader's frame).
  final Rect box;
  final double unit;
  final double baselineY;
  final bool showModel;

  /// Of the check before, while the learner rewrites: at half strength.
  final bool faint;
  final String? modelFont;
  final TextDirection direction;

  /// Highlighters (translucent, multiplied over the ink).
  static const neonYellow = Color(0xFFFFE600);
  static const neonGreen = Color(0xFF6FE07A);

  @override
  void paint(Canvas canvas, Size size) {
    final h = highlight;
    final side = math.min(box.width, box.height);
    // Highlighters under the model, pen lines over it.
    for (final m in h.marks) {
      if (m.form == MarkForm.swash) _swash(canvas, m, math.max(9.0, side * 0.085));
    }
    if (showModel) _model(canvas, side);
    for (final m in h.marks) {
      if (m.form != MarkForm.swash) _pen(canvas, m, side);
    }
  }

  double _strength(InkMark m) => (m.main ? 1 : 0.5) * (faint ? 0.5 : 1);

  void _swash(Canvas canvas, InkMark m, double width) => _polylines(
    canvas,
    [m.points],
    Paint()
      ..color = (m.tone == FeedbackTone.good ? neonGreen : neonYellow).withValues(alpha: 0.55 * _strength(m))
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..blendMode = BlendMode.multiply,
  );

  void _pen(Canvas canvas, InkMark m, double side) {
    final thin = math.max(2.0, side * 0.02);
    final color = FeedbackInk.of(m.tone).withValues(alpha: 0.9 * _strength(m));
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = thin
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (m.form) {
      case MarkForm.ghost:
        _dashed(canvas, m.points, pen..strokeWidth = thin * 1.3, dash: math.max(5.0, side * 0.045), gap: math.max(5.0, side * 0.04));
      case MarkForm.underline:
        final drop = Offset(0, math.max(6.0, side * 0.06));
        final line = [for (final p in m.points) p + drop];
        _polylines(canvas, [line], pen..strokeWidth = thin * 1.4);
      case MarkForm.dot:
        canvas.drawCircle(m.points.first, math.max(5.0, side * 0.04), Paint()..color = color);
      case MarkForm.ring when m.points.length < 2:
        canvas.drawCircle(m.points.first, math.max(9.0, m.radius), pen);
      case MarkForm.ring:
        _around(canvas, m.points, math.max(14.0, side * 0.13), pen);
      case MarkForm.place:
        final r = math.max(9.0, m.radius), c = m.points.first;
        _dashed(
          canvas,
          [for (var i = 0; i <= 40; i++) c + Offset.fromDirection(i * math.pi / 20, r)],
          pen..strokeWidth = thin * 1.2,
          dash: math.max(4.0, r * 0.45),
          gap: math.max(4.0, r * 0.4),
        );
      case MarkForm.arrow:
        _arrow(canvas, m, math.max(5.0, side * 0.045), pen);
      case MarkForm.swash:
        break;
    }
  }

  /// From one ring to the other, or beside them where they lie too close for
  /// a line between them.
  void _arrow(Canvas canvas, InkMark m, double head, Paint pen) {
    var a = m.points.first, b = m.points.last;
    final d = (b - a).distance;
    if (d < 1) return;
    final way = (b - a) / d;
    if (m.radius > 0) {
      final r = math.max(9.0, m.radius);
      if (d > 2 * r + 2 * head) {
        a += way * r;
        b -= way * r;
      } else {
        // At the side that has room in the box.
        var aside = Offset(-way.dy, way.dx) * (r + head * 1.6);
        if (!box.contains(b + aside)) aside = -aside;
        final reach = way * math.max(0, head * 2.4 - d) / 2;
        a += aside - reach;
        b += aside + reach;
      }
    }
    canvas.drawLine(a, b, pen);
    for (final turn in [2.5, -2.5]) {
      canvas.drawLine(b, b + Offset.fromDirection(way.direction + turn, head), pen);
    }
  }

  /// A line around a piece of ink, as a pen would loop it.
  void _around(Canvas canvas, List<Offset> l, double width, Paint pen) {
    var area = Rect.fromPoints(l.first, l.first);
    for (final p in l) {
      area = area.expandToInclude(Rect.fromPoints(p, p));
    }
    Paint broad(double w, Color c, BlendMode mode) => Paint()
      ..color = c
      ..blendMode = mode
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.saveLayer(area.inflate(width + 4), Paint()..color = Color.fromRGBO(0, 0, 0, pen.color.a));
    _polylines(canvas, [l], broad(width, pen.color.withValues(alpha: 1), BlendMode.srcOver));
    _polylines(canvas, [l], broad(width - 2 * pen.strokeWidth, const Color(0xFF000000), BlendMode.clear));
    canvas.restore();
  }

  void _model(Canvas canvas, double side) {
    final h = highlight;
    final color = FeedbackInk.green.withValues(alpha: 0.32);
    final t = h.modelTransform;
    if (h.modelGlyph != null && t != null) {
      final (sx, kx, sy, dx, dy) = t;
      final tp = TextPainter(
        text: TextSpan(
          text: h.modelGlyph,
          style: TextStyle(
            fontFamily: modelFont,
            fontFamilyFallback: NotebookFonts.fallback,
            fontSize: unit,
            height: 1.0,
            color: color,
          ),
        ),
        textDirection: direction,
      )..layout();
      // Laid out as the grader rendered it, then mapped onto the ink.
      final base = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
      canvas
        ..save()
        ..transform(Float64List.fromList([sx, 0, 0, 0, kx, sy, 0, 0, 0, 0, 1, 0, dx, dy, 0, 1]));
      tp.paint(canvas, Offset(box.center.dx - tp.width / 2, baselineY - base));
      canvas.restore();
      tp.dispose();
      return;
    }
    _polylines(
      canvas,
      h.model,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(3.0, side * 0.05)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  static void _polylines(Canvas canvas, List<List<Offset>> lines, Paint paint) {
    for (final l in lines) {
      if (l.isEmpty) continue;
      if (l.length == 1) {
        canvas.drawCircle(l.first, paint.strokeWidth / 2, Paint()..color = paint.color..blendMode = paint.blendMode);
        continue;
      }
      final path = Path()..moveTo(l.first.dx, l.first.dy);
      for (final p in l.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  /// A dashed polyline (dashes continue across its vertices).
  static void _dashed(Canvas canvas, List<Offset> l, Paint paint, {required double dash, required double gap}) {
    if (l.length < 2) {
      if (l.isNotEmpty) canvas.drawCircle(l.first, paint.strokeWidth, Paint()..color = paint.color);
      return;
    }
    var on = true;
    var left = dash;
    for (var i = 1; i < l.length; i++) {
      var a = l[i - 1];
      final b = l[i];
      var seg = (b - a).distance;
      while (seg > 0) {
        final step = math.min(seg, left);
        final p = a + (b - a) / (b - a).distance * step;
        if (on) canvas.drawLine(a, p, paint);
        a = p;
        seg -= step;
        left -= step;
        if (left <= 1e-6) {
          on = !on;
          left = on ? dash : gap;
        }
      }
    }
  }

  @override
  bool shouldRepaint(ErrorHighlightPainter old) =>
      !identical(old.highlight, highlight) ||
      old.box != box ||
      old.unit != unit ||
      old.baselineY != baselineY ||
      old.showModel != showModel ||
      old.faint != faint ||
      old.modelFont != modelFont ||
      old.direction != direction;
}
