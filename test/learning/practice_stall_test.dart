// Repro of the field report "once I passed all the exercises for the first
// few letters the Practice tab stopped" (docs/research/placement-and-
// progression.md §1). These tests state the WANTED behaviour (a practice
// queue that never runs dry while unpractised content remains) and fail on
// the current SessionPlanner, so they are skipped until the never-empty
// queue lands. Run them with `flutter test --run-skipped
// test/learning/practice_stall_test.dart` to see the stall.
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const _skip = 'repro of the practice stall; fails until the never-empty queue lands';

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);
  // One script, 30 letters in 5 teaching groups of 6.
  final items = {
    'cyrl': [
      for (var i = 0; i < 30; i++) item('cyrl-$i', 'cyrl', order: i, group: 'g${i ~/ 6}')
    ],
  };

  SessionPlanner planner(Clock clock, Map<String, ItemState> states, String id) => SessionPlanner(
        itemsByScript: items,
        states: states,
        targets: const ['cyrl'],
        baseline: baseline,
        now: clock.now,
        sessionId: id,
        scheduler: testScheduler(),
      );

  test('a perfect learner is not left without cards after four letters', () {
    final clock = Clock(start);
    final p = planner(clock, const {}, 's1');
    final cards = simulate(p, clock, 200);
    // Today: 4 letters × 10 rungs = 40 cards, then next() == null although
    // 26 letters were never shown and the 80-card cap was not reached.
    expect(p.introducedCount, 4);
    expect(cards.length, lessThan(PacingConfig().maxSessionCards));
    expect(p.isFinished, isFalse, reason: 'practice should continue: 26 letters left, nothing failing');
  }, skip: _skip);

  test('one shaky first recall per letter locks new letters until reviews fall due', () {
    final clock = Clock(start);
    final p1 = planner(clock, const {}, 's1');
    final firstRecall = <String>{};
    simulate(p1, clock, 200, legible: (c, _) => c.assistance != Assistance.recall || !firstRecall.add(c.itemId));
    // 4 letters acquired, 4 of 16 recalls illegible: recent recall
    // accuracy 75% < 85% gate.
    expect(recentRecallAccuracy(p1.states.values), lessThan(0.85));

    // Open Practice again an hour later (a fresh planner, as a reload does).
    clock.advance(const Duration(hours: 1));
    final p2 = planner(clock, p1.states, 's2');
    expect(p2.next(), isNotNull, reason: 'practice should offer something: 26 letters left');
  }, skip: _skip);
}
