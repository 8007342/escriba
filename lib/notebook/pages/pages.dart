import 'package:flutter/widgets.dart';

import '../../app/section.dart';
import '../../app/view_models.dart';
import '../paper_painter.dart';
import 'alphabets_page.dart';
import 'languages_page.dart';
import 'practice_page.dart';
import 'progress_page.dart';
import 'settings_page.dart';

/// The content of one page of a section: the left or right page of its
/// spread (landscape), or its single page (portrait).
class SectionPage extends StatelessWidget {
  const SectionPage({super.key, required this.section, required this.side, required this.viewModels});

  final Section section;
  final PageSide side;
  final NotebookViewModels viewModels;

  @override
  Widget build(BuildContext context) {
    final vm = viewModels;
    return switch (section) {
      Section.practice => PracticePage(vm: vm.practice, side: side),
      Section.alphabets => AlphabetsPage(vm: vm.alphabets, side: side),
      Section.languages => LanguagesPage(vm: vm.languages, side: side),
      Section.progress => ProgressPage(vm: vm.progress, side: side),
      Section.settings => SettingsPage(vm: vm.settings, side: side),
    };
  }
}

/// Rebuilds [builder] whenever [listenable] notifies.
class Listen extends StatelessWidget {
  const Listen({super.key, required this.listenable, required this.builder});

  final Listenable listenable;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: listenable, builder: (c, _) => builder(c));
}
