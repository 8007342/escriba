import 'package:flutter/widgets.dart';

import '../../notebook_ui/notebook_ui.dart';

/// The page title, written large on the first rules and underlined.
class PageTitle extends StatelessWidget implements RuledRow {
  const PageTitle(this.text, {super.key, this.margin});

  final String text;
  final Widget? margin;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return PageRow(
      margin: margin,
      child: Padding(
        padding: EdgeInsets.only(bottom: m.lineSpacing),
        child: OnRules(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            child: HandUnderline(
              seed: text,
              child: Text(text, key: const Key('page-title'), style: HandStyles.title(m), maxLines: 1),
            ),
          ),
        ),
      ),
    );
  }
}

/// A page that needs a language to learn, when none is ticked: says so, with
/// the way to the Languages page.
class NothingToLearn extends StatelessWidget {
  const NothingToLearn({super.key, required this.title, this.onLanguages});

  final String title;
  final VoidCallback? onLanguages;

  @override
  Widget build(BuildContext context) => RuledPage(
    children: [
      PageTitle(title),
      const PencilLine('tick a language under “I\'m learning” to start', key: Key('nothing-to-learn')),
      PageRow(
        child: ScribbleButton(
          key: const Key('open-languages'),
          label: 'choose a language',
          onPressed: onLanguages,
        ),
      ),
    ],
  );
}

/// A sub-heading: "I know:", "Interests", written in pen, a little larger.
class Heading extends StatelessWidget implements RuledRow {
  const Heading(this.text, {super.key, this.margin, this.highlight});

  final String text;
  final Widget? margin;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    Widget t = Text(text, style: HandStyles.title(m).copyWith(fontSize: m.lineSpacing * 0.85), maxLines: 1);
    if (highlight != null) t = Highlighter(color: highlight!, seed: text, child: t);
    return PageRow(
      margin: margin,
      child: OnRules(
        child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: t),
      ),
    );
  }
}

/// A pencil note line (hints, explanations).
class PencilLine extends StatelessWidget implements RuledRow {
  const PencilLine(this.text, {super.key, this.margin, this.maxLines});

  final String text;
  final Widget? margin;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return PageRow(
      margin: margin,
      child: HandText(
        text,
        maxLines: maxLines,
        style: HandStyles.small(m).copyWith(fontSize: m.bodySize * 0.9),
      ),
    );
  }
}

/// A row snapped to the rules holding arbitrary widgets in a line (wraps
/// onto the next rules when narrow).
class InlineRow extends StatelessWidget implements RuledRow {
  const InlineRow({super.key, required this.children, this.margin, this.spacing});

  final List<Widget> children;
  final Widget? margin;
  final double? spacing;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return PageRow(
      margin: margin,
      child: Wrap(
        spacing: spacing ?? m.lineSpacing * 0.6,
        children: [
          for (final c in children)
            SizedBox(
              height: m.lineSpacing,
              child: Center(widthFactor: 1, child: c),
            ),
        ],
      ),
    );
  }
}
