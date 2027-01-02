import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../app/rewards.dart' show Effect;
import '../../../app/view_models.dart';
import '../../../ink/model.dart' show InkStroke;
import '../../../ink/render/brushes.dart' show Brush;
import '../../../ink/render/filters.dart' show displayPoints;
import '../../../notebook_ui/sketch.dart';
import '../stroke_demo.dart' show reduceMotionOf;
import 'slot_layers.dart';

/// The effect of a fine attempt, over the ink (`nf-ink-and-bling` D4).
Widget? blingLayer(BuildContext context, SlotGeometry g, WritingBoxView vm) {
  final reward = vm.reward;
  final effect = Effect.byName(reward?.effect);
  return effect == null ? null : BlingLayer(key: ObjectKey(reward), effect: effect, geometry: g, hint: vm.hint);
}

/// Plays [effect] once when the model and the red strokes are gone, and ends
/// in a still picture. New ink ends it at once.
class BlingLayer extends StatefulWidget {
  const BlingLayer({super.key, required this.effect, required this.geometry, required this.hint});

  final Effect effect;
  final SlotGeometry geometry;
  final HintSequence hint;

  @override
  State<BlingLayer> createState() => BlingLayerState();
}

class BlingLayerState extends State<BlingLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.effect.ms),
  );
  late final InkController _ink = widget.geometry.ink;
  InkTrace? _trace;

  /// The ink it lies on.
  List<InkStroke> _shines = const [];
  bool _still = false;

  /// Whether it has started, and whether it still moves.
  bool get started => _trace != null;
  bool get playing => _c.isAnimating;

  @override
  void initState() {
    super.initState();
    widget.hint.addListener(_start);
    _ink.addListener(_inkChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _start();
  }

  void _start() {
    if (started || widget.hint.model > 0 || widget.hint.strokes) return;
    widget.hint.removeListener(_start);
    final strokes = [
      for (final s in _ink.inkStrokes)
        if (!s.cancelled && s.samples.isNotEmpty) s,
    ];
    if (strokes.isEmpty) return;
    _trace = InkTrace(strokes, widget.geometry.brush);
    _shines = strokes;
    _still = reduceMotionOf(context);
    _still ? _c.value = 1 : _c.forward();
  }

  void _inkChanged() {
    if (!started || _gone) return;
    if (!_ink.inkStrokes.toSet().containsAll(_shines)) {
      // Rubbed out, and the shine with it.
      _c.value = 1;
      setState(() => _gone = true);
    } else if (_ink.activeStroke != null) {
      _c.value = 1;
    }
  }

  bool _gone = false;

  @override
  void dispose() {
    widget.hint.removeListener(_start);
    _ink.removeListener(_inkChanged);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_c, widget.hint]),
        builder: (context, _) => CustomPaint(
          key: const Key('bling'),
          size: Size.infinite,
          painter: _trace == null || _gone
              ? null
              : BlingPainter(
                  effect: widget.effect,
                  trace: _trace!,
                  box: widget.geometry.box,
                  baselineY: widget.geometry.baselineY,
                  rtl: widget.geometry.direction == TextDirection.rtl,
                  leftHanded: widget.geometry.leftHanded,
                  t: _c.value,
                  still: _still,
                ),
        ),
      ),
    ),
  );
}

/// A stroke of the attempt as it was drawn, and its middle line cut into
/// short pieces.
class TracedStroke {
  const TracedStroke(this.outline, this.middle, this.from, this.to);

  final Path outline;
  final List<Offset> middle;

  /// Where it begins and ends in the whole writing, 0..1.
  final double from, to;

  double placeOf(int piece) => middle.length < 3 ? from : from + (to - from) * piece / (middle.length - 2);
}

