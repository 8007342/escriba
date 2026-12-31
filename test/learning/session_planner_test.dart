import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const eightTargets = ['arab', 'cyrl', 'hira', 'kana', 'hebr', 'deva', 'hans', 'hang'];

Map<String, List<LearningItem>> itemsFor(List<String> scripts, int perScript) =>
    {
      for (final s in scripts)
        s: [
          for (var i = 0; i < perScript; i++)
            item('$s-$i', s, order: i, group: i < 6 ? 'g1' : 'g2')
        ]
    };

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);

  /// States where the first [acquired] items of each script were acquired
  /// 30 days before [start], so they are now due.
  Map<String, ItemState> dueStates(
      Map<String, List<LearningItem>> items, int acquired,
      {Duration ago = const Duration(days: 30)}) {
    final out = <String, ItemState>{};
    for (final list in items.values) {
      for (final i in list.take(acquired)) {
        out[i.stateKey] = acquiredState(i.stateKey, start.subtract(ago));
      }
    }
    return out;
  }

  SessionPlanner planner(Clock clock,
          {required Map<String, List<LearningItem>> items,
          Map<String, ItemState> states = const {},
          List<String>? targets,
          String? pinned,
          LearnerProfile profile = LearnerProfile.adult}) =>
      SessionPlanner(
        config: guided,
        itemsByScript: items,
        states: states,
        targets: targets ?? items.keys.toList(),
        focus: PracticeFocus(scripts: {?pinned}),
        baseline: baseline,
        profile: profile,
        now: clock.now,
        sessionId: 'today',
        scheduler: testScheduler(),
      );

  group('interleaving', () {
    test('Scenario: eight cards with eight targets interleave', () {
      final items = itemsFor(eightTargets, 6);
      final clock = Clock(start);
      final p = planner(clock, items: items, states: dueStates(items, 2));
      final cards = simulate(p, clock, 8);
      expect(cards, hasLength(8));
      expect(maxConsecutiveSameScript(cards), lessThanOrEqualTo(2));
      expect(cards.map((c) => c.script).toSet().length, greaterThan(1));
    });

    test('fresh learner, eight targets, whole session never 3 in a row', () {
      final items = itemsFor(eightTargets, 6);
      final clock = Clock(start);
      final p = planner(clock, items: items);
      final cards = simulate(p, clock, 60);
      expect(cards.length, greaterThan(8));
      expect(maxConsecutiveSameScript(cards), lessThanOrEqualTo(2));
    });

    test('fresh learner, eight targets: one new item per script, all of them rotate', () {
      final items = itemsFor(eightTargets, 6);
      final clock = Clock(start);
      final p = planner(clock, items: items);
      final cards = simulate(p, clock, 80);
      expect(cards.take(8).map((c) => c.script), eightTargets);
      expect(cards.take(8).every((c) => c.isNew), isTrue);
      expect(cards.skip(8).take(8).map((c) => c.script), eightTargets);
      expect(maxConsecutiveSameScript(cards), lessThanOrEqualTo(2));
    });

    test('the opening rotation and later sessions reach every selected script', () {
      final items = itemsFor(eightTargets, 6);
      final clock = Clock(start);
      final p1 = planner(clock, items: items);
      final news = simulate(p1, clock, 80).where((c) => c.isNew).map((c) => c.itemId).toList();
      expect(news.length, greaterThan(4), reason: 'batches chain within the session');
      expect(news.skip(4).take(4).toSet(), {
        'hebr-0',
        'deva-0',
        'hans-0',
        'hang-0',
      }, reason: 'fewest introduced first (0 for hebr/deva/hans/hang), then target order');
      expect(p1.states.keys.map((k) => k.split('-').first).toSet(), eightTargets.toSet(),
          reason: 'one session reaches all eight targets');

      // A later session carries on with the scripts that have the fewest.
      clock.advance(const Duration(hours: 20));
      final p2 = SessionPlanner(
        config: guided,
        itemsByScript: items,
        states: p1.states,
        targets: eightTargets,
        baseline: baseline,
        now: clock.now,
        sessionId: 'tomorrow',
        scheduler: testScheduler(),
      );
      expect(p2.next(), isNotNull);
    });

    test('two scripts and four slots: two new items each, alternating', () {
      final items = itemsFor(['arab', 'cyrl'], 10);
      final clock = Clock(start);
      final p = planner(clock, items: items);
      final news = simulate(p, clock, 80).where((c) => c.isNew).map((c) => c.itemId).toList();
      expect(news.take(4).toSet(), {'arab-0', 'arab-1', 'cyrl-0', 'cyrl-1'});
    });

    test('a pinned script gets every card', () {
      final items = itemsFor(eightTargets, 6);
      final clock = Clock(start);
      final p = planner(clock, items: items, pinned: 'hebr');
      final cards = simulate(p, clock, 20);
      expect(cards.every((c) => c.script == 'hebr'), isTrue);
    });
  });

  group('new items', () {
    /// Runs [n] all-legible cards; for every new card, the keys that were
    /// introduced before it and not yet acquired.
    List<(Card, Set<String>)> withOpenItems(SessionPlanner p, Clock clock, int n) {
      final out = <(Card, Set<String>)>[];
      final introduced = <String>{};
      for (var i = 0; i < n; i++) {
        final c = p.next();
        if (c == null) break;
        if (c.isNew) {
          out.add((c, {for (final k in introduced) if (!(p.states[k]?.state.isAcquiredOrBetter ?? false)) k}));
          introduced.add(c.itemId);
        }
        clock.advance(const Duration(seconds: 20));
        p.recordOutcome(AttemptOutcome(
            itemId: c.itemId,
            script: c.script,
            level: c.assistance,
            legible: true,
            shapeScore: 0.9,
            duration: const Duration(milliseconds: 1500),
            at: clock.t));
      }
      return out;
    }

    test('new letters refill one by one (adult): a place is free as soon as one is met', () {
      final items = itemsFor(['arab', 'cyrl'], 10);
      final clock = Clock(start);
      final p = planner(clock, items: items);
      final news = withOpenItems(p, clock, 80);
      expect(news.first.$1.assistance, Assistance.trace);
      expect(news.take(5).every((e) => e.$2.length < 5), isTrue);
      expect(news.length, greaterThan(5), reason: 'batches chain within a session');
      expect(news[5].$2, isNotEmpty, reason: 'the sixth does not wait for all five');
      expect(news.every((e) => e.$2.length < config.batchMaxAdult + config.metNotAcquiredMax), isTrue);
      expect(news.length, lessThanOrEqualTo(p.sessionNewItems));
      expect(p.sessionNewItems, lessThanOrEqualTo(config.sessionNewItemsCeilingAdult));
    });

    test('children: batches of 2, at most 4 new items per session', () {
      final items = itemsFor(['arab'], 10);
      final clock = Clock(start);
      final p = planner(clock, items: items, profile: LearnerProfile.child);
      final news = withOpenItems(p, clock, 80);
      expect(news.length, 4);
      expect(news[2].$2, isEmpty);
    });

    test('a batch acquired with every first try legible grows by one', () {
      final items = itemsFor(['arab'], 20);
      final clock = Clock(start);
      final p = planner(clock, items: items);
      expect(p.batchSize, 5);
      final news = withOpenItems(p, clock, 80);
      expect(p.batchSize, greaterThan(5));
      expect(news.length, greaterThan(8));
    });

    test('new items follow the teaching order', () {
      final items = itemsFor(['arab'], 10);
      final clock = Clock(start);
      final p = planner(clock, items: items);
      final news = simulate(p, clock, 80).where((c) => c.isNew).toList();
      expect(news.map((c) => c.itemId), [for (var i = 0; i < news.length; i++) 'arab-$i']);
      expect(news.length, greaterThanOrEqualTo(4));
    });

    test('a batch learned through the planner is acquired in the session', () {
      final items = itemsFor(['arab'], 10);
      final clock = Clock(start);
      final p = planner(clock, items: items, pinned: 'arab');
      simulate(p, clock, 80);
      final acquired = p.states.values
          .where((s) => s.state.isAcquiredOrBetter)
          .map((s) => s.key)
          .toSet();
      expect(acquired, containsAll({'arab-0', 'arab-1', 'arab-2', 'arab-3'}));
    });

    test('Scenario: a backlog blocks new items', () {
      final items = itemsFor(['arab', 'cyrl'], 10);
      final states = dueStates(items, 3); // 6 overdue reviews
      final clock = Clock(start);
      final p = planner(clock, items: items, states: states);
      final cards = simulate(p, clock, 6);
      expect(cards.every((c) => c.isReview && !c.isNew), isTrue);
    });

    test('backlog of failed reviews: no new items all session', () {
      final items = itemsFor(['arab', 'cyrl'], 10);
      final states = dueStates(items, 3);
      final clock = Clock(start);
      final p = planner(clock, items: items, states: states);
      // Every review fails, so reviews stay due (relearning) or drop back.
      final cards = simulate(p, clock, 30,
          legible: (c, _) => !c.isReview && c.assistance != Assistance.recall);
      expect(cards.any((c) => c.isNew), isFalse);
    });

    test('an unacquired batch from an earlier session blocks new items', () {
      final items = itemsFor(['arab'], 10);
      final learning = applyAll(const ItemState(key: 'arab-0'),
          ladder(start.subtract(const Duration(days: 1)), session: 'y').take(4));
      expect(learning.state, MasteryState.learning);
      final clock = Clock(start);
      final p = planner(clock, items: items, states: {'arab-0': learning});
      // Answer only the carried item; the first cards must all be for it.
      final first = p.next()!;
      expect(first.itemId, 'arab-0');
      expect(first.isNew, isFalse);
      expect(first.assistance, Assistance.trace,
          reason: 'new session restarts the ladder at trace');
    });

    test('recent recall accuracy below 85% blocks new items', () {
      final items = itemsFor(['arab', 'cyrl'], 10);
      // Recent review recalls (in a script not practised today, so nothing
      // is due in the session) are mostly illegible: 2 of 10.
      ItemState reviews(int n) {
        var s = acquiredState('cyrl-0', start.subtract(const Duration(days: 20)));
        for (var i = 0; i < n; i++) {
          s = s.record(
              rec(Assistance.recall, start.subtract(Duration(days: 12 - i)),
                  legible: i < 2),
              scheduler: testScheduler());
        }
        return s;
      }

      // arab-0 was acquired yesterday: not due, so it can be practised early.
      final known = acquiredState('arab-0', start.subtract(const Duration(days: 1)));
      final states = {'cyrl-0': reviews(10), 'arab-0': known};
      expect(recentRecallAccuracy(states.values), lessThan(0.85));
      final clock = Clock(start);
      final p = planner(clock, items: items, states: states, targets: ['arab']);
      final first = p.next()!;
      expect(first.isNew, isFalse, reason: 'new items gated');
      expect(first.purpose, CardPurpose.consolidation,
          reason: 'practising known items (early reviews) is what reopens the gate');

      // Fewer than 8 review recalls never block.
      final few = {'cyrl-0': reviews(5)};
      expect(recentRecallAccuracy(few.values, minRecalls: config.minRecallsForGate), isNull);
      final p3 = planner(Clock(start), items: items, states: few, targets: ['arab']);
      expect(p3.next()!.isNew, isTrue);

      // The same learner with good recent accuracy gets new items.
      final good = acquiredState('cyrl-0', start.subtract(const Duration(days: 1)));
      final p2 = planner(Clock(start),
          items: items, states: {'cyrl-0': good}, targets: ['arab']);
      expect(p2.next()!.isNew, isTrue);
    });
  });

  group('session shape', () {
    test('at least 70% reviews while reviews are available', () {
      final items = itemsFor(['arab', 'cyrl', 'hebr'], 12);
      final states = dueStates(items, 8); // 24 due reviews
      // Two items carried over in learning.
      for (final k in ['arab-10', 'cyrl-10']) {
        states[k] = applyAll(ItemState(key: k),
            ladder(start.subtract(const Duration(days: 1)), session: 'y').take(3));
      }
      final clock = Clock(start);
      final p = planner(clock, items: items, states: states);
      final cards = simulate(p, clock, 20);
      final share = cards.where((c) => c.isReview).length / cards.length;
      expect(share, greaterThanOrEqualTo(0.7));
      expect(cards.any((c) => !c.isReview), isTrue,
          reason: 'learning items are interleaved within the 30%');
    });

    test('Scenario: struggling learner — 60% stops new items, ends on a win',
        () {
      final items = itemsFor(['arab', 'cyrl'], 10);
      // Known, not-due items exist (acquired yesterday).
      final states = dueStates(items, 2, ago: const Duration(days: 1));
      final clock = Clock(start);
      final p = planner(clock, items: items, states: states);
      // 6 of every 10 graded attempts legible.
      var graded = 0;
      final cards = <Card>[];
      while (true) {
        final c = p.next();
        if (c == null) break;
        cards.add(c);
        clock.advance(const Duration(seconds: 20));
        var legible = true;
        if (!p.isClosing && c.assistance != Assistance.demo) {
          legible = graded % 10 < 6;
          graded++;
        }
        p.recordOutcome(AttemptOutcome(
            itemId: c.itemId,
            script: c.script,
            level: c.assistance,
            legible: legible,
            shapeScore: 0.9,
            duration: const Duration(milliseconds: 1500),
            at: clock.t));
        if (cards.length > 200) fail('session did not end');
      }
      expect(p.newItemsStopped, isTrue);
      final stopAt = cards.indexWhere((c) => c.isClosing);
      expect(stopAt, greaterThan(0));
      expect(cards.skip(stopAt).any((c) => c.isNew), isFalse);
      expect(cards.last.isClosing, isTrue);
      final closing = cards.skip(stopAt).toList();
      for (var i = 1; i < closing.length; i++) {
        expect(closing[i].itemId, isNot(closing[i - 1].itemId),
            reason: 'closing should avoid consecutive repeats even late');
      }
      final lastState = p.states[cards.last.itemId]!;
      expect(lastState.state.isAcquiredOrBetter, isTrue,
          reason: 'the last card is a well-known glyph');
      expect(p.isFinished, isTrue);
    });

    test('Scenario: 60% after ten cards', () {
      final items = itemsFor(['arab', 'cyrl'], 10);
      final states = dueStates(items, 5);
      final clock = Clock(start);
      final p = planner(clock, items: items, states: states);
      simulate(p, clock, 10, legible: (c, i) => i % 10 < 6);
      expect(p.sessionAccuracy, closeTo(0.6, 1e-9));
      expect(p.newItemsStopped, isTrue);
      final rest = simulate(p, clock, 20);
      expect(rest.any((c) => c.isNew), isFalse);
      expect(rest, isNotEmpty);
      expect(rest.last.isClosing, isTrue);
    });

    test('cards are produced lazily', () {
      final items = itemsFor(['arab'], 10);
      final p = planner(Clock(start), items: items);
      final it = p.cards;
      expect(p.issued, isEmpty);
      it.take(1).toList();
      expect(p.issued, hasLength(1));
    });
  });

  group('Chinese Simplified / Traditional (D8)', () {
    test('a shared item is practised once', () {
      final items = {
        'hans': [
          item('hans-ren', 'hans', order: 0, sharedId: 'zh-ren'),
          item('hans-kou', 'hans', order: 1, sharedId: 'zh-kou'),
        ],
        'hant': [
          item('hant-ren', 'hant', order: 0, sharedId: 'zh-ren'),
          item('hant-kou', 'hant', order: 1, sharedId: 'zh-kou'),
        ],
      };
      final clock = Clock(start);
      final p = planner(clock, items: items);
      final cards = simulate(p, clock, 60);
      final news = cards.where((c) => c.isNew).map((c) => c.itemId).toList();
      expect(news, hasLength(2));
      expect(cards.take(2).map((c) => c.script), ['hans', 'hant']);
      final keys = {for (final c in cards) c.itemId.split('-').last};
      expect(keys, {'ren', 'kou'});
      expect(p.states.keys.toSet(), {'zh-ren', 'zh-kou'});
    });

    test('a Traditional variant waits until the Simplified one is acquired', () {
      final items = {
        'hans': [
          item('hans-xue', 'hans', order: 0),
          item('hans-ren', 'hans', order: 1),
          item('hans-kou', 'hans', order: 2),
        ],
        'hant': [item('hant-xue', 'hant', order: 0, variantOf: 'hans-xue')],
      };
      final clock = Clock(start);
      final p = planner(clock, items: items);
      var sawTrad = false;
      for (var i = 0; i < 80; i++) {
        final c = p.next();
        if (c == null) break;
        if (c.itemId == 'hant-xue') {
          sawTrad = true;
          expect(p.states['hans-xue']?.state.isAcquiredOrBetter, isTrue);
        }
        clock.advance(const Duration(seconds: 20));
        p.recordOutcome(AttemptOutcome(
            itemId: c.itemId,
            script: c.script,
            level: c.assistance,
            legible: true,
            shapeScore: 0.9,
            duration: const Duration(milliseconds: 1500),
            at: clock.t));
      }
      expect(sawTrad, isTrue);
    });

    test('a Traditional variant alone (Simplified not selected) is free', () {
      final items = {
        'hans': [item('hans-xue', 'hans', order: 0)],
        'hant': [item('hant-xue', 'hant', order: 0, variantOf: 'hans-xue')],
      };
      final clock = Clock(start);
      final p = planner(clock, items: items, targets: ['hant']);
      expect(p.next()!.itemId, 'hant-xue');
    });
  });

  group('planned cards', () {
    test('the plan is the ladder work ahead; the queue goes on past it', () {
      for (final (scripts, acquired) in [(['cyrl'], 0), (['cyrl', 'arab'], 0), (['cyrl', 'arab'], 2), (eightTargets, 2)]) {
        final items = itemsFor(scripts, 8);
        final clock = Clock(start);
        final p = planner(clock, items: items, states: dueStates(items, acquired));
        final planned = p.plannedCards;
        expect(planned, greaterThan(0));
        if (scripts.length == 8 && acquired > 0) {
          expect(planned, lessThanOrEqualTo(config.maxSessionCards));
        } else {
          expect(planned, lessThan(config.maxSessionCards), reason: 'a short session is not shown as the cap');
        }
        final cards = simulate(p, clock, 200);
        expect(cards.length, config.maxSessionCards,
            reason: '$scripts with $acquired due per script: never empty before the cap');
        expect(p.plannedCards, cards.length);
      }
    });

    test('failures add cards to the plan, never below those issued', () {
      final items = itemsFor(['cyrl'], 8);
      final clock = Clock(start);
      final p = planner(clock, items: items);
      final before = p.plannedCards;
      simulate(p, clock, 3, legible: (c, i) => false);
      expect(p.plannedCards, greaterThan(before));
      expect(p.plannedCards, greaterThanOrEqualTo(p.issued.length));
    });
  });
}
