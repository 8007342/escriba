import 'package:flutter/widgets.dart';

import '../notebook_ui/marks.dart';
import '../notebook_ui/theme.dart';
import 'paper_painter.dart';

/// Room kept free next to the binding for the punched holes.
const double kSpineZone = 24;

/// Room kept free at the page edge where the section tabs are tucked in.
const double kTabEdgeZone = 10;

/// One sheet of paper with its content laid out on the rule grid.
///
/// Sizes the ruling to the page ([RuleMetrics.forPage]) and provides it to
/// the content through [RulesScope]. The content area starts half a line
/// below the top edge, so the first rule falls 1.5 lines down, and stops one
/// line above the bottom, where the page number is written.
class PaperPage extends StatelessWidget {
  const PaperPage({super.key, required this.side, required this.number, required this.child, this.mirrored = false});

  final PageSide side;
  final int number;

  /// [PageSide.single] with the spiral on its right edge (a left hand).
  final bool mirrored;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = mirrored ? PageSide.left : this.side;
        final m = RuleMetrics.forPage(c.biggest, spiralEdge: mirrored || side != PageSide.left, textScale: PaperScale.of(context));
        final inner = side == PageSide.left ? kSpineZone : 0.0;
        // Pages carrying the section tabs keep text clear of their tucked edge.
        final tabs = side == PageSide.left ? 0.0 : kTabEdgeZone;
        return RulesScope(
          metrics: m,
          child: ClipRect(
            child: CustomPaint(
              painter: PaperPainter(side: side, marginX: m.marginX),
              child: Stack(
                children: [
                  Positioned.fill(top: m.lineSpacing * 0.5, bottom: m.lineSpacing * 1.1, right: inner + tabs, child: child),
                  Positioned(
                    left: 0,
                    right: inner,
                    bottom: 0,
                    height: m.lineSpacing,
                    child: PageFooter(number: number),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
