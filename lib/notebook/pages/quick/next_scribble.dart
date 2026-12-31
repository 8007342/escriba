import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../../../scribbles/scribble_controller.dart';
import '../common.dart';
import 'scribbles_from.dart';

/// The "Scribbles" section of the quick settings: next scribble, hints and
/// topic. Nothing while no language learned has scribbles.
List<Widget> rows(BuildContext context, PracticeViewModel vm) {
  final c = vm.scribbles;
  if (c == null || !c.offered) return const [];
  return [
    const Heading('Scribbles', highlight: NotebookPalette.lime),
    ChoiceRow<NextScribble>(
      label: 'next scribble:',
      values: NextScribble.values,
      selected: c.nextScribble,
      textOf: (v) => v.name,
      keyPrefix: 'quick-next-scribble',
      onSelected: (v) => c.nextScribble = v,
    ),
    ChoiceRow<ScribbleHints>(
      label: 'hints:',
      values: ScribbleHints.values,
      selected: c.hints,
      textOf: (v) => v.name,
      keyPrefix: 'quick-scribble-hints',
      onSelected: (v) => c.hints = v,
    ),
    ScribblesFromRow(c),
    if (c.topics.isNotEmpty) PageRow(child: _About(c)),
  ];
}

/// "about: my topics · …": the dots unfold the topics.
class _About extends StatefulWidget {
  const _About(this.c);

  final ScribbleController c;

  @override
  State<_About> createState() => _AboutState();
}

class _AboutState extends State<_About> {
  bool _open = false;

  void _pick(String? topic) {
    widget.c.topic = topic;
    setState(() => _open = false);
  }

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final c = widget.c;
    final picked = c.topic, topics = c.topics;
    // Whole rules, however many lines the choices take.
    Widget line(Widget child) => SizedBox(height: m.lineSpacing, child: Center(widthFactor: 1, child: child));
    Widget choice(String id, String text, bool selected, VoidCallback onTap) => line(
      Circled(
        key: Key('quick-about-$id'),
        selected: selected,
        seed: 'about-$id',
        semanticLabel: 'about $text',
        onSelected: onTap,
        child: Text(text, style: HandStyles.body(m)),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: m.lineSpacing * 0.35,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            line(Text('about:', style: HandStyles.small(m))),
            choice('mine', 'my topics', picked == null, () => _pick(null)),
            if (picked != null)
              choice('picked', topics.firstWhere((t) => t.$1 == picked).$2, true, () => setState(() => _open = !_open)),
            choice('more', '…', false, () => setState(() => _open = !_open)),
          ],
        ),
        if (_open)
          Wrap(
            spacing: m.lineSpacing * 0.5,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final (id, name) in topics)
                line(
                  Semantics(
                    key: Key('quick-topic-$id'),
                    identifier: 'quick-topic-$id',
                    button: true,
                    selected: id == picked,
                    label: name,
                    excludeSemantics: true,
                    onTap: () => _pick(id),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _pick(id),
                      child: id == picked
                          ? Highlighter(color: NotebookPalette.lime, seed: id, child: Text(name, style: HandStyles.body(m)))
                          : Text(name, style: HandStyles.body(m, color: NotebookPalette.pencil)),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
