import 'package:flutter/widgets.dart';

import '../notebook_ui/marks.dart';
import '../notebook_ui/theme.dart';
import 'paper_painter.dart';

/// Room kept free next to the binding for the punched holes.
const double kSpineZone = 24;

/// One sheet of paper with its content laid out on the rule grid.
///
/// Sizes the ruling to the page ([RuleMetrics.forPage]) and provides it to
/// the content through [RulesScope]. The content area starts half a line
/// below the top edge, so the first rule falls 1.5 lines down, and stops one
/// line above the bottom, where the page number is written.
class PaperPage extends StatelessWidget {
  const PaperPage({super.key, required this.side, required this.number, required this.child});

  final PageSide side;
  final int number;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final m = RuleMetrics.forPage(c.biggest, spiralEdge: side != PageSide.left);
        final inner = side == PageSide.left ? kSpineZone : 0.0;
        return RulesScope(
          metrics: m,
          child: ClipRect(
            child: CustomPaint(
              painter: PaperPainter(side: side, marginX: m.marginX),
              child: Stack(
                children: [
                  Positioned.fill(top: m.lineSpacing * 0.5, bottom: m.lineSpacing * 1.1, right: inner, child: child),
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
