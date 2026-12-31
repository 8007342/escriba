import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';
import 'card_ask.dart';
import 'card_theme.dart';

/// The question in words on the two rules above the spot, near to it. The
/// movement hint of a joined script gets the first of them; where it needs
/// both to stay readable, the question is left to the title and the icon.
class AskLine extends StatelessWidget {
  const AskLine({super.key, required this.card});

  final PromptCardView card;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final style = HandStyles.small(m).copyWith(fontSize: m.bodySize * 0.9);
    final ink = style.copyWith(color: NotebookPalette.ink);
    final hint = card.movementHint;
    final then = askOf(card);
    final ask = card.showKnownSlot
        ? 'First write ${card.known.glyph}, as you know it. Then ${then[0].toLowerCase()}${then.substring(1)}'
        : then;
    return LayoutBuilder(
      builder: (context, c) {
        double share(String s) => c.maxWidth / FitLine.widthOf(s, style, TextDirection.ltr);
        Widget question(int lines, TextStyle style) => OnRules(
          child: Text.rich(
            _marked(ask, style),
            key: const Key('card-ask'),
            textDirection: TextDirection.ltr,
            maxLines: lines,
            overflow: TextOverflow.ellipsis,
            strutStyle: StrutStyle(fontFamily: style.fontFamily, fontSize: style.fontSize, height: m.lineSpacing / style.fontSize!, forceStrutHeight: true),
          ),
        );
        if (hint != null) {
          if (share(hint) < 0.72 || share(ask) < 0.72) {
            return HandText(hint, key: const Key('movement-hint'), maxLines: 2, style: style);
          }
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              height: m.lineSpacing,
              child: FitLine(hint, key: const Key('movement-hint'), direction: TextDirection.ltr, style: style),
            ),
            question(1, share(ask) < 1 ? ink.copyWith(fontSize: ink.fontSize! * share(ask) * 0.97) : ink),
          ]);
        }
        // Two lines are left where one is not enough, without breaking a word.
        final two = share(ask) < 0.94;
        final small = share(ask) < 0.55 ? ink.copyWith(fontSize: ink.fontSize! * share(ask) / 0.55) : ink;
        return Padding(
          padding: EdgeInsets.only(top: two ? 0 : m.lineSpacing),
          child: question(two ? 2 : 1, small),
        );
      },
    );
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
