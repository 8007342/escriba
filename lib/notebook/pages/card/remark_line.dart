import 'package:flutter/widgets.dart';

import '../../../app/remarks.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';
import 'remark_icons.dart';

/// A remark about the script: a small drawing at its head and a few words in
/// blue ballpoint. On [lines] rules, smaller where they do not fit.
class RemarkLine extends StatelessWidget {
  const RemarkLine(this.remark, {super.key, this.lines = 2, this.below});

  final Remark remark;
  final int lines;

  /// Under it, beside the drawing.
  final Widget? below;

  static TextStyle styleOf(RuleMetrics m) => HandStyles.small(m).copyWith(fontSize: m.bodySize * 0.9, color: RemarkIconPainter.ink);

  /// Room for the drawing and the gap after it.
  static double headOf(RuleMetrics m) => m.lineSpacing * 1.7;

  /// How much of its size the remark keeps on one rule of [width] (1: all).
  static double shareOn(BuildContext context, Remark r, double width) {
    final m = RulesScope.of(context);
    return ((width - headOf(m)) / FitLine.widthOf(r.text, styleOf(m), TextDirection.ltr)).clamp(0.0, 1.0);
  }

  /// Whether it can still be read on one rule of [width], where it has no other
  /// place.
  static bool readable(BuildContext context, Remark r, double width) => shareOn(context, r, width) * styleOf(RulesScope.of(context)).fontSize! >= 12.5;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final style = styleOf(m);
    return Semantics(
      label: remark.text,
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: m.lineSpacing * (lines == 1 && below == null ? 0 : 0.2)),
            child: _Drawn(key: ValueKey(remark.id), remark.icon, size: m.lineSpacing * (lines == 1 && below == null ? 1.05 : 1.4)),
          ),
          SizedBox(width: m.lineSpacing * 0.3),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                TextPainter laid(double size) => TextPainter(
                  text: TextSpan(text: remark.text, style: style.copyWith(fontSize: size)),
                  textDirection: TextDirection.ltr,
                  maxLines: lines,
                )..layout(maxWidth: c.maxWidth - 1);
                var size = style.fontSize!;
                while (size > style.fontSize! * 0.5) {
                  final p = laid(size), fits = !p.didExceedMaxLines;
                  p.dispose();
                  if (fits) break;
                  size *= 0.95;
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      remark.text,
                      key: const Key('remark'),
                      textDirection: TextDirection.ltr,
                      textScaler: TextScaler.noScaling,
                      maxLines: lines,
                      style: style.copyWith(fontSize: size, height: m.lineSpacing / size, leadingDistribution: TextLeadingDistribution.even),
                      strutStyle: StrutStyle(fontSize: style.fontSize, height: m.lineSpacing / style.fontSize!, forceStrutHeight: true),
                    ),
                    ?below,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// The drawing, with its stars drawn once.
class _Drawn extends StatelessWidget {
  const _Drawn(this.icon, {super.key, required this.size});

  final RemarkIcon icon;
  final double size;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: reduceMotion(context) ? 1 : 0, end: 1),
    duration: Duration(milliseconds: reduceMotion(context) ? 0 : 600),
    builder: (context, t, _) => CustomPaint(size: Size.square(size), painter: RemarkIconPainter(icon, stars: t)),
  );
}
