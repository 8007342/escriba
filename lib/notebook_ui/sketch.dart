import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Stable seed from a string (FNV-1a), so a widget's hand-drawn wobble is the
/// same on every rebuild, run and platform (String.hashCode is not).
int stableSeed(String s) {
  var h = 0x811C9DC5;
  for (final c in s.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xFFFFFFFF;
  }
  return h;
}

/// Seeded jitter source for hand-drawn shapes.
class Hand {
  Hand(int seed) : _r = math.Random(seed);
  Hand.of(String key) : this(stableSeed(key));

  final math.Random _r;

  /// Uniform in [-a, a].
  double j(double a) => (_r.nextDouble() * 2 - 1) * a;

  Offset jo(double a) => Offset(j(a), j(a));

  /// A slightly bowed line from [a] to [b] with small overshoot at the ends,
  /// added to [path] (starting a new subpath).
  void line(Path path, Offset a, Offset b, {double wobble = 1.2, double overshoot = 2}) {
    final d = b - a;
    final len = d.distance;
    if (len == 0) return;
    final u = d / len;
    final n = Offset(-u.dy, u.dx);
    final a2 = a - u * j(overshoot).abs() + jo(wobble * 0.6);
    final b2 = b + u * j(overshoot).abs() + jo(wobble * 0.6);
    final mid = Offset.lerp(a2, b2, 0.5 + j(0.08))! + n * j(wobble + len * 0.012);
    path
      ..moveTo(a2.dx, a2.dy)
      ..quadraticBezierTo(mid.dx, mid.dy, b2.dx, b2.dy);
  }

  /// A hand-drawn box: four strokes that overshoot at the corners.
  Path box(Rect r, {double wobble = 1.0}) {
    final p = Path();
    line(p, r.topLeft, r.topRight, wobble: wobble);
    line(p, r.topRight, r.bottomRight, wobble: wobble);
    line(p, r.bottomRight, r.bottomLeft, wobble: wobble);
    line(p, r.bottomLeft, r.topLeft, wobble: wobble);
    return p;
  }

  /// A loose loop around [r], the way you circle a word: one stroke that
  /// goes round a little more than once and does not close neatly.
  Path loop(Rect r, {double sweep = 2.25 * math.pi}) {
    final p = Path();
    final c = r.center + jo(1.5);
    final rx = r.width / 2 + 6;
    final ry = r.height / 2 + 5;
    final start = -math.pi * 0.75 + j(0.3);
    const steps = 48;
    final tilt = j(0.08);
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final a = start + sweep * t;
      final grow = 1 + 0.08 * t + j(0.015);
      final x = math.cos(a) * rx * grow;
      final y = math.sin(a) * ry * grow;
      final pt = c + Offset(x * math.cos(tilt) - y * math.sin(tilt), x * math.sin(tilt) + y * math.cos(tilt));
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    return p;
  }

  /// A check mark ✓ inside [r] (may spill a little over the top right, like
  /// a real quick tick).
  Path tick(Rect r) {
    final p = Path();
    final a = Offset(r.left + r.width * (0.12 + j(0.04)), r.top + r.height * (0.52 + j(0.05)));
    final b = Offset(r.left + r.width * (0.40 + j(0.04)), r.top + r.height * (0.86 + j(0.04)));
    final c = Offset(r.left + r.width * (1.08 + j(0.06)), r.top - r.height * (0.12 + j(0.08)));
    final m1 = Offset.lerp(a, b, 0.5)! + Offset(j(1), 1.5 + j(1));
    final m2 = Offset.lerp(b, c, 0.45)! + Offset(-2 + j(1.5), j(1.5));
    p
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(m1.dx, m1.dy, b.dx, b.dy)
      ..quadraticBezierTo(m2.dx, m2.dy, c.dx, c.dy);
    return p;
  }

  /// A tilde ~ inside [r].
  Path tilde(Rect r) {
    final y = r.center.dy;
    return Path()
      ..moveTo(r.left + j(1), y + r.height * 0.16)
      ..cubicTo(r.left + r.width * 0.28, y - r.height * 0.42, r.left + r.width * 0.62, y + r.height * 0.40, r.right + j(1), y - r.height * 0.16);
  }

  /// A cross ✗ inside [r].
  Path cross(Rect r) {
    final p = Path();
    line(
      p,
      r.topLeft + Offset(r.width * .15, r.height * .15),
      r.bottomRight - Offset(r.width * .15, r.height * .15),
      wobble: 1.5,
    );
    line(
      p,
      r.topRight + Offset(-r.width * .15, r.height * .15),
      r.bottomLeft + Offset(r.width * .15, -r.height * .15),
      wobble: 1.5,
    );
    return p;
  }

