// Renders UX screenshots into docs/ux/ (not part of the test suite):
//   flutter test tool/ux_shots/ux_shots_test.dart --update-goldens
// Real view models over the bundled catalog and an in-memory repository
// with some sample progress, and the bundled UI + script fonts.
import 'package:escriba/app/app.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/grading/ref_strokes.dart';
import 'package:escriba/learning/learning.dart' as learning;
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

  /// Calibrated learner with a few days of progress in Cyrillic and Arabic.
  Future<AppServices> learner({bool calibrated = true, FakeGrader? grader, Map<String, RefGlyph> refs = const {}}) async {
    final s = await testServices(
      grader: grader ?? FakeGrader(feedbackKeys: ['grading.baseline']),
      profile: calibrated ? calibratedProfile() : null,
      refs: refs,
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
    FakeGrader? grader,
    int strokeMs = 120,
  }) async {
    final s = await learner(calibrated: calibrated, grader: grader);
    await pumpReal(tester, size, s);
    if (write) {
      final key = find.byKey(const Key('slot-target')).evaluate().isEmpty
          ? const Key('slot-target-rtl')
          : const Key('slot-target');
      await writeStroke(tester, strokeIn(tester, key), start: Duration.zero, ms: strokeMs);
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

  // Practice bookmarks: the run's first page and the run so far.
  testWidgets('tablet run start', (t) => shot(t, tablet, 'tablet-landscape-run-start', tab: 'practice-start'));
  testWidgets('tablet run so far', (t) => shot(t, tablet, 'tablet-landscape-run-sofar', write: true, tab: 'practice-sofar'));
  testWidgets('phone run so far', (t) => shot(t, phone, 'phone-portrait-run-sofar', write: true, tab: 'practice-sofar'));

  // Two hands of one script: a cursive letter beside its print, a word to
  // read, and the choices on the Alphabets page.
  Future<void> hands(WidgetTester tester, Size size, String name, String script, bool Function(learning.Card) want,
      {String? tab}) async {
    final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: [script]));
    final hand = s.handSpec(script)!;
    for (final it in s.itemsFor(script)) {
      for (final key in [it.stateKey, if (!'дтлш'.contains(s.catalog.item(it.id)!.glyph)) hand.keyOf(it.stateKey)]) {
        await s.saveState(learning.ItemState.placed(key, DateTime.now().subtract(const Duration(hours: 3)),
            score: 0.9, scheduler: learning.ReviewScheduler(enableFuzzing: false)));
      }
    }
    final p = (await pumpReal(tester, size, s)).practice as PracticeController;
    for (var i = 0; i < 29 && !want(p.plannerCard!); i++) {
      // ignore: invalid_use_of_visible_for_testing_member
      p.recordForTest(p.plannerCard!, legible: true);
    }
    await tester.pump(const Duration(milliseconds: 100));
    if (tab != null) {
      await tester.tap(find.byKey(Key('tab-$tab')));
      await finishFlip(tester);
    }
    await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/$name.png'));
    s.dispose();
  }

  testWidgets('phone cursive letter', (t) => hands(t, phone, 'phone-portrait-cursive-letter', 'cyrl', (c) => c.hand != null && !c.isWord));
  testWidgets('phone cursive reading', (t) => hands(t, phone, 'phone-portrait-cursive-reading', 'hebr', (c) => c.reads != null));
  testWidgets('tablet hands', (t) => hands(t, tablet, 'tablet-landscape-hands', 'hebr', (c) => true, tab: 'alphabets'));

  // Arabic words: tails and dots below the line, the box on the left, the
  // small actions right under it.
  Future<void> arabic(WidgetTester tester, Size size, String name, String text,
      {bool check = false, bool demo = false, learning.Assistance level = learning.Assistance.trace}) async {
    final s = await learner(grader: FakeGrader(), refs: demo ? loadRefs([text], set: 'arab') : const {});
    final vms = await pumpReal(tester, size, s);
    final p = vms.practice as PracticeController..setAutoAdvance(false);
    final w = s.wordsFor('arab').firstWhere((w) => w.text == text);
    // ignore: invalid_use_of_visible_for_testing_member
    p.present(learning.Card(
      itemId: w.item.id,
      script: 'arab',
      assistance: level,
      isNew: false,
      isReview: false,
      isWord: true,
    ));
    await tester.pump(const Duration(milliseconds: 100));
    if (demo) {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
        await tester.pump(const Duration(milliseconds: 20));
      }
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byKey(const Key('practice-hint')));
        await tester.pump();
      }
      for (var i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    if (check) {
      await writeStroke(tester, strokeIn(tester, const Key('slot-target-rtl')), start: Duration.zero, ms: 120);
      await tester.tap(find.byKey(const Key('practice-check')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/$name.png'));
    s.dispose();
  }

  testWidgets('phone arabic word', (t) => arabic(t, phone, 'phone-portrait-arabic-word', 'خبز'));
  testWidgets('tablet arabic word', (t) => arabic(t, tablet, 'tablet-landscape-arabic-word', 'جورب', check: true));
  testWidgets('phone arabic word copy',
      (t) => arabic(t, phone, 'phone-portrait-arabic-copy', 'باب', level: learning.Assistance.copy));
  testWidgets('phone arabic demo', (t) => arabic(t, phone, 'phone-portrait-arabic-demo', 'زيت', demo: true));
  testWidgets('tablet arabic demo',
      (t) => arabic(t, const Size(800, 1280), 'tablet-portrait-arabic-demo', 'خضار', demo: true));
  testWidgets('tablet portrait arabic word', (t) => arabic(t, const Size(800, 1280), 'tablet-portrait-arabic-word', 'ريح'));

  // Fill the screen at common sizes, and the feedback tones.
  FakeGrader g({bool legible = true, List<String> keys = const [], double? beauty}) =>
      FakeGrader(legible: legible, feedbackKeys: keys, beauty: beauty);
  testWidgets(
    '1280x720 maybe',
    (t) => shot(
      t,
      const Size(1280, 720),
      'laptop-1280x720-feedback-maybe',
      write: true,
      strokeMs: 600,
      grader: g(keys: ['grading.baseline', 'grading.quality.slant']),
    ),
  );
  testWidgets(
    '1920x1080 excellent',
    (t) => shot(t, const Size(1920, 1080), 'desktop-1920x1080-feedback-excellent', write: true, grader: g(beauty: 0.9)),
  );
  testWidgets(
    '800x1280 problem',
    (t) => shot(
      t,
      const Size(800, 1280),
      'tablet-portrait-800x1280-feedback-problem',
      write: true,
      grader: g(legible: false, keys: ['grading.order.sequence', 'grading.shape']),
    ),
  );
  testWidgets(
    'phone good',
    (t) => shot(t, phone, 'phone-portrait-feedback-good', write: true, strokeMs: 250, grader: g()),
  );
}
