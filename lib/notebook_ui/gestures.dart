import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// What a pen/finger mark drawn on a notebook control looks like.
enum MarkKind {
  /// Barely moved: a tap.
  tap,

  /// A short mark mostly inside the target (✓, ✗, a dot, a slash).
  tick,

  /// Back-and-forth over the target (scribbling it out).
  scribble,

  /// A mostly horizontal line through the target.
  strike,

  /// A loop around the target.
  circle,

  /// Not about this target (mostly outside it, or unclear).
  none,
}

/// Geometry helpers on a stroke: a list of points in the target's local
/// coordinates. Simple bounding-box and direction heuristics, no ML.
class Stroke {
  Stroke(this.points);

  final List<Offset> points;

  double get length {
    var l = 0.0;
    for (var i = 1; i < points.length; i++) {
      l += (points[i] - points[i - 1]).distance;
    }
    return l;
  }

  Rect get bounds {
    if (points.isEmpty) return Rect.zero;
    var l = points.first.dx, r = l, t = points.first.dy, b = t;
    for (final p in points) {
      l = math.min(l, p.dx);
      r = math.max(r, p.dx);
      t = math.min(t, p.dy);
      b = math.max(b, p.dy);
    }
    return Rect.fromLTRB(l, t, r, b);
  }

  /// Share of points inside [r].
  double fractionInside(Rect r) {
    if (points.isEmpty) return 0;
    return points.where(r.contains).length / points.length;
  }

  /// Number of times the horizontal direction flips, ignoring jitter
  /// smaller than [minRun].
  int xReversals({double minRun = 4}) {
    var reversals = 0;
    var dir = 0;
    var anchor = points.isEmpty ? 0.0 : points.first.dx;
    for (final p in points) {
      final d = p.dx - anchor;
      if (d.abs() < minRun) continue;
      final nd = d.sign.toInt();
      if (dir != 0 && nd != dir) reversals++;
      dir = nd;
      anchor = p.dx;
    }
    return reversals;
  }

  /// Total absolute turning, in radians (a full loop ≈ 2π).
  double turning() {
    final pts = <Offset>[];
    for (final p in points) {
      if (pts.isEmpty || (p - pts.last).distance >= 3) pts.add(p);
    }
    var total = 0.0;
    for (var i = 2; i < pts.length; i++) {
      final a = pts[i - 1] - pts[i - 2];
      final b = pts[i] - pts[i - 1];
      var d = math.atan2(b.dy, b.dx) - math.atan2(a.dy, a.dx);
      while (d > math.pi) {
        d -= 2 * math.pi;
      }
      while (d < -math.pi) {
        d += 2 * math.pi;
      }
      total += d;
    }
    return total.abs();
  }
}

/// Tap-or-mark slop: shorter strokes count as a tap.
const double kMarkTapSlop = 6;

/// Classifies a mark made on a small box target (checkbox): tap, tick or
/// scribble — or none when it is mostly outside the box.
MarkKind classifyBoxMark(List<Offset> points, Rect box) {
  final s = Stroke(points);
  if (s.length < kMarkTapSlop) return box.inflate(kMarkTapSlop).contains(points.first) ? MarkKind.tap : MarkKind.none;
  final zone = box.inflate(math.max(6, box.shortestSide * 0.35));
  if (s.fractionInside(zone) < 0.6) return MarkKind.none;
  final diag = box.size.longestSide * math.sqrt2;
  if (s.xReversals(minRun: math.max(3, box.width * 0.15)) >= 3 || s.length > diag * 4.5) {
    return MarkKind.scribble;
  }
  return MarkKind.tick;
}

/// Classifies a mark made over a list item (a row of text): strike-through,
/// scribble, tap, or none.
MarkKind classifyLineMark(List<Offset> points, Rect item) {
  final s = Stroke(points);
  if (s.length < kMarkTapSlop) return item.contains(points.first) ? MarkKind.tap : MarkKind.none;
  final b = s.bounds;
  final band = Rect.fromLTRB(
    item.left - 24,
    item.top - item.height * 0.6,
    item.right + 24,
    item.bottom + item.height * 0.6,
  );
  if (s.fractionInside(band) < 0.7) return MarkKind.none;
  if (s.xReversals(minRun: 8) >= 3) return MarkKind.scribble;
  final horizontalEnough = b.height <= math.max(item.height * 1.1, b.width * 0.3);
  if (b.width >= math.min(item.width * 0.4, 90) && horizontalEnough) return MarkKind.strike;
  return MarkKind.none;
}

/// Classifies a mark made around a choice: a circle when the stroke loops
/// around the target's centre; a tap when it barely moved.
MarkKind classifyCircleMark(List<Offset> points, Rect target) {
  final s = Stroke(points);
  if (s.length < kMarkTapSlop) return target.inflate(8).contains(points.first) ? MarkKind.tap : MarkKind.none;
  final b = s.bounds;
  final encloses =
      b.inflate(4).contains(target.center) && b.width >= target.width * 0.5 && b.height >= target.height * 0.5;
  if (encloses && s.turning() >= math.pi * 1.5) return MarkKind.circle;
  return MarkKind.tick; // any other deliberate mark on the choice still picks it
}

