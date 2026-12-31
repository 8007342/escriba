// The accelerated path (openspec change language-pairs-and-latin, D6):
// accuracy opens the door, speed sets how wide.
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const long = PacingConfig(asksNewScripts: false, silentProbeAfter: 1000, maxSessionCards: 600);

/// Letters of one script in groups of [perGroup].
List<LearningItem> letters(int n, {int perGroup = 6}) =>
    [for (var i = 0; i < n; i++) item('l$i', 'cyrl', order: i, group: 'g${i ~/ perGroup}')];

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);
  late Clock clock;
  setUp(() => clock = Clock(start));

  SessionPlanner planner(List<LearningItem> items,
          {LearnerProfile profile = LearnerProfile.adult,
          Map<String, ItemState> states = const {},
          Map<String, ScriptProficiency> proficiency = const {},
          List<LearningItem> words = const [],
          PacingConfig config = long}) =>
      SessionPlanner(
        itemsByScript: {'cyrl': items},
        wordsByScript: {'cyrl': words},
        states: states,
        proficiency: proficiency,
        targets: const ['cyrl'],
        baseline: baseline,
        config: config,
        profile: profile,
        now: clock.now,
        sessionId: 'today',
        scheduler: testScheduler(),
      );

  /// Answers [c] at [ratio] times the expected time.
  ItemState answer(SessionPlanner p, Card c, List<LearningItem> items,
      {bool legible = true, double ratio = 1.0, double shape = 0.95}) {
    clock.advance(const Duration(seconds: 20));
    final i = items.firstWhere((i) => i.id == c.itemId);
    final expected = expectedTime(i, baseline, long.noveltyFactor(p.masteredCount('cyrl')));
    return p.recordOutcome(AttemptOutcome(
      itemId: c.itemId,
      script: c.script,
      level: c.assistance,
      legible: legible,
      shapeScore: shape,
      duration: expected * ratio,
      at: clock.t,
    ));
  }

  group('batches', () {
    /// The largest batch and session limit reached at [ratio].
    (List<int>, int) run(double ratio, {LearnerProfile profile = LearnerProfile.adult}) {
      final items = letters(60);
      final p = planner(items, profile: profile);
      final sizes = [p.batchSize];
      for (var i = 0; i < 500; i++) {
        final c = p.next();
        if (c == null) break;
        if (p.batchSize != sizes.last) sizes.add(p.batchSize);
        // Below the shape of a rung skip: the whole ladder is written.
        answer(p, c, items, ratio: ratio, shape: 0.88);
      }
      return (sizes, p.sessionNewItems);
    }

    test('clean and quick: from 5 to 7 in two batches, 28 new items by then', () {
      final items = letters(60);
      final p = planner(items);
      final sizes = [p.batchSize];
      var limitAtSeven = 0;
      for (var i = 0; i < 500 && limitAtSeven == 0; i++) {
        final c = p.next()!;
        if (p.batchSize != sizes.last) sizes.add(p.batchSize);
        if (p.batchSize == 7) limitAtSeven = p.sessionNewItems;
        answer(p, c, items, ratio: 1.1, shape: 0.88);
      }
      expect(sizes, [5, 6, 7]);
      expect(limitAtSeven, 28);
    });

    test('never past 8', () => expect(run(1.1).$1.last, lessThanOrEqualTo(8)));

    test('accurate but slow: 6 at most, 24 new items', () {
      final (sizes, limit) = run(1.6);
      expect(sizes, [5, 6]);
      expect(limit, 24);
    });

    test('children: as before', () {
      final (sizes, limit) = run(1.0, profile: LearnerProfile.child);
      expect(sizes.last, lessThanOrEqualTo(3));
      expect(limit, 4);
    });
  });

  group('cruising', () {
    /// A learner with five acquired letters whose last recalls were quick
    /// ([ratio]), and the cards the next new letter then takes.
    List<Card> cardsForNewLetter({required double ratio, LearnerProfile profile = LearnerProfile.adult}) {
      final items = letters(20);
      final p = planner(items, profile: profile, states: {
        for (final i in items.take(8)) i.stateKey: acquiredState(i.stateKey, start.subtract(const Duration(days: 30))),
      }, proficiency: {
        // Told "never": no letter is probed first here.
        'cyrl': const ScriptProficiency(script: 'cyrl', theta: -6, selfReport: SelfReport.never),
      });
      String? fresh;
      final cards = <Card>[];
      for (var i = 0; i < 120; i++) {
        final c = p.next()!;
        fresh ??= c.isNew ? c.itemId : null;
        if (c.isNew && fresh == c.itemId) expect(c.assistance, Assistance.trace);
        final st = answer(p, c, items, ratio: ratio);
        if (c.itemId == fresh) {
          cards.add(c);
          if (st.state.isAcquiredOrBetter) return cards;
        }
      }
      fail('not acquired: $cards');
    }

    test('a new letter is acquired in 3 cards: trace, recall, recall', () {
      expect([for (final c in cardsForNewLetter(ratio: 0.9)) c.assistance],
          [Assistance.trace, Assistance.recall, Assistance.recall]);
    });

    test('not cruising: from the trace to memory too', () {
      expect([for (final c in cardsForNewLetter(ratio: 1.15)) c.assistance],
          [Assistance.trace, Assistance.recall, Assistance.recall]);
    });

    test('someone who misses often takes every rung', () {
      final items = letters(20);
      // Three of the last five recalls were right.
      ItemState shaky(String key) {
        var t = start.subtract(const Duration(days: 1));
        return applyAll(acquiredState(key, start.subtract(const Duration(days: 30))), [
          for (final ok in [true, false, true, false, true])
            rec(Assistance.recall, t = t.add(const Duration(minutes: 1)), legible: ok, session: 'y'),
        ]);
      }

      final sure = planner(items, states: {for (final i in items.take(6)) i.stateKey: acquiredState(i.stateKey, start.subtract(const Duration(days: 30)))});
      final unsure = planner(items, states: {for (final i in items.take(6)) i.stateKey: shaky(i.stateKey)});
      Assistance after(SessionPlanner p) {
        final i = items[10];
        return p.recordOutcome(AttemptOutcome(
          itemId: i.id, script: 'cyrl', level: Assistance.trace, legible: true, shapeScore: 0.8,
          duration: expectedTime(i, baseline, 1.5) * 1.1, at: start,
        )).progress.level;
      }

      expect(after(sure), Assistance.recall);
      expect(after(unsure), isNot(Assistance.recall));
    });

    test('a child keeps three recalls', () {
      final levels = [for (final c in cardsForNewLetter(ratio: 0.9, profile: LearnerProfile.child)) c.assistance];
      expect(levels.where((l) => l == Assistance.recall), hasLength(3));
    });

    test('one card in four is a word while letters are left, half without that cap', () {
      double share(PacingConfig config) {
        final items = letters(40);
        final words = [
          for (var i = 0; i < 40; i++)
            LearningItem(
              id: 'w$i', script: 'cyrl', strokeCount: 4, order: 1000 + i, text: 'w$i',
              components: ['l${i % 6}', 'l${(i + 1 + i ~/ 6) % 6}'],
            ),
        ];
        final p = planner(items, words: words, config: config, states: {
          for (final i in items.take(6)) i.stateKey: acquiredState(i.stateKey, start.subtract(const Duration(days: 30))),
        }, proficiency: {
          'cyrl': const ScriptProficiency(script: 'cyrl', theta: -6, selfReport: SelfReport.never),
        });
        final all = [...items, ...words];
        final cards = <Card>[];
        for (var i = 0; i < 36; i++) {
          final c = p.next()!;
          cards.add(c);
          answer(p, c, all, ratio: 0.9);
        }
        return cards.skip(6).where((c) => c.isWord).length / 30;
      }

      // Without the share a proficient word writer gets anyway.
      final cruising = share(const PacingConfig(asksNewScripts: false, silentProbeAfter: 1000, maxSessionCards: 600, wordShareProficient: 0.25, wordShareMeeting: 1));
      final ordinary =
          share(const PacingConfig(asksNewScripts: false, silentProbeAfter: 1000, maxSessionCards: 600, wordShareProficient: 0.25, wordShareCruising: 0, wordShareMeeting: 1));
      expect(ordinary, lessThan(cruising));
      expect(cruising, inInclusiveRange(0.4, 0.6));
      expect(share(const PacingConfig(asksNewScripts: false, silentProbeAfter: 1000, maxSessionCards: 600)), inInclusiveRange(0.15, 0.28), reason: 'letters are left to meet');
    });

    test('speed never replaces days: a perfect day acquires, it does not master', () {
      final items = letters(4);
      final p = planner(items);
      for (var i = 0; i < 80; i++) {
        final c = p.next();
        if (c == null) break;
        answer(p, c, items, ratio: 0.5, shape: 1);
      }
      expect(p.states.values.map((s) => s.state).toSet(), {MasteryState.acquired});
    });
  });

  test('two groups placed in a row: the next group is probed whole', () {
    final items = letters(24);
    SessionPlanner at(int level) => planner(items, states: {
          for (final i in items.take(6 * (level + 1)))
            i.stateKey: ItemState.placed(i.stateKey, start, score: 1, scheduler: testScheduler()),
        }, proficiency: {
          'cyrl': ScriptProficiency(script: 'cyrl', theta: -6, placedAt: start, placedLevel: level),
        });
    // Groups 0 and 1 placed: group 2 starts as probes.
    final p = at(1);
    final fresh = <Card>[];
    for (var i = 0; i < 40 && fresh.length < 6; i++) {
      final c = p.next()!;
      if (c.isNew) fresh.add(c);
      answer(p, c, items, ratio: 1.15, shape: 0.85);
    }
    expect([for (final c in fresh) c.itemId], [for (var i = 12; i < 18; i++) 'l$i']);
    expect({for (final c in fresh) c.purpose}, {CardPurpose.probeFirst});
  });

  test('two groups tested out in a row: the next group is probed whole', () {
    final items = letters(18);
    final p = planner(items, proficiency: {
      'cyrl': const ScriptProficiency(script: 'cyrl', theta: -30, selfReport: SelfReport.never),
    });
    // The first two groups written from memory, quickly and well.
    for (final i in items.take(12)) {
      answer(p, Card(itemId: i.id, script: 'cyrl', assistance: Assistance.recall, isNew: false, isReview: false), items);
    }
    final third = <Card>[];
    for (var i = 0; i < 300 && third.length < 4; i++) {
      final c = p.next();
      if (c == null) break;
      if (c.isNew && int.parse(c.itemId.substring(1)) >= 12) third.add(c);
      answer(p, c, items, ratio: 1.15);
    }
    expect(third, isNotEmpty);
    expect({for (final c in third) c.purpose}, {CardPurpose.probeFirst});
  });

  group('the learner can skip', () {
    test('"I know this", and it is true: placed, reviewed within 2 days', () {
      final items = letters(12);
      final p = planner(items);
      final c = p.next()!;
      expect(p.canSkip(c), isTrue);
      final claim = p.claimKnown();
      expect((claim.itemId, claim.assistance, claim.purpose), (c.itemId, Assistance.recall, CardPurpose.claim));
      final st = answer(p, claim, items);
      expect(st.state, MasteryState.acquired);
      expect(st.progress.placed, isTrue);
      expect(st.due!.difference(clock.t), lessThanOrEqualTo(const Duration(days: 2)));
      expect(p.canSkip(claim), isFalse);
    });

    test('"I know this", and it is not: the ordinary ladder, nothing else', () {
      final items = letters(12);
      final p = planner(items);
      final c = p.next()!;
      final before = p.proficiency['cyrl']!.theta;
      final st = answer(p, p.claimKnown(), items, legible: false);
      expect(st.level, Assistance.trace);
      expect(st.progress.attempts, 0);
      expect(p.sessionAccuracy, 1);
      expect(p.proficiency['cyrl']!.theta, before);
      expect(p.isSetAside(c.itemId), isFalse);
      // It comes back on its ladder.
      var back = false;
      for (var i = 0; i < 8 && !back; i++) {
        final n = p.next()!;
        back = n.itemId == c.itemId && n.assistance == Assistance.trace;
        answer(p, n, items);
      }
      expect(back, isTrue);
    });

    test('"not now": gone for the session, untouched', () {
      final items = letters(12);
      final p = planner(items);
      final first = p.next()!;
      answer(p, first, items, ratio: 1.15, shape: .8);
      Card c;
      do {
        c = p.next()!;
        if (c.itemId != first.itemId) answer(p, c, items, ratio: 1.15, shape: .8);
      } while (c.itemId != first.itemId);
      final before = p.states[first.itemId]!.toJson();
      p.notNow();
      for (var i = 0; i < 200; i++) {
        final n = p.next();
        if (n == null) break;
        expect(n.itemId, isNot(first.itemId));
        answer(p, n, items);
      }
      expect(p.states[first.itemId]!.toJson(), before);
      expect(p.sessionAccuracy, 1);
    });

    test('a new letter put off gives its place back', () {
      final items = letters(40);
      final p = planner(items);
      for (var i = 0; i < 10; i++) {
        p.next();
        p.notNow();
      }
      expect(p.introducedCount, 0);
      expect(p.states, isEmpty);
      expect(p.next()!.itemId, 'l10');
    });

    test('an acquired item has no skip', () {
      final items = letters(3);
      final p = planner(items, states: {
        for (final i in items) i.stateKey: acquiredState(i.stateKey, start.subtract(const Duration(days: 30))),
      });
      expect(p.canSkip(p.next()!), isFalse);
    });
  });
}
