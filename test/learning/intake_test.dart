// How new letters come in, how helped answers count, and what a round's heat
// does (nf-pace-and-hands D3, D5, D6).
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);
  List<LearningItem> letters(int n) => [for (var i = 0; i < n; i++) item('x-$i', 'xx', order: i, group: 'g${i ~/ 6}')];

  SessionPlanner planner(Clock clock, List<LearningItem> items,
          {Map<String, ItemState> states = const {},
          String id = 's',
          List<LearningItem> words = const [],
          LearnerProfile profile = LearnerProfile.adult,
          Director? director}) =>
      SessionPlanner(
        config: guided,
        itemsByScript: {'xx': items},
        wordsByScript: {'xx': words},
        states: states,
        targets: const ['xx'],
        baseline: baseline,
        now: clock.now,
        sessionId: id,
        scheduler: testScheduler(),
        profile: profile,
        director: director,
      );

  AttemptOutcome answer(SessionPlanner p, Card c, Clock clock,
      {bool legible = true, double shape = 0.75, bool? order, Assistance? level, bool hinted = false, bool scheduled = true, double pace = 1, int? startMs}) {
    clock.advance(const Duration(seconds: 15));
    return AttemptOutcome(
      itemId: c.itemId,
      script: c.script,
      level: level ?? c.assistance,
      legible: legible,
      shapeScore: shape,
      orderCorrect: order,
      duration: Duration(milliseconds: (1500 * pace).round()),
      at: clock.now(),
      initiationLatencyMs: startMs,
      hinted: hinted,
      scheduled: scheduled,
    );
  }

  group('new letters', () {
    /// Cards until [n] letters have been met, writing legibly with [shape].
    int cardsFor(int n, {required double shape, bool? order}) {
      final clock = Clock(start);
      final p = planner(clock, letters(30));
      final seen = <String>{};
      for (var i = 1; i < 400; i++) {
        final c = p.next()!;
        seen.add(c.itemId);
        if (seen.length >= n) return i;
        p.recordOutcome(answer(p, c, clock, shape: shape, order: order));
      }
      fail('never $n letters');
    }

    test('plain writing brings them as fast as fine writing', () {
      expect((cardsFor(15, shape: 0.72) - cardsFor(15, shape: 0.89)).abs(), lessThanOrEqualTo(2));
    });

    test('a stroke order nobody judged costs nothing', () {
      expect((cardsFor(15, shape: 0.75) - cardsFor(15, shape: 0.75, order: true)).abs(), lessThanOrEqualTo(2));
    });

    test('a letter written from memory three cards after its model is met, and its place free', () {
      final clock = Clock(start);
      final p = planner(clock, letters(30));
      while (!p.states.values.any((s) => s.met)) {
        p.recordOutcome(answer(p, p.next()!, clock));
      }
      final met = p.states.values.firstWhere((s) => s.met);
      expect(met.state, MasteryState.learning, reason: 'met long before it is acquired');
      expect(met.recent.last.level, Assistance.recall);
    });

    test('at most twelve letters are met and not acquired', () {
      final clock = Clock(start);
      final p = planner(clock, letters(60));
      var most = 0;
      for (var i = 0; i < 200; i++) {
        final c = p.next();
        if (c == null) break;
        p.recordOutcome(answer(p, c, clock));
        final open = p.states.values.where((s) => s.met && s.state == MasteryState.learning).length;
        if (open > most) most = open;
      }
      // Two may still be met after the last new one opened.
      expect(most, lessThanOrEqualTo(config.metNotAcquiredMax + config.newItemsAdult));
    });

    test('an adult may miss one in four, a child one in seven', () {
      expect(config.recallAccuracyGate(LearnerProfile.adult), 0.75);
      expect(config.recallAccuracyGate(LearnerProfile.child), 0.85);
    });
  });

  group('one letter again', () {
    test('comes back further apart each time in a day', () {
      final clock = Clock(start);
      final p = planner(clock, letters(30));
      final at = <String, List<int>>{};
      for (var i = 0; i < 80; i++) {
        final c = p.next()!;
        (at[c.itemId] ??= []).add(i);
        // One letter never comes.
        p.recordOutcome(answer(p, c, clock, legible: c.itemId != 'x-2' || c.assistance != Assistance.recall));
      }
      final hard = at['x-2']!;
      expect(hard.length, lessThanOrEqualTo(8), reason: '$hard');
    });

    test('a known letter that slips is copied once, then asked again', () {
      var st = acquiredState('a', start.subtract(const Duration(days: 9)));
      final p = st.progress.copyWith(level: Assistance.copy);
      final adult = stepMastery(p, rec(Assistance.copy, start), adult: true);
      final child = stepMastery(p, rec(Assistance.copy, start));
      expect(adult.level, Assistance.recall);
      expect(child.level, Assistance.copy);
    });
  });

  group('helped answers', () {
    final old = start.subtract(const Duration(days: 30));

    test('do not move the schedule, and come back after four cards', () {
      final clock = Clock(start);
      final items = letters(20);
      final p = planner(clock, items, states: {for (final i in items) i.stateKey: acquiredState(i.stateKey, old)});
      final c = p.next()!;
      final due = p.states[c.itemId]!.due;
      p.recordOutcome(answer(p, c, clock, level: Assistance.copy, scheduled: false));
      expect(p.states[c.itemId]!.due, due);
      expect(p.states[c.itemId]!.recent.last.level, Assistance.copy);
      final next = <String>[];
      for (var i = 0; i < 12; i++) {
        final n = p.next()!;
        next.add(n.itemId);
        p.recordOutcome(answer(p, n, clock));
      }
      expect(next.take(4), isNot(contains(c.itemId)));
      expect(next, contains(c.itemId));
    });

    test('helped twice on the day it is due: forgotten, once', () {
      final clock = Clock(start);
      final items = letters(20);
      final p = planner(clock, items, states: {for (final i in items) i.stateKey: acquiredState(i.stateKey, old)});
      final id = p.next()!.itemId;
      p.recordOutcome(answer(p, p.issued.last, clock, level: Assistance.copy, scheduled: false));
      var helped = 1;
      for (var i = 0; i < 80 && helped < 3; i++) {
        final n = p.next()!;
        final its = n.itemId == id;
        if (its) helped++;
        p.recordOutcome(answer(p, n, clock, level: its ? Assistance.copy : null, scheduled: !its));
      }
      final again = p.states[id]!.recent.where((r) => r.level == Assistance.recall && !r.legible);
      expect(again, hasLength(1));
    });

    test('a glimpse of the model is worth at most Hard', () {
      final r = AttemptRecord.fromOutcome(
        AttemptOutcome(itemId: 'a', script: 'xx', level: Assistance.recall, legible: true, shapeScore: 0.95, duration: const Duration(seconds: 1), at: start, hinted: true),
        sessionId: 's',
        expected: const Duration(seconds: 2),
      );
      expect(gradeFor(r).name, 'hard');
    });

    test('a word that needs its model twice rests, and its due letters are asked alone', () {
      final clock = Clock(start);
      final items = letters(8);
      final words = [
        for (var i = 0; i < 8; i++)
          LearningItem(id: 'word.$i', script: 'xx', strokeCount: 6, order: i, text: 'w$i', components: ['x-0', 'x-$i', 'x-${(i + 1) % 8}']),
      ];
      final p = planner(clock, items, words: words, states: {for (final i in items) i.stateKey: acquiredState(i.stateKey, old)});
      final asked = <String, int>{};
      var alone = false;
      for (var i = 0; i < 60; i++) {
        final c = p.next();
        if (c == null) break;
        if (c.isWord) asked.update(c.itemId, (n) => n + 1, ifAbsent: () => 1);
        if (c.itemId == 'x-0') alone = true;
        // x-0 is gone: every word needs its model, all in x-0.
        final lost = c.isWord;
        p.recordOutcome(answer(p, c, clock, level: lost ? Assistance.trace : null, scheduled: !lost));
      }
      expect(alone, isTrue);
      expect(asked.values.every((n) => n <= 4), isTrue, reason: '$asked');
    });
  });

  group('heat', () {
    Heat warmed() {
      final h = Heat();
      for (var i = 0; i < 10; i++) {
        h.observe(legible: true, unaided: true, helped: false, match: 0.8, ratio: 1, startMs: 1000);
      }
      return h..startRound();
    }

    void quick(Heat h, [int n = 1]) {
      for (var i = 0; i < n; i++) {
        h.observe(legible: true, unaided: true, helped: false, match: 0.8, ratio: 0.6, startMs: 400);
      }
    }

    test('three quick clean cards warm it, five make it hot, one miss cools it', () {
      final h = warmed();
      quick(h, 3);
      expect(h.warm, isTrue);
      expect(h.hot, isFalse);
      quick(h, 2);
      expect(h.hot, isTrue);
      h.observe(legible: false, unaided: true, helped: false, match: 0.5, ratio: 1, startMs: 1000);
      expect(h.value, lessThan(0.5));
      expect(h.hot, isFalse);
    });

    test('shortens the pause, never under what an eye needs', () {
      final h = warmed();
      expect(h.pause(const Duration(milliseconds: 600)), const Duration(milliseconds: 600));
      quick(h, 4);
      expect(h.pause(const Duration(milliseconds: 600)), const Duration(milliseconds: 360));
      expect(h.pause(const Duration(milliseconds: 300)), const Duration(milliseconds: 220));
      expect(h.pause(const Duration(milliseconds: 180)), const Duration(milliseconds: 180));
      h.startRound();
      expect(h.value, 0, reason: 'a round starts cold');
    });

    test('a child has none', () {
      final clock = Clock(start);
      final p = planner(clock, letters(20), profile: LearnerProfile.child);
      for (var i = 0; i < 25; i++) {
        p.recordOutcome(answer(p, p.next()!, clock, shape: 0.95, pace: i < 10 ? 1 : 0.4, startMs: i < 10 ? 1000 : 300));
      }
      expect(p.heat.value, 0);
    });

    test('a director that wants more gets a new letter whatever the share of words', () {
      final clock = Clock(start);
      final d = Director();
      final items = letters(40);
      final p = planner(clock, items, director: d, states: {
        for (final i in items.take(20)) i.stateKey: acquiredState(i.stateKey, start.subtract(const Duration(hours: 5))),
      });
      p.startRound(60);
      // Two waves with nothing hard in them.
      for (var i = 0; i < 20; i++) {
        d.want();
        d.issued(0.96);
        d.observe(DirectorSignal.clean);
      }
      expect(d.wantsMore, isTrue);
      expect(p.next()!.isNew, isTrue);
      expect(d.wantsMore, isFalse, reason: 'given once');
    });
  });
}
