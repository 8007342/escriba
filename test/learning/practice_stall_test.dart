// The field report "once I passed all the exercises for the first few
// letters the Practice tab stopped" (docs/research/placement-and-
// progression.md §1): the practice queue must not run dry while content
// remains, and a learner who already writes a script must reach words
// quickly.
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);
  // One script, 30 letters in 5 teaching groups of 6.
  final letters = [for (var i = 0; i < 30; i++) item('cyrl-$i', 'cyrl', order: i, group: 'g${i ~/ 6}')];
  final items = {'cyrl': letters};
  // Words spelled with the letters: 2–3 letters (short band), 4–5 (long band).
  final words = {
    'cyrl': [
      for (var i = 0; i < 20; i++)
        LearningItem(
          id: 'word.cyrl.$i',
          script: 'cyrl',
          strokeCount: 2 * (2 + i % 4),
          order: (2 + i % 4) * 100 + i,
          text: 'w$i',
          components: [for (var k = 0; k < 2 + i % 4; k++) 'cyrl-${(i + k * 3) % 30}'],
        ),
    ],
  };

  SessionPlanner planner(Clock clock, Map<String, ItemState> states, String id,
          {Map<String, ScriptProficiency> proficiency = const {}, LearnerProfile profile = LearnerProfile.adult, PacingConfig config = guided}) =>
      SessionPlanner(
        config: config,
        itemsByScript: items,
        wordsByScript: words,
        states: states,
        targets: const ['cyrl'],
        baseline: baseline,
        now: clock.now,
        sessionId: id,
        scheduler: testScheduler(),
        proficiency: proficiency,
        profile: profile,
      );

  group('one item that never passes', () {
    Set<String> introduced(List<Card> cards) => {for (final c in cards) if (c.isNew && !c.isWord) c.itemId};

    test('a word failed every time never holds up new letters', () {
      final known = {
        for (final l in letters.take(6)) l.id: acquiredState(l.id, start.subtract(const Duration(hours: 2))),
      };
      var states = known;
      var clock = Clock(start);
      final seen = <String>{};
      for (var day = 0; day < 2; day++) {
        clock = Clock(start.add(Duration(days: day)));
        final p = planner(clock, states, 'day$day');
        final cards = simulate(p, clock, 40, legible: (c, _) => !c.isWord);
        final perWord = <String, int>{};
        for (final c in cards.where((c) => c.isWord)) {
          perWord.update(c.itemId, (n) => n + 1, ifAbsent: () => 1);
        }
        expect(perWord.values.every((n) => n <= 3), isTrue, reason: 'set aside after 3 tries: $perWord');
        final fresh = introduced(cards);
        expect(fresh.difference(seen), isNotEmpty, reason: 'day $day: new letters go on');
        seen.addAll(fresh);
        states = Map.of(p.states);
      }
      expect(seen.length, greaterThanOrEqualTo(15));
    });

    test('nor does a letter, failed or skipped, and it is back the next session', () {
      final clock = Clock(start);
      final states = {
        for (final l in letters.take(6)) l.id: acquiredState(l.id, start.subtract(const Duration(hours: 2))),
      };
      final bad = letters[6].id;
      final p = planner(clock, states, 's1');
      final cards = simulate(p, clock, 40, legible: (c, _) => c.itemId != bad);
      expect(cards.where((c) => c.itemId == bad).length, lessThanOrEqualTo(3));
      expect(p.isSetAside(bad), isTrue);
      expect(introduced(cards).length, greaterThan(6));
      final next = planner(clock, Map.of(p.states), 's2');
      expect(next.isSetAside(bad), isFalse);
      expect(simulate(next, clock, 20).map((c) => c.itemId), contains(bad));
    });
  });

  test('a lone eligible word alternates with letters until acquired', () {
    final clock = Clock(start);
    final known = letters.take(3).toList();
    final p = SessionPlanner(
      config: guided,
      itemsByScript: {'cyrl': known},
      wordsByScript: const {
        'cyrl': [
          LearningItem(id: 'mama', script: 'cyrl', strokeCount: 8,
              order: 0, text: 'мама',
              components: ['cyrl-0', 'cyrl-1', 'cyrl-0', 'cyrl-1']),
        ],
      },
      states: {
        for (final l in known)
          l.id: acquiredState(l.id, start.subtract(const Duration(hours: 2))),
      },
      targets: const ['cyrl'],
      baseline: baseline,
      now: clock.now,
      scheduler: testScheduler(),
    );
    final cards = simulate(p, clock, 20);
    expect(cards, hasLength(20));
    for (var i = 1; i < cards.length; i++) {
      expect(cards[i].itemId, isNot(cards[i - 1].itemId));
    }
    expect(p.states['mama']!.state.isAcquiredOrBetter, isTrue);
  });

  test('verified traces open variety early and assisted recall earns no memory credit', () {
    final clock = Clock(start);
    final p = planner(clock, const {}, 's1');
    final c = p.next()!;
    expect(c.assistance, Assistance.trace);
    AttemptOutcome trace() => AttemptOutcome(
        itemId: c.itemId, script: c.script, level: Assistance.trace,
        legible: true, shapeScore: 0.87, orderCorrect: true,
        duration: const Duration(seconds: 2), at: clock.t);
    final st = p.recordOutcome(trace());
    expect(st.level, Assistance.recall);
    expect(p.batchSize, greaterThan(config.newItemsAdult));
    p.nextRequested(Card(itemId: c.itemId, script: c.script,
        assistance: Assistance.recall, isNew: false, isReview: false));
    final assisted = p.recordOutcome(trace());
    expect(assisted.progress.recalls, 0);
    expect(assisted.state, MasteryState.learning);
  });

  test('a perfect learner is not left without cards after four letters', () {
    final clock = Clock(start);
    final p = planner(clock, const {}, 's1');
    final cards = simulate(p, clock, 200);
    expect(cards.length, PacingConfig().maxSessionCards, reason: 'never empty before the cap');
    expect(p.introducedCount, greaterThan(4), reason: 'batches chain within the session');
    // A new session (as after the cap or a reload) carries on.
    clock.advance(const Duration(minutes: 5));
    final p2 = planner(clock, p.states, 's2');
    expect(p2.next(), isNotNull);
  });

  test('one shaky first recall per letter no longer locks new letters', () {
    final clock = Clock(start);
    final p1 = planner(clock, const {}, 's1');
    final firstRecall = <String>{};
    simulate(p1, clock, 60,
        legible: (c, _) => c.assistance != Assistance.recall || c.isWord || !firstRecall.add(c.itemId));
    // Acquisition-ladder recalls do not count toward the gate.
    expect(recentRecallAccuracy(p1.states.values, minRecalls: 8), isNull);

    clock.advance(const Duration(hours: 1));
    final p2 = planner(clock, p1.states, 's2');
    final cards = simulate(p2, clock, 40);
    expect(cards, hasLength(40));
    expect(cards.any((c) => c.isNew), isTrue, reason: 'new letters keep coming');
  });

  test('the queue never runs dry: when every letter is acquired, words and early reviews follow', () {
    final clock = Clock(start);
    final states = {for (final l in letters) l.stateKey: acquiredState(l.stateKey, start.subtract(const Duration(hours: 2)))};
    final p = planner(clock, states, 's1');
    final cards = simulate(p, clock, 80);
    expect(cards, hasLength(80));
    expect(cards.where((c) => c.isWord), isNotEmpty);
    // Without words too.
    final p2 = SessionPlanner(
      config: guided,
        itemsByScript: items,
        states: states,
        targets: const ['cyrl'],
        baseline: baseline,
        now: clock.now,
        sessionId: 's2',
        scheduler: testScheduler());
    final c2 = simulate(p2, clock, 30);
    expect(c2, hasLength(30));
    expect(c2.every((c) => c.purpose == CardPurpose.consolidation || c.isReview), isTrue);
  });

  test('words come once 3 letters are met, built only from met letters', () {
    final clock = Clock(start);
    final p = planner(clock, const {}, 's1');
    for (var i = 0; i < 80; i++) {
      final c = p.next();
      if (c == null) break;
      if (c.isWord) {
        final w = words['cyrl']!.firstWhere((w) => w.id == c.itemId);
        expect(p.states.values.where((s) => s.met || s.state.isAcquiredOrBetter).length, greaterThanOrEqualTo(3));
        for (final k in w.components) {
          final st = p.states[k];
          expect(st != null && (st.met || st.state.isAcquiredOrBetter), isTrue, reason: '${c.itemId} uses $k');
        }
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
  });

  group('placement', () {
    /// Cards until the first word card, answering as a
    /// learner who writes everything up to [knows] letters (and words when
    /// [knows] is null).
    (int, SessionPlanner) cardsToWords(SelfReport? report, {int? knows, int limit = 40, bool all = false, PacingConfig config = guided}) {
      final clock = Clock(start);
      final p = planner(clock, const {}, 's1', config: config, proficiency: {'cyrl': ScriptProficiency.fromReport('cyrl', report)});
      bool writes(Card c) {
        if (knows == null) return true;
        if (c.isWord) return false;
        return int.parse(c.itemId.split('-').last) < knows || p.states[c.itemId]?.progress.fastTrack == false;
      }

      for (var i = 0; i < limit; i++) {
        final c = p.next();
        if (c == null) break;
        if (c.isWord && !(all && p.acquiredCount('cyrl') < 30)) return (i + 1, p);
        clock.advance(const Duration(seconds: 20));
        final legible = knows == null || c.purpose != CardPurpose.placement && c.purpose != CardPurpose.probeFirst
            ? true
            : writes(c);
        p.recordOutcome(AttemptOutcome(
            itemId: c.itemId,
            script: c.script,
            level: c.assistance,
            legible: legible,
            shapeScore: 0.9,
            duration: const Duration(milliseconds: 1500),
            at: clock.t));
      }
      return (limit + 1, p);
    }

    test('"I can write it": a proficient learner has every letter placed within 25 cards, each one written', () {
      expect(cardsToWords(SelfReport.fluent).$1, 1);
      final (n, p) = cardsToWords(SelfReport.fluent, all: true);
      expect(n, lessThanOrEqualTo(25));
      expect(p.acquiredCount('cyrl'), 30);
      expect(p.introducedCount, 0, reason: 'known letters are not new ones');
      final placed = p.states.values.where((s) => s.progress.placed);
      expect(placed, isNotEmpty);
      for (final s in placed) {
        expect(s.due!.difference(start).inHours, lessThanOrEqualTo(48), reason: 'verified within 2 days');
      }
    });

    test('"a little": a proficient learner still reaches words within 10 cards', () {
      final (n, _) = cardsToWords(SelfReport.little);
      expect(n, lessThanOrEqualTo(10));
    });

    test('no self-report (anonymous): silent placement reaches words within 10 cards', () {
      // The first word may be the question itself; the letters follow.
      expect(cardsToWords(null, config: const PacingConfig()).$1, lessThanOrEqualTo(10));
      final (n, p) = cardsToWords(null, config: const PacingConfig(), all: true);
      expect(n, lessThanOrEqualTo(30));
      expect(p.proficiency['cyrl']!.placedAt, isNotNull);
    });

    test('a learner who knows the first two groups is placed there, not higher', () {
      final clock = Clock(start);
      final p = planner(clock, const {}, 's1',
          proficiency: {'cyrl': ScriptProficiency.fromReport('cyrl', SelfReport.little)});
      var probes = 0;
      while (p.isPlacing('cyrl')) {
        final c = p.next()!;
        expect(c.purpose, CardPurpose.placement);
        probes++;
        final n = c.isWord ? 99 : int.parse(c.itemId.split('-').last);
        clock.advance(const Duration(seconds: 20));
        p.recordOutcome(AttemptOutcome(
            itemId: c.itemId,
            script: c.script,
            level: c.assistance,
            legible: n < 12,
            shapeScore: 0.9,
            duration: const Duration(milliseconds: 1500),
            at: clock.t));
      }
      expect(probes, inInclusiveRange(3, 8));
      expect(p.proficiency['cyrl']!.placedLevel, 1);
      expect(p.acquiredCount('cyrl'), inInclusiveRange(1, 8), reason: 'only what was written is credited');
      // The other letters of both groups follow, each one written.
      final cards = simulate(p, clock, 30, legible: (c, _) => c.isWord
          ? p.states.isNotEmpty && words['cyrl']!.firstWhere((w) => w.id == c.itemId).components.every((k) => int.parse(k.split('-').last) < 12)
          : c.purpose != CardPurpose.probeFirst || int.parse(c.itemId.split('-').last) < 12);
      expect(cards, isNotEmpty);
      final placed = {for (final e in p.states.entries) if (e.value.progress.placed) e.key};
      expect(placed, {for (var i = 0; i < 12; i++) 'cyrl-$i'});
    });

    test('a novice stays at letters: "never" probes nothing, anonymous costs one card', () {
      for (final report in [SelfReport.never, null]) {
        final clock = Clock(start);
        final p = planner(clock, const {}, 's1', proficiency: {'cyrl': ScriptProficiency.fromReport('cyrl', report)});
        var probeCards = 0;
        final cards = <Card>[];
        for (var i = 0; i < 20; i++) {
          final c = p.next()!;
          cards.add(c);
          if (c.isProbe) probeCards++;
          clock.advance(const Duration(seconds: 20));
          // Writes from a model, cannot yet write unaided.
          p.recordOutcome(AttemptOutcome(
              itemId: c.itemId,
              script: c.script,
              level: c.assistance,
              legible: c.assistance != Assistance.recall || p.states[c.itemId]?.state == MasteryState.learning && !c.isProbe,
              shapeScore: 0.8,
              duration: const Duration(milliseconds: 3000),
              at: clock.t));
        }
        expect(probeCards, lessThanOrEqualTo(report == null ? 1 : 0), reason: '$report');
        expect(cards.take(10).any((c) => c.isWord), isFalse, reason: 'letters first ($report)');
        expect(p.states.values.any((s) => s.progress.placed), isFalse);
        expect(cards.where((c) => c.assistance == Assistance.trace), isNotEmpty);
      }
    });

    test('a wiped profile is placed again from its probe, not from scratch', () {
      // Yesterday's learner, now with no states and a fresh "I can write it".
      final (n, _) = cardsToWords(SelfReport.fluent);
      final (beginner, _) = cardsToWords(SelfReport.never, knows: 0, limit: 30);
      expect(n, lessThan(beginner));
    });
  });

  test('a fast learner is accelerated: rung skips and probe-first new letters', () {
    final clock = Clock(start);
    final p = planner(clock, const {}, 's1');
    final cards = simulate(p, clock, 80);
    expect(cards.where((c) => c.assistance == Assistance.copy && !c.isWord), isEmpty,
        reason: 'excellent first traces skip the copy rung');
    expect(cards.where((c) => c.purpose == CardPurpose.probeFirst), isNotEmpty,
        reason: 'once θ is high, new letters are probed first');
    expect(p.introducedCount, greaterThanOrEqualTo(8));
  });
}
