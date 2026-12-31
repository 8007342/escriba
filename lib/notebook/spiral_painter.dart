import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../notebook_ui/theme.dart';

/// Where the spiral binding runs.
enum SpiralMode {
  /// Landscape spread: down the middle, through holes in both pages.
  center,

  /// Portrait single page: down the left edge.
  left,
}

/// A metal wire spiral: silver coils looping through punched holes.
///
/// [SpiralMode.center]: the painter's box is centred on the spine (x =
/// width / 2); each coil rises from a hole in the left page, arcs over the
/// gutter and drops into the facing hole in the right page.
///
/// [SpiralMode.left]: [paperEdgeX] is where the paper starts inside the box;
/// each coil comes out of a hole near the edge, wraps over the edge and
/// goes behind the page.
class SpiralPainter extends CustomPainter {
  const SpiralPainter({
    required this.mode,
    this.paperEdgeX = 18,
    this.pitch = 24,
    this.holeRadius = 3.8,
    this.holeInset = 15,
    this.closed = false,
  });

  final SpiralMode mode;
  final double paperEdgeX;
  final double pitch;
  final double holeRadius;

  /// Distance from the spine (center mode) or paper edge (left mode) to the
  /// hole centres.
  final double holeInset;

  /// [SpiralMode.center] under a closed cover: there is no left page, so no
  /// holes on that side.
  final bool closed;

  static const _metal = [Color(0xFF5E636B), Color(0xFFE9EDF1), Color(0xFFFFFFFF), Color(0xFF9DA3AA), Color(0xFF474C53)];
  static const _metalStops = [0.0, 0.3, 0.42, 0.7, 1.0];

  @override
  void paint(Canvas canvas, Size size) {
    final count = ((size.height - pitch * 0.6) / pitch).floor();
    final startY = (size.height - (count - 1) * pitch) / 2;
    for (var i = 0; i < count; i++) {
      final y = startY + i * pitch;
      if (mode == SpiralMode.center) {
        _centerCoil(canvas, size.width / 2, y);
      } else {
        _leftCoil(canvas, y);
      }
    }
  }

  void _hole(Canvas canvas, Offset c) {
    // Paper rim catches light; the hole shows the dark cover below.
    canvas.drawCircle(c + const Offset(0.4, 0.6), holeRadius + 0.9, Paint()..color = const Color(0x26000000));
    canvas.drawCircle(c, holeRadius, Paint()..color = NotebookPalette.coverEdge);
  }

  void _centerCoil(Canvas canvas, double spine, double y) {
    final l = Offset(spine - holeInset, y);
    final r = Offset(spine + holeInset, y - pitch * 0.12);
    if (!closed) _hole(canvas, l);
    _hole(canvas, r);

    // The loop over the gutter: an upward-bulging arc from hole to hole.
    final lift = pitch * 0.5;
    final c1 = Offset(l.dx + holeInset * 0.15, l.dy - lift);
    final c2 = Offset(r.dx - holeInset * 0.15, r.dy - lift);
    final wire = Path()
      ..moveTo(l.dx, l.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, r.dx, r.dy);

    // Cast shadow on the paper, below and right of the wire.
    canvas.drawPath(
      wire.shift(Offset(1.5, lift * 0.55)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x38000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6),
    );

    final bounds = Rect.fromLTRB(l.dx, math.min(c1.dy, c2.dy) - 2, r.dx, l.dy + 2);
    canvas.drawPath(
      wire,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _metal,
          stops: _metalStops,
        ).createShader(bounds),
    );
    // Specular glint near the top of the arc.
    final glint = Path()
      ..moveTo(spine - holeInset * 0.45, y - lift * 0.68)
      ..quadraticBezierTo(spine, y - lift * 0.82, spine + holeInset * 0.4, y - lift * 0.74);
    canvas.drawPath(
      glint,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xDDFFFFFF),
    );
    // Where the wire enters each hole: a dark tip.
    for (final h in [if (!closed) l, r]) {
      canvas.drawCircle(h, 1.6, Paint()..color = const Color(0xFF3A3F45));
    }
  }

  void _leftCoil(Canvas canvas, double y) {
    final holeX = paperEdgeX + holeInset;
    _hole(canvas, Offset(holeX, y));
    const left = 2.0;
    final rect = Rect.fromLTRB(left, y - pitch * 0.42, holeX + 1, y + pitch * 0.18);

    final shadow = Path()..addArc(rect.shift(const Offset(1.5, 2)), math.pi * 0.55, math.pi * 1.35);
    canvas.drawPath(
      shadow,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x40000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2),
    );

    final wire = Path()..addArc(rect, math.pi * 0.55, math.pi * 1.35);
    canvas.drawPath(
      wire,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _metal,
          stops: _metalStops,
        ).createShader(rect),
    );

    final highlight = Path()..addArc(rect.deflate(1), math.pi * 1.15, math.pi * 0.45);
    canvas.drawPath(
      highlight,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xCCFFFFFF),
    );
  }

  @override
  bool shouldRepaint(SpiralPainter old) =>
      old.mode != mode ||
      old.paperEdgeX != paperEdgeX ||
      old.pitch != pitch ||
      old.holeRadius != holeRadius ||
      old.holeInset != holeInset ||
      old.closed != closed;
}
