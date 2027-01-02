import 'dart:math' as math;
import 'dart:ui' show Gradient;

import 'package:flutter/widgets.dart' hide Gradient;

import '../../ink/model.dart' show InkSample;
import '../../ink/render/filters.dart' show InkPoint;
import '../../ink/render/pen.dart';
import '../../ink/render/shimmer.dart' show paintSparkles;
import '../../notebook_ui/notebook_ui.dart';

/// The inks as squiggly lines written with the learner's own tip, close
/// together, from dark to light; the chosen one is circled
/// (`nf-ink-and-bling` D1).
class InkLines extends StatelessWidget implements RuledRow {
  const InkLines({super.key, required this.pen, required this.onSelected});

  final PenSettings pen;
  final ValueChanged<InkColor> onSelected;

  /// The tap width of a line and the lines in a row, on a page [width] wide.
  static ({double pitch, int columns}) sizesFor(double width) {
    // Eight in a row down to 28 px each; a very narrow page takes four.
    final columns = width >= 28 * 8 ? 8 : 4;
    return (pitch: math.min(58, width / columns), columns: columns);
  }

  /// Whole rules, and every tap area at least 44 high.
  static int rulesFor(RuleMetrics m, double width) =>
      ((InkColor.values.length / sizesFor(width).columns).ceil() * 44 / m.lineSpacing).ceil();

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageRow(
          margin: const MarginNote('ink', color: NotebookPalette.pencil),
          child: LayoutBuilder(
            builder: (context, c) {
              final (:pitch, :columns) = sizesFor(c.maxWidth);
              final rows = (InkColor.values.length / columns).ceil();
              final lines = rulesFor(m, c.maxWidth);
              final height = lines * m.lineSpacing / rows;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var r = 0; r < rows; r++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final ink in InkColor.values.skip(r * columns).take(columns))
                          _Choice(
                            key: Key('pen-ink-${ink.label}'),
                            seed: 'pen-ink-${ink.label}',
                            label: 'colour: ${ink.label}',
                            painter: InkLinePainter(pen.copyWith(color: ink, shimmer: Shimmer.none)),
                            size: Size(pitch * 0.8, 24),
                            tap: Size(pitch, height),
                            selected: ink == pen.color,
                            lent: !pen.picked,
                            onTap: () => onSelected(ink),
                          ),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// "a drop of:" what makes the ink shine. Every drop is of the chosen ink,
/// with that accent in it, so all of them change with the ink.
class InkDrops extends StatelessWidget implements RuledRow {
  const InkDrops({super.key, required this.ink, required this.selected, required this.onSelected, this.lent = false});

  /// Nobody picked it: it is this launch's.
  final bool lent;

  final InkColor ink;
  final Shimmer selected;
  final ValueChanged<Shimmer> onSelected;

  static const drop = Size(30, 42);

  /// Whole rules for the drops, with room for the circle.
  static int _dropRules(RuleMetrics m) => ((drop.height + 14) / m.lineSpacing).ceil();
  static int rulesFor(RuleMetrics m) => _dropRules(m) + 1;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final height = _dropRules(m) * m.lineSpacing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageRow(
          margin: const MarginNote('drops', color: NotebookPalette.pencil),
          child: LayoutBuilder(
            builder: (context, c) {
              final pitch = math.min(76.0, c.maxWidth / Shimmer.values.length);
              return Row(
                children: [
                  for (final v in Shimmer.values)
                    Column(
                      children: [
                        _Choice(
                          key: Key('pen-shimmer-${v.label}'),
                          seed: 'pen-shimmer-${v.label}',
                          label: 'a drop of: ${v.label}',
                          painter: InkDropPainter(ink, v),
                          size: drop,
                          tap: Size(pitch, height),
                          selected: v == selected,
                          lent: lent,
                          onTap: () => onSelected(v),
                        ),
                        ExcludeSemantics(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onSelected(v),
                            child: SizedBox(
                              width: pitch,
                              height: m.lineSpacing,
                              child: Center(child: Text(v.label, maxLines: 1, softWrap: false, style: HandStyles.small(m, color: NotebookPalette.ink))),
                            ),
                          ),
                        ),
                      ],
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

/// A small drawing to pick, circled by hand when it is the chosen one.
class _Choice extends StatelessWidget {
  const _Choice({
    super.key,
    required this.seed,
    required this.label,
    required this.painter,
    required this.size,
    required this.tap,
    required this.selected,
    required this.onTap,
    this.lent = false,
  });

  /// Circled in pencil only: it goes again unless it is picked.
  final bool lent;

  final String seed, label;
  final CustomPainter painter;
  final Size size, tap;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: semanticsIdOf(key),
    button: true,
    selected: selected,
    label: label,
    onTap: onTap,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.fromSize(
        size: tap,
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1 : 0),
          duration: Duration(milliseconds: reduceMotion(context) || !selected ? 0 : 380),
          builder: (context, circled, child) => CustomPaint(
            foregroundPainter: circled == 0
                ? null
                : SketchPainter(
                    build: (s) => Hand.of(
                      seed,
                    ).loop(Rect.fromCenter(center: s.center(Offset.zero), width: size.width - 2, height: size.height)),
                    color: lent ? NotebookPalette.pencil.withValues(alpha: 0.7) : NotebookPalette.ink,
                    width: lent ? 1.3 : 1.8,
                    progress: circled,
                    repaintKey: (seed, lent),
                  ),
            child: child,
          ),
          child: Center(
            child: CustomPaint(size: size, painter: painter),
          ),
        ),
      ),
    ),
  );
}

/// A squiggle written with [pen].
class InkLinePainter extends CustomPainter {
  const InkLinePainter(this.pen);

  final PenSettings pen;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 36;
    final wave = [
      for (var i = 0; i <= n; i++)
        InkSample(
          x: size.width * (0.06 + 0.88 * i / n),
          y: size.height * (0.5 - 0.27 * math.sin(i / n * math.pi * 3)),
          tMicros: i * 12000,
          pressure: 0.6,
        ),
    ];
    pen.brushOn(unit: 62, nibWidth: 0.075, nibAngle: -0.61).paintStroke(canvas, wave);
  }

  @override
  bool shouldRepaint(InkLinePainter old) => old.pen != pen;
}

/// A drop of [ink] with [shimmer] in it: a teardrop, point up and leaning a
/// little to the right, with a glint of paper at its lower left.
class InkDropPainter extends CustomPainter {
  const InkDropPainter(this.ink, this.shimmer);

  final InkColor ink;
  final Shimmer shimmer;

  /// How much larger than in a stroke the flakes are.
  static const _near = 1.7;

  @override
  void paint(Canvas canvas, Size size) {
    final hand = Hand.of(shimmer.name);
    final w = size.width, h = size.height;
    // Of a drop 2 wide and 2.8 high about its middle, wobbled by the hand.
    Offset p(double x, double y) => Offset(x * w / 2, y * h / 2.8) + hand.jo(w * 0.018);
    canvas
      ..save()
      ..translate(w / 2, h / 2)
      ..rotate(8 * math.pi / 180);
    final tip = p(0, -1.4), right = p(0.86, 0.52), foot = p(0, 1.36), left = p(-0.86, 0.52);
    final body = Path()..moveTo(tip.dx, tip.dy);
    void curve(Offset a, Offset b, Offset to) => body.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
    curve(p(0.16, -0.78), p(0.86, -0.16), right);
    curve(p(0.86, 1.02), p(0.48, 1.36), foot);
    curve(p(-0.48, 1.36), p(-0.86, 1.02), left);
    curve(p(-0.86, -0.16), p(-0.16, -0.78), tip);
    final fill = Paint()..color = ink.color;
    // The sheen and flakes of a stroke of this ink, seen from close by: the
    // accent gathers where the drop is full.
    if (shimmer.sheen case final sheen?) {
      fill.shader = Gradient.linear(
        Offset(-w * 0.3, -h * 0.3),
        Offset(w * 0.32, h * 0.4),
        [ink.color, ink.color, Color.lerp(ink.color, sheen, 0.8)!],
        const [0, 0.4, 1],
      );
    }
    canvas
      ..drawPath(body, fill)
      ..save()
      ..scale(_near);
    paintSparkles(canvas, body.transform((Matrix4.identity()..scaleByDouble(1 / _near, 1 / _near, 1, 1)).storage), [
      for (var row = 0; row <= 8; row++)
        for (final x in row.isEven ? const [-0.5, 0.5] : const [0.5, -0.5])
          InkPoint(x * w / _near, (row / 8 - 0.5) * h / _near, 0, 0.5),
    ], 13 / _near, shimmer);
    canvas.restore();
    // The hairline where the wet edge ends, a little outside its right side.
    final edge = Path()
      ..moveTo(w * 0.2, -h * 0.24)
      ..cubicTo(w * 0.42, -h * 0.05, w * 0.55, h * 0.1, w * 0.49, h * 0.27);
    canvas
      ..drawPath(edge, penPaint(ink.color.withValues(alpha: 0.6), width: 0.8))
      ..drawOval(
        Rect.fromCenter(center: Offset(-w * 0.2, h * 0.25), width: w * 0.2, height: w * 0.27),
        Paint()..color = NotebookPalette.paper,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(InkDropPainter old) => old.ink != ink || old.shimmer != shimmer;
}
