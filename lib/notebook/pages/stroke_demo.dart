import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';

/// Animated stroke order: each reference stroke is drawn in turn, in red
/// pen, from its start (numbered) to its end with a subtle directional
/// arrowhead, inside [box]. Stroke duration scales proportionally to arc length
/// so short dots play crisply while longer strokes stay easy to follow.
/// In a word the numbers start again at each character, and a finished
/// character loses its numbers and steps back to a lighter red until the
/// word is done.
class StrokeOrderDemo extends StatefulWidget {
  const StrokeOrderDemo({
    super.key,
    required this.demo,
    required this.box,
    this.perStroke = const Duration(milliseconds: 650),
    this.autoplay = true,
    this.onPlayed,
  });

  final StrokeDemoView demo;

  /// Where the 0..1 reference box maps to, in this widget's coordinates.
  final Rect box;
  final Duration perStroke;
  final bool autoplay;

  /// Called when the last stroke is drawn, and at once with reduced motion.
  final VoidCallback? onPlayed;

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

/// How long [demo] plays.
Duration demoDuration(StrokeDemoView demo, Duration perStroke) {
  final d = demoDurationFor(demo.strokes, perStroke);
  return demo.charStarts.length > 1 ? wordPace(d) : d;
}

/// A word plays at a letter's pace up to six seconds; what is longer goes
/// three times as fast, and none lasts more than twelve.
Duration wordPace(Duration d) {
  const easy = Duration(seconds: 6), most = Duration(seconds: 12);
  if (d <= easy) return d;
  final paced = easy + (d - easy) ~/ 3;
  return paced < most ? paced : most;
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
    duration: demoDuration(widget.demo, widget.perStroke),
  )..addStatusListener((s) => s.isCompleted ? widget.onPlayed?.call() : null);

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
      _c.duration = demoDuration(widget.demo, widget.perStroke);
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
            CustomPaint(painter: StrokeDemoPainter(widget.demo, widget.box, _c.value, allNumbers: reduceMotionOf(context)), size: Size.infinite),
      ),
    );
  }
}

bool reduceMotionOf(BuildContext context) =>
    context.getInheritedWidgetOfExactType<MediaQuery>()?.data.disableAnimations ?? false;

class StrokeDemoPainter extends CustomPainter {
  StrokeDemoPainter(this.demo, this.box, this.t, {this.allNumbers = false});

  final StrokeDemoView demo;
  final Rect box;
  final double t;

  /// Numbers on every character, for a demo that shows all strokes at once.
  final bool allNumbers;

  /// The number of stroke [i] within its character (null: not shown, the
  /// demo has gone on to another character). [at] is the stroke being drawn.
  int? numberOf(int i, int at) {
    final starts = demo.charStarts;
    final char = starts.lastIndexWhere((s) => s <= i);
    if (char < 0) return i + 1;
    final next = char + 1 < starts.length ? starts[char + 1] : demo.strokes.length;
    return allNumbers || at < next ? i - starts[char] + 1 : null;
  }

  /// Stroke [i] belongs to a character that is finished while the word is
  /// still being written: it must not hide the one that follows.
  bool stepsBack(int i, int at) => t < 1 && !allNumbers && numberOf(i, at) == null;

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
    final faint = Paint.from(ink)..color = NotebookPalette.redPen.withValues(alpha: 0.35);
    final arrowPaint = Paint()
      ..color = NotebookPalette.redPen.withValues(alpha: 0.9)
      ..style = PaintingStyle.fill;

    Offset map(Offset p) => Offset(box.left + p.dx * box.width, box.top + p.dy * box.height);
    final weights = strokeWeights(demo.strokes);
    final totalWeight = weights.fold<double>(0, (s, w) => s + w);
    var elapsed = t * totalWeight;
    // The stroke being drawn: the last one begun.
    var at = 0;
    for (var begun = 0.0; at < n - 1; at++) {
      begun += weights[at];
      if (begun >= elapsed) break;
    }
    // A word reaches past the em box on both sides, a tail below it.
    final area = box.expandToInclude(Offset.zero & size).inflate(-2);

    final labels = <Rect>[];
    // Smaller in a word, where the characters stand close.
    final fontSize = demo.charStarts.length > 1 ? (box.width * 0.1).clamp(10.0, 11.0) : math.max(11.0, box.width * 0.1);

    for (var i = 0; i < n; i++) {
      final pts = demo.strokes[i];
      if (pts.isEmpty || elapsed <= 0) break;
      final w = weights[i];
      final frac = (elapsed / w).clamp(0.0, 1.0);
      elapsed -= w;

      final back = stepsBack(i, at);
      final path = Path()..moveTo(map(pts.first).dx, map(pts.first).dy);
      for (final p in pts.skip(1)) {
        final q = map(p);
        path.lineTo(q.dx, q.dy);
      }
      for (final PathMetric m in path.computeMetrics()) {
        final len = m.length * frac;
        canvas.drawPath(m.extractPath(0, len), back ? faint : ink);
        // Subtle directional arrowhead at the tip of strokes long enough to read.
        if (!back && len > math.max(8.0, box.width * 0.08)) {
          final tangent = m.getTangentForOffset(len);
          if (tangent != null) {
            _drawArrowhead(canvas, tangent.position, -tangent.angle, strokeWidth * 1.45, arrowPaint);
          }
        }
      }

      final number = numberOf(i, at);
      if (number == null) continue;
      final tp = TextPainter(
        text: TextSpan(
          text: '$number',
          style: TextStyle(
            fontFamily: NotebookFonts.hand,
            fontSize: fontSize,
            color: NotebookPalette.redPen,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final s = map(pts.first);
      // Two strokes from about one point: the second number goes to the
      // right, or 1 and 2 would read as 12.
      final left = Offset(s.dx - tp.width - 2, s.dy - tp.height - 2) & tp.size;
      final taken = labels.any((r) =>
          r.overlaps(left) || (r.top - left.top).abs() < tp.height / 3 && r.inflate(4).overlaps(left));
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
  bool shouldRepaint(StrokeDemoPainter old) => old.t != t || old.demo != demo || old.box != box || old.allNumbers != allNumbers;
}
