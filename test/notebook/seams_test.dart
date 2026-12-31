import 'package:escriba/app/mock_view_models.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/pages/scribble_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers.dart';

/// What `Notebook` offers the opening and the scribbles.
void main() {
  setUpAll(loadUiFonts);

  Future<(NotebookState, MockPractice)> pump(WidgetTester tester, {NotebookPlace? initial, Animation<double>? reveal}) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vms = mockViewModels();
    await tester.pumpWidget(
      MaterialApp(
        home: Material(
          child: Notebook(viewModels: vms, initial: initial, reveal: reveal),
        ),
      ),
    );
    return (tester.state<NotebookState>(find.byType(Notebook)), vms.practice as MockPractice);
  }

  testWidgets('opens on a scribble, which has no tag', (tester) async {
    final (notebook, vm) = await pump(tester, initial: (section: Section.practice, leaf: PracticeLeaf.scribble));
    expect(notebook.practiceLeaf, PracticeLeaf.scribble);
    expect(find.byType(ScribblePage), findsNWidgets(2));
    expect(find.byKey(Key(PracticeLeaf.scribble.tabId)), findsNothing);
    expect(vm.cardShown, isFalse);

    notebook.openPracticeLeaf(PracticeLeaf.now, flip: false);
    await tester.pump();
    expect(find.byKey(const Key('page-flip-leaf')), findsNothing);
    expect((vm.cardShown, vm.openLeaf), (true, PracticeLeaf.now));
    notebook.openPracticeLeaf(PracticeLeaf.scribble, flip: false);
    expect(vm.openLeaf, PracticeLeaf.scribble);
  });

  testWidgets('tabs slide out with reveal, and the card is shown when it completes', (tester) async {
    final reveal = AnimationController(vsync: tester, duration: const Duration(milliseconds: 200));
    addTearDown(reveal.dispose);
    final (_, vm) = await pump(tester, reveal: reveal);
    final tab = find.byKey(const Key('tab-settings'));
    final page = tester.getRect(find.byKey(const Key('page-right')));
    expect(tester.getRect(tab).right, closeTo(page.right, 0.5));
    expect(vm.cardShown, isFalse);
    reveal.forward();
    await tester.pumpAndSettle();
    expect(tester.getRect(tab).right, greaterThan(page.right + 50));
    expect(vm.cardShown, isTrue);
  });
}
