import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// The fields added beside an item's mastery: records from before them load,
/// and no step of practice loses them.
void main() {
  final at = DateTime.utc(2026, 12, 31);
  AttemptRecord attempt({bool hinted = false}) => AttemptRecord(
    level: Assistance.recall,
    legible: true,
    shapeScore: 0.9,
    duration: const Duration(seconds: 1),
    at: at,
    sessionId: 's',
    expected: const Duration(seconds: 1),
    hinted: hinted,
  );
  const remembered = ItemState(key: 'k', fullShown: 2, met: true, bestBeauty: 0.8);
  void same(ItemState st) => expect((st.fullShown, st.met, st.bestBeauty), (2, true, 0.8));

  test('a record stored before the fields existed loads, and is stored as it was', () {
    final old = {
      'v': 2,
      'key': 'cyrl.b',
      'progress': MasteryProgress.initial.toJson(),
      'recent': [attempt().toJson()],
    };
    expect((old['recent']! as List).single, isNot(contains('hinted')));
    final st = ItemState.fromJson(old);
    expect((st.fullShown, st.met, st.bestBeauty, st.recent.single.hinted), (0, false, null, false));
    expect(st.toJson(), old);
  });

  test('the fields survive storage and every change of the state', () {
    same(ItemState.fromJson(remembered.toJson()));
    final scheduler = ReviewScheduler();
    same(remembered.record(attempt(), scheduler: scheduler));
    same(remembered.withProgress(const MasteryProgress(state: MasteryState.mastered)));
    same(remembered.withFacetReview('form', attempt(), scheduler));
    same(ItemState.placed('k', at, score: 1, scheduler: scheduler).following(remembered));
    expect(AttemptRecord.fromJson(attempt(hinted: true).withGate(true).withInterval(1).toJson()).hinted, isTrue);
  });

  test('the planner keeps them, and stores an amended state', () {
    final a = item('cyrl.a', 'cyrl'), key = a.stateKey;
    final p = SessionPlanner(
      itemsByScript: {'cyrl': [a]},
      states: {key: ItemState(key: key, fullShown: 1)},
      targets: ['cyrl'],
      baseline: baseline,
      now: () => at,
    );
    p.takeChanged();
    p.amend(key, (st) => st.copyWith(fullShown: 1));
    p.amend('nobody', (st) => st.copyWith(fullShown: 3));
    expect(p.takeChanged(), isEmpty);
    p.amend(key, (st) => st.copyWith(bestBeauty: 0.9));
    expect(p.takeChanged(), {key});
    expect(p.states[key]!.fullShown, 1);
  });
}
