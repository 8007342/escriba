// Regression: once the app settles, no frames stay scheduled (idle = zero
// frames). Before the fix every writing slot was a Flame GameWidget whose
// game loop ticked forever, so pumpAndSettle timed out and a software-
// rendered browser repainted the whole notebook every frame (~1 fps).

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/grading/grading_core.dart' show FeedbackKeys;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../app/error_highlight_test.dart' show fakeHighlight;
import '../helpers.dart' show loadUiFonts;

const ipad = Size(1366, 1024);
const ipadAir = Size(1194, 834);
const phone = Size(390, 844);

/// Settles, then checks nothing more is scheduled and nothing repaints.
Future<void> expectIdle(WidgetTester tester, String where) async {
  await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 20));
  expect(SchedulerBinding.instance.hasScheduledFrame, isFalse, reason: '$where: a frame is still scheduled');
  expect(SchedulerBinding.instance.transientCallbackCount, 0, reason: '$where: a ticker is still running');
  // Nothing repaints on an idle frame.
  var paints = 0;
  debugOnProfilePaint = (_) => paints++;
  debugProfilePaintsEnabled = true;
  try {
    tester.binding.scheduleFrame();
    await tester.pump(const Duration(milliseconds: 16));
  } finally {
    debugProfilePaintsEnabled = false;
    debugOnProfilePaint = null;
  }
  expect(paints, 0, reason: '$where: $paints render objects repainted on an idle frame');
}

Future<void> openSection(WidgetTester tester, Section s) async {
  await tester.tap(find.byKey(Key('tab-${s.name}')));
  await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 20));
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  for (final size in [ipad, ipadAir, phone]) {
    testWidgets('the first card schedules no frames once settled at $size', (tester) async {
      final s = await testServices(grader: FakeGrader());
      await pumpReal(tester, size, s);
      await expectIdle(tester, 'first card');
    });

    testWidgets('every section is idle once settled at $size', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl', 'arab']));
      await pumpReal(tester, size, s);
      await expectIdle(tester, 'practice card');
      for (final sec in [...Section.values.skip(1), Section.practice]) {
        await openSection(tester, sec);
        await expectIdle(tester, sec.name);
      }
    });

    testWidgets('the practice run pages are idle once settled at $size', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl', 'arab']));
      await pumpReal(tester, size, s);
      for (final id in ['tab-practice-start', 'tab-practice-sofar', for (final l in PracticeLeaf.settings) if (l != PracticeLeaf.ideas && size.width > 530) l.tabId, 'tab-practice-now']) {
        await tester.tap(find.byKey(Key(id)));
        await expectIdle(tester, id);
      }
    });
  }

  for (final level in [learning.Assistance.copy, learning.Assistance.recall]) {
    testWidgets('a ${level.name} card is idle, before and after the check', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
      final p = (await pumpReal(tester, ipadAir, s)).practice as PracticeController..setAutoAdvance(false);
      p.present(learning.Card(
        itemId: s.itemsFor('cyrl').first.id, script: 'cyrl', assistance: level, isNew: false, isReview: false,
      ));
      await expectIdle(tester, 'fresh');
      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
      await tester.tap(find.byKey(const Key('practice-check')));
      await expectIdle(tester, 'checked');
      expect(find.byKey(const Key('practice-next')), findsOneWidget);
    });
  }

  testWidgets('a graded attempt leaves the page idle', (tester) async {
    final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
    await pumpReal(tester, ipad, s);
    await expectIdle(tester, 'card');
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    // A check is pending (the tick's arc fills): tap it now.
    await tester.tap(find.byKey(const Key('practice-check')));
    await expectIdle(tester, 'after grading');
  });

  testWidgets('an error highlight and the model on the ink leave the page idle', (tester) async {
    final s = await testServices(
      grader: FakeGrader(legible: false, feedbackKeys: [FeedbackKeys.shape], highlight: fakeHighlight),
      profile: calibratedProfile(targets: ['cyrl']),
    );
    await pumpReal(tester, ipad, s);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.tap(find.byKey(const Key('practice-check')));
    await expectIdle(tester, 'highlight shown');
    expect(find.byKey(const Key('error-highlight')), findsOneWidget);
    await tester.tap(find.byKey(const Key('practice-model')));
    await expectIdle(tester, 'model hidden');
  });

  testWidgets('an automatic check and auto-advance leave the page idle once settled', (tester) async {
    final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
    final vms = await pumpReal(tester, ipad, s);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    expect(find.byKey(const Key('practice-check-arc')), findsOneWidget, reason: 'the arc fills while pending');
    // Plausible wait (at most 2.5 s), grace window (at most 2 s), and auto-advance (~0.7 s).
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(vms.practice.done, 1);
    expect(find.byKey(const Key('practice-check-arc')), findsNothing);
    await expectIdle(tester, 'after the automatic check and advance');

    // A settings page settles to zero idle frames.
    await tester.tap(find.byKey(const Key('tab-practice-voice')));
    await tester.pumpAndSettle();
    await expectIdle(tester, 'with a settings page open');
    await tester.tap(find.byKey(const Key('quick-settings-close')));
    await tester.pumpAndSettle();
    await expectIdle(tester, 'back on the card');
  });
}
