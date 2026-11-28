// Renders UX screenshots into docs/ux/ (not part of the test suite):
//   flutter test tool/ux_shots/ux_shots_test.dart --update-goldens
// Real view models over the bundled catalog and an in-memory repository
// with some sample progress, and the bundled UI + script fonts.
import 'package:escriba/app/app.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  /// Calibrated learner with a few days of progress in Cyrillic and Arabic.
  Future<AppServices> learner({bool calibrated = true}) async {
    final s = await testServices(
      grader: FakeGrader(feedbackKeys: ['grading.baseline']),
      profile: calibrated ? calibratedProfile() : null,
    );
    if (!calibrated) return s;
    const states = [
      learning.MasteryState.fluent,
      learning.MasteryState.mastered,
      learning.MasteryState.mastered,
      learning.MasteryState.acquired,
      learning.MasteryState.acquired,
      learning.MasteryState.acquired,
      learning.MasteryState.learning,
      learning.MasteryState.learning,
    ];
    for (final pack in ['cyrl-ru', 'arab']) {
      final items = s.catalog.itemsForPack(pack);
      for (var i = 0; i < states.length; i++) {
        await s.saveState(learning.ItemState(key: items[i].id, progress: learning.MasteryProgress(state: states[i])));
      }
    }
    s.practiceDays.addAll(['2026-11-20', '2026-11-21', '2026-11-23', '2026-11-24', '2026-11-26', '2026-11-27']);
    return s;
  }

  Future<void> shot(
    WidgetTester tester,
    Size size,
    String name, {
    String? tab,
    bool calibrated = true,
    bool write = false,
  }) async {
    final s = await learner(calibrated: calibrated);
    await pumpReal(tester, size, s);
    if (write) {
      final key = find.byKey(const Key('slot-target')).evaluate().isEmpty
          ? const Key('slot-target-rtl')
          : const Key('slot-target');
      await writeStroke(tester, strokeIn(tester, key), start: Duration.zero, ms: 120);
      await tester.tap(find.byKey(const Key('practice-check')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    if (tab != null) {
      await tester.tap(find.byKey(Key('tab-$tab')));
      await finishFlip(tester);
    }
    await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/$name.png'));
    s.dispose();
  }

  const tablet = Size(1180, 820), phone = Size(390, 844);
  testWidgets('tablet practice', (t) => shot(t, tablet, 'tablet-landscape-practice', write: true));
  testWidgets('tablet alphabets', (t) => shot(t, tablet, 'tablet-landscape-alphabets', tab: 'alphabets'));
  testWidgets('phone progress', (t) => shot(t, phone, 'phone-portrait-progress', tab: 'progress'));
  testWidgets('phone calibration', (t) => shot(t, phone, 'phone-portrait-calibration', calibrated: false));
  testWidgets('phone practice', (t) => shot(t, phone, 'phone-portrait-practice'));
  testWidgets('phone languages', (t) => shot(t, phone, 'phone-portrait-languages', tab: 'languages'));
  testWidgets('phone settings', (t) => shot(t, phone, 'phone-portrait-settings', tab: 'settings'));
}