/// The written strokes, measured once for an effect.
class InkTrace {
  factory InkTrace(List<InkStroke> strokes, Brush brush) {
    final outlines = <Path>[], middles = <List<Offset>>[], lengths = <double>[];
    for (final s in strokes) {
      final points = displayPoints(s.samples, smooth: brush.smooth);
      outlines.add(brush.outline(points));
      final line = [for (final p in points) Offset(p.x, p.y)];
      var length = 0.0;
      for (var i = 1; i < line.length; i++) {
        length += (line[i] - line[i - 1]).distance;
      }
      lengths.add(math.max(length, brush.size));
      middles.add(line);
    }
    final total = lengths.fold(0.0, (a, b) => a + b);
    // Fine enough to look smooth, few enough to draw in a frame.
    final step = math.max(3.0, total / 220);
    var at = 0.0;
    Rect? bounds;
    final traced = <TracedStroke>[];
    for (var i = 0; i < strokes.length; i++) {
      final b = outlines[i].getBounds();
      bounds = bounds?.expandToInclude(b) ?? b;
      traced.add(TracedStroke(outlines[i], _evenly(middles[i], step), at / total, (at + lengths[i]) / total));
      at += lengths[i];
    }
    return InkTrace._(traced, bounds!, brush.color, brush.size);
  }

  const InkTrace._(this.strokes, this.bounds, this.ink, this.width);

  final List<TracedStroke> strokes;
  final Rect bounds;
  final Color ink;

  /// Nominal width of the pen.
  final double width;

  static List<Offset> _evenly(List<Offset> line, double step) {
    final out = [line.first];
    var gone = 0.0, next = step;
    for (var i = 1; i < line.length; i++) {
      final a = line[i - 1], d = line[i] - a, length = d.distance;
      while (length > 0 && next <= gone + length) {
        out.add(a + d * ((next - gone) / length));
        next += step;
      }
      gone += length;
    }
    if ((out.last - line.last).distance > 0.5 || out.length == 1) out.add(line.last);
    return out;
  }

  /// Up to [most] places for a star, in writing order: the ends of the
  /// strokes and their sharpest turns, none near another.
  List<Offset> starPlaces(int most) {
    final found = <(double, double, Offset)>[]; // weight, place, point
    for (final s in strokes) {
      final l = s.middle;
      found
        ..add((2, s.from, l.first))
        ..add((3, s.to, l.last));
      for (var i = 3; i < l.length - 3; i++) {
        final a = l[i] - l[i - 3], b = l[i + 3] - l[i];
        if (a.distance == 0 || b.distance == 0) continue;
        final turn = 1 - (a.dx * b.dx + a.dy * b.dy) / (a.distance * b.distance);
        if (turn > 0.5) found.add((turn, s.placeOf(i), l[i]));
      }
    }
    found.sort((a, b) => b.$1.compareTo(a.$1));
    final apart = math.max(bounds.longestSide * 0.24, 12);
    final out = <(double, double, Offset)>[];
    for (final f in found) {
      if (out.length == most) break;
      if (out.every((o) => (o.$3 - f.$3).distance >= apart)) out.add(f);
    }
    out.sort((a, b) => a.$2.compareTo(b.$2));
    return [for (final o in out) o.$3];
  }
}

/// One moment [t] (0..1) of [effect]; at 1 its still end. [still]: the
/// version for reduced motion.
///
/// Every place gets lighter once and darker once, each over at least
/// [_ease] ms.
class BlingPainter extends CustomPainter {
  const BlingPainter({
    required this.effect,
    required this.trace,
    required this.box,
    required this.baselineY,
    this.rtl = false,
    this.leftHanded = false,
    required this.t,
    this.still = false,
  });

  final Effect effect;
  final InkTrace trace;
  final Rect box;
  final double baselineY, t;
  final bool rtl, leftHanded, still;

  static const _ease = 250.0;
  static const _gold = Color(0xFFC9A227), _paleGold = Color(0xFFE7C65A);
  static const _pencilGold = Color(0xFFB8923A), _sealRed = Color(0xFFB3261E), _paper = Color(0xFFFFFEFB);

  /// Milliseconds since the start; a still picture is all of it.
  double get _ms => t * effect.ms;

  static double _up(double ms, [double over = _ease]) => Curves.easeOut.transform((ms / over).clamp(0.0, 1.0));
  static double _down(double ms, [double over = _ease]) => 1 - Curves.easeIn.transform((ms / over).clamp(0.0, 1.0));

  /// Everything the ink effects draw stays in here.
  Rect get _area => trace.bounds.inflate(box.height * 0.08 + 6);

  @override
  void paint(Canvas canvas, Size size) {
    switch (effect) {
      case Effect.glint:
        if (!still) _glint(canvas);
      case Effect.wetInk:
        _wet(canvas);
      case Effect.lineLight:
        _line(canvas);
      case Effect.bloom:
        _bloom(canvas);
      case Effect.goldLeaf:
        _goldLeaf(canvas);
      case Effect.raisedLight:
        _raised(canvas);
      case Effect.starPoints:
        _stars(canvas);
      case Effect.seal:
        _seal(canvas);
      case Effect.illumination:
        _illumination(canvas);
    }
  }

