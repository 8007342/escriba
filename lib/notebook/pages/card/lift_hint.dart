import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';
import 'card_theme.dart';

/// The line under the box, on the second of its two rules, starting at the
/// edge the spot and the box share.
class LiftHint extends StatelessWidget {
  const LiftHint({super.key, required this.card, required this.mirrored});

  final PromptCardView card;
  final bool mirrored;

  @override
  Widget build(BuildContext context) {
    final hint = LiftHintContent.of(card);
    if (hint == null) return const SizedBox.shrink();
    final m = RulesScope.of(context);
    final t = card.target;
    final color = NotebookPalette.pencil.withValues(alpha: 0.6);
    final style = hint.native
        ? scriptIn(t.promptFont ?? t.modelFontFamily, t.scriptCode, m.bodySize * 1.1).copyWith(color: color)
        : HandStyles.body(m, color: color);
    return IgnorePointer(
      child: Padding(
        padding: EdgeInsets.only(top: m.lineSpacing),
        child: Align(
          alignment: mirrored ? Alignment.topRight : Alignment.topLeft,
          child: LayoutBuilder(
            builder: (context, c) {
              final direction = hint.native ? t.direction : TextDirection.ltr;
              final w = FitLine.widthOf(hint.text, style, direction);
              return OnRules(
                child: Align(
                  alignment: mirrored ? Alignment.centerRight : Alignment.centerLeft,
                  heightFactor: 1,
                  child: Text(
                    hint.text,
                    textDirection: direction,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: w > c.maxWidth ? style.copyWith(fontSize: style.fontSize! * c.maxWidth / w * 0.98) : style,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
