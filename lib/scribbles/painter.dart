/// Paints a [ScribbleSpec]: text, drawings, papers and marks, never the box.
/// Give it to `RasterizedPaint`, so a page is painted once and then kept as a
/// picture.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../notebook_ui/sketch.dart';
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
        case SpecInk():
          paintInk(canvas, p, library);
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
    final all = spec.readings;
    for (final (i, r) in all.indexed) {
      _clearAt(canvas, r, last: i == all.length - 1);
    }
  }

  void _clearAt(Canvas canvas, Turned r, {required bool last}) {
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
    if (spec.rail case final q? when dark && last) {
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

  void _drawing(Canvas canvas, SpecDrawing d) =>
      paintArt(canvas, library, d.id, d.place.size.width, d.ink, pen: spec.size.width * accentPen, flipX: d.flipX, flipY: d.flipY, over: d.over);

  @override
  bool shouldRepaint(ScribblePainter old) => !identical(old.spec, spec) || !identical(old.library, library);
}

/// The pen of the small drawings, as a share of the page's width: the same in
/// every size, as one pen in one hand.
const accentPen = 0.0036;

/// Paints drawing [id] with its middle at the origin. [pen]: the width of the
/// line of an accent; the others bring their own.
void paintArt(
  Canvas canvas,
  ScribbleLibrary library,
  String id,
  double width,
  Color ink, {
  required double pen,
  bool flipX = false,
  bool flipY = false,
  bool over = false,
}) {
  final a = library.byId[id];
  if (a == null) return;
  final k = width / a.width;
  canvas.scale(flipX ? -k : k, flipY ? -k : k);
  canvas.translate(-a.width / 2, -a.height / 2);
  final layers = library.layers(id);
  if (over && !a.fullColour) {
    // Each contour filled by itself hides what lies beneath.
    final paper = Paint()..color = NotebookPalette.paper;
    final rim = Paint()
      ..color = NotebookPalette.paper
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(4, 3 / k);
    for (final l in layers) {
      // An accent is open lines: closing each would hide odd corners.
      if (!a.isAccent) {
        for (final m in l.path.computeMetrics()) {
          canvas.drawPath(m.extractPath(0, m.length)..close(), paper);
        }
      }
      canvas.drawPath(l.path, rim);
    }
  }
  for (final l in layers) {
    final paint = Paint()..color = l.colour ?? ink.withValues(alpha: 0.94);
    if (l.pen > 0) {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = a.isAccent ? math.max(1.2, pen) / k : l.pen
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
    }
    canvas.drawPath(l.path, paint);
  }
}

/// Paints [s] on a canvas whose origin is the middle of its place, unturned.
void paintInk(Canvas canvas, SpecInk s, ScribbleLibrary library) {
  for (final t in s.items) {
    switch (t) {
      case PenLine():
        final p = inkPath(t), ink = (t.ink ?? s.ink).withValues(alpha: 0.94);
        if (t.cover) canvas.drawPath(p, Paint()..color = NotebookPalette.paper);
        if (t.fill) canvas.drawPath(p, Paint()..color = ink);
        // No width: only the paper that hides what it lies on.
        if (t.width > 0) canvas.drawPath(p, penPaint(ink, width: math.max(1.2, s.pen) * t.width));
      case PenStamp():
        canvas.save();
        canvas.translate(t.place.center.dx, t.place.center.dy);
        canvas.rotate(t.place.angle);
        paintArt(canvas, library, t.id, t.place.size.width, t.ink, pen: s.pen, flipX: t.flipX, over: t.over);
        canvas.restore();
    }
  }
}

/// A line through the points, by the middles between them.
Path inkPath(PenLine t) {
  final q = t.points, p = Path()..moveTo(q.first.dx, q.first.dy);
  if (q.length == 1) return p..lineTo(q.first.dx + 0.1, q.first.dy);
  if (!t.soft || q.length == 2) {
    for (final o in q.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    return p;
  }
  for (var i = 1; i < q.length - 1; i++) {
    final to = i == q.length - 2 ? q.last : (q[i] + q[i + 1]) / 2;
    p.quadraticBezierTo(q[i].dx, q[i].dy, to.dx, to.dy);
  }
  return p;
}