  /// Covers the ink with [color], as strong at each place of the writing
  /// (0..1) as [strength] says, inside a layer of its own. Where strokes
  /// cross, the first one there decides: no place is lit twice.
  void _alongInk(Canvas canvas, Color color, double Function(double place) strength, {double? band, Offset shift = Offset.zero, double soft = 0}) {
    final paint = Paint()
      ..blendMode = BlendMode.src
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = band ?? trace.width * 2 + 2;
    if (soft > 0) paint.maskFilter = MaskFilter.blur(BlurStyle.normal, soft);
    for (final s in trace.strokes.reversed) {
      canvas
        ..save()
        ..clipPath(s.outline)
        ..translate(shift.dx, shift.dy);
      for (var i = s.middle.length - 2; i >= 0; i--) {
        paint.color = color.withValues(alpha: color.a * strength(s.placeOf(i)).clamp(0.0, 1.0));
        canvas.drawLine(s.middle[i], s.middle[i + 1], paint);
      }
      canvas.restore();
    }
  }

  void _glint(Canvas canvas) {
    if (t <= 0 || t >= 1) return;
    final travel = effect.ms - 2 * _ease;
    canvas.saveLayer(_area, Paint());
    _alongInk(canvas, const Color(0x59FFFFFF), (place) {
      final ms = _ms - place * travel;
      return ms <= 0 ? 0 : _up(ms) * _down(ms - _ease);
    });
    canvas.restore();
  }

  void _wet(Canvas canvas) {
    if (!still && t >= 1) return;
    final travel = effect.ms - 2 * _ease;
    canvas.saveLayer(_area, Paint());
    _alongInk(
      canvas,
      const Color(0x40FFFFFF),
      (place) => still ? 1 : _up(_ms) * _down(_ms - _ease - place * travel),
      band: math.max(1.5, trace.width * 0.4),
      shift: Offset(-trace.width * 0.1, -trace.width * 0.12),
      soft: 0.6,
    );
    canvas.restore();
  }

  void _inkShape(Canvas canvas, Paint paint, [Offset shift = Offset.zero]) {
    canvas
      ..save()
      ..translate(shift.dx, shift.dy);
    for (final s in trace.strokes) {
      canvas.drawPath(s.outline, paint);
    }
    canvas.restore();
  }

  void _line(Canvas canvas) {
    final a = _up(_ms, effect.ms.toDouble());
    if (a == 0) return;
    // Just under the guide's own line, and never over the ink.
    final y = baselineY + 3;
    canvas
      ..saveLayer(_area.expandToInclude(box), Paint())
      ..drawPath(
        (Path()
          ..moveTo(math.max(trace.bounds.left - 6, box.left + 3), y + 0.4)
          ..quadraticBezierTo(trace.bounds.center.dx, y - 0.5, math.min(trace.bounds.right + 6, box.right - 3), y)),
        penPaint(_pencilGold.withValues(alpha: 0.8 * a), width: 1.4),
      );
    _inkShape(canvas, Paint()..blendMode = BlendMode.dstOut);
    canvas.restore();
  }

