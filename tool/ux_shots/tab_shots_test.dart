// Renders the notebook's tabs and their pages into docs/ux/:
//   flutter test tool/ux_shots/tab_shots_test.dart --update-goldens
// Every page, at every size, for both hands, into another directory:
//   ... --dart-define=ALL=/some/dir
import 'package:escriba/app/app.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;
import '../../test/scribbles/scribble_app.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  const small = Size(656, 944);

  Future<void> shots(WidgetTester tester, Size size, String name, List<NotebookPlace> places, String Function(NotebookPlace) file, {bool left = false}) async {
    // The system's larger, bold text: --dart-define=TEXT=1.35
    if (const String.fromEnvironment('TEXT') case final big when big.isNotEmpty) {
      tester.platformDispatcher
        ..textScaleFactorTestValue = double.parse(big)
        ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(boldText: true);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    ScribbleController.source = FileScribbles(only: sentenceOf('es.cooking.8'));
    final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['latn-es', 'cyrl', 'arab']));
    final vms = await pumpReal(tester, size, s);
    vms.practice.setPen(PenSettings(leftHanded: left, color: InkColor.violet, shimmer: Shimmer.gold));
    await tester.pump(const Duration(milliseconds: 300));
    for (final p in places) {
      final book = tester.state<NotebookState>(find.byType(Notebook));
      if (p.leaf == PracticeLeaf.scribble) {
        await toScribble(tester);
      } else {
        book.goTo(p.section, leaf: p.leaf);
      }
      await finishFlip(tester);
      // The example of a settings page has played.
      if (p.leaf.isSettings) {
        for (var i = 0; i < 14; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
      }
      await expectLater(find.byType(EscribaApp), matchesGoldenFile(file(p)));
    }
    await closeApp(tester, s);
  }

  NotebookPlace at(PracticeLeaf l) => (section: Section.practice, leaf: l);

  const all = String.fromEnvironment('ALL');
  if (all.isNotEmpty) {
    for (final (n, size) in [('land', ipad), ('port', portrait), ('small', small), ('phone', phone), ('mini', Size(744, 1133)), ('miniland', Size(1024, 768)), ('phoneland', Size(844, 390))]) {
      // A note that comes once, and the ink while none is picked.
      for (final left in [false, true]) {
        testWidgets('$n note $left', (t) async {
        final s = await testServices(grader: FakeGrader(legible: false), profile: calibratedProfile(targets: ['latn-es', 'cyrl', 'arab']));
        final vms = await pumpReal(t, size, s);
        vms.practice.setPen(vms.practice.quickSettings.pen.copyWith(leftHanded: left));
        await t.pump(const Duration(milliseconds: 300));
        await writeStroke(t, strokeIn(t, const Key('slot-target')), start: Duration.zero);
        for (var i = 0; i < 40 && vms.practice.feedback == null; i++) {
          await t.pump(const Duration(milliseconds: 250));
        }
        await t.pump(const Duration(milliseconds: 500));
        await t.pump(const Duration(milliseconds: 500));
        await expectLater(find.byType(EscribaApp), matchesGoldenFile('$all/$n-note${left ? '-left' : ''}.png'));
        t.state<NotebookState>(find.byType(Notebook)).openPracticeLeaf(PracticeLeaf.pen);
        await finishFlip(t);
        await t.pump(const Duration(seconds: 2));
        await expectLater(find.byType(EscribaApp), matchesGoldenFile('$all/$n-unpicked.png'));
        await closeApp(t, s);
        });
      }
      for (final left in [false, true]) {
        testWidgets('$n $left', (t) => shots(
          t,
          size,
          n,
          [
            at(PracticeLeaf.scribble),
            ...PracticeLeaf.settings.map(at),
            at(PracticeLeaf.start),
            at(PracticeLeaf.now),
            (section: Section.settings, leaf: PracticeLeaf.now),
          ],
          (p) => '$all/$n-${left ? 'left' : 'right'}-${p.section == Section.settings ? 'settings' : p.leaf.name}.png',
          left: left,
        ));
      }
    }
    return;
  }
  for (final (n, size, leaves, left) in [
    ('landscape', ipad, PracticeLeaf.settings, false),
    ('portrait', portrait, [PracticeLeaf.pen, PracticeLeaf.pace, PracticeLeaf.ideas], false),
    ('phone', phone, [PracticeLeaf.pen, PracticeLeaf.pace, PracticeLeaf.eye, PracticeLeaf.ideas], false),
    ('small', small, [PracticeLeaf.voice], false),
    ('landscape-left', ipad, [PracticeLeaf.hand, PracticeLeaf.pace], true),
    ('portrait-left', portrait, [PracticeLeaf.hand, PracticeLeaf.scribble], true),
  ]) {
    testWidgets(n, (t) => shots(t, size, n, leaves.map(at).toList(), (p) => '../../docs/ux/tab-$n-${p.leaf.name}.png', left: left));
  }
}
