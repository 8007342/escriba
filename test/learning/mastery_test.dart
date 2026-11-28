import 'dart:convert';

import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final day1 = DateTime(2026, 3, 1, 9);
  DateTime onDay(int d, [int hour = 18]) =>
      DateTime(2026, 3, d, hour);

  group('Mastery states', () {
    test('Scenario: progress view distinguishes seen from mastered', () {
      final seen = replayMastery([rec(Assistance.demo, day1)]);
      expect(seen.state, MasteryState.learning);
      expect(MasteryProgress.initial.state, MasteryState.newItem);
      expect(seen.state.isAcquiredOrBetter, isFalse);
      expect(MasteryState.values.map((s) => s.jsonName),
          ['new', 'learning', 'acquired', 'mastered', 'fluent']);
    });
  });

  group('Assistance ladder', () {
    test('demo → trace', () {
      expect(replayMastery([rec(Assistance.demo, day1)]).level, Assistance.trace);
    });

    test('Scenario: fading support — two legible traces → copy', () {
      final p = replayMastery([
        rec(Assistance.demo, day1),
        rec(Assistance.trace, day1),
        rec(Assistance.trace, day1),
      ]);
      expect(p.level, Assistance.copy);
    });

    test('illegible traces do not advance', () {
      final p = replayMastery([
        rec(Assistance.demo, day1),
        rec(Assistance.trace, day1),
        rec(Assistance.trace, day1, legible: false),
      ]);
      expect(p.level, Assistance.trace);
    });

    test('copy → cover-write-compare → recall', () {
      final r = ladder(day1);
      expect(replayMastery(r.take(5)).level, Assistance.coverWriteCompare);
      expect(replayMastery(r.take(7)).level, Assistance.recall);
    });

    test('a new session before acquisition restarts at trace', () {
      final first = ladder(day1).take(8); // one recall done
      final p = replayMastery(
          [...first, rec(Assistance.recall, onDay(2), session: 's2')]);
      expect(p.state, MasteryState.learning);
      expect(p.level, Assistance.trace);
      expect(p.recalls, 0);
    });
  });

  group('Acquisition', () {
    test('Scenario: acquiring ب with 3 interleaved legible recalls', () {
      final s = applyAll(const ItemState(key: 'arab:beh'), ladder(day1));
      expect(s.state, MasteryState.acquired);
      expect(s.progress.acquiredAt, isNotNull);
      expect(s.card, isNotNull, reason: 'enters spaced repetition');
      expect(s.due!.isAfter(s.progress.acquiredAt!.toUtc()), isTrue,
          reason: 'receives a review due date');
    });

    test('recalls without other items in between do not acquire', () {
      final base = ladder(day1).take(7).toList();
      final t = day1.add(const Duration(minutes: 30));
      final p = replayMastery([
        ...base,
        rec(Assistance.recall, t, gap: 0),
        rec(Assistance.recall, t, gap: 0),
        rec(Assistance.recall, t, gap: 3),
      ]);
      expect(p.state, MasteryState.learning);
      final p2 = stepMastery(p, rec(Assistance.recall, t, gap: 2));
      expect(p2.state, MasteryState.acquired,
          reason: '4 legible recalls, 2 interleaved');
    });
  });

  group('Mastery and fluency', () {
    List<AttemptRecord> acquireOnDay1() => ladder(day1);

    test('Scenario: mastery across days (day 1, 3, 5)', () {
      final p = replayMastery([
        ...acquireOnDay1(),
        rec(Assistance.recall, onDay(1), session: 'a'),
        rec(Assistance.recall, onDay(3), session: 'b'),
      ]);
      expect(p.state, MasteryState.acquired);
      final m = stepMastery(p, rec(Assistance.recall, onDay(5), session: 'c'));
      expect(m.state, MasteryState.mastered);
      expect(m.masteredAt, onDay(5));
    });

    test('last day must be at least 3 days after acquisition', () {
      final p = replayMastery([
        ...acquireOnDay1(),
        rec(Assistance.recall, onDay(2)),
        rec(Assistance.recall, onDay(3)),
      ]);
      expect(p.masteryRun.length, 3);
      expect(p.state, MasteryState.acquired);
      expect(stepMastery(p, rec(Assistance.recall, onDay(4))).state,
          MasteryState.mastered);
    });

    test('low shape score or wrong stroke order do not count', () {
      final p = replayMastery([
        ...acquireOnDay1(),
        rec(Assistance.recall, onDay(3), shape: 0.8),
        rec(Assistance.recall, onDay(5), order: false),
        rec(Assistance.recall, onDay(6)),
      ]);
      expect(p.state, MasteryState.acquired);
    });

    test('median time above 1.5× expected blocks mastery', () {
      final p = replayMastery([
        ...acquireOnDay1(),
        rec(Assistance.recall, onDay(3), ratio: 1.8),
        rec(Assistance.recall, onDay(5), ratio: 2.0),
      ]);
      expect(p.state, MasteryState.acquired);
    });

    test('an illegible recall restarts the day run', () {
      final p = replayMastery([
        ...acquireOnDay1(),
        rec(Assistance.recall, onDay(3)),
        rec(Assistance.recall, onDay(4), legible: false),
        rec(Assistance.recall, onDay(5)),
      ]);
      expect(p.state, MasteryState.acquired);
      expect(p.masteryRun.length, 1);
    });

    MasteryProgress mastered() => replayMastery([
          ...acquireOnDay1(),
          rec(Assistance.recall, onDay(3)),
          rec(Assistance.recall, onDay(5)),
        ]);

    test('fluent: median ≤ 1.2× and interval ≥ 21 days', () {
      expect(mastered().state, MasteryState.mastered);
      final f = stepMastery(mastered(),
          rec(Assistance.recall, onDay(9), ratio: 1.1, intervalDays: 25));
      expect(f.state, MasteryState.fluent);
      final notYet = stepMastery(mastered(),
          rec(Assistance.recall, onDay(9), ratio: 1.1, intervalDays: 10));
      expect(notYet.state, MasteryState.mastered);
      final slow = stepMastery(
          stepMastery(mastered(),
              rec(Assistance.recall, onDay(9), ratio: 1.4, intervalDays: 25)),
          rec(Assistance.recall, onDay(10), ratio: 1.4, intervalDays: 25));
      expect(slow.state, MasteryState.mastered);
    });

    test('a lapse takes a fluent item back to mastered', () {
      final f = stepMastery(mastered(),
          rec(Assistance.recall, onDay(9), ratio: 1.0, intervalDays: 25));
      expect(f.state, MasteryState.fluent);
      expect(stepMastery(f, rec(Assistance.recall, onDay(30), legible: false))
          .state, MasteryState.mastered);
    });
  });

  group('Drop back', () {
    test('Scenario: repeated failure — Ж failed twice → cover-write-compare', () {
      final acquired = replayMastery(ladder(day1));
      final once = stepMastery(
          acquired, rec(Assistance.recall, onDay(4), legible: false));
      expect(once.level, Assistance.recall);
      final twice = stepMastery(
          once, rec(Assistance.recall, onDay(4, 19), legible: false));
      expect(twice.level, Assistance.coverWriteCompare);
      expect(twice.state, MasteryState.acquired, reason: 'state is kept');
      // Two legible cover-write-compares lead back to recall.
      final back = replayMastery([
        rec(Assistance.coverWriteCompare, onDay(4, 20)),
        rec(Assistance.coverWriteCompare, onDay(4, 21)),
      ], from: twice);
      expect(back.level, Assistance.recall);
    });

    test('three failures within 7 days → copy', () {
      final acquired = replayMastery(ladder(day1));
      final p = replayMastery([
        rec(Assistance.recall, onDay(3), legible: false),
        rec(Assistance.recall, onDay(4)),
        rec(Assistance.recall, onDay(6), legible: false),
        rec(Assistance.recall, onDay(7)),
        rec(Assistance.recall, onDay(9), legible: false),
      ], from: acquired);
      expect(p.level, Assistance.copy);
    });

    test('three failures spread over more than 7 days do not drop to copy', () {
      final acquired = replayMastery(ladder(day1));
      final p = replayMastery([
        rec(Assistance.recall, onDay(2), legible: false),
        rec(Assistance.recall, onDay(3)),
        rec(Assistance.recall, onDay(8), legible: false),
        rec(Assistance.recall, onDay(9)),
        rec(Assistance.recall, onDay(12), legible: false),
      ], from: acquired);
      expect(p.level, Assistance.recall);
    });
  });

  group('Serialisation', () {
    test('replay equals incremental steps through JSON', () {
      final history = [
        ...ladder(day1),
        rec(Assistance.recall, onDay(3), legible: false),
        rec(Assistance.recall, onDay(3, 19)),
        rec(Assistance.recall, onDay(5)),
        rec(Assistance.recall, onDay(6)),
      ];
      var p = MasteryProgress.initial;
      for (final r in history) {
        p = MasteryProgress.fromJson(stepMastery(
                MasteryProgress.fromJson(p.toJson()),
                AttemptRecord.fromJson(r.toJson()))
            .toJson());
      }
      expect(p.toJson(), replayMastery(history).toJson());
    });

    test('ItemState JSON round trip', () {
      final s = applyAll(const ItemState(key: 'k'), [
        ...ladder(day1),
        rec(Assistance.recall, onDay(4)),
      ]);
      final back = ItemState.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.toJson(), s.toJson());
      expect(back.recent.length, s.recent.length);
    });
  });
}
