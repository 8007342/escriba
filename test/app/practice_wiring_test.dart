import 'dart:async';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/app/services.dart' show SettingKeys;
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts, openTab;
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

  testWidgets('7.2 the first Practice visit shows calibration and stores a baseline', (tester) async {
    final s = await testServices();
    await pumpReal(tester, ipad, s);
    expect(find.byKey(const Key('calibration')), findsOneWidget);
    expect(find.byKey(const Key('slot-known')), findsNothing);

    var t = Duration.zero;
    for (var i = 0; i < calibrationLetters.length; i++) {
      expect(find.text('write  ${calibrationLetters[i]}'), findsOneWidget);
      // Two strokes per letter, 5 samples 50 ms apart each.
      for (var k = 0; k < 2; k++) {
        await writeStroke(tester, strokeIn(tester, const Key('slot-calibration')).take(5).toList(), start: t, ms: 50);
        t += const Duration(milliseconds: 400);
      }
      t += const Duration(seconds: 1);
      await tester.tap(find.byKey(const Key('calibration-done')));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pump(const Duration(milliseconds: 200));
    final stored = (await s.repo.loadProfile()).baseline;
    expect(stored, isNotNull);
    expect(stored!.secondsPerStroke, greaterThan(0));
    expect(stored.lettersPerMinute, greaterThan(0));
    expect(find.byKey(const Key('calibration')), findsNothing);
    expect(
      find.byKey(const Key('slot-target')).evaluate().isNotEmpty ||
          find.byKey(const Key('slot-target-rtl')).evaluate().isNotEmpty,
      isTrue,
      reason: 'the first card follows',
    );
  });

  /// Writes the six calibration letters, each taking [letter] of pen time.
  Future<void> calibrate(WidgetTester tester, Duration letter, {Duration start = Duration.zero}) async {
    var t = start;
    for (var i = 0; i < calibrationLetters.length; i++) {
      // Two strokes; the letter's writing time is first pen-down to last pen-up.
      final half = letter.inMilliseconds ~/ 2;
      for (var k = 0; k < 2; k++) {
        await writeStroke(
          tester,
          strokeIn(tester, const Key('slot-calibration')).take(5).toList(),
          start: t + Duration(milliseconds: k * half),
          ms: (half - 40) ~/ 4,
        );
      }
      t += letter + const Duration(seconds: 2);
      await tester.tap(find.byKey(const Key('calibration-done')));
      await tester.pump(const Duration(milliseconds: 200));
    }
    await tester.pump(const Duration(milliseconds: 200));
  }

  testWidgets('7.2 a very slow calibration is clamped and Settings suggests measuring again', (tester) async {
    final s = await testServices();
    await pumpReal(tester, ipad, s);
    await calibrate(tester, const Duration(seconds: 12));
    final stored = (await s.repo.loadProfile()).baseline!;
    expect(stored.lettersPerMinute, 10, reason: '12 s per letter (5 lpm) is clamped to the adult minimum');
    expect(stored.secondsPerStroke, closeTo(3.0, 0.05), reason: 'scaled with the clamp: 6 s per 2-stroke letter');
    expect(s.calibrationUnusual, isTrue);

    await openTab(tester, 'settings');
    expect(find.text('about 10 letters/min'), findsOneWidget);
    expect(find.byKey(const Key('baseline-note')), findsOneWidget);
    expect(find.text('pace looked unusual — measure again later'), findsOneWidget);

    // Measuring again at a normal pace clears the note.
    await tester.tap(find.byKey(const Key('recalibrate')));
    await tester.pump(const Duration(milliseconds: 100));
    await openTab(tester, 'practice');
    await calibrate(tester, const Duration(milliseconds: 1500), start: const Duration(minutes: 5));
    expect(s.calibrationUnusual, isFalse);
    expect((await s.repo.loadProfile()).baseline!.lettersPerMinute, closeTo(40, 2));
    await openTab(tester, 'settings');
    expect(find.byKey(const Key('baseline-note')), findsNothing);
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
    expect(find.textContaining('right to left'), findsOneWidget);
  });

  testWidgets('calligraphy notes are on by default', (tester) async {
    final grader = FakeGrader(feedbackKeys: [FeedbackKeys.slant]);
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['cyrl']));
    expect(s.calligraphyFeedback, isTrue);
    await pumpReal(tester, ipad, s);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('keep it upright'), findsOneWidget);
  });

  testWidgets('7.3 a slow but legible attempt is shown as correct, with pace and hints', (tester) async {
    final grader = FakeGrader(feedbackKeys: [FeedbackKeys.baseline, FeedbackKeys.slant]);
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
    expect(find.text('sit it on the line'), findsOneWidget);
    expect(find.text('keep it upright'), findsNothing, reason: 'calligraphy notes are off');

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
      expect(vms.practice.card!.target.glyph, '一', reason: 'the Han deck starts with a real character');
      expect(find.byKey(const Key('feedback')), findsNothing, reason: 'no feedback before check');

      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      void expectFeedbackShown(String when) {
        expect(find.byKey(const Key('feedback')), findsOneWidget, reason: when);
        expect(find.byKey(const Key('verdict-wrong')), findsOneWidget, reason: when);
        expect(find.text('look at the model again'), findsOneWidget, reason: when);
        expect(find.text('write it larger'), findsOneWidget, reason: when);
        expect(find.textContaining('not yet'), findsOneWidget, reason: when);
        // On screen, not clipped away.
        final r = tester.getRect(find.byKey(const Key('feedback')));
        final screen = Offset.zero & size;
        expect(screen.contains(r.topLeft) && screen.contains(r.bottomRight - const Offset(1, 1)), isTrue,
            reason: '$when: feedback at $r inside $screen');
        expect(tester.getSize(find.text('write it larger')).height, greaterThan(0));
      }

      expectFeedbackShown('right after check');
      expect(grader.calls, 1);
      // Time passes (demo animation, storage writes): it stays.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expectFeedbackShown('6 s later');
      // More ink, or a second tap on "check", do not clear or re-grade it.
      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: const Duration(seconds: 10));
      await tester.tap(find.byKey(const Key('practice-check')), warnIfMissed: false);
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

  testWidgets('7.4 a new kana card plays the demo from bundled strokes', (tester) async {
    final s = await testServices(refs: refs, profile: calibratedProfile(targets: ['jpan']));
    final vms = await pumpReal(tester, ipad, s);
    await tester.pump(const Duration(milliseconds: 100));
    expect(vms.practice.card!.target.glyph, 'あ');
    expect(vms.practice.card!.level, Assistance.trace);
    expect(vms.practice.demo, isNotNull);
    expect(find.byKey(const Key('practice-demo')), findsOneWidget);
    expect(find.byType(StrokeOrderDemo), findsNothing);
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.byType(StrokeOrderDemo), findsOneWidget);
    await tester.tap(find.byKey(const Key('practice-demo')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('stroke-demo-1')), findsOneWidget, reason: '"show me" replays it');
    (vms.practice as PracticeController).toggleLanguage('hans');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('slot-target')), findsOneWidget);
  });

  testWidgets('show me replays the demo after failed feedback', (tester) async {
    final s = await testServices(
      refs: refs,
      grader: FakeGrader(legible: false),
      profile: calibratedProfile(targets: ['jpan']),
    );
    final p = (await pumpReal(tester, ipad, s)).practice as PracticeController;
    await writeStroke(
      tester,
      strokeIn(tester, const Key('slot-target')),
      start: Duration.zero,
    );
    await p.submitAttempt();
    await tester.pump();
    final feedback = p.feedback;
    expect(feedback!.legible, isFalse);
    expect(find.byType(StrokeOrderDemo), findsNothing);
    await tester.tap(find.byKey(const Key('practice-demo')));
    await tester.pump();
    expect(find.byKey(const ValueKey('stroke-demo-1')), findsOneWidget);
    expect(p.feedback, same(feedback));
    await tester.tap(find.byKey(const Key('practice-demo')));
    await tester.pump();
    expect(find.byKey(const ValueKey('stroke-demo-2')), findsOneWidget);
  });

  testWidgets('late demo references do not start autoplay after first ink', (
    tester,
  ) async {
    final reference = Completer<RefGlyph?>();
    final s = await testServices(
      refFinder: (glyph, sets) => reference.future,
      profile: calibratedProfile(targets: ['jpan']),
    );
    await pumpReal(tester, ipad, s);
    await tester.pump(const Duration(seconds: 1));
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
    await tester.tap(find.byKey(const Key('practice-demo')));
    await tester.pump();
    expect(find.byKey(const ValueKey('stroke-demo-1')), findsOneWidget);
  });

  testWidgets('writing lets an automatic demo already on screen continue', (
    tester,
  ) async {
    final s = await testServices(
      refs: refs,
      profile: calibratedProfile(targets: ['jpan']),
    );
    await pumpReal(tester, ipad, s);
    await tester.pump(const Duration(seconds: 1));
    final demo = tester.state<StrokeOrderDemoState>(
      find.byType(StrokeOrderDemo),
    );
    final pen = await tester.startGesture(
      strokeIn(tester, const Key('slot-target')).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester.state<StrokeOrderDemoState>(find.byType(StrokeOrderDemo)),
      same(demo),
    );
    await pen.up();
  });

  testWidgets(
    'memory starts blank, then rain clue, gray guide and demo stay in sync', (tester) async {
    final s = await testServices(refs: refs, profile: calibratedProfile(targets: ['jpan']));
    final p = (await pumpReal(tester, phone, s)).practice as PracticeController;
    void recall() => p.present(learning.Card(
      itemId: 'hira.a', script: 'jpan', assistance: Assistance.recall, isNew: false, isReview: true,
    ));
    recall();
    await tester.pump();
    String? guide() => tester.widget<InkSurface>(find.byType(InkSurface)).traceGlyph;
    expect(guide(), isNull);
    expect(find.textContaining('あ'), findsNothing);
    expect(find.text('🌧️'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pump(const Duration(milliseconds: 400));
    expect(guide(), 'あ');
    expect(find.byType(StrokeOrderDemo), findsNothing);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(StrokeOrderDemo), findsOneWidget);

    recall();
    await tester.pump();
    final pen = await tester.startGesture(strokeIn(tester, const Key('slot-target')).first);
    await tester.pump(const Duration(seconds: 4));
    expect(guide(), isNull);
    expect(find.byType(StrokeOrderDemo), findsNothing);
    await pen.up();
  });

  testWidgets('reset discards failed ink, cancels the demo and keeps retries on the same card', (tester) async {
    final s = await testServices(refs: refs, grader: FakeGrader(legible: false), profile: calibratedProfile(targets: ['jpan']));
    final p = (await pumpReal(tester, ipad, s)).practice as PracticeController;
    final first = p.plannerCard;
    final ink = p.inkFor(PracticeSlot.target);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(StrokeOrderDemo), findsOneWidget);
    await tester.tap(find.byKey(const Key('practice-clear-blank')));
    await tester.pump();
    expect(find.byType(StrokeOrderDemo), findsNothing);
    expect(tester.widget<InkSurface>(find.byType(InkSurface)).traceGlyph, isNull);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await p.submitAttempt();
    await tester.pump();
    expect(p.feedback!.legible, isFalse);
    expect(ink.inkStrokes, isNotEmpty);
    await tester.tap(find.byKey(const Key('practice-clear-trace')));
    await tester.pump();
    expect(p.feedback, isNull);
    expect(ink.strokes, isEmpty);
    expect(tester.widget<InkSurface>(find.byType(InkSurface)).traceGlyph, 'あ');
    await tester.pump(const Duration(seconds: 4));
    expect(p.plannerCard, same(first));
    expect(p.done, 1);
    expect(find.byType(StrokeOrderDemo), findsNothing);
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
    await tester.tap(find.byKey(const Key('practice-clear-blank')));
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
    await tester.tap(find.byKey(const Key('setting-touch-box')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(s.touchWriting, isFalse);
  });

  for (final size in const [Size(1194, 834), Size(1280, 720), ipad, phone, Size(820, 1180)]) {
    testWidgets('the calibration writing box is a sensible size at $size', (tester) async {
      final s = await testServices();
      await pumpReal(tester, size, s);
      final slot = tester.getRect(find.byKey(const Key('slot-calibration')));
      final box = tester.widget<InkSurface>(find.byType(InkSurface)).controller.frame!;
      final page = tester.getRect(find.byKey(const Key('calibration')));
      // At least three ruled lines tall (a line is ≥ 30 px on these pages).
      expect(slot.height, greaterThanOrEqualTo(90));
      // A square lesson box filling the slot and a good share of the page.
      expect(box.width, box.height);
      expect(box.width, greaterThanOrEqualTo(slot.height * 0.85));
      expect(box.width, greaterThanOrEqualTo(page.width * 0.55), reason: 'box ${box.width} on a ${page.width} page');
      if (size.shortestSide >= 700) expect(box.width, greaterThanOrEqualTo(300), reason: 'larger on tablets');
    });
  }

  testWidgets('the practice tally shows the planned count, not the session cap', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
    final vms = await pumpReal(tester, ipad, s);
    final planned = vms.practice.planned;
    expect(planned, greaterThan(0));
    expect(planned, lessThan(80));
    expect(tester.widget<Text>(find.byKey(const Key('practice-tally'))).data, '0 / $planned');
  });
}
