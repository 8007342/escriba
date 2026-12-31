// Practice ahead of a due date leaves the schedule alone (practice-modes
// "Early cards"): writing known letters more often must not push their
// reviews away, and one slip must not cost them their interval.
import 'package:escriba/learning/learning.dart';
import 'package:escriba/learning/scheduling.dart' show cardToJson;
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);
  final items = [for (var i = 0; i < 6; i++) item('a$i', 'arab', order: i)];

  SessionPlanner planner(Clock clock, {Duration due = const Duration(days: 3)}) => SessionPlanner(
    itemsByScript: {'arab': items},
    states: {
      for (final i in items)
        i.stateKey: dueIn(acquiredState(i.stateKey, start.subtract(const Duration(days: 4))), start.add(due)),
    },
    targets: const ['arab'],
    baseline: baseline,
    now: clock.now,
    sessionId: 'today',
    scheduler: testScheduler(),
    focus: const PracticeFocus(mode: PracticeMode.review),
  );

  Map<String, Map<String, dynamic>> cardsOf(SessionPlanner p) => {for (final e in p.states.entries) e.key: cardToJson(e.value.card!)};

  test('a legible early recall changes no schedule, ten a day for days', () {
    final clock = Clock(start);
    final p = planner(clock);
    final before = cardsOf(p);
    for (var day = 0; day < 2; day++) {
      final cards = simulate(p, clock, 10);
      expect(cards, hasLength(10));
      clock.advance(const Duration(days: 1));
    }
    expect(cardsOf(p), before);
    // The practice itself is on record.
    expect(p.states.values.every((s) => s.progress.legibleAttempts > 9), isTrue);
  });

  test('with nothing due, every known letter comes round, not the same few', () {
    for (final paced in [false, true]) {
      final clock = Clock(start);
      final many = [for (var i = 0; i < 32; i++) item('b$i', 'arab', order: i, group: 'g${i ~/ 6}')];
      final p = SessionPlanner(
        itemsByScript: {'arab': many},
        states: {
          for (final i in many)
            i.stateKey: dueIn(acquiredState(i.stateKey, start.subtract(const Duration(days: 4))), start.add(const Duration(days: 3))),
        },
        targets: const ['arab'],
        baseline: baseline,
        now: clock.now,
        scheduler: testScheduler(),
        director: paced ? Director() : null,
        focus: const PracticeFocus(mode: PracticeMode.letters),
      )..startRound(30);
      final cards = simulate(p, clock, 64);
      final counts = <String, int>{};
      for (final c in cards) {
        counts.update(c.itemId, (n) => n + 1, ifAbsent: () => 1);
      }
      expect(cards, hasLength(64));
      expect(counts, hasLength(32), reason: 'paced: $paced $counts');
      expect(counts.values.every((n) => n <= 4), isTrue, reason: 'paced: $paced $counts');
    }
  });

  test('one slip is asked again soon and costs nothing; two count', () {
    for (final second in [true, false]) {
      final clock = Clock(start);
      final p = planner(clock);
      final before = cardsOf(p);
      final first = simulate(p, clock, 1, legible: (_, _) => false).first;
      expect(cardsOf(p), before);
      final next = simulate(p, clock, 4, legible: (c, _) => c.itemId != first.itemId || second);
      final again = next.indexWhere((c) => c.itemId == first.itemId);
      expect(again, inInclusiveRange(2, 3), reason: '$next');
      final st = p.states[first.itemId]!;
      if (second) {
        expect(cardsOf(p), before);
      } else {
        expect(st.due!.isBefore(start.add(const Duration(hours: 1))), isTrue, reason: 'a lapse: back within the session');
        expect({...cardsOf(p)}..remove(first.itemId), {...before}..remove(first.itemId));
      }
    }
  });

  test('a due review is graded as ever', () {
    final clock = Clock(start);
    final p = planner(clock, due: const Duration(hours: -1));
    final st0 = Map.of(p.states);
    final c = p.next()!;
    clock.advance(const Duration(seconds: 20));
    final o = AttemptOutcome(
      itemId: c.itemId,
      script: c.script,
      level: c.assistance,
      legible: true,
      shapeScore: 0.9,
      duration: const Duration(milliseconds: 1500),
      at: clock.t,
    );
    final after = p.recordOutcome(o);
    expect(c.isReview, isTrue);
    expect(cardToJson(after.card!), cardToJson(testScheduler().review(st0[c.itemId]!.card!, after.recent.last)));
  });

  test('a letter that was only credited, not shown to be known, comes back after one miss', () {
    final clock = Clock(start);
    final st = ItemState.placed('a0', start, score: 0.9, scheduler: testScheduler());
    final p = SessionPlanner(
      itemsByScript: {'arab': items},
      states: {'a0': st},
      targets: const ['arab'],
      baseline: baseline,
      now: clock.now,
      sessionId: 'today',
      scheduler: testScheduler(),
      focus: const PracticeFocus(mode: PracticeMode.review),
    );
    simulate(p, clock, 1, legible: (_, _) => false);
    expect(p.states['a0']!.due!.isBefore(start.add(const Duration(hours: 1))), isTrue);
  });
}
