// Learning a second hand (cursive) beside the first (writing-hands spec).
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);
  const h = 'cyrl-cursive';
  final letters = [for (var i = 0; i < 30; i++) item('cyrl-$i', 'cyrl', order: i, group: 'g${i ~/ 6}')];
  final words = [
    for (var i = 0; i < 20; i++)
      LearningItem(
        id: 'word.cyrl.$i',
        script: 'cyrl',
        strokeCount: 2 * (2 + i % 4),
        order: (2 + i % 4) * 100 + i,
        text: 'w$i',
        components: [for (var k = 0; k < 2 + i % 4; k++) 'cyrl-${(i + k * 3) % 30}'],
      ),
  ];
  // In turn: same, near, another shape.
  HandSpec spec({bool joined = true, bool wordsHere = true, HandShape Function(int i)? shape}) => HandSpec(
    id: h,
    joined: joined,
    wordsHere: wordsHere,
    shapes: {for (final (i, l) in letters.indexed) l.id: shape?.call(i) ?? HandShape.values[i % 3]},
  );

  SessionPlanner planner(Clock clock, Map<String, ItemState> states, String id,
          {HandSpec? hand, LearnerProfile profile = LearnerProfile.adult, bool withWords = true}) =>
      SessionPlanner(
        config: guided,
        itemsByScript: {'cyrl': letters},
        wordsByScript: {if (withWords) 'cyrl': words},
        states: states,
        targets: const ['cyrl'],
        baseline: baseline,
        now: clock.now,
        sessionId: id,
        scheduler: testScheduler(),
        profile: profile,
        hands: {'cyrl': ?hand},
      );

  Map<String, ItemState> known(int n, {bool cursive = false}) => {
    for (final l in letters.take(n)) ...{
      l.id: acquiredState(l.id, start.subtract(const Duration(hours: 2))),
      if (cursive) '${l.id}@$h': acquiredState('${l.id}@$h', start.subtract(const Duration(hours: 2))),
    },
  };

  AttemptOutcome outcome(Card c, Clock clock, {bool legible = true}) => AttemptOutcome(
    itemId: c.itemId,
    script: c.script,
    level: c.assistance,
    legible: legible,
    shapeScore: 0.9,
    duration: const Duration(milliseconds: 1500),
    at: clock.now(),
  );

  bool second(Card c) => c.hand != null || c.reads != null;

  test('opens after eight letters, and only with letters known before today', () {
    final few = planner(Clock(start), known(7), 'a', hand: spec());
    expect(simulate(few, Clock(start), 12, legible: (c, _) => true).take(3).where(second), isEmpty);

    final clock = Clock(start);
    final p = planner(clock, known(8), 'b', hand: spec());
    final cards = simulate(p, clock, 60, legible: (c, _) => true);
    final started = {for (final c in cards) if (c.hand != null && !c.isWord) c.itemId};
    expect(started, isNotEmpty);
    expect(started.difference({for (final l in letters.take(8)) l.id}), isEmpty, reason: 'one sleep behind');
  });

  test('a script without a second hand is planned as before', () {
    final c1 = Clock(start), c2 = Clock(start);
    final a = simulate(planner(c1, known(8), 's'), c1, 60, legible: (c, n) => n % 7 != 0);
    final b = simulate(planner(c2, known(8), 's', hand: null), c2, 60, legible: (c, n) => n % 7 != 0);
    expect('$a', '$b');
    expect(a.where(second), isEmpty);
  });

  test('pace follows the shape: one card, two, or the ladder', () {
    for (final (shape, most) in [(HandShape.same, 1), (HandShape.near, 2), (HandShape.fresh, 8)]) {
      final clock = Clock(start);
      final p = planner(clock, known(8), 's', hand: spec(shape: (_) => shape), withWords: false);
      final cards = simulate(p, clock, 70, legible: (c, _) => true);
      final done = [for (final l in letters.take(8)) if (p.states['${l.id}@$h']?.state.isAcquiredOrBetter ?? false) l.id];
      expect(done, isNotEmpty, reason: '$shape');
      final first = cards.where((c) => c.hand != null).first;
      expect(first.assistance, shape == HandShape.fresh ? Assistance.trace : Assistance.recall);
      final n = cards.where((c) => c.hand != null && c.itemId == done.first).length;
      expect(n, lessThanOrEqualTo(most), reason: '$shape');
    }
  });

  test('a failed check of a same letter goes on as teaching, not as a loss', () {
    final clock = Clock(start);
    final p = planner(clock, known(8), 's', hand: spec(shape: (_) => HandShape.same), withWords: false);
    var failed = false;
    final cards = simulate(p, clock, 30, legible: (c, _) {
      if (c.hand == null || failed) return true;
      return !(failed = true);
    });
    final bad = cards.firstWhere((c) => c.hand != null).itemId;
    final again = cards.where((c) => c.hand != null && c.itemId == bad).skip(1).first;
    expect(again.assistance, Assistance.copy);
    expect(p.states[bad]!.state.isAcquiredOrBetter, isTrue, reason: 'the first hand is untouched');
  });

  test('failing every cursive card costs print nothing', () {
    // Cards until the last print letter is acquired: print ones, and all.
    (int, int) run(HandSpec? hand, int perDay) {
      var states = known(8);
      var print = 0, all = 0;
      for (var day = 0; day < 20; day++) {
        final clock = Clock(start.add(Duration(days: day)));
        final p = planner(clock, states, 'd$day', hand: hand, withWords: false);
        for (var i = 0; i < perDay; i++) {
          final c = p.next();
          if (c == null) break;
          clock.advance(const Duration(seconds: 20));
          p.recordOutcome(outcome(c, clock, legible: !second(c)));
          all++;
          if (!second(c)) print++;
          if (letters.every((l) => p.states[l.id]?.state.isAcquiredOrBetter ?? false)) return (print, all);
        }
        states = Map.of(p.states);
      }
      return (9999, 9999);
    }

    // Within one session print takes exactly the cards it takes alone.
    final alone = run(null, 200), beside = run(spec(), 200);
    expect(beside.$1, alone.$1);
    expect(beside.$2, lessThanOrEqualTo((alone.$1 / 0.7).ceil()));

    // Over days there are a few more: a new session goes over the letters
    // that were half learned when the last one ended (measured 62 for 55).
    final split = run(spec(), 60);
    expect(split.$1, lessThanOrEqualTo((alone.$1 * 1.2).ceil()));
  });

  test('no more than three cards in ten while print has letters to learn', () {
    final clock = Clock(start);
    final p = planner(clock, known(12), 's', hand: spec());
    final cards = simulate(p, clock, 70, legible: (c, _) => true);
    for (var i = 0; i + 10 <= cards.length; i++) {
      expect(cards.skip(i).take(10).where(second).length, lessThanOrEqualTo(3), reason: 'from card $i');
    }
    expect(cards.where(second).length, greaterThan(8));
  });

  test('the same letter is not asked in both hands within three cards', () {
    final clock = Clock(start);
    final cards = simulate(planner(clock, known(12), 's', hand: spec()), clock, 70, legible: (c, _) => true);
    for (final (i, c) in cards.indexed) {
      if (c.hand == null || c.isWord) continue;
      final before = cards.sublist(i < 3 ? 0 : i - 3, i).where((o) => o.hand == null && o.itemId == c.itemId);
      expect(before, isEmpty, reason: 'card $i $c');
    }
  });

  group('words', () {
    test('three in four in cursive once every letter is known there', () {
      final clock = Clock(start);
      final p = planner(clock, known(30, cursive: true), 's', hand: spec(joined: false));
      final w = simulate(p, clock, 75, legible: (c, _) => true).where((c) => c.isWord && c.reads == null).toList();
      final cursive = w.where((c) => c.hand != null).length;
      expect(w.length, greaterThan(8));
      // ignore: avoid_print
      print('words in cursive: $cursive of ${w.length}');
      expect(cursive / w.length, inInclusiveRange(0.65, 0.8));
    });

    test('never in cursive with a letter missing there', () {
      final clock = Clock(start);
      final states = known(30, cursive: true)..remove('cyrl-0@$h');
      final p = planner(clock, states, 's', hand: spec(shape: (_) => HandShape.fresh));
      for (final c in simulate(p, clock, 20, legible: (c, _) => c.isWord)) {
        if (c.isWord && c.hand != null) {
          expect(words.firstWhere((w) => w.id == c.itemId).components, isNot(contains('cyrl-0')));
        }
      }
    });

    test('a joined word is traced first', () {
      final clock = Clock(start);
      final cards = simulate(planner(clock, known(30, cursive: true), 's', hand: spec()), clock, 70, legible: (c, _) => true);
      final first = <String, Assistance>{};
      for (final c in cards.where((c) => c.isWord && c.hand != null)) {
        first.putIfAbsent(c.itemId, () => c.assistance);
      }
      expect(first, isNotEmpty);
      expect(first.values.toSet(), {Assistance.trace});
    });

    test('words in cursive are read, and "I can\'t read it" brings them back sooner', () {
      final clock = Clock(start);
      final p = planner(clock, known(30, cursive: true), 's', hand: spec());
      Card? read;
      for (var i = 0; i < 70 && read == null; i++) {
        final c = p.next()!;
        if (c.reads != null) {
          read = c;
        } else {
          p.recordOutcome(outcome(c, clock));
        }
        clock.advance(const Duration(seconds: 5));
      }
      expect(read!.hand, isNull, reason: 'written in the hand they know');
      final before = p.states[read.itemId]?.progress;
      p.couldNotRead(outcome(read, clock, legible: false));
      final st = p.states[read.itemId]!;
      expect(st.facetCard('reading@$h')!.due.difference(clock.now()).inDays, lessThan(2));
      if (before != null) expect(st.progress, before);
    });
  });

  group('changing hand', () {
    test('ten switches leave every record as it was', () {
      final clock = Clock(start);
      final p = planner(clock, known(8), 's', hand: spec());
      p.next();
      final before = {for (final e in p.states.entries) e.key: e.value.toJson().toString()};
      for (var i = 0; i < 10; i++) {
        final c = p.switchHand(i.isEven ? h : null);
        expect(c.hand, i.isEven ? h : null);
      }
      expect({for (final e in p.states.entries) e.key: e.value.toJson().toString()}, before);
      expect(p.takeChanged(), isEmpty);
    });

    test('a letter not begun there starts by copying, and counts only there', () {
      final clock = Clock(start);
      final p = planner(clock, known(8), 's', hand: spec());
      final c = p.next()!;
      final print = p.states[c.itemId]?.toJson().toString();
      final there = p.switchHand(h);
      expect(there.assistance, Assistance.copy);
      p.recordOutcome(outcome(there, clock, legible: false));
      expect(p.states[c.itemId]?.toJson().toString(), print);
      expect(p.states['${c.itemId}@$h']!.recent, hasLength(1));
    });

    test('the right letter in the other hand is neither a pass nor a failure', () {
      final clock = Clock(start);
      final p = planner(clock, known(30), 's', hand: spec(), withWords: false);
      final c = p.next()!;
      final before = p.states[c.itemId]!.toJson().toString();
      p.answeredInOtherHand(h, clock.now());
      expect(p.states[c.itemId]!.toJson().toString(), before);
      expect(p.sessionAccuracy, 1.0);
      final next = [for (var i = 0; i < 3; i++) p.next()!];
      expect(next.map((n) => n.itemId), isNot(contains(c.itemId)));
    });
  });

  test('a second-hand key never collides with a first-hand one', () {
    expect(isHandKey('cyrl-1'), isFalse);
    expect(isHandKey(spec().keyOf('cyrl-1')), isTrue);
  });
}
