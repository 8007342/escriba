/// A drawn axolotl comes alive for a moment: it blinks, wiggles its gills and
/// blushes, in the ink it was drawn in (`r4-axolotl/design.md` D3, D6).
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../ink/model.dart';
import '../ink/render/brushes.dart' show Brush;
import '../ink/render/pen.dart' show PenSettings;
import '../notebook_ui/notebook_ui.dart' show reduceMotion;
import 'axolotl_ink.dart';
import 'judge.dart';

class AliveAxolotl extends StatefulWidget {
  const AliveAxolotl({super.key, required this.strokes, required this.brush, this.blinkOnly = false, this.onDone});

  final List<InkStroke> strokes;
  final Brush brush;

  /// Only a blink, as a greeting.
  final bool blinkOnly;

  /// Once it is still again; with reduced motion after as long a look.
  final VoidCallback? onDone;

  static const Duration life = Duration(milliseconds: 1900), blink = Duration(milliseconds: 700);

  @override
  State<AliveAxolotl> createState() => _AliveAxolotlState();
}

class _AliveAxolotlState extends State<AliveAxolotl> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.blinkOnly ? AliveAxolotl.blink : AliveAxolotl.life,
    // The look lasts as long without motion: the painter stands still.
    animationBehavior: AnimationBehavior.preserve,
  );
  late AxolotlPictures _pictures = AxolotlPictures(widget.strokes, widget.brush);

  @override
  void initState() {
    super.initState();
    _c.forward().whenCompleteOrCancel(() {
      if (mounted && _c.isCompleted) widget.onDone?.call();
    });
  }

  @override
  void didUpdateWidget(AliveAxolotl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.strokes, widget.strokes) && oldWidget.brush.color == widget.brush.color && oldWidget.brush.size == widget.brush.size) return;
    _pictures.dispose();
    _pictures = AxolotlPictures(widget.strokes, widget.brush);
  }

  @override
  void dispose() {
    _c.dispose();
    _pictures.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: AlivePainter(_pictures, _c, blinkOnly: widget.blinkOnly, still: reduceMotion(context)),
    size: Size.infinite,
  );
}

/// Each stroke as a picture, and what it is.
class AxolotlPictures {
  AxolotlPictures(List<InkStroke> strokes, Brush brush) {
    final points = [for (final s in strokes) [for (final p in s.samples) Offset(p.x, p.y)]];
    final look = lookAt(points, relaxed: true);
    head = look.head;
    for (final (i, s) in strokes.indexed) {
      final recorder = ui.PictureRecorder();
      brush.paintStroke(Canvas(recorder), s.samples);
      parts.add((picture: recorder.endRecording(), role: look.roles.isEmpty ? StrokeRole.other : look.roles[i], box: _box(points[i])));
    }
  }

  static Rect _box(List<Offset> s) => s.isEmpty ? Rect.zero : s.skip(1).fold(s.first & Size.zero, (r, p) => r.expandToInclude(p & Size.zero));

  Rect? head;
  final List<({ui.Picture picture, StrokeRole role, Rect box})> parts = [];

  void dispose() {
    for (final p in parts) {
      p.picture.dispose();
    }
  }
}

class AlivePainter extends CustomPainter {
  AlivePainter(this.of, this.at, {this.blinkOnly = false, this.still = false}) : super(repaint: still ? null : at);

  final AxolotlPictures of;
  final Animation<double> at;
  final bool blinkOnly, still;

  static const _pink = Color(0xFFF08CA8);

  /// How far the eyes are shut at [t]: once in a greeting, else twice.
  double _shut(double t) {
    double at(double middle, double half) => math.max(0, 1 - (t - middle).abs() / half);
    return blinkOnly ? at(0.5, 0.22) : math.max(at(0.16, 0.06), at(0.32, 0.06));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = still ? 1.0 : at.value, head = of.head;
    if (head == null) {
      for (final p in of.parts) {
        canvas.drawPicture(p.picture);
      }
      return;
    }
    final calm = blinkOnly || still;
    final swing = calm ? 0.0 : math.sin(t * math.pi * 7) * math.sin(t * math.pi) * 0.17;
    final hop = calm ? 0.0 : math.sin(t * math.pi * 2).abs() * (1 - t) * head.height * 0.07;
    canvas
      ..save()
      ..translate(0, -hop);
    if (!blinkOnly) {
      final blush = Paint()..color = _pink.withValues(alpha: 0.42 * (still ? 1 : Curves.easeOut.transform((t * 2).clamp(0, 1))));
      for (final side in const [-1, 1]) {
        canvas.drawOval(
          Rect.fromCenter(center: head.center + Offset(side * head.width * 0.33, head.height * 0.17), width: head.width * 0.17, height: head.height * 0.13),
          blush,
        );
      }
    }
    final shut = still ? 0.0 : _shut(t);
    for (final p in of.parts) {
      final gill = p.role == StrokeRole.leftGills || p.role == StrokeRole.rightGills;
      if (gill && swing != 0) {
        final left = p.role == StrokeRole.leftGills;
        final root = Offset(left ? head.left + head.width * 0.1 : head.right - head.width * 0.1, head.center.dy);
        canvas
          ..save()
          ..translate(root.dx, root.dy)
          ..rotate(left ? swing : -swing)
          ..translate(-root.dx, -root.dy)
          ..drawPicture(p.picture)
          ..restore();
      } else if (p.role == StrokeRole.eye && shut > 0) {
        canvas
          ..save()
          ..translate(0, p.box.center.dy)
          ..scale(1, 1 - 0.85 * shut)
          ..translate(0, -p.box.center.dy)
          ..drawPicture(p.picture)
          ..restore();
      } else {
        canvas.drawPicture(p.picture);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(AlivePainter old) => !identical(old.of, of) || old.still != still || old.blinkOnly != blinkOnly;
}

/// The learner's own axolotl, seen again: it is alive once, and then still.
class OwnAxolotl extends StatefulWidget {
  const OwnAxolotl({super.key, required this.drawing, required this.pen, required this.side});

  /// In the space of its box.
  final List<List<Offset>> drawing;
  final PenSettings pen;

  /// Its height; the box is a little wider than what was drawn.
  final double side;

  @override
  State<OwnAxolotl> createState() => _OwnAxolotlState();
}

class _OwnAxolotlState extends State<OwnAxolotl> {
  late List<InkStroke> _strokes = _fit();

  /// Wherever it was drawn, it fills its place.
  List<InkStroke> _fit() {
    final b = widget.drawing.expand((s) => s).fold<Rect?>(null, (r, p) => r?.expandToInclude(p & Size.zero) ?? p & Size.zero)!;
    final scale = widget.side * 0.78 / math.max(0.01, math.max(b.height, b.width * 0.7));
    final box = Rect.fromLTWH(widget.side * 0.7 - b.center.dx * scale, widget.side * 0.54 - b.center.dy * scale, scale, scale);
    return writtenInto(box, widget.drawing);
  }

  @override
  void didUpdateWidget(OwnAxolotl oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.drawing, widget.drawing) || oldWidget.side != widget.side) _strokes = _fit();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'your axolotl',
    image: true,
    child: SizedBox(
      width: widget.side * 1.4,
      height: widget.side,
      child: AliveAxolotl(strokes: _strokes, brush: axolotlBrush(widget.pen, widget.side * 1.3)),
    ),
  );
}
