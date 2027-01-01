// Renders the pages with a row of doodles into build/doodle-row/:
//   flutter test tool/ux_shots/doodle_row_shots_test.dart --update-goldens
import 'package:escriba/app/app.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  for (final (name, size) in const [('landscape', Size(1180, 820)), ('portrait', Size(820, 1180)), ('phone', Size(390, 844))]) {
    testWidgets(name, (t) async {
      await t.runAsync(ScribbleLibrary.share);
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
      final p = (await pumpReal(t, size, s)).practice as PracticeController;
      for (var i = 0; i < p.roundCards; i++) {
        // ignore: invalid_use_of_visible_for_testing_member
        p.recordForTest(p.plannerCard!, legible: true);
      }
      await t.pump(const Duration(seconds: 1));
      await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../build/doodle-row/round-$name.png'));
      await t.tap(find.byKey(const Key('tab-settings')));
      await finishFlip(t);
      final row = find.byKey(const Key('doodle-row'));
      if (row.evaluate().isNotEmpty) await t.ensureVisible(row.first);
      await t.pump(const Duration(seconds: 1));
      await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../build/doodle-row/settings-$name.png'));
      s.dispose();
    });
  }
}
