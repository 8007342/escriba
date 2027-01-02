import 'dart:async';

import 'package:escriba/app/note_texts.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/app/services.dart' show SettingKeys;
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show finishFlip, loadUiFonts, openTab;
import 'app_helpers.dart';

const ipad = Size(1366, 1024);
const phone = Size(390, 844);

void main() {
  late Map<String, RefGlyph> refs;
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
    refs = {...loadRefs(['十', '一', '人']), ...loadRefs(['あ'], set: 'kana')};
  });

  testWidgets('the first visit begins with a letter: nothing is measured or asked', (tester) async {
    final s = await testServices();
    await pumpReal(tester, ipad, s);
    expect(find.byKey(const Key('target-glyph')), findsOneWidget);
    expect(
      find.byKey(const Key('slot-target')).evaluate().isNotEmpty ||
          find.byKey(const Key('slot-target-rtl')).evaluate().isNotEmpty,
      isTrue,
    );
    for (final q in ["I don't know this one", 'start writing', 'My pace', 'Where do you start?']) {
      expect(find.text(q), findsNothing, reason: q);
    }
    await openTab(tester, 'settings');
    expect(find.text('about 30 letters/min'), findsOneWidget);
    expect(find.text('measure again'), findsNothing);
  });

  testWidgets('7.1 Latin → Cyrillic card', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
    await pumpReal(tester, ipad, s);
    expect(find.byKey(const Key('target-glyph')), findsOneWidget);
    expect(find.text('а'), findsWidgets);
    expect(find.text('a · a · a'), findsOneWidget, reason: 'known letter names in en/fr/es');
    expect(find.textContaining('(Cyrillic)'), findsWidgets);
    expect(find.byKey(const Key('slot-target')), findsOneWidget);
    expect(find.byKey(const Key('assistance-level')), findsOneWidget);
    expect(find.text('trace'), findsOneWidget, reason: 'new items start with a gray guide');
  });

  testWidgets('7.1 Latin → Arabic card has a right-to-left slot', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['arab']));
    await pumpReal(tester, ipad, s);
    expect(find.byKey(const Key('slot-target-rtl')), findsOneWidget);
    expect(find.text('ا'), findsWidgets);
    expect(find.byKey(const Key('rtl-arrow')), findsOneWidget);
  });

  testWidgets('calligraphy notes are on by default', (tester) async {
    final grader = FakeGrader(detail: leaning);
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['cyrl']));
    expect(s.calligraphyFeedback, isTrue);
    await pumpReal(tester, ipad, s);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.textContaining(noteTexts['leansRight']!, findRichText: true), findsOneWidget);
  });

  testWidgets('7.3 a slow but legible attempt is shown as correct, with pace and hints', (tester) async {
    final grader = FakeGrader(detail: leaning);
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['cyrl']));
    await s.setSetting(SettingKeys.calligraphyFeedback, false); // on by default
    final vms = await pumpReal(tester, ipad, s);
    // A very slow stroke: 6 samples 2 s apart (expected ≈ 1 s).
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero, ms: 2000);
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(grader.calls, 1);
    expect(grader.lastGlyph, 'а');
    expect(find.byKey(const Key('verdict-correct')), findsOneWidget);
    expect(find.textContaining('good!'), findsOneWidget);
    expect(vms.practice.feedback!.paceRatio, greaterThan(1.5));
    expect(find.textContaining('speed comes with practice'), findsOneWidget);
    expect(find.textContaining(noteTexts['leansRight']!, findRichText: true), findsNothing, reason: 'calligraphy notes are off');

    // Persisted: item state and the attempt with its assessment.
    expect(await s.repo.attemptCount(), 1);
    final a = (await s.repo.attempts()).single;
    expect(a.itemId, 'cyrl-ru.a');
    expect((a.meta['assessment'] as Map)['legible'], isTrue);
    expect(a.strokeCount, 1);
    expect(await s.repo.itemState('cyrl-ru.a'), isNotNull);

    // Thumbs up trains the per-style preference model and stores the rating.
    await tester.tap(find.byKey(const Key('rate-up')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(vms.practice.rating, isTrue);
    expect(s.preferenceModels['cyrl-print']?.ratingCount, 1);
    await tester.pump(const Duration(milliseconds: 100));
    expect(((await s.repo.pref('attemptRatings')) as Map).values.single, isTrue);

    await tester.tap(find.byKey(const Key('practice-next')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('feedback')), findsNothing);
    expect(vms.practice.done, 1);
  });

  for (final (label, size) in [('tablet', ipad), ('phone', phone)]) {
    testWidgets('7.3 red-pen feedback appears after check and stays until next ($label)', (tester) async {
      final grader = FakeGrader(legible: false, feedbackKeys: [FeedbackKeys.shape, FeedbackKeys.writeLarger]);
      final s = await testServices(grader: grader, refs: refs, profile: calibratedProfile(targets: ['hans']));
      final vms = await pumpReal(tester, size, s);
      await tester.pump(const Duration(milliseconds: 100));
      expect(vms.practice.card!.target.glyph, '人', reason: 'the Han deck starts with a real character');
      expect(find.byKey(const Key('feedback')), findsNothing, reason: 'no feedback before check');

      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
      await writeStroke(tester, [for (final o in strokeIn(tester, const Key('slot-target'))) o + const Offset(12, 12)], start: const Duration(milliseconds: 600));
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      void expectFeedbackShown(String when) {
        expect(find.byKey(const Key('feedback')), findsOneWidget, reason: when);
        expect(find.byKey(const Key('verdict-wrong')), findsOneWidget, reason: when);
        expect(find.textContaining(noteTexts['different']!, findRichText: true), findsOneWidget, reason: when);
        // On screen, not clipped away.
        final r = tester.getRect(find.byKey(const Key('feedback')));
        final screen = Offset.zero & size;
        expect(screen.contains(r.topLeft) && screen.contains(r.bottomRight - const Offset(1, 1)), isTrue,
            reason: '$when: feedback at $r inside $screen');
      }

      expectFeedbackShown('right after check');
      expect(grader.calls, 1);
      // Time passes (demo animation, storage writes): it stays.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expectFeedbackShown('6 s later');
      // More ink does not clear or re-grade it, and there is no "check" to
      // tap again: "next" has its place.
      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: const Duration(seconds: 10));
      expect(find.byKey(const Key('practice-check')), findsNothing);
      await tester.pump(const Duration(milliseconds: 200));
      expectFeedbackShown('after more ink');
      expect(grader.calls, 1);

      await tester.tap(find.byKey(const Key('practice-next')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('feedback')), findsNothing, reason: '"next" clears it');
      expect(vms.practice.feedback, isNull);
    });
  }

  testWidgets('7.4 the stroke-order demo runs for 十', (tester) async {
    final r = refs['十']!;
    final demo = StrokeDemoView(
      glyph: '十',
      strokes: [
        for (final s in r.strokes) [for (final p in s.median) Offset(p.x, p.y)],
      ],
    );
    expect(demo.strokes, hasLength(2));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: StrokeOrderDemo(key: const Key('demo'), demo: demo, box: const Rect.fromLTWH(0, 0, 200, 200)),
      ),
    );
    final st = tester.state<StrokeOrderDemoState>(find.byKey(const Key('demo')));
    expect(st.progress, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(st.progress, inExclusiveRange(0, 0.5), reason: 'first stroke (horizontal) being drawn');
    await tester.pump(const Duration(milliseconds: 1000));
    expect(st.finished, isTrue);
  });

  testWidgets('7.4 a new kana card has its bundled strokes, and starts none by itself', (tester) async {
    final s = await testServices(refs: refs, profile: calibratedProfile(targets: ['jpan']));
    final vms = await pumpReal(tester, ipad, s);
    await tester.pump(const Duration(milliseconds: 100));
    expect(vms.practice.card!.target.glyph, 'あ');
    expect(vms.practice.card!.level, Assistance.trace);
    expect(vms.practice.demo, isNotNull);
    expect(find.byKey(const Key('practice-hint')), findsOneWidget);
    expect(find.byType(StrokeOrderDemo), findsNothing);
    await pumpToHint(tester, vms.practice, HintStep.strokes);
    final first = tester.state(find.byType(StrokeOrderDemo));
    await tester.tap(find.byKey(const Key('practice-hint')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.state(find.byType(StrokeOrderDemo)), isNot(same(first)), reason: 'the pencil plays them again');
    (vms.practice as PracticeController).toggleLanguage('hans');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('slot-target')), findsOneWidget);
  });

  testWidgets('once checked, only the ink and the correction are in the box', (tester) async {
    final s = await testServices(
      refs: refs,
      grader: FakeGrader(legible: false),
      profile: calibratedProfile(targets: ['jpan']),
    );
    final p = (await pumpReal(tester, ipad, s)).practice as PracticeController;
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byKey(const Key('practice-hint')));
      await tester.pump();
    }
    expect(find.byType(StrokeOrderDemo), findsOneWidget);
    await writeStroke(
      tester,
      strokeIn(tester, const Key('slot-target')),
      start: Duration.zero,
    );
    await p.submitAttempt();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(p.feedback!.legible, isFalse);
    expect((p.hint.model, p.hint.strokes), (0, false));
    expect(find.byType(StrokeOrderDemo), findsNothing);
    expect(find.byKey(const Key('practice-hint')), findsNothing, reason: 'the eye compares now');
  });

  testWidgets('late demo references do not start autoplay after first ink', (
    tester,
  ) async {
    final reference = Completer<RefGlyph?>();
    final s = await testServices(
      refFinder: (glyph, sets) => reference.future,
      profile: calibratedProfile(targets: ['jpan']),
    );
    final p = (await pumpReal(tester, ipad, s)).practice;
    await tester.pump(const Duration(seconds: 1));
    expect(p.demo, isNull);
    expect(find.byType(StrokeOrderDemo), findsNothing);
    await writeStroke(
      tester,
      strokeIn(tester, const Key('slot-target')),
      start: Duration.zero,
    );
    reference.complete(refs['あ']);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StrokeOrderDemo), findsNothing);
    // A tap for the model, one for its strokes.
    await tester.tap(find.byKey(const Key('practice-hint')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('practice-hint')));
    await tester.pump();
    expect(find.byType(StrokeOrderDemo), findsOneWidget);
  });

  testWidgets('strokes being played stop at the pen; once played they are wiped around it', (
    tester,
  ) async {
    final s = await testServices(
      refs: refs,
      profile: calibratedProfile(targets: ['jpan']),
    );
    final vms = await pumpReal(tester, ipad, s);
    await pumpToHint(tester, vms.practice, HintStep.strokes);
    await tester.pump();
    vms.practice.setAutoCheck(false);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    expect(find.byType(StrokeOrderDemo), findsNothing);
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(vms.practice.hint.strokes, isFalse, reason: 'nor do they come back');
    }
    // Asked for, and looked at to the end.
    (vms.practice as PracticeController).resetInk();
    vms.practice.hint
      ..tap()
      ..tap();
    await tester.pump();
    final demo = tester.state<StrokeOrderDemoState>(find.byType(StrokeOrderDemo));
    for (var i = 0; i < 100 && !demo.finished; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final pen = await tester.startGesture(strokeIn(tester, const Key('slot-target')).first);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.state<StrokeOrderDemoState>(find.byType(StrokeOrderDemo)), same(demo));
    await pen.up();
  });

  testWidgets('over the grey shape the strokes wait, and a pen keeps them away', (tester) async {
    final s = await testServices(refs: refs, grader: FakeGrader(completeness: Completeness.incomplete), profile: calibratedProfile(targets: ['jpan']));
    final p = (await pumpReal(tester, ipad, s)).practice as PracticeController..setAutoCheck(false);
    Future<int> untilStrokes() async {
      var at = 0;
      for (; at < 30000 && !p.hint.strokes; at += 50) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      return at;
    }

    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.tap(find.byKey(const Key('practice-clear-trace')));
    await tester.pump();
    expect(p.hint.step, HintStep.full);
    expect(await untilStrokes(), inInclusiveRange(1950, 2600));
    await tester.tap(find.byKey(const Key('practice-clear-trace')));
    await tester.pump(const Duration(milliseconds: 500));
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: const Duration(seconds: 9));
    expect(await untilStrokes(), 30000, reason: 'never');
    expect(p.hint.step, HintStep.full);
  });

  testWidgets(
    'memory starts blank with its sound as the clue, and nothing gives it away', (tester) async {
    final s = await testServices(refs: refs, profile: calibratedProfile(targets: ['jpan']));
    final p = (await pumpReal(tester, phone, s)).practice as PracticeController;
    void recall() => p.present(learning.Card(
      itemId: 'hira.a', script: 'jpan', assistance: Assistance.recall, isNew: false, isReview: true,
    ));
    recall();
    await tester.pump();
    expect(p.hint.model, 0);
    expect(find.textContaining('あ'), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('recall-prompt')), matching: find.text('“a”')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('lift-hint')), matching: find.text('as in ame')), findsOneWidget);
    await pumpToHint(tester, p, HintStep.full);
    expect((p.hint.model, p.hint.sweep), (1, 1));
    expect(find.byType(StrokeOrderDemo), findsNothing);
    await pumpToHint(tester, p, HintStep.strokes);
    await tester.pump();
    expect(find.byType(StrokeOrderDemo), findsOneWidget);

    recall();
    await tester.pump();
    final pen = await tester.startGesture(strokeIn(tester, const Key('slot-target')).first);
    await tester.pump(const Duration(seconds: 4));
    expect(p.hint.model, 0);
    expect(find.byType(StrokeOrderDemo), findsNothing);
    await pen.up();
  });

  testWidgets('the eraser discards failed ink and keeps retries on the same card', (tester) async {
    final s = await testServices(refs: refs, grader: FakeGrader(legible: false), profile: calibratedProfile(targets: ['jpan']));
    final p = (await pumpReal(tester, ipad, s)).practice as PracticeController;
    final first = p.plannerCard;
    final ink = p.inkFor(PracticeSlot.target);
    await pumpToHint(tester, p, HintStep.strokes);
    await tester.pump();
    expect(find.byType(StrokeOrderDemo), findsOneWidget);
    await tester.tap(find.byKey(const Key('ink-reset')));
    await tester.pump();
    expect(find.byType(StrokeOrderDemo), findsNothing);
    expect(p.hint.model, 0);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await p.submitAttempt();
    await tester.pump();
    expect(p.feedback!.legible, isFalse);
    expect(ink.inkStrokes, isNotEmpty);
    await tester.tap(find.byKey(const Key('ink-reset')));
    await tester.pump();
    expect(p.feedback, isNull);
    expect(ink.strokes, isEmpty);
    await tester.pump(const Duration(seconds: 4));
    expect(p.plannerCard, same(first));
    expect(p.done, 1);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: const Duration(seconds: 6));
    await p.submitAttempt();
    await tester.pump();
    expect(p.feedback, isNotNull);
    expect(p.done, 1);
  });

  testWidgets('reset after success cancels pending auto-advance', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
    final pc = (await pumpReal(tester, phone, s)).practice as PracticeController;
    final first = pc.plannerCard;
    pc.setAutoAdvance(true);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await pc.submitAttempt();
    await tester.pump();
    expect(pc.feedback!.legible, isTrue);
    await tester.tap(find.byKey(const Key('ink-reset')));
    await tester.pump(const Duration(seconds: 5));
    expect(pc.plannerCard, same(first));
    expect(pc.inkFor(PracticeSlot.target).strokes, isEmpty);
    expect(pc.feedback, isNull);
    expect(pc.done, 1);
  });

  testWidgets('8.x real pages render: languages, alphabets, progress, settings (portrait)', (tester) async {
    final s = await testServices(profile: calibratedProfile());
    await pumpReal(tester, phone, s);
    await openTab(tester, 'languages');
    expect(find.byKey(const Key('learn-box-ar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('learn-box-ar')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(s.targets, isNot(contains('arab')));

    await openTab(tester, 'alphabets');
    expect(find.byKey(const Key('script-cyrl-ru')), findsOneWidget);
    expect(find.byKey(const Key('glyph-hans.stroke-h')), findsNothing);

    await openTab(tester, 'progress');
    expect(find.byKey(const Key('tier-1')), findsOneWidget);

    await openTab(tester, 'settings');
    expect(find.text('about 40 letters/min'), findsOneWidget);
    // What was here is on the top edge, and one tap away.
    await tester.tap(find.byKey(const Key('settings-to-hand')));
    await finishFlip(tester);
    await tester.tap(find.byKey(const Key('quick-touch-box')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(s.touchWriting, isFalse);
  });

  testWidgets('the practice tally shows the planned count, not the session cap', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
    final vms = await pumpReal(tester, ipad, s);
    final planned = vms.practice.planned;
    expect(planned, greaterThan(0));
    expect(planned, lessThan(80));
    expect(tester.widget<Text>(find.byKey(const Key('practice-tally'))).data, '0/$planned');
  });
}
