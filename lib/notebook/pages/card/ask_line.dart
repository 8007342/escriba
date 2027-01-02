import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/remarks.dart' show Remark;
import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';
import 'card_ask.dart';
import 'card_theme.dart';
import 'remark_line.dart';

/// The question in words on the two rules above the spot, near to it. The
/// movement hint of a joined script gets the first of them; where it needs
/// both to stay readable, the question is left to the title and the icon.
class AskLine extends StatelessWidget {
  const AskLine({super.key, required this.card, this.remark, this.mirrored = false});

  /// Something about the script, in the place of the movement hint.
  final Remark? remark;

  /// Ends over the spot's end, for a left hand.
  final bool mirrored;

  final PromptCardView card;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final style = HandStyles.small(m).copyWith(fontSize: m.bodySize * 0.9);
    final ink = style.copyWith(color: NotebookPalette.ink);
    // As the system's Bold Text will draw it.
    final bold = MediaQuery.boldTextOf(context) ? const TextStyle(fontWeight: FontWeight.bold) : null;
    final hint = card.movementHint;
    final then = askOf(card);
    final both = card.showKnownSlot
        ? 'First write ${card.known.glyph}, as you know it. Then ${then[0].toLowerCase()}${then.substring(1)}'
        : then;
    return LayoutBuilder(
      builder: (context, c) {
        // The line over the first box says it too.
        final ask = _fits(both, _less(ink, 0.8).merge(bold), c.maxWidth) ? both : then;
        double share(String s) => c.maxWidth / FitLine.widthOf(s, style.merge(bold), TextDirection.ltr);
        Widget question(int lines, TextStyle style) => OnRules(
          child: Text.rich(
            _marked(ask, style),
            key: const Key('card-ask'),
            textDirection: TextDirection.ltr,
            textAlign: mirrored ? TextAlign.right : TextAlign.left,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            strutStyle: StrutStyle(fontFamily: style.fontFamily, fontSize: style.fontSize, height: m.lineSpacing / style.fontSize!, forceStrutHeight: true),
          ),
        );
        if (remark case final r?) {
          final beside = c.maxWidth - RemarkLine.headOf(m), fits = beside / FitLine.widthOf(ask, style.merge(bold), TextDirection.ltr);
          if (fits < 0.72 || RemarkLine.shareOn(context, r, c.maxWidth) < 0.8) return RemarkLine(r);
          return RemarkLine(r, lines: 1, below: question(1, fits < 1 ? _less(ink, fits * 0.97) : ink));
        }
        if (hint != null) {
          if (share(hint) < 0.72 || share(ask) < 0.72) {
            return HandText(hint, key: const Key('movement-hint'), maxLines: 2, style: _toFit(hint, style, bold, c.maxWidth));
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: m.lineSpacing,
              child: FitLine(hint, key: const Key('movement-hint'), direction: TextDirection.ltr, style: style),
            ),
            question(1, share(ask) < 1 ? ink.copyWith(fontSize: ink.fontSize! * share(ask) * 0.97) : ink),
          ]);
        }
        // Two lines where one is not enough, and smaller where two are not.
        final two = share(ask) < 0.94;
        final small = two ? _toFit(ask, ink, bold, c.maxWidth) : _less(ink, math.min(1, share(ask) * 0.98));
        return Padding(
          padding: EdgeInsets.only(top: two ? 0 : m.lineSpacing),
          child: SizedBox(width: double.infinity, child: question(two ? 2 : 1, small)),
        );
      },
    );
  }

  static TextStyle _less(TextStyle s, double by) => s.copyWith(fontSize: s.fontSize! * by);

  /// [style], smaller where [text] needs it to stand on two lines.
  static TextStyle _toFit(String text, TextStyle style, TextStyle? bold, double width) {
    var by = 1.0;
    while (by > 0.5 && !_fits(text, _less(style, by).merge(bold), width)) {
      by *= 0.95;
    }
    return _less(style, by);
  }

  static bool _fits(String text, TextStyle style, double width) {
    final tp = TextPainter(text: TextSpan(text: text, style: style), textDirection: TextDirection.ltr, maxLines: 2)..layout(maxWidth: width - 1);
    final fits = !tp.didExceedMaxLines;
    tp.dispose();
    return fits;
  }

  /// The words that name the kind stand on its marker.
  TextSpan _marked(String ask, TextStyle style) {
    final mark = askMarkOf(card);
    final at = ask.toLowerCase().indexOf(mark.toLowerCase());
    if (at < 0) return TextSpan(text: ask, style: style);
    return TextSpan(
      style: style,
      children: [
        TextSpan(text: ask.substring(0, at)),
        TextSpan(
          text: ask.substring(at, at + mark.length),
          style: TextStyle(backgroundColor: CardTheme.of(card).color.withValues(alpha: 0.6)),
        ),
        TextSpan(text: ask.substring(at + mark.length)),
      ],
    );
  }
}
