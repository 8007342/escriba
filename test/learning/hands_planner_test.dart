// Two hands of a script: either is right from the first card (either-hand spec).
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
  HandSpec spec({HandChoice choice = HandChoice.auto, HandShape Function(int i)? shape}) => HandSpec(
    id: h,
    choice: choice,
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

  AttemptOutcome outcome(Card c, Clock clock, {bool legible = true, bool other = false}) => AttemptOutcome(
    itemId: c.itemId,
    script: c.script,
    level: c.assistance,
    legible: legible,
    shapeScore: 0.9,
    duration: const Duration(milliseconds: 1500),
    at: clock.now(),
    inOtherHand: other,
  );

  /// Answers [n] cards in cursive ([cursive]), or in print.
  List<Card> write(SessionPlanner p, Clock clock, int n, {required bool cursive}) {
    final out = <Card>[];
    for (var i = 0; i < n; i++) {
      final c = p.next();
      if (c == null) break;
      out.add(c);
      clock.advance(const Duration(seconds: 20));
      p.recordOutcome(outcome(c, clock, other: c.reads == null && (c.hand != null) != cursive));
    }
    return out;
  }

  bool second(Card c) => c.hand != null || c.reads != null;

  for (final profile in LearnerProfile.values) {
    test('$profile: the first card is right in cursive, and kept there', () {
      final clock = Clock(start);
      final p = planner(clock, const {}, 's', hand: spec(shape: (_) => HandShape.near), profile: profile);
      final c = p.next()!;
      expect(c.hand, isNull, reason: 'the model starts in print');
      expect(p.canSwitchHand(c), isTrue);
      final st = p.recordOutcome(outcome(c, clock, other: true));
      expect(st.key, '${c.itemId}@$h');
      expect(p.states.keys, ['${c.itemId}@$h'], reason: 'nothing is noted against print');
      expect(p.stateOf(c.itemId)!.state, MasteryState.learning, reason: 'the letter is begun');
      expect(p.sessionAccuracy, 1.0);
    });
  }

  test('the model follows after two answers in a row, never on the same card', () {
    final clock = Clock(start);
    final p = planner(clock, known(8), 's', hand: spec(shape: (_) => HandShape.near));
    final c = write(p, clock, 3, cursive: true);
    expect([for (final x in c) x.hand], [null, null, h]);
    expect(p.inSecondHand('cyrl'), isTrue);
    // And back.
    final back = write(p, clock, 3, cursive: false).where((c) => c.reads == null).toList();
    expect([for (final x in back) x.hand], [h, h, null]);
  });

  test('one answer in the other hand changes nothing, nor does a shape both share', () {
    final clock = Clock(start);
    final p = planner(clock, known(8), 's', hand: spec(shape: (_) => HandShape.near), withWords: false);
    write(p, clock, 1, cursive: true);
    expect(write(p, clock, 4, cursive: false).every((c) => c.hand == null), isTrue);
  });

  test('a chosen hand stays, whatever is written', () {
    for (final (choice, hand) in [(HandChoice.first, null), (HandChoice.second, h)]) {
      final clock = Clock(start);
      final p = planner(clock, known(8), 's', hand: spec(choice: choice, shape: (_) => HandShape.near), withWords: false);
      final cards = write(p, clock, 20, cursive: choice == HandChoice.first);
      expect({for (final c in cards) c.hand}, {hand}, reason: '$choice');
    }
  });

  test('a new session shows the hand written last', () {
    final clock = Clock(start);
    final a = planner(clock, known(8), 'a', hand: spec(shape: (_) => HandShape.near), withWords: false);
    write(a, clock, 8, cursive: true);
    clock.advance(const Duration(hours: 20));
    final b = planner(clock, Map.of(a.states), 'b', hand: spec(shape: (_) => HandShape.near), withWords: false);
    expect(b.next()!.hand, h);
  });

  test('someone who writes only cursive gets on as fast as someone who writes only print', () {
    int acquired(bool cursive) {
      final clock = Clock(start);
      final p = planner(clock, const {}, 's', hand: spec(shape: (_) => HandShape.near));
      write(p, clock, 90, cursive: cursive);
      return letters.where((l) => p.stateOf(l.id)?.state.isAcquiredOrBetter ?? false).length;
    }

    final print = acquired(false), cursive = acquired(true);
    expect(print, greaterThan(10));
    expect(cursive, greaterThanOrEqualTo(print - 1));
  });

  test('a script without a second hand has no other hand', () {
    final clock = Clock(start);
    final p = planner(clock, known(8), 's');
    final c = p.next()!;
    expect(p.hasTwoHands(c), isFalse);
    expect(p.canSwitchHand(c), isFalse);
    expect(simulate(p, clock, 60, legible: (c, _) => true).where(second), isEmpty);
  });

  group('having changed to cursive', () {
    test('letters known in print are learned there, alike ones first, one card in three', () {
      final clock = Clock(start);
      final p = planner(clock, known(12), 's', hand: spec(choice: HandChoice.second), withWords: false);
      final cards = write(p, clock, 60, cursive: true);
      final taught = [for (final (i, c) in cards.indexed) if (c.teaches) i];
      expect(taught, isNotEmpty);
      for (final (n, i) in taught.indexed.skip(1)) {
        expect(i - taught[n - 1], greaterThanOrEqualTo(3));
      }
      expect(spec().shapes[cards[taught.first].itemId], HandShape.same);
      expect(cards[taught.first].assistance, Assistance.recall, reason: 'one shape: asked at once');
    });

    test('one recall is enough where the shape is one', () {
      final clock = Clock(start);
      final p = planner(clock, known(8), 's', hand: spec(choice: HandChoice.second, shape: (_) => HandShape.same), withWords: false);
      final c = write(p, clock, 1, cursive: true).single;
      expect(p.states['${c.itemId}@$h']!.state, MasteryState.acquired);
    });

    test('a letter failed there keeps its print', () {
      final clock = Clock(start);
      final p = planner(clock, known(8), 's', hand: spec(choice: HandChoice.second, shape: (_) => HandShape.fresh), withWords: false);
      Card c;
      do {
        c = p.next()!;
        p.recordOutcome(outcome(c, clock, legible: !c.teaches));
        clock.advance(const Duration(seconds: 20));
      } while (!c.teaches);
      expect(p.states[c.itemId]!.state.isAcquiredOrBetter, isTrue);
      expect(p.states['${c.itemId}@$h']!.state, MasteryState.learning);
    });
  });

  group('words', () {
    test('are right in either hand, and shown in the hand written', () {
      final clock = Clock(start);
      final p = planner(clock, known(30), 's', hand: spec(shape: (_) => HandShape.near));
      final w = write(p, clock, 40, cursive: true).where((c) => c.isWord).toList();
      expect(w, isNotEmpty);
      expect(w.last.hand, h);
      expect(p.states[w.last.itemId]!.recent.last.legible, isTrue);
      expect(p.states.keys.where((k) => k.startsWith('word.') && k.contains('@')), isEmpty, reason: 'a word has one record');
    });

    test('words in cursive are read, and "I can\'t read it" brings them back sooner', () {
      final clock = Clock(start);
      final p = planner(clock, known(30, cursive: true), 's', hand: spec(choice: HandChoice.first));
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

  test('ten switches leave every record as it was, and the help asked too', () {
    final clock = Clock(start);
    final p = planner(clock, known(8), 's', hand: spec());
    final first = p.next()!;
    final before = {for (final e in p.states.entries) e.key: e.value.toJson().toString()};
    for (var i = 0; i < 10; i++) {
      final c = p.switchHand(i.isEven ? h : null);
      expect(c.hand, i.isEven ? h : null);
      expect(c.assistance, first.assistance);
    }
    expect({for (final e in p.states.entries) e.key: e.value.toJson().toString()}, before);
    expect(p.takeChanged(), isEmpty);
  });

  test('a letter counts by the better of its hands', () {
    final better = byBetterHand({
      'a': const ItemState(key: 'a'),
      'a@$h': acquiredState('a@$h', start),
      'b': acquiredState('b', start),
      'b@$h': const ItemState(key: 'b@$h'),
    });
    expect(better.keys.toSet(), {'a', 'b'});
    expect(better.values.every((s) => s.state.isAcquiredOrBetter), isTrue);
  });

  test('a second-hand key never collides with a first-hand one', () {
    expect(isHandKey('cyrl-1'), isFalse);
    expect(isHandKey(spec().keyOf('cyrl-1')), isTrue);
  });
}
