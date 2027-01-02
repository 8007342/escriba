import 'package:flutter/widgets.dart';

import '../../app/section.dart';
export '../../app/section.dart' show PracticeLeaf;
import '../../app/view_models.dart';
import '../paper_painter.dart';
import 'alphabets_page.dart';
import 'hello_page.dart';
import 'languages_page.dart';
import 'practice_page.dart';
import 'progress_page.dart';
import 'run_pages.dart';
import 'quick/quick_page.dart';
import 'scribble_page.dart';
import 'settings_page.dart';

/// The content of one page of a section: the left or right page of its
/// spread (landscape), or its single page (portrait).
class SectionPage extends StatelessWidget {
  const SectionPage({
    super.key,
    required this.section,
    required this.side,
    required this.viewModels,
    this.practiceLeaf = PracticeLeaf.now,
    this.onPracticeLeaf,
    this.onSection,
    this.onBack,
    this.settingsTabs = const [],
  });

  final Section section;
  final PageSide side;
  final NotebookViewModels viewModels;

  /// Practice: which of the run's pages this is.
  final PracticeLeaf practiceLeaf;

  /// Practice: turns to another of the run's pages.
  final ValueChanged<PracticeLeaf>? onPracticeLeaf;

  /// Back from a settings page to the exercise.
  final VoidCallback? onBack;

  /// The settings pages to choose from on the page itself, where they share
  /// one tab.
  final List<PracticeLeaf> settingsTabs;

  /// Turns to another section.
  final ValueChanged<Section>? onSection;

  @override
  Widget build(BuildContext context) {
    final vm = viewModels;
    final toLanguages = onSection == null ? null : () => onSection!(Section.languages);
    return switch (section) {
      Section.practice => switch (practiceLeaf) {
        PracticeLeaf.now => PracticePage(vm: vm.practice, side: side, onLanguages: toLanguages, axolotl: vm.hello?.drawing),
        PracticeLeaf.hello => vm.hello == null ? const SizedBox.shrink() : HelloPage(hello: vm.hello!, vm: vm.practice, side: side),
        PracticeLeaf.start => RunStartPage(vm: vm.practice, side: side, onLeaf: onPracticeLeaf),
        PracticeLeaf.overview => RunOverviewPage(vm: vm.practice, side: side, onLeaf: onPracticeLeaf),
        PracticeLeaf.scribble => ScribblePage(vm: vm.practice, side: side, onLeaf: onPracticeLeaf),
        final leaf => QuickPage(viewModels: vm, leaf: leaf, side: side, tabs: settingsTabs, onLeaf: onPracticeLeaf, onBack: onBack),
      },
      Section.alphabets => AlphabetsPage(vm: vm.alphabets, side: side, onLanguages: toLanguages),
      Section.languages => LanguagesPage(vm: vm.languages, side: side),
      Section.progress => ProgressPage(vm: vm.progress, side: side),
      Section.settings => SettingsPage(vm: vm.settings, side: side, onLeaf: onPracticeLeaf),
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
