// Finding a learner's level (find-your-level): what counts as evidence,
// letters presumed known and confirmed in words, reviews inside words.
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);
  final letters = [for (var i = 0; i < 24; i++) item('l$i', 'cyrl', order: i, group: 'g${i ~/ 6}')];
  LearningItem word(String id, List<int> of) => LearningItem(
      id: 'word.$id', script: 'cyrl', strokeCount: 2 * of.length, order: 100 * of.length, text: id, components: [for (final i in of) 'l$i']);
  final words = [word('ab', [0, 1]), word('abcde', [0, 1, 2, 3, 4]), word('fgh', [5, 6, 7]), word('ghij', [6, 7, 8, 9])];

  SessionPlanner planner(Clock clock,
          {Map<String, ItemState> states = const {},
          ScriptProficiency? prof,
          PacingConfig config = const PacingConfig(),
          LearnerProfile profile = LearnerProfile.adult,
          PracticeFocus focus = PracticeFocus.everything,
          List<LearningItem>? of}) =>
      SessionPlanner(
        config: config,
        itemsByScript: {'cyrl': letters},
        wordsByScript: {'cyrl': of ?? words},
        states: states,
        proficiency: {'cyrl': ?prof},
        targets: const ['cyrl'],
        baseline: baseline,
        profile: profile,
        now: clock.now,
        sessionId: 'today',
        scheduler: testScheduler(),
        focus: focus,
      );

  ItemState answer(SessionPlanner p, Clock clock, Card c, bool ok, {List<bool>? each, bool skipped = false}) {
    clock.advance(const Duration(seconds: 20));
    return p.recordOutcome(AttemptOutcome(
      itemId: c.itemId, script: c.script, level: c.assistance, legible: ok, shapeScore: ok ? 0.9 : 0.3,
      duration: const Duration(milliseconds: 1500), at: clock.t, letters: each, skipped: skipped));
  }

  final placed = ScriptProficiency(script: 'cyrl', theta: 0, placedAt: start, placedLevel: 1);

  test('a new script asks one letter; "I don\'t know" costs one card and nothing else', () {
    final clock = Clock(start);
    final p = planner(clock);
    final first = p.next()!;
    expect((first.purpose, first.assistance), (CardPurpose.placement, Assistance.recall));
    answer(p, clock, first, false, skipped: true);
    expect(p.isPlacing('cyrl'), isFalse, reason: 'not asked twice');
    expect(p.proficiency['cyrl']!.placedLevel, -1);
    final next = p.next()!;
    expect((next.itemId, next.assistance), (first.itemId, Assistance.trace));
    expect(p.sessionAccuracy, 1);
    expect(p.zpdZone, ZpdZone.optimal);
  });

  test('a child, and a script already begun, are not asked', () {
    expect(planner(Clock(start), profile: LearnerProfile.child).next()!.assistance, isNot(Assistance.recall));
    final begun = {'l0': acquiredState('l0', start.subtract(const Duration(hours: 1)))};
    expect(planner(Clock(start), states: begun).isPlacing('cyrl'), isFalse);
  });

  test('"I don\'t know" never closes the door for new letters', () {
    var st = const ItemState(key: 'l0', progress: MasteryProgress(level: Assistance.recall));
    st = st.record(rec(Assistance.recall, start, legible: false), scheduler: testScheduler());
    expect(recentRecallAccuracy([st], window: 20, minRecalls: 1), isNull);
  });

  test('a word says nothing about letters not learned yet', () {
    var p = ScriptProficiency.fromReport('cyrl', SelfReport.never);
    final theta = p.theta;
    for (var i = 0; i < 20; i++) {
      p = p.update(b: 2, score: 1, weight: 1, word: true);
    }
    expect(p.theta, theta);
    expect(p.wordOffset, greaterThan(0));
  });

  test('presumed letters are confirmed in the word that holds most of them, letter by letter', () {
    final clock = Clock(start);
    final p = planner(clock, prof: placed);
    final c = p.next()!;
    expect((c.itemId, c.purpose, c.assistance), ('word.abcde', CardPurpose.placement, Assistance.recall));
    answer(p, clock, c, false, each: [true, true, false, true, true]);
    expect({for (final k in ['l0', 'l1', 'l3', 'l4']) p.states[k]?.state.isAcquiredOrBetter}, {true});
    expect(p.states['l2'], isNull, reason: 'not known, and nothing against it either');
    expect(p.introducedCount, 0);
    expect(p.sessionAccuracy, 1);
    final asked = <String>[];
    for (var i = 0; i < 12 && !asked.contains('l2'); i++) {
      final n = p.next()!;
      asked.add(n.itemId);
      answer(p, clock, n, true);
    }
    expect(asked, contains('l2'), reason: 'asked alone');
    expect(p.states['l2']!.progress.placed, isTrue);
  });

  test('two misses end what is presumed of a group, also in the next session', () {
    final clock = Clock(start);
    final p = planner(clock, prof: placed);
    answer(p, clock, p.next()!, false, each: [true, false, false, true, true]);
    expect(p.proficiency['cyrl']!.dropped, {0});
    final kept = ScriptProficiency.fromJson(p.proficiency['cyrl']!.toJson());
    expect(kept.dropped, {0});
    final next = planner(clock, states: Map.of(p.states), prof: kept);
    final cards = simulate(next, clock, 10);
    expect(cards.where((c) => c.itemId == 'l1' || c.itemId == 'l2').every((c) => c.isNew || c.assistance != Assistance.recall || c.purpose != CardPurpose.placement), isTrue);
    expect(cards.first.itemId, isNot(anyOf('l1', 'l2')));
  });

  test('a word not legible and not judged by letters credits none, and asks them alone', () {
    final clock = Clock(start);
    final p = planner(clock, prof: placed);
    answer(p, clock, p.next()!, false);
    expect(p.states.keys.where((k) => !k.startsWith('word.')), isEmpty);
    expect(p.proficiency['cyrl']!.dropped, isEmpty);
  });

  test('a record from before has nothing presumed', () {
    final old = {for (final l in letters.take(12)) l.stateKey: ItemState.placed(l.stateKey, start, score: 1, scheduler: testScheduler())};
    final p = planner(Clock(start), states: old, prof: ScriptProficiency.fromJson(placed.toJson()));
    expect(p.next()!.purpose, isNot(CardPurpose.placement));
  });

  test('"I know this" twice in a row, and it is true: the letters above are asked', () {
    final clock = Clock(start);
    final p = planner(clock, config: const PacingConfig(asksNewScripts: false));
    for (var i = 0; i < 2; i++) {
      p.next();
      answer(p, clock, p.claimKnown(), true);
    }
    expect(p.isPlacing('cyrl'), isTrue);
  });

  test('due letters are reviewed in a word; one missed there is asked alone and only then counts', () {
    final due = start.subtract(const Duration(hours: 1));
    final states = {for (var i = 0; i < 5; i++) 'l$i': dueIn(acquiredState('l$i', start.subtract(const Duration(days: 4))), due)};
    final clock = Clock(start);
    final p = planner(clock, states: states);
    final c = p.next()!;
    expect((c.itemId, c.assistance), ('word.abcde', Assistance.recall));
    answer(p, clock, c, false, each: [true, true, false, true, true]);
    expect(p.states['l0']!.due!.isAfter(clock.t), isTrue);
    expect('${p.states['l2']!.toJson()}', '${states['l2']!.toJson()}', reason: 'nothing recorded');
    final cards = simulate(p, clock, 4);
    expect(cards.where((c) => !c.isWord && c.isReview).map((c) => c.itemId), ['l2']);
    // In "letters" they come one by one.
    final c2 = Clock(start);
    final alone = simulate(planner(c2, states: states, focus: const PracticeFocus(mode: PracticeMode.letters)), c2, 5);
    expect(alone.every((c) => !c.isWord), isTrue);
  });

  test('one letter that will not come does not hold up the others; for a child it does', () {
    for (final profile in [LearnerProfile.adult, LearnerProfile.child]) {
      final clock = Clock(start);
      final p = planner(clock, prof: placed.copyWith(placedLevel: -1), profile: profile, of: [], config: const PacingConfig(silentProbeAfter: 1000));
      // The first letter is never written from memory.
      String? stuck;
      final fresh = <String>{};
      for (var i = 0; i < 45; i++) {
        final c = p.next();
        if (c == null) break;
        stuck ??= c.itemId;
        if (c.isNew) fresh.add(c.itemId);
        answer(p, clock, c, c.itemId != stuck || c.assistance != Assistance.recall);
      }
      expect(fresh.length, profile == LearnerProfile.adult ? greaterThanOrEqualTo(8) : lessThanOrEqualTo(4), reason: '$profile $fresh');
    }
  });

  test('a session that was only long can go on', () {
    final clock = Clock(start);
    final p = planner(clock, config: const PacingConfig(maxSessionCards: 6));
    simulate(p, clock, 10);
    expect((p.isFinished, p.endedAtLimit), (true, true));
  });
}
