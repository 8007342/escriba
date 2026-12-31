import 'package:escriba/grading/assessment.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Assessment graded(double match, {bool legible = false, double coverage = 0.8, String? confused, Map<String, double> others = const {}, List<String> keys = const []}) =>
    Assessment(
      legible: legible,
      scores: Stage0Scores(shape: match, proportion: 1, position: 1, coverage: coverage, extraInk: 0.1, iou: 0, match: match),
      feedbackKeys: keys,
      confusedWith: confused,
      confusableMatches: others,
    );

void main() {
  test('known, untidy: a near miss of a met letter that is no other letter', () {
    expect(knownUntidy(graded(0.65), met: true), isTrue);
    expect(knownUntidy(graded(0.65), met: false), isFalse, reason: 'never met');
    expect(knownUntidy(graded(0.59), met: true), isFalse);
    expect(knownUntidy(graded(0.72), met: true), isFalse);
    expect(knownUntidy(graded(0.65, coverage: 0.6), met: true), isFalse, reason: 'half a letter');
    expect(knownUntidy(graded(0.65, confused: 'ت'), met: true), isFalse);
    expect(knownUntidy(graded(0.65, others: {'ت': 0.66}), met: true), isFalse, reason: 'another letter fits better');
    expect(knownUntidy(graded(0.65, others: {'ت': 0.40}), met: true), isTrue);
    expect(knownUntidy(graded(0.65, keys: [FeedbackKeys.confusableDots]), met: true), isFalse, reason: 'dots tell letters apart');
    expect(knownUntidy(graded(0.69, legible: true), met: true), isFalse);
  });

  test('neither right nor wrong: no record changes, and it comes back after four cards', () {
    final clock = Clock(DateTime.utc(2026, 4, 1, 9));
    final items = [for (var i = 0; i < 20; i++) item('x-$i', 'xx', order: i, group: 'g${i ~/ 6}')];
    final p = SessionPlanner(
      config: guided,
      itemsByScript: {'xx': items},
      states: {for (final i in items) i.stateKey: acquiredState(i.stateKey, clock.t.subtract(const Duration(days: 30)))},
      targets: const ['xx'],
      baseline: baseline,
      now: clock.now,
      sessionId: 's',
      scheduler: testScheduler(),
    );
    final c = p.next()!;
    final before = p.states[c.itemId]!.toJson().toString();
    p.answeredUntidy();
    expect(p.states[c.itemId]!.toJson().toString(), before);
    expect(p.takeChanged(), isEmpty);
    expect(p.sessionAccuracy, 1.0);
    final next = simulate(p, clock, 14).map((n) => n.itemId).toList();
    expect(next.take(4), isNot(contains(c.itemId)));
    expect(next, contains(c.itemId));
    expect(p.isSetAside(c.itemId), isFalse);
  });
}
