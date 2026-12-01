// Practice bookmarks: the top and bottom sticky notes turn to the run's
// first page ("start"), the run so far ("so far") and back to the active
// card ("now") (notepad-shell "Practice bookmarks"; practice-session "Run
// start page", "Run overview and preferences").
import 'package:escriba/app/mock_view_models.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/notebook.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'app_helpers.dart';

const sizes = [Size(1280, 720), Size(1920, 1080), Size(800, 1280), Size(390, 844)];

Future<void> tapTab(WidgetTester tester, String id) async {
  await tester.tap(find.byKey(Key(id)));
  await finishFlip(tester);
}

/// Crosses out the "start over" line with a drawn strike.
Future<void> strikeStartOver(WidgetTester tester) async {
  final r = tester.getRect(find.text('Start this run over'));
  await tester.dragFrom(r.centerLeft + const Offset(2, 0), Offset(r.width + 4, -2));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  for (final size in sizes) {
    testWidgets('the practice sticky notes turn to start, so far and back to the card at $size', (tester) async {
      await pumpApp(tester, size);
      final notebook = tester.state<NotebookState>(find.byType(Notebook));
      for (final id in ['tab-practice-start', 'tab-practice-sofar', 'tab-practice-now']) {
        expect(find.bySemanticsIdentifier(id), findsOneWidget, reason: id);
        final r = tester.getRect(find.byKey(Key(id)));
        expect(r.top, greaterThanOrEqualTo(0), reason: id);
        expect(r.bottom, lessThanOrEqualTo(size.height), reason: id);
        expect(r.left, greaterThanOrEqualTo(0), reason: id);
        expect(r.right, lessThanOrEqualTo(size.width), reason: id);
      }
      // The top notes do not overlap each other.
      final a = tester.getRect(find.byKey(const Key('tab-practice-start')));
      final b = tester.getRect(find.byKey(const Key('tab-practice-sofar')));
      expect(a.right, lessThan(b.left));
      // Their labels are handwritten on them.
      expect(find.text('start'), findsOneWidget);
      expect(find.text('so far'), findsOneWidget);
      expect(find.text('now'), findsOneWidget);

      await tapTab(tester, 'tab-practice-start');
      expect(tester.takeException(), isNull);
      expect(notebook.practiceLeaf, PracticeLeaf.start);
      expect(find.byKey(const Key('run-start')), findsOneWidget);
      expect(find.byKey(const Key('run-start-over')), findsOneWidget);
      expect(find.byKey(const Key('slot-target')), findsNothing);

      await tapTab(tester, 'tab-practice-sofar');
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('run-overview')), findsOneWidget);
      expect(find.byKey(const Key('more-script-cyrl')), findsOneWidget);
      expect(find.byKey(const Key('more-kind-words')), findsOneWidget);

      await tapTab(tester, 'tab-practice-now');
      expect(tester.takeException(), isNull);
      expect(notebook.practiceLeaf, PracticeLeaf.now);
      expect(find.byKey(const Key('slot-target')), findsOneWidget);
    });
  }

  testWidgets('outside Practice the top and bottom notes are plain decoration', (tester) async {
    await pumpApp(tester, const Size(1280, 720));
    await openTab(tester, 'alphabets');
    expect(find.byKey(const Key('tab-practice-start')), findsNothing);
    expect(find.byKey(const Key('tab-practice-now')), findsNothing);
    // The Practice tab always lands on the active card.
    await tapTab(tester, 'tab-practice');
    expect(find.byKey(const Key('slot-target')), findsOneWidget);
    await tapTab(tester, 'tab-practice-sofar');
    await tapTab(tester, 'tab-practice');
    expect(find.byKey(const Key('slot-target')), findsOneWidget);
  });

  testWidgets('the overview circles "more" for a script and a kind of card', (tester) async {
    final vms = await pumpApp(tester, const Size(1280, 720));
    await tapTab(tester, 'tab-practice-sofar');
    await tester.tap(find.byKey(const Key('more-script-arab')));
    await tester.tap(find.byKey(const Key('more-kind-reviews')));
    await tester.pump(const Duration(milliseconds: 500));
    final o = vms.practice.runOverview;
    expect(o.scripts.firstWhere((s) => s.scriptId == 'arab').more, isTrue);
    expect(o.kinds.firstWhere((k) => k.kind == CardKind.reviews).more, isTrue);
    expect(find.bySemanticsIdentifier('more-script-arab'), findsOneWidget);
  });

  for (final size in [const Size(1280, 720), const Size(390, 844)]) {
    testWidgets('start over needs a cross-out and a tick, then shows the card at $size', (tester) async {
      final vms = await pumpApp(tester, size);
      final practice = vms.practice as MockPractice;
      await tapTab(tester, 'tab-practice-start');
      if (size.width < size.height) {
        await tester.ensureVisible(find.byKey(const Key('run-start-over')));
        await tester.pump();
      }
      // A tap does not cross it out.
      await tester.tap(find.byKey(const Key('run-start-over')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('run-start-over-confirm')), findsNothing);
      await strikeStartOver(tester);
      expect(find.byKey(const Key('run-start-over-confirm')), findsOneWidget);
      expect(practice.restarts, 0, reason: 'crossing out alone must not restart');
      await tester.tap(find.byKey(const Key('run-start-over-confirm-box')));
      await finishFlip(tester);
      expect(practice.restarts, 1);
      expect(find.byKey(const Key('slot-target')), findsOneWidget, reason: 'back on the card');
      expect(tester.takeException(), isNull);
    });
  }

  group('real practice', () {
    testWidgets('the card keeps its ink while the learner looks at the run pages', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl', 'arab']));
      final vms = await pumpReal(tester, const Size(1280, 720), s);
      final c = vms.practice as PracticeController;
      final card = c.plannerCard;
      final key = find.byKey(const Key('slot-target')).evaluate().isEmpty ? const Key('slot-target-rtl') : const Key('slot-target');
      await writeStroke(tester, strokeIn(tester, key), start: Duration.zero);
      expect(c.inkFor(PracticeSlot.target).inkStrokes, hasLength(1));

      await tapTab(tester, 'tab-practice-start');
      expect(c.cardShown, isFalse, reason: 'an automatic check waits while the card is away');
      expect(find.byKey(const Key('run-scripts')), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(c.feedback, isNull, reason: 'nothing was checked while away');

      await tapTab(tester, 'tab-practice-now');
      expect(c.cardShown, isTrue);
      expect(identical(c.plannerCard, card), isTrue, reason: 'the same card');
      expect(c.inkFor(PracticeSlot.target).inkStrokes, hasLength(1), reason: 'its ink is still there');
      expect(find.byKey(key), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      s.dispose();
    });

    testWidgets('"more of" is stored per profile and reaches the planner; start over begins a new run', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl', 'arab']));
      final vms = await pumpReal(tester, const Size(1280, 720), s);
      final c = vms.practice as PracticeController;
      for (var i = 0; i < 3; i++) {
        c.recordForTest(c.plannerCard!, legible: true);
      }
      await tester.pump();
      await tapTab(tester, 'tab-practice-sofar');
      expect(find.text('round 1 · 3 cards · 100% right · 0.8× the time'), findsOneWidget);
      await tester.tap(find.byKey(const Key('more-script-arab')));
      await tester.tap(find.byKey(const Key('more-kind-words')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(s.practicePreferences.scripts, {'arab'});
      expect(s.practicePreferences.kinds, {learning.CardKind.words});
      final stored = learning.PracticePreferences.fromJson(await s.repo.pref(PrefKeys.practicePreferences));
      expect(stored, s.practicePreferences);
      // A new start reads them back.
      final again = await testServices(repo: s.repo);
      expect(again.practicePreferences, s.practicePreferences);

      await tapTab(tester, 'tab-practice-start');
      expect(c.runSettings.cards, 3);
      await strikeStartOver(tester);
      await tester.tap(find.byKey(const Key('run-start-over-confirm-box')));
      await finishFlip(tester);
      expect(c.runSettings.cards, 0);
      expect(c.done, 0);
      expect(c.plannerCard, isNotNull);
      expect(s.practicePreferences.scripts, {'arab'}, reason: 'preferences outlive a restart');
      s.dispose();
      again.dispose();
    });
  });
}
