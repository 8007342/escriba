import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';

/// Animated stroke order: each reference stroke is drawn in turn, in red
/// pen, from its start (numbered) to its end with a subtle directional
/// arrowhead, inside [box]. Stroke duration scales proportionally to arc length
/// so short dots play crisply while longer strokes stay easy to follow.
class StrokeOrderDemo extends StatefulWidget {
  const StrokeOrderDemo({
    super.key,
    required this.demo,
    required this.box,
    this.perStroke = const Duration(milliseconds: 650),
    this.autoplay = true,
  });

  final StrokeDemoView demo;

  /// Where the 0..1 reference box maps to, in this widget's coordinates.
  final Rect box;
  final Duration perStroke;
  final bool autoplay;

  @override
  State<StrokeOrderDemo> createState() => StrokeOrderDemoState();
}

/// Computes normalized stroke weights (min floor 0.25 so dots stay visible)
/// and total duration proportional to arc length.
List<double> strokeWeights(List<List<Offset>> strokes) {
  final out = <double>[];
  for (final pts in strokes) {
    var len = 0.0;
    for (var i = 1; i < pts.length; i++) {
      len += (pts[i] - pts[i - 1]).distance;
    }
    out.add(math.max(0.25, len));
  }
  return out;
}

Duration demoDurationFor(List<List<Offset>> strokes, Duration perStroke) {
  if (strokes.isEmpty) return perStroke;
  final weights = strokeWeights(strokes);
  final total = weights.fold<double>(0, (s, w) => s + w);
  // A typical reference stroke has normalized length ~0.65; scale around perStroke.
  final scaledMs = (perStroke.inMilliseconds * (total / 0.65)).round();
  final minMs = math.max(240, strokes.length * 220);
  final maxMs = math.max(perStroke.inMilliseconds, strokes.length * perStroke.inMilliseconds);
  return Duration(milliseconds: scaledMs.clamp(minMs, maxMs));
}

class StrokeOrderDemoState extends State<StrokeOrderDemo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: demoDurationFor(widget.demo.strokes, widget.perStroke),
  );

  /// 0..1 over the whole demo.
  double get progress => _c.value;

  bool get finished => _c.isCompleted;

  /// Plays the demo from the start.
  void play() => _c.forward(from: 0);

  @override
  void initState() {
    super.initState();
    if (widget.autoplay) {
      if (reduceMotionOf(context)) {
        _c.value = 1;
      } else {
        play();
      }
    }
  }

  @override
  void didUpdateWidget(StrokeOrderDemo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.demo.glyph != widget.demo.glyph) {
      _c.duration = demoDurationFor(widget.demo.strokes, widget.perStroke);
      play();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) =>
            CustomPaint(painter: StrokeDemoPainter(widget.demo, widget.box, _c.value), size: Size.infinite),
      ),
    );
  }
}

bool reduceMotionOf(BuildContext context) =>
    context.getInheritedWidgetOfExactType<MediaQuery>()?.data.disableAnimations ?? false;

class StrokeDemoPainter extends CustomPainter {
  StrokeDemoPainter(this.demo, this.box, this.t);

  final StrokeDemoView demo;
  final Rect box;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final n = demo.strokes.length;
    if (n == 0) return;
    final strokeWidth = math.max(2.0, box.shortestSide * 0.048);
    final ink = Paint()
      ..color = NotebookPalette.redPen.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final arrowPaint = Paint()
      ..color = NotebookPalette.redPen.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    Offset map(Offset p) => Offset(box.left + p.dx * box.width, box.top + p.dy * box.height);
    final weights = strokeWeights(demo.strokes);
    final totalWeight = weights.fold<double>(0, (s, w) => s + w);
    var elapsed = t * totalWeight;
    // A word reaches past the em box on both sides, a tail below it.
    final area = box.expandToInclude(Offset.zero & size).inflate(-2);

    final labels = <Rect>[];

    for (var i = 0; i < n; i++) {
      final pts = demo.strokes[i];
      if (pts.isEmpty || elapsed <= 0) break;
      final w = weights[i];
      final frac = (elapsed / w).clamp(0.0, 1.0);
      elapsed -= w;

      final path = Path()..moveTo(map(pts.first).dx, map(pts.first).dy);
      for (final p in pts.skip(1)) {
        final q = map(p);
        path.lineTo(q.dx, q.dy);
      }
      for (final PathMetric m in path.computeMetrics()) {
        final len = m.length * frac;
        canvas.drawPath(m.extractPath(0, len), ink);
        // Subtle directional arrowhead at the tip of strokes long enough to read.
        if (len > math.max(8.0, box.width * 0.08)) {
          final tangent = m.getTangentForOffset(len);
          if (tangent != null) {
            _drawArrowhead(canvas, tangent.position, -tangent.angle, strokeWidth * 1.45, arrowPaint);
          }
        }
      }

      final tp = TextPainter(
        text: TextSpan(
          text: '${i + 1}',
          style: TextStyle(
            fontFamily: NotebookFonts.hand,
            fontSize: math.max(11, box.width * 0.1),
            color: NotebookPalette.redPen,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final s = map(pts.first);
      // Two strokes from one point: the second number goes to the right.
      final taken = labels.any((r) => r.overlaps(Offset(s.dx - tp.width - 2, s.dy - tp.height - 2) & tp.size));
      final lx = (taken ? s.dx + 2 : s.dx - tp.width - 2).clamp(area.left, math.max(area.left, area.right - tp.width)).toDouble();
      final ly = (s.dy - tp.height - 2).clamp(area.top, math.max(area.top, area.bottom - tp.height)).toDouble();
      labels.add(Offset(lx, ly) & tp.size);
      tp.paint(canvas, Offset(lx, ly));
      tp.dispose();
    }
  }

  static void _drawArrowhead(Canvas canvas, Offset tip, double angle, double size, Paint paint) {
    const spread = 0.55;
    final left = Offset(tip.dx - size * math.cos(angle - spread), tip.dy - size * math.sin(angle - spread));
    final right = Offset(tip.dx - size * math.cos(angle + spread), tip.dy - size * math.sin(angle + spread));
    final head = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(left.dx, left.dy)
      ..lineTo(right.dx, right.dy)
      ..close();
    canvas.drawPath(head, paint);
  }

  @override
  bool shouldRepaint(StrokeDemoPainter old) => old.t != t || old.demo != demo || old.box != box;
}
