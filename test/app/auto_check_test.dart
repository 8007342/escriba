// Automatic check (practice-session spec, "Automatic check", "Check waits",
// "Grace window to reopen", "Check tick as check now").

import 'package:escriba/app/adapters.dart' show localIdIn;
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/completion.dart';
import 'package:escriba/grading/ref_strokes.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

const ipad = Size(1366, 1024);

void main() {
  late Map<String, RefGlyph> refs;
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
    refs = loadRefs(['十']);
  });

  /// Shows 十 (2 reference strokes) at the recall level.
  Future<(AppServices, PracticeController, FakeGrader)> shiCard(
    WidgetTester tester, {
    bool auto = true,
    bool showKnownSlot = false,
  }) async {
    final grader = FakeGrader();
    final s = await testServices(
      grader: grader,
      refs: refs,
      profile: calibratedProfile(targets: ['hans']),
    );
    if (!auto) await s.setSetting(SettingKeys.autoCheck, false);
    // Keep feedback visible during explicit auto-check wait assertions.
    await s.setSetting(SettingKeys.autoAdvance, false);
    if (showKnownSlot) await s.setSetting(SettingKeys.showKnownSlot, true);
    // The waits below are the normal pace's (adults default to quick).
    await s.setSetting(SettingKeys.checkPace, 'normal');
    final vms = await pumpReal(tester, ipad, s);
    final p = vms.practice as PracticeController;
    final item = s.catalog.itemsForScript('hans').firstWhere((i) => i.glyph == '十');
    p.present(
      learning.Card(
        itemId: localIdIn(s.catalog, item, 'hans'),
        script: 'hans',
        assistance: learning.Assistance.recall,
        isNew: false,
        isReview: true,
      ),
    );
    // Reference strokes load asynchronously.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(p.card!.target.glyph, '十');
    return (s, p, grader);
  }

  /// Writes reference stroke [j] of 十 into the target slot's lesson box.
  Future<void> writeRefStroke(WidgetTester tester, PracticeController p, int j, Duration start) async {
    final frame = p.inkFor(PracticeSlot.target).frame!;
    final surface = find.descendant(of: find.byKey(const Key('slot-target')), matching: find.byType(InkSurface));
    final origin = tester.getTopLeft(surface);
    final median = refs['十']!.strokes[j].median;
    final pts = [
      for (final q in median) origin + Offset(frame.left + q.x * frame.width, frame.top + q.y * frame.height),
    ];
    await writeStroke(tester, pts, start: start, ms: 30);
  }

  Future<void> pumpFor(WidgetTester tester, Duration d) async {
    final steps = d.inMilliseconds ~/ 100;
    for (var i = 0; i < steps; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('writing a full glyph produces a verdict without tapping check', (tester) async {
    final handle = tester.ensureSemantics();
    final (s, p, grader) = await shiCard(tester);
    await writeRefStroke(tester, p, 0, Duration.zero);
    expect(p.detector.estimate.completeness, Completeness.incomplete, reason: 'one of two strokes');
    expect(p.detector.phase, CheckPhase.pending);
    expect(p.autoCheck, isNull, reason: 'its time runs only once the next help is there');
    expect(find.byKey(const Key('practice-check-arc')), findsNothing);
    // The learner pauses until the help comes: nothing is graded.
    await pumpToHint(tester, p, HintStep.flash);
    await tester.pump();
    expect(p.autoCheck, isNotNull);
    expect(find.byKey(const Key('practice-check-arc')), findsOneWidget);
    expect(find.byKey(const Key('feedback')), findsNothing);
    expect(grader.calls, 0);

    await writeRefStroke(tester, p, 1, const Duration(seconds: 3));
    expect(p.detector.estimate.completeness, Completeness.complete);
    // Complete: commits within the short wait (≤ 900 ms), no tap.
    await pumpFor(tester, const Duration(milliseconds: 1000));
    expect(grader.calls, 1);
    expect(find.byKey(const Key('feedback')), findsOneWidget);
    expect(find.byKey(const Key('verdict-correct')), findsOneWidget);
    // The arrow has the tick's place, with an identifier of its own.
    expect(find.bySemanticsIdentifier('practice-check'), findsNothing);
    expect(find.bySemanticsIdentifier('practice-next'), findsOneWidget);
    expect(find.byKey(const Key('practice-check-arc')), findsNothing);

    // Recorded after the grace window, with speed and the check log.
    expect(await s.repo.attempts(), isEmpty, reason: 'not recorded during the grace window');
    await pumpFor(tester, const Duration(seconds: 3));
    final stored = await s.repo.attempts();
    expect(stored, hasLength(1));
    final meta = stored.single.meta;
    expect((meta['autoCheck'] as Map)['commitReason'], 'complete');
    expect((meta['autoCheck'] as Map)['class'], 'complete');
    expect(meta['retry'], isFalse);
    final fl = meta['fluency'] as Map;
    expect(fl['tier'], 'letters');
    expect(fl['speed'], isA<double>());
    expect(fl['accuracy'], greaterThan(0));
    expect(p.done, 1);
    expect(s.gapEstimator('hans', GapGroup.memory).gaps, hasLength(1), reason: 'the in-attempt gap was measured');
    handle.dispose();
  });

  testWidgets('an unfinished glyph is graded after the stall wait with "unfinished?"', (tester) async {
    final (_, p, grader) = await shiCard(tester);
    await writeRefStroke(tester, p, 0, Duration.zero);
    await pumpFor(tester, const Duration(milliseconds: 2900));
    expect(grader.calls, 0, reason: 'the incomplete wait is at least 3 s');
    await pumpFor(tester, const Duration(seconds: 6));
    expect(grader.calls, 1);
    expect(find.textContaining('A stroke is still to come', findRichText: true), findsOneWidget);
    await pumpFor(tester, const Duration(seconds: 3));
  });

  testWidgets('pen-down within the grace window reopens: nothing is recorded', (tester) async {
    final (s, p, grader) = await shiCard(tester);
    await writeRefStroke(tester, p, 0, Duration.zero);
    await writeRefStroke(tester, p, 1, const Duration(seconds: 1));
    await pumpFor(tester, const Duration(milliseconds: 1000));
    expect(find.byKey(const Key('feedback')), findsOneWidget);
    // A late stroke within the grace window hides the verdict.
    await writeRefStroke(tester, p, 1, const Duration(seconds: 3));
    expect(find.byKey(const Key('feedback')), findsNothing);
    expect(p.detector.reopens, 1);
    expect(await s.repo.attempts(), isEmpty);
    // Three strokes for two: overfull, graded after the idle wait.
    await pumpFor(tester, const Duration(seconds: 3));
    expect(grader.calls, 2);
    await pumpFor(tester, const Duration(seconds: 3));
    final stored = await s.repo.attempts();
    expect(stored, hasLength(1));
    expect((stored.single.meta['autoCheck'] as Map)['reopened'], 1);
  });

  testWidgets('with "check automatically" off only the tick grades', (tester) async {
    final (_, p, grader) = await shiCard(tester, auto: false);
    await writeRefStroke(tester, p, 0, Duration.zero);
    await writeRefStroke(tester, p, 1, const Duration(seconds: 1));
    expect(p.autoCheck, isNull);
    await pumpFor(tester, const Duration(seconds: 10));
    expect(grader.calls, 0);
    await tester.tap(find.byKey(const Key('practice-check')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(grader.calls, 1);
    expect(find.byKey(const Key('feedback')), findsOneWidget);
  });

  testWidgets('the tick checks now, and writing in the known slot checks the target', (tester) async {
    final (_, p, grader) = await shiCard(tester, showKnownSlot: true);
    await writeRefStroke(tester, p, 0, Duration.zero);
    await tester.tap(find.byKey(const Key('practice-check')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(grader.calls, 1, reason: 'check now, though incomplete');

    p.next();
    await tester.pump(const Duration(milliseconds: 100));
    final item = p.plannerCard;
    expect(item, isNotNull);
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    expect(p.detector.phase, CheckPhase.pending);
    await writeStroke(tester, strokeIn(tester, const Key('slot-known')), start: const Duration(seconds: 2));
    await tester.pump(const Duration(milliseconds: 100));
    expect(grader.calls, 2, reason: 'pen-down in the other slot commits at once');
    await pumpFor(tester, const Duration(seconds: 3));
    expect(p.detector.phase, CheckPhase.recorded);
  });

  testWidgets('Settings: check automatically and the checking pace', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['hans']));
    final vms = await pumpReal(tester, ipad, s);
    expect(s.autoCheck, isTrue);
    expect(s.checkPace, CheckPace.quick, reason: 'quick by default for adults');
    vms.settings.checkPace = CheckPaceOption.normal;
    vms.settings.autoCheck = false;
    await tester.pump();
    expect(s.checkPace, CheckPace.normal);
    expect(s.autoCheck, isFalse);
    expect((await s.repo.loadProfile()).settings[SettingKeys.checkPace], 'normal');
    expect((vms.practice as PracticeController).detector.pace, CheckPace.normal);
  });
}
