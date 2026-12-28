import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/fluency_strip.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadUiFonts;

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  group('Kinematic fluency telemetry & fluent promotion (7.2)', () {
    test('computeKinematics distinguishes smooth ballistic strokes from choppy jagged tracing', () {
      // Smooth ballistic stroke: uniform velocity curve, no direction reversals.
      final smooth = [
        GradingStroke([
          for (var i = 0; i < 12; i++) GPoint(20 + i * 12.0, 100 + i * 1.5, tMicros: i * 15000),
        ]),
      ];
      final smoothKin = computeKinematics(smooth, initiationLatencyMs: 320);
      expect(smoothKin.initiationLatencyMs, 320);
      expect(smoothKin.smoothness, greaterThanOrEqualTo(0.75));

      // Choppy jagged multi-pause tracing: zigzag direction reversals & erratic speeds.
      final choppy = [
        GradingStroke([
          for (var i = 0; i < 20; i++)
            GPoint(
              20 + i * 6.0 + (i.isEven ? 8.0 : -8.0),
              100 + (i.isEven ? 14.0 : -14.0),
              tMicros: i * (i % 3 == 0 ? 90000 : 12000),
            ),
        ]),
      ];
      final choppyKin = computeKinematics(choppy, initiationLatencyMs: 1400);
      expect(choppyKin.smoothness, lessThan(0.55));
    });

    test('slow choppy recalls stay mastered; smooth recalls promote to fluent', () {
      const cfg = learning.PacingConfig();
      var p = learning.MasteryProgress(
        state: learning.MasteryState.mastered,
        level: learning.Assistance.recall,
        acquiredAt: DateTime.utc(2026, 1, 1),
        masteredAt: DateTime.utc(2026, 1, 10),
      );
      final day = DateTime.utc(2026, 2, 1);

      // 3 fast-enough recalls with choppy smoothness (0.40) -> stays mastered!
      for (var i = 0; i < 3; i++) {
        p = learning.stepMastery(
          p,
          learning.AttemptRecord(
            level: learning.Assistance.recall,
            legible: true,
            shapeScore: 0.90,
            duration: const Duration(milliseconds: 900),
            at: day.add(Duration(days: i)),
            sessionId: 's$i',
            expected: const Duration(milliseconds: 1000),
            intervalDays: 25.0,
            smoothness: 0.40,
          ),
          config: cfg,
        );
      }
      expect(p.state, learning.MasteryState.mastered, reason: 'choppy strokes must not earn fluent');

      // 3 smooth ballistic recalls (0.85) -> promotes to fluent!
      for (var i = 3; i < 6; i++) {
        p = learning.stepMastery(
          p,
          learning.AttemptRecord(
            level: learning.Assistance.recall,
            legible: true,
            shapeScore: 0.92,
            duration: const Duration(milliseconds: 900),
            at: day.add(Duration(days: i)),
            sessionId: 's$i',
            expected: const Duration(milliseconds: 1000),
            intervalDays: 25.0,
            smoothness: 0.85,
          ),
          config: cfg,
        );
      }
      expect(p.state, learning.MasteryState.fluent);
    });
  });

  group('85% ZPD adaptive controller, group test-out & 3-rep burst drills (7.3)', () {
    test('rolling 10-card ZPD switches between accelerate (>92% fast) and support (<78%)', () {
      final now = DateTime.utc(2026, 6, 1);
      final items = [
        for (var i = 0; i < 10; i++)
          learning.LearningItem(id: 'cyrl.i$i', script: 'cyrl', strokeCount: 2, order: i + 1, teachingGroup: 'g1'),
      ];
      final planner = learning.SessionPlanner(
        config: const learning.PacingConfig(asksNewScripts: false, silentProbeAfter: 1000),
        itemsByScript: {'cyrl': items},
        states: const {},
        targets: const ['cyrl'],
        baseline: const learning.Baseline(lettersPerMinute: 40, secondsPerStroke: 0.5),
        now: () => now,
      );
      expect(planner.zpdZone, learning.ZpdZone.optimal);

      // 7 consecutive fast legible recalls -> ZPD accelerate!
      for (var i = 0; i < 7; i++) {
        planner.recordOutcome(learning.AttemptOutcome(
          itemId: items[i].id,
          script: 'cyrl',
          level: learning.Assistance.recall,
          legible: true,
          shapeScore: 0.95,
          duration: const Duration(milliseconds: 700),
          at: now.add(Duration(seconds: i * 10)),
        ));
      }
      expect(planner.zpdZone, learning.ZpdZone.accelerate);
      expect(planner.effectiveRungSkip, greaterThan(planner.config.rungSkip(planner.profile)));

      // Follow with 4 misses -> ZPD support!
      for (var i = 0; i < 4; i++) {
        planner.recordOutcome(learning.AttemptOutcome(
          itemId: items[i].id,
          script: 'cyrl',
          level: learning.Assistance.recall,
          legible: false,
          shapeScore: 0.30,
          duration: const Duration(milliseconds: 2200),
          at: now.add(Duration(seconds: 100 + i * 10)),
        ));
      }
      expect(planner.zpdZone, learning.ZpdZone.support);
    });

    test('4 of 5 strong group recalls triggers group test-out probes for remaining items', () {
      final now = DateTime.utc(2026, 6, 1);
      final items = [
        for (var i = 0; i < 7; i++)
          learning.LearningItem(id: 'cyrl.g$i', script: 'cyrl', strokeCount: 2, order: i + 1, teachingGroup: 'g1'),
      ];
      final planner = learning.SessionPlanner(
        config: const learning.PacingConfig(asksNewScripts: false, silentProbeAfter: 1000),
        itemsByScript: {'cyrl': items},
        states: const {},
        targets: const ['cyrl'],
        baseline: const learning.Baseline(lettersPerMinute: 40, secondsPerStroke: 0.5),
        now: () => now,
      );
      for (var i = 0; i < 5; i++) {
        planner.recordOutcome(learning.AttemptOutcome(
          itemId: items[i].id,
          script: 'cyrl',
          level: learning.Assistance.recall,
          legible: true,
          shapeScore: i == 2 ? 0.80 : 0.95,
          duration: const Duration(milliseconds: 850),
          at: now.add(Duration(seconds: i * 5)),
        ));
      }
      final probe = planner.next();
      expect(probe, isNotNull);
      expect(probe!.purpose, learning.CardPurpose.probeFirst);
      expect(probe.assistance, learning.Assistance.recall);
    });

    test('accurate-but-slow acquired item triggers 3-rep burst speed drill', () {
      final now = DateTime.utc(2026, 6, 1);
      final scheduler = learning.ReviewScheduler();
      const slowItem = learning.LearningItem(id: 'cyrl.zhe', script: 'cyrl', strokeCount: 5, order: 1);
      final st = learning.ItemState(
        key: slowItem.stateKey,
        progress: const learning.MasteryProgress(
          state: learning.MasteryState.acquired,
          level: learning.Assistance.recall,
          lastRecallRatios: [2.1, 2.3, 2.5],
        ),
        card: scheduler.newCard(slowItem.stateKey, now.add(const Duration(days: 5))),
      );
      final planner = learning.SessionPlanner(
        config: const learning.PacingConfig(asksNewScripts: false, silentProbeAfter: 1000),
        itemsByScript: {'cyrl': [slowItem]},
        states: {slowItem.stateKey: st},
        targets: const ['cyrl'],
        baseline: const learning.Baseline(lettersPerMinute: 40, secondsPerStroke: 0.5),
        now: () => now,
      );
      final burst = planner.next();
      expect(burst, isNotNull);
      expect(burst!.purpose, learning.CardPurpose.burst);
      expect(burst.stripCount, 3);
    });
  });

  group('Continuous ruled-line fluency strips (7.1)', () {
    test('stripCellIndexForX respects LTR and RTL axes', () {
      expect(
        stripCellIndexForX(x: 15, stripLeft: 0, stripWidth: 300, cellCount: 3, direction: TextDirection.ltr),
        0,
      );
      expect(
        stripCellIndexForX(x: 250, stripLeft: 0, stripWidth: 300, cellCount: 3, direction: TextDirection.ltr),
        2,
      );
      expect(
        stripCellIndexForX(x: 15, stripLeft: 0, stripWidth: 300, cellCount: 3, direction: TextDirection.rtl),
        2,
      );
      expect(
        stripCellIndexForX(x: 250, stripLeft: 0, stripWidth: 300, cellCount: 3, direction: TextDirection.rtl),
        0,
      );
    });

    testWidgets('FluencyStripRow renders inline marks per cell and compact batch summary at line end', (tester) async {
      final s = await testServices(
        grader: FakeGrader(),
        profile: calibratedProfile(targets: ['cyrl']),
      );
      final vms = await pumpReal(tester, const Size(1280, 800), s);
      final pc = vms.practice as PracticeController;
      pc.setAutoAdvance(false);

      pc.presentFluencyStrip('cyrl', const ['ж', 'ж', 'ж'], title: 'write 3× smoothly');
      await tester.pump();
      expect(find.byKey(const Key('fluency-strip')), findsOneWidget);
      expect(find.byKey(const Key('strip-cell-0')), findsOneWidget);
      expect(find.byKey(const Key('strip-cell-2')), findsOneWidget);
      expect(find.byKey(const Key('strip-batch-summary')), findsNothing);

      pc.commitStripCell(passed: true);
      await tester.pump();
      expect(find.byKey(const Key('strip-mark-0')), findsOneWidget);

      pc.commitStripCell(passed: true);
      await tester.pump();
      pc.commitStripCell(passed: true);
      await tester.pump();
      expect(find.byKey(const Key('strip-batch-summary')), findsOneWidget);
      expect(find.text('3 / 3 smooth!'), findsOneWidget);
    });
  });
}
