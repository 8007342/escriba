import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'pages.dart';

/// "I know:" / "I'm learning:" checklists and the interests list.
class LanguagesPage extends StatelessWidget {
  const LanguagesPage({super.key, required this.vm, required this.side});

  final LanguagesViewModel vm;
  final PageSide side;

  @override
  Widget build(BuildContext context) {
    return Listen(
      listenable: vm,
      builder: (context) {
        final left = <Widget>[
          const PageTitle('Languages'),
          const Heading('I know:', highlight: NotebookPalette.yellow),
          for (final o in vm.known)
            CheckLine(
              key: Key('known-${o.id}'),
              boxKey: Key('known-box-${o.id}'),
              label: o.nativeName,
              scriptCode: o.scriptCode,
              value: o.selected,
              onChanged: (v) => vm.setKnown(o.id, v),
            ),
          const BlankLine(),
          const Heading("I'm learning:", highlight: NotebookPalette.pink),
          PageRow(
            child: ScribbleButton(
              key: const Key('mix-all-languages'),
              label: 'mix all languages',
              onPressed: vm.selectAllLanguages,
            ),
          ),
          for (final o in vm.learning)
            CheckLine(
              key: Key('learning-${o.id}'),
              boxKey: Key('learning-box-${o.id}'),
              label: o.nativeName,
              scriptCode: o.scriptCode,
              detail: o.englishName,
              value: o.selected,
              onChanged: (v) => vm.setLearning(o.id, v),
            ),
          const PencilLine('untick to pause a script: your progress is kept', margin: MarginNote('note')),
        ];
        final right = <Widget>[
          const Heading('I like to read about:', highlight: NotebookPalette.blue),
          PageRow(
            child: ScribbleButton(key: const Key('mix-all-topics'), label: 'all topics', onPressed: vm.selectAllTopics),
          ),
          for (final o in vm.interests.where((i) => !i.hobby)) _interest(o),
          const BlankLine(),
          const Heading('Hobbies', highlight: NotebookPalette.lime),
          for (final o in vm.interests.where((i) => i.hobby)) _interest(o),
          const PencilLine('words and texts come from the topics you tick'),
        ];
        return switch (side) {
          PageSide.left => RuledPage(children: left),
          PageSide.right => RuledPage(children: [const BlankLine(lines: 2), ...right]),
          PageSide.single => RuledPage(children: [...left, const BlankLine(), ...right]),
        };
      },
    );
  }

  Widget _interest(InterestOption o) => CheckLine(
    key: Key('interest-${o.id}'),
    boxKey: Key('interest-box-${o.id}'),
    label: o.label,
    value: o.selected,
    onChanged: (v) => vm.setInterest(o.id, v),
  );
}
