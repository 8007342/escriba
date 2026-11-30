import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/theme.dart';

/// The teacher's marks on a checked attempt (practice-session spec, "Error
/// highlight"): a neon pink highlighter over ink that strays from the
/// model, a yellow one over strokes the stroke matcher rejected, dashed
/// red-pen ghosts where the model has no ink, and, when shown, the model
/// itself in faint green pen, placed on the learner's ink (same centre,
/// size and aspect as the grader's fit). Static: it repaints only when the
/// highlight or the toggle changes.
class ErrorHighlightPainter extends CustomPainter {
  ErrorHighlightPainter({
    required this.highlight,
    required this.box,
    required this.unit,
    required this.baselineY,
    this.showModel = true,
    this.modelFont,
    this.direction = TextDirection.ltr,
  });

  final InkHighlightView highlight;

  /// The lesson box, its em size and baseline (the grader's frame).
  final Rect box;
  final double unit;
  final double baselineY;
  final bool showModel;
  final String? modelFont;
  final TextDirection direction;

  /// Fluorescent highlighters (translucent, multiplied over the ink).
  static const neonPink = Color(0xFFFF2DA6);
  static const neonYellow = Color(0xFFFFE600);

  @override
  void paint(Canvas canvas, Size size) {
    final h = highlight;
    final side = math.min(box.width, box.height);
    final swash = math.max(8.0, side * 0.085);
    if (h.showErrors) {
      _polylines(canvas, h.extra, _marker(neonPink, swash));
    }
    _polylines(canvas, h.strokes, _marker(neonYellow, swash));
    if (showModel) _model(canvas, side);
    if (h.showErrors) {
      final pen = Paint()
        ..color = FeedbackInk.red.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, side * 0.022)
        ..strokeCap = StrokeCap.round;
      for (final l in h.missing) {
        _dashed(canvas, l, pen, dash: math.max(5.0, side * 0.045), gap: math.max(4.0, side * 0.03));
      }
    }
  }

  Paint _marker(Color c, double width) => Paint()
    ..color = c.withValues(alpha: 0.42)
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..blendMode = BlendMode.multiply;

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
      old.modelFont != modelFont ||
      old.direction != direction;
}