  void _bloom(Canvas canvas) {
    final a = _up(_ms, effect.ms.toDouble());
    if (a == 0) return;
    final reach = box.height * 0.03;
    canvas.saveLayer(_area, Paint()..color = const Color(0xFF000000).withValues(alpha: 0.10));
    _inkShape(
      canvas,
      Paint()
        ..color = trace.ink.withValues(alpha: a)
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2 * reach * (0.35 + 0.65 * a)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, reach * 0.35),
    );
    _inkShape(canvas, Paint()..blendMode = BlendMode.dstOut);
    canvas.restore();
  }

  void _goldLeaf(Canvas canvas) {
    if (t <= 0) return;
    final travel = effect.ms - _ease;
    canvas.saveLayer(_area, Paint());
    if (t >= 1) {
      _inkShape(canvas, Paint());
    } else {
      _alongInk(canvas, const Color(0xFF000000), (place) => _up(_ms - place * travel));
    }
    final b = trace.bounds;
    canvas
      ..drawRect(
        _area,
        Paint()
          ..blendMode = BlendMode.srcIn
          ..shader = ui.Gradient.linear(
            b.topLeft,
            b.bottomRight,
            const [_gold, _paleGold, _gold, _paleGold, _gold],
            const [0, 0.28, 0.5, 0.74, 1],
          ),
      )
      ..restore();
  }

  void _raised(Canvas canvas) {
    final a = _up(_ms, effect.ms.toDouble());
    if (a == 0) return;
    // The shadow, on the paper only.
    canvas.saveLayer(_area, Paint());
    _inkShape(
      canvas,
      Paint()
        ..color = const Color(0xFF000000).withValues(alpha: 0.25 * a)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.8),
      const Offset(1.4, 2),
    );
    _inkShape(canvas, Paint()..blendMode = BlendMode.dstOut);
    canvas
      ..restore()
      // The light on the edge towards the top left.
      ..saveLayer(_area, Paint());
    _inkShape(canvas, Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: 0.5 * a));
    final lift = (trace.width * 0.12).clamp(0.8, 1.6);
    _inkShape(
      canvas,
      Paint()
        ..blendMode = BlendMode.dstOut
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.5),
      Offset(lift, lift * 1.2),
    );
    canvas.restore();
  }

  void _stars(Canvas canvas) {
    if (!still && (t <= 0 || t >= 1)) return;
    final places = trace.starPlaces(still ? 3 : 5);
    final between = places.length < 2 ? 0.0 : (effect.ms - 600) / (places.length - 1);
    for (final (i, p) in places.indexed) {
      final ms = _ms - i * between;
      final a = still ? 1.0 : (ms <= 0 ? 0.0 : _up(ms, 300) * _down(ms - 300, 300));
      if (a == 0) continue;
      final r = box.height * const [0.07, 0.05, 0.06, 0.05, 0.065][i % 5];
      final star = Path();
      for (var k = 0; k < 4; k++) {
        final out = Offset.fromDirection(k * math.pi / 2 - math.pi / 2, r);
        final waist = Offset.fromDirection(k * math.pi / 2 - math.pi / 4, r * 0.17);
        k == 0 ? star.moveTo(out.dx, out.dy) : star.lineTo(out.dx, out.dy);
        star.lineTo(waist.dx, waist.dy);
      }
      star.close();
      // A little off the end, up and out, so that the ink stays in sight.
      final from = trace.bounds.center;
      final out = p - from;
      final at = p + (out.distance == 0 ? const Offset(0, -1) : out / out.distance) * trace.width * 0.5;
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..scale(0.6 + 0.4 * a)
        ..drawPath(star, Paint()..color = _gold.withValues(alpha: a))
        ..scale(0.55)
        ..drawPath(star, Paint()..color = const Color(0xFFFFF6D8).withValues(alpha: a))
        ..restore();
    }
  }

  void _seal(Canvas canvas) {
    final a = _up(_ms, effect.ms.toDouble());
    if (a == 0) return;
    final side = box.height * 0.2;
    // The lower corner away from the controls, half on the edge of the box.
    final corner = leftHanded ? box.bottomRight : box.bottomLeft;
    final c = corner + Offset((leftHanded ? -1 : 1) * side * 0.42, -side * 0.42);
    canvas
      ..save()
      ..translate(c.dx, c.dy)
      ..rotate(-0.04)
      ..scale(1.14 - 0.14 * a);
    final r = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    final hand = Hand(7);
    final edge = Path()
      ..addPolygon([
        for (final (from, to) in [(r.topLeft, r.topRight), (r.topRight, r.bottomRight), (r.bottomRight, r.bottomLeft), (r.bottomLeft, r.topLeft)])
          for (var i = 1; i < 6; i++) Offset.lerp(from, to, i / 6)! + hand.jo(side * 0.013),
      ], true);
    final mark = Path();
    final k = side * 0.8 / 1000;
    for (var i = 0; i < _axolotl.length; i += 2) {
      final p = Offset((_axolotl[i] - 500) * k, (_axolotl[i + 1] - 500) * k);
      i == 0 ? mark.moveTo(p.dx, p.dy) : mark.lineTo(p.dx, p.dy);
    }
    mark.close();
    canvas
      ..drawPath(edge, Paint()..color = _sealRed.withValues(alpha: 0.92 * a))
      ..drawPath(mark, Paint()..color = _paper.withValues(alpha: a))
      ..restore();
  }

  void _illumination(Canvas canvas) {
    if (t <= 0) return;
    // In the cleared band beside the first letter: 1 is the band's width.
    final w = box.height * 0.1;
    final height = box.height * 0.56 / w;
    canvas
      ..save()
      ..translate(rtl ? box.right : box.left, box.top + box.height * 0.1)
      ..scale(rtl ? w : -w, w);
    final pen = penPaint(trace.ink.withValues(alpha: 0.85), width: 0.9 / w);
    final grown = Curves.easeOut.transform((_ms / (effect.ms - _ease)).clamp(0.0, 1.0));
    double x(double y) => 0.5 + 0.13 * math.sin(y / height * math.pi * 2.4);
    final stem = Path()..moveTo(x(height), height);
    for (var i = 1; i <= 40; i++) {
      final y = height * (1 - i / 40);
      stem.lineTo(x(y), y);
    }
    canvas.drawPath(partialPath(stem, grown), pen);
    const leaves = 6;
    for (var i = 0; i < leaves; i++) {
      final along = (i + 0.7) / leaves;
      final y = height * (1 - along);
      // Out as soon as the stem has passed.
      final passed = _ms - (effect.ms - _ease) * (1 - math.sqrt(1 - along * 0.98));
      final a = _up(passed);
      if (passed <= 0 || a == 0) continue;
      final side = i.isEven ? 1.0 : -1.0;
      final from = Offset(x(y), y), tip = from + Offset(0.34 * side, -0.5);
      final leaf = Path()
        ..moveTo(from.dx, from.dy)
        ..quadraticBezierTo(from.dx + 0.34 * side, from.dy - 0.02, tip.dx, tip.dy)
        ..quadraticBezierTo(from.dx + 0.02 * side, from.dy - 0.34, from.dx, from.dy);
      canvas
        ..drawPath(leaf, Paint()..color = (i % 3 == 1 ? _paleGold : _gold).withValues(alpha: a))
        ..drawPath(leaf, penPaint(trace.ink.withValues(alpha: 0.7 * a), width: 0.6 / w));
    }
    final a = _up(_ms - (effect.ms - _ease));
    if (a > 0) {
      final top = Offset(x(0), -0.2);
      canvas
        ..drawCircle(top, 0.24, Paint()..color = _gold.withValues(alpha: a))
        ..drawCircle(top, 0.24, penPaint(trace.ink.withValues(alpha: 0.8 * a), width: 0.7 / w));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(BlingPainter old) =>
      old.t != t || old.trace != trace || old.effect != effect || old.box != box || old.still != still || old.baselineY != baselineY;
}

/// The axolotl of the cover in a square of 1000, x and y in turn: the
/// outline of docs/research/cover-art/engraving-body.svg, simplified.
const _axolotl = [
  932, 653, 889, 773, 842, 834, 772, 866, 721, 861, 674, 839, 616, 788, 592, 743, 601, 720, 660, 677, 711, 619,
  751, 612, 753, 599, 737, 588, 763, 560, 725, 567, 728, 525, 699, 553, 680, 534, 672, 575, 628, 617, 599, 633,
  566, 625, 539, 582, 519, 454, 531, 432, 599, 397, 665, 342, 707, 339, 710, 326, 694, 314, 722, 287, 684, 292,
  689, 251, 659, 276, 641, 256, 626, 303, 567, 340, 525, 348, 477, 329, 424, 274, 402, 227, 409, 124, 398, 73,
  370, 30, 326, 5, 274, 0, 199, 18, 132, 58, 81, 116, 56, 189, 69, 239, 100, 280, 194, 322, 231, 355, 222, 404,
  164, 476, 141, 559, 105, 592, 131, 599, 122, 637, 150, 613, 168, 650, 179, 614, 205, 622, 193, 575, 208, 535,
  230, 498, 261, 491, 295, 527, 330, 625, 323, 675, 260, 756, 245, 857, 216, 886, 221, 898, 242, 897, 236, 936,
  263, 909, 285, 944, 292, 905, 319, 909, 302, 871, 319, 796, 355, 762, 380, 761, 421, 791, 518, 912, 603, 971,
  703, 999, 804, 984, 869, 942, 925, 856, 944, 755,	
];
