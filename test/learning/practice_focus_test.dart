// What the learner wants to practise now (practice-modes "Focus"): a mode and
// some languages narrow the cards, and nothing else changes.
import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  final start = DateTime.utc(2026, 4, 1, 9);
  const scripts = ['arab', 'cyrl', 'hebr'];
  final items = {
    for (final s in scripts) s: [for (var i = 0; i < 30; i++) item('$s-$i', s, order: i, group: 'g${i ~/ 6}')],
  };
  final words = {
    for (final s in scripts)
      s: [
        for (var i = 0; i < 20; i++)
          LearningItem(
            id: 'word.$s.$i',
            script: s,
            strokeCount: 2 * (2 + i % 2),
            order: (2 + i % 2) * 100 + i,
            text: 'w$i',
            components: [for (var k = 0; k < 2 + i % 2; k++) '$s-${(i + k) % 6}'],
          ),
      ],
  };

  SessionPlanner planner(Clock clock, {Map<String, ItemState> states = const {}, PracticeFocus focus = PracticeFocus.everything}) =>
      SessionPlanner(
        config: guided,
        itemsByScript: items,
        wordsByScript: words,
        states: states,
        targets: scripts,
        baseline: baseline,
        now: clock.now,
        sessionId: 'today',
        scheduler: testScheduler(),
        focus: focus,
      );

  /// The first [n] letters of each script, acquired [ago] and next due in [due].
  Map<String, ItemState> known({int n = 6, Duration due = const Duration(days: 3), List<String> of = scripts}) => {
    for (final s in of)
      for (final l in items[s]!.take(n)) l.stateKey: dueIn(acquiredState(l.stateKey, start.subtract(const Duration(days: 4))), start.add(due)),
  };

  const letters = PracticeFocus(mode: PracticeMode.letters);
  const wordsOnly = PracticeFocus(mode: PracticeMode.words);
  const review = PracticeFocus(mode: PracticeMode.review);

  group('stored', () {
    test('round-trips; a review is never kept; anything unreadable is everything', () {
      const f = PracticeFocus(mode: PracticeMode.words, scripts: {'arab'});
      expect(PracticeFocus.fromJson(f.toJson()), f);
      expect(PracticeFocus.fromJson(review.toJson()), PracticeFocus.everything);
      for (final raw in [null, 'junk', <String, Object?>{}, {'mode': 'bogus'}, {'kinds': ['words'], 'scripts': <String>[]}]) {
        expect(PracticeFocus.fromJson(raw), PracticeFocus.everything, reason: '$raw');
      }
    });

    test('a language that is not selected any more drops out', () {
      expect(const PracticeFocus(scripts: {'arab', 'deva'}).among(scripts), ['arab']);
      expect(const PracticeFocus(scripts: {'deva'}).among(scripts), scripts);
    });
  });

  group('modes', () {
    test('letters: no words; words: no letters', () {
      for (final f in [letters, wordsOnly]) {
        final clock = Clock(start);
        final cards = simulate(planner(clock, states: known(), focus: f), clock, 60);
        expect(cards, hasLength(60));
        expect(cards.where((c) => c.isWord != (f == wordsOnly)), isEmpty, reason: '$f');
        expect(cards.any((c) => c.isNew), f == letters);
      }
    });

    test('reviews of the other kind come in after a day, one card in five', () {
      // Letters no word holds: the others are reviewed in words.
      final states = {
        ...known(n: 6),
        for (final s in scripts)
          for (final l in items[s]!.skip(6).take(4))
            l.stateKey: dueIn(acquiredState(l.stateKey, start.subtract(const Duration(days: 4))), start.subtract(const Duration(days: 2))),
      };
      final clock = Clock(start);
      final cards = simulate(planner(clock, states: states, focus: wordsOnly), clock, 65);
      final at = [for (final (i, c) in cards.indexed) if (!c.isWord) i];
      expect(at, isNotEmpty);
      for (var i = 5; i <= cards.length; i++) {
        expect(at.where((x) => x < i).length, lessThanOrEqualTo(i ~/ 5), reason: 'after $i cards');
      }
      final c2 = Clock(start);
      final soon = simulate(planner(c2, states: known(due: const Duration(hours: -2)), focus: wordsOnly), c2, 40);
      expect(soon.where((c) => !c.isWord), isEmpty);
    });

    test('review: due ones, then early ones, nothing new', () {
      final states = {...known(of: ['cyrl', 'hebr']), ...known(n: 3, of: ['arab'], due: const Duration(hours: -1))};
      final clock = Clock(start);
      final cards = simulate(planner(clock, states: states, focus: review), clock, 10);
      expect(cards, hasLength(10));
      expect(cards.take(3).every((c) => c.isReview && c.script == 'arab'), isTrue, reason: '$cards');
      expect(cards.skip(3).every((c) => c.purpose == CardPurpose.consolidation), isTrue, reason: '$cards');
      expect(cards.any((c) => c.isNew), isFalse);
    });

    test('what a beginner is offered', () {
      final p = planner(Clock(start));
      expect([for (final m in PracticeMode.values) if (p.offers(m)) m], [PracticeMode.mix, PracticeMode.letters]);
      final q = planner(Clock(start), states: known());
      expect(PracticeMode.values.every(q.offers), isTrue);
      q.focus = const PracticeFocus(scripts: {'arab'});
      expect(PracticeMode.values.every(q.offers), isTrue);
    });

    test('running dry ends nothing: the session goes on in another mode', () {
      final clock = Clock(start);
      final p = planner(clock, focus: review);
      expect(p.next(), isNull);
      expect(p.isFinished, isFalse);
      p.focus = PracticeFocus.everything;
      expect(p.next(), isNotNull);
    });
  });

  group('languages', () {
    test('only the ones in focus, and the others at once when they come back', () {
      final states = {...known(of: ['arab']), ...known(of: ['cyrl'], due: const Duration(hours: -1))};
      final clock = Clock(start);
      final p = planner(clock, states: states, focus: const PracticeFocus(scripts: {'arab'}));
      expect(simulate(p, clock, 30).map((c) => c.script).toSet(), {'arab'});
      p.focus = p.focus.allScripts();
      expect(simulate(p, clock, 2).any((c) => c.script == 'cyrl' && !c.isNew), isTrue);
    });

    test('letters begun in one language do not hold up another', () {
      final clock = Clock(start);
      final p = planner(clock, focus: const PracticeFocus(scripts: {'arab'}));
      simulate(p, clock, 5);
      p.focus = const PracticeFocus(scripts: {'cyrl'});
      final c2 = Clock(start);
      final alone = simulate(planner(c2, focus: p.focus), c2, 6);
      expect(simulate(p, clock, 6).where((c) => c.isNew).length, alone.where((c) => c.isNew).length);
    });
  });

  group('switching', () {
    test('never raises the number of new items', () {
      int introduced(bool switching) {
        final clock = Clock(start);
        final p = planner(clock, states: known());
        for (var i = 0; i < 16; i++) {
          if (switching) p.focus = [letters, PracticeFocus.everything, wordsOnly, const PracticeFocus(scripts: {'hebr'})][i % 4];
          simulate(p, clock, 5);
        }
        expect(p.introducedCount, lessThanOrEqualTo(p.sessionNewItems));
        return p.introducedCount;
      }

      // The session's limit holds in both (above); a different run of cards
      // may meet a letter or two sooner.
      expect(introduced(true), lessThanOrEqualTo(introduced(false) + 3));
    });

    test('an untouched card goes back as if it had never been shown', () {
      final clock = Clock(start);
      final p = planner(clock);
      final c = p.next()!;
      expect(c.isNew, isTrue);
      expect(p.introducedCount, 1);
      p.release();
      expect(p.introducedCount, 0);
      expect(p.issued, isEmpty);
      for (var i = 0; i < 5; i++) {
        p.next();
        p.release();
      }
      expect(p.isSetAside(c.itemId), isFalse);
      expect(p.states, isEmpty);
    });

    test('which open cards stay', () {
      final clock = Clock(start);
      final p = planner(clock, states: known());
      Card? c;
      do {
        c = simulate(p, clock, 1).first;
      } while (!c.isWord);
      p.focus = letters;
      expect(p.admits(c), isFalse);
      p.focus = wordsOnly;
      expect(p.admits(c), isTrue);
      p.focus = PracticeFocus(scripts: {scripts.firstWhere((s) => s != c!.script)});
      expect(p.admits(c), isFalse);
    });
  });
}