/// A gesture recognizer that collects one pointer's stroke.
///
/// * [eager]: claims the pointer at once (small targets: boxes, choices),
///   so starting a mark on them never scrolls the page.
/// * otherwise it claims the pointer once the movement is mostly
///   horizontal (strike-throughs) and gives it up for vertical drags, so
///   lists still scroll. A stylus is always claimed at once: a pen writes.
class MarkGestureRecognizer extends OneSequenceGestureRecognizer {
  MarkGestureRecognizer({super.debugOwner, this.eager = true});

  bool eager;

  /// Called with the stroke (local coordinates) when the pointer lifts.
  void Function(List<Offset> points)? onMark;

  /// Called on every move, for live ink preview.
  void Function(List<Offset> points)? onUpdate;

  /// Called when the mark is abandoned.
  VoidCallback? onCancel;

  final List<Offset> _points = [];
  Matrix4? _transform;
  bool _accepted = false;
  bool _done = false;
  Offset? _start;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _points
      ..clear()
      ..add(event.localPosition);
    _transform = event.transform;
    _start = event.position;
    _accepted = false;
    _done = false;
    if (eager || event.kind == PointerDeviceKind.stylus || event.kind == PointerDeviceKind.invertedStylus) {
      resolve(GestureDisposition.accepted);
    }
  }

  @override
  void handleEvent(PointerEvent event) {
    if (_done) return;
    if (event is PointerMoveEvent) {
      _points.add(PointerEvent.transformPosition(_transform, event.position));
      onUpdate?.call(List.unmodifiable(_points));
      if (!_accepted) {
        final d = event.position - _start!;
        final slop = computeHitSlop(event.kind, gestureSettings);
        if (d.dx.abs() > slop && d.dx.abs() > d.dy.abs() * 1.2) {
          resolve(GestureDisposition.accepted);
        } else if (d.dy.abs() > slop && d.dy.abs() > d.dx.abs()) {
          resolve(GestureDisposition.rejected);
          _finish(cancel: true);
          stopTrackingPointer(event.pointer);
        }
      }
    } else if (event is PointerUpEvent) {
      if (!_accepted) resolve(GestureDisposition.accepted);
      if (_accepted) {
        onMark?.call(List.unmodifiable(_points));
      }
      _finish();
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      _finish(cancel: true);
      stopTrackingPointer(event.pointer);
    }
  }

  void _finish({bool cancel = false}) {
    if (_done) return;
    _done = true;
    if (cancel) onCancel?.call();
  }

  @override
  void acceptGesture(int pointer) {
    _accepted = true;
  }

  @override
  void rejectGesture(int pointer) {
    _accepted = false;
    _finish(cancel: true);
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'notebook mark';
}

/// Captures pen/finger marks over [child] and reports each finished stroke
/// in local coordinates. While drawing, the live stroke is inked over the
/// child in pencil so the learner sees their mark.
class MarkArea extends StatefulWidget {
  const MarkArea({
    super.key,
    required this.child,
    required this.onMark,
    this.eager = true,
    this.showInk = true,
    this.inkColor = const Color(0xCC1F2E5A),
  });

  final Widget child;
  final void Function(List<Offset> points, Size size) onMark;
  final bool eager;
  final bool showInk;
  final Color inkColor;

  @override
  State<MarkArea> createState() => _MarkAreaState();
}

class _MarkAreaState extends State<MarkArea> {
  List<Offset> _live = const [];

  @override
  Widget build(BuildContext context) {
    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        MarkGestureRecognizer: GestureRecognizerFactoryWithHandlers<MarkGestureRecognizer>(
          () => MarkGestureRecognizer(debugOwner: this),
          (r) => r
            ..eager = widget.eager
            ..onUpdate = (pts) {
              if (widget.showInk) setState(() => _live = pts);
            }
            ..onCancel = () {
              if (_live.isNotEmpty) setState(() => _live = const []);
            }
            ..onMark = (pts) {
              final size = context.size ?? Size.zero;
              if (_live.isNotEmpty) setState(() => _live = const []);
              widget.onMark(pts, size);
            },
        ),
      },
      child: CustomPaint(
        foregroundPainter: _live.length > 1 ? _LiveInkPainter(_live, widget.inkColor) : null,
        child: widget.child,
      ),
    );
  }
}

class _LiveInkPainter extends CustomPainter {
  _LiveInkPainter(this.points, this.color);

  final List<Offset> points;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()..moveTo(points.first.dx, points.first.dy);
    for (final pt in points.skip(1)) {
      p.lineTo(pt.dx, pt.dy);
    }
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_LiveInkPainter old) => old.points != points;
}
