import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../ink/render/pen.dart';
import '../../notebook_ui/notebook_ui.dart';

/// The inks as drops, close together, from dark to light; the chosen one is
/// circled (`nf-ink-and-bling` D1).
class InkDrops extends StatelessWidget implements RuledRow {
  const InkDrops({super.key, required this.selected, required this.onSelected});

  final InkColor selected;
  final ValueChanged<InkColor> onSelected;

  /// The drop, its tap width and the inks on a line, for lines [width] wide.
  static ({Size drop, double pitch, int columns}) sizesFor(double width) {
    const inks = 16;
    if (width >= 500) {
      return (drop: const Size(24, 34), pitch: 40, columns: width >= 40 * inks ? inks : inks ~/ 2);
    }
    // Eight on a line down to 28 px each; a very narrow page takes four.
    final columns = width >= 28 * 8 ? 8 : 4;
    return (drop: const Size(20, 28), pitch: width >= 360 ? 30 : math.min(32, width / columns), columns: columns);
  }

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageRow(child: OnRules(child: Text('colour:', style: HandStyles.small(m)))),
        PageRow(
          child: LayoutBuilder(
            builder: (context, c) {
              final (:drop, :pitch, :columns) = sizesFor(c.maxWidth);
              final rows = (InkColor.values.length / columns).ceil();
              // Whole rules, and every tap area at least 44 high.
              final lines = (rows * 44 / m.lineSpacing).ceil();
              final height = lines * m.lineSpacing / rows;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var r = 0; r < rows; r++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final ink in InkColor.values.skip(r * columns).take(columns))
                          _Drop(
                            key: Key('pen-ink-${ink.label}'),
                            ink: ink,
                            size: drop,
                            tap: Size(pitch, height),
                            selected: ink == selected,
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

class _Drop extends StatelessWidget {
  const _Drop({
    super.key,
    required this.ink,
    required this.size,
    required this.tap,
    required this.selected,
    required this.onTap,
  });

  final InkColor ink;
  final Size size, tap;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: semanticsIdOf(key),
    button: true,
    selected: selected,
    label: 'colour: ${ink.label}',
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
                      'pen-ink-${ink.label}',
                    ).loop(Rect.fromCenter(center: s.center(Offset.zero), width: size.width - 2, height: size.height)),
                    color: NotebookPalette.ink,
                    width: 1.8,
                    progress: circled,
                    repaintKey: ink,
                  ),
            child: child,
          ),
          child: Center(
            child: CustomPaint(size: size, painter: InkDropPainter(ink)),
          ),
        ),
      ),
    ),
  );
}

/// A drop of [ink]: a teardrop, point up and leaning a little to the right,
/// with a glint of paper at its lower left.
class InkDropPainter extends CustomPainter {
  const InkDropPainter(this.ink);

  final InkColor ink;

  @override
  void paint(Canvas canvas, Size size) {
    final hand = Hand.of(ink.name);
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
    canvas.drawPath(body, Paint()..color = ink.color);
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
  bool shouldRepaint(InkDropPainter old) => old.ink != ink;
}
