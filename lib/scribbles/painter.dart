/// Paints a [ScribbleSpec]: text, drawings, papers and marks, never the box.
/// Give it to `RasterizedPaint`, so a page is painted once and then kept as a
/// picture.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../notebook_ui/theme.dart';
import 'face.dart';
import 'library.dart';
import 'props.dart';
import 'spec.dart';

class ScribblePainter extends CustomPainter {
  const ScribblePainter(this.spec, this.library);

  final ScribbleSpec spec;
  final ScribbleLibrary library;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / spec.size.width, size.height / spec.size.height);
    for (final p in spec.parts) {
      canvas.save();
      canvas.translate(p.place.center.dx, p.place.center.dy);
      canvas.rotate(p.place.angle);
      switch (p) {
        case SpecText():
          _text(canvas, p);
        case SpecDrawing():
          _drawing(canvas, p);
        case SpecSketch():
          paintSketch(canvas, p);
      }
      canvas.restore();
      if (spec.cleared && p is SpecSketch && identical(p, _ground)) _clear(canvas);
    }
    canvas.restore();
  }

  /// The paper the box lies on.
  SpecSketch? get _ground => spec.parts
      .whereType<SpecSketch>()
      .where((s) => s.paper != null && s.kind != 'swash' && s.place.holds(spec.box.center))
      .lastOrNull;

  /// Nothing but white paper in the box and the band around it.
  void _clear(Canvas canvas) {
    final r = spec.reading;
    canvas.save();
    canvas.translate(r.center.dx, r.center.dy);
    canvas.rotate(r.angle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: r.size.width, height: r.size.height),
        Radius.circular(r.size.height * 0.09),
      ),
      Paint()..color = NotebookPalette.paper,
    );
    // On a dark ground the controls beside the box need white paper too.
    final dark = (_ground?.paper?.computeLuminance() ?? 1) < 0.3;
    if (spec.rail case final q? when dark) {
      final d = q.center - r.center, c = math.cos(r.angle), n = math.sin(r.angle);
      final x = d.dx * c + d.dy * n, y = d.dy * c - d.dx * n;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: q.size.width, height: r.size.height),
          Radius.circular(r.size.height * 0.09),
        ),
        Paint()..color = NotebookPalette.paper,
      );
    }
    canvas.restore();
  }

  void _text(Canvas canvas, SpecText t) {
    if (t.pen == 'sharpie') {
      // A felt pen: the letters' own shape, fatter.
      final fat = Paint()
        ..color = t.ink
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = t.size * 0.045;
      final p = layoutText(t, pen: fat);
      p.paint(canvas, -p.size.center(Offset.zero));
    }
    final ink = t.pen == 'pencil' ? t.ink.withValues(alpha: 0.9) : t.ink;
    final p = layoutText(t, pen: Paint()..color = ink);
    p.paint(canvas, -p.size.center(Offset.zero));
  }

  void _drawing(Canvas canvas, SpecDrawing d) {
    final a = library.byId[d.id];
    if (a == null) return;
    final k = d.place.size.width / a.width;
    canvas.scale(d.flipX ? -k : k, d.flipY ? -k : k);
    canvas.translate(-a.width / 2, -a.height / 2);
    final layers = library.layers(d.id);
    if (d.over && !a.fullColour) {
      // Each contour filled by itself hides what lies beneath.
      final paper = Paint()..color = NotebookPalette.paper;
      final rim = Paint()
        ..color = NotebookPalette.paper
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(4, 3 / k);
      for (final l in layers) {
        for (final m in l.path.computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length)..close(), paper);
        }
        canvas.drawPath(l.path, rim);
      }
    }
    for (final l in layers) {
      final paint = Paint()..color = l.colour ?? d.ink.withValues(alpha: 0.94);
      if (l.pen > 0) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = l.pen
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
      }
      canvas.drawPath(l.path, paint);
    }
  }

  @override
  bool shouldRepaint(ScribblePainter old) => !identical(old.spec, spec) || !identical(old.library, library);
}