  /// A strike-through across [r] at about mid-height (slightly rising).
  Path strike(Rect r) {
    final p = Path();
    final y = r.center.dy + j(r.height * 0.06);
    final a = Offset(r.left - 4 + j(2), y + 1.5 + j(1.5));
    final b = Offset(r.right + 4 + j(2), y - 1.5 + j(1.5));
    final steps = math.max(4, (r.width / 24).round());
    p.moveTo(a.dx, a.dy);
    for (var i = 1; i <= steps; i++) {
      final t = i / steps;
      final pt = Offset.lerp(a, b, t)! + Offset(0, j(0.9));
      p.lineTo(pt.dx, pt.dy);
    }
    return p;
  }

  /// A wavy underline under [r].
  Path underline(Rect r, {double amp = 1.6}) {
    final p = Path();
    final y = r.bottom + 2;
    final steps = math.max(6, (r.width / 10).round());
    final phase = j(math.pi);
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = r.left - 2 + (r.width + 6) * t;
      final yy = y + math.sin(t * math.pi * 2.2 + phase) * amp + t * j(1.2);
      if (i == 0) {
        p.moveTo(x, yy);
      } else {
        p.lineTo(x, yy);
      }
    }
    return p;
  }

  /// A highlighter swash covering [r]: a thick band with ragged ends.
  Path swash(Rect r) {
    final p = Path();
    final h = r.height;
    final tl = r.topLeft + Offset(j(3), h * 0.12 + j(1.5));
    final tr = r.topRight + Offset(4 + j(3), h * 0.06 + j(1.5));
    final br = r.bottomRight + Offset(2 + j(3), -h * 0.02 + j(1.5));
    final bl = r.bottomLeft + Offset(-2 + j(3), j(1.5));
    p
      ..moveTo(tl.dx, tl.dy)
      ..quadraticBezierTo((tl.dx + tr.dx) / 2, tl.dy - 1 + j(1.5), tr.dx, tr.dy)
      ..quadraticBezierTo(tr.dx + 3, (tr.dy + br.dy) / 2, br.dx, br.dy)
      ..quadraticBezierTo((bl.dx + br.dx) / 2, br.dy + 1 + j(1.5), bl.dx, bl.dy)
      ..quadraticBezierTo(bl.dx - 3, (bl.dy + tl.dy) / 2, tl.dx, tl.dy)
      ..close();
    return p;
  }
}

/// The first [t] (0..1) of [path] by length: used to animate a pen stroke
/// being drawn.
Path partialPath(Path path, double t) {
  if (t >= 1) return path;
  final out = Path();
  if (t <= 0) return out;
  final metrics = path.computeMetrics().toList();
  final total = metrics.fold<double>(0, (s, m) => s + m.length);
  var remaining = total * t;
  for (final m in metrics) {
    if (remaining <= 0) break;
    final take = math.min(remaining, m.length);
    out.addPath(m.extractPath(0, take), Offset.zero);
    remaining -= take;
  }
  return out;
}

/// Pen for hand-drawn strokes.
Paint penPaint(Color color, {double width = 2.0}) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

/// Paints a hand-drawn [path] with a pen, drawing only the first [progress]
/// of it. [build] makes the path for the current size.
class SketchPainter extends CustomPainter {
  SketchPainter({
    required this.build,
    required this.color,
    this.width = 2,
    this.progress = 1,
    this.fill = false,
    this.blendMode = BlendMode.srcOver,
    this.repaintKey,
  });

  final Path Function(Size size) build;
  final Color color;
  final double width;
  final double progress;
  final bool fill;
  final BlendMode blendMode;

  /// Anything that changes the path (seed, label); compared in shouldRepaint.
  final Object? repaintKey;

  @override
  void paint(Canvas canvas, Size size) {
    final path = build(size);
    if (fill) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: color.a * progress.clamp(0, 1))
          ..blendMode = blendMode,
      );
      return;
    }
    canvas.drawPath(partialPath(path, progress), penPaint(color, width: width)..blendMode = blendMode);
  }

  @override
  bool shouldRepaint(SketchPainter old) =>
      old.progress != progress ||
      old.color != color ||
      old.width != width ||
      old.fill != fill ||
      old.repaintKey != repaintKey;
}
