// "More of …" on the run overview: the planner weights its choices toward
// what the learner circled, without breaking the hard rules (placement
// first, due reviews first, new-item caps and gates, interleaving).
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

  SessionPlanner planner(
    Clock clock, {
    Map<String, ItemState> states = const {},
    PracticePreferences preferences = PracticePreferences.none,
  }) => SessionPlanner(
    itemsByScript: items,
    wordsByScript: words,
    states: states,
    targets: scripts,
    baseline: baseline,
    now: clock.now,
    sessionId: 'today',
    scheduler: testScheduler(),
    preferences: preferences,
  );

  /// The first 6 letters of each script acquired [ago].
  Map<String, ItemState> acquired(Duration ago) => {
    for (final s in scripts)
      for (final l in items[s]!.take(6)) l.stateKey: acquiredState(l.stateKey, start.subtract(ago)),
  };

  int count(List<Card> cards, bool Function(Card) f) => cards.where(f).length;

  group('stored preferences', () {
    test('round-trip through JSON, and anything unreadable is no preference', () {
      final p = PracticePreferences.none.withScript('cyrl', true).withKind(CardKind.words, true);
      expect(PracticePreferences.fromJson(p.toJson()), p);
      expect(PracticePreferences.fromJson(null), PracticePreferences.none);
      expect(PracticePreferences.fromJson('junk'), PracticePreferences.none);
      expect(PracticePreferences.fromJson({'kinds': ['words', 'bogus', 3]}).kinds, {CardKind.words});
      expect(p.withScript('cyrl', false).scripts, isEmpty);
    });
  });

  group('the planner honours "more of"', () {
    test('a preferred script gets about twice the cards, still never three in a row', () {
      final states = acquired(const Duration(hours: 3));
      final c0 = Clock(start);
      final base = simulate(planner(c0, states: states), c0, 60);
      final clock = Clock(start);
      final more = simulate(
        planner(clock, states: states, preferences: const PracticePreferences(scripts: {'cyrl'})),
        clock,
        60,
      );
      final before = count(base, (c) => c.script == 'cyrl');
      final after = count(more, (c) => c.script == 'cyrl');
      expect(after, greaterThan(before + 8), reason: 'cyrl $before → $after of 60');
      expect(after, greaterThan(count(more, (c) => c.script == 'arab')));
      expect(maxConsecutiveSameScript(more), lessThanOrEqualTo(2));
    });

    test('more words raises the word share; more letters lowers it', () {
      final states = acquired(const Duration(hours: 3));
      List<Card> run(PracticePreferences p) {
        final clock = Clock(start);
        return simulate(planner(clock, states: states, preferences: p), clock, 60);
      }

      final base = count(run(PracticePreferences.none), (c) => c.isWord);
      final words = count(run(const PracticePreferences(kinds: {CardKind.words})), (c) => c.isWord);
      final letters = count(run(const PracticePreferences(kinds: {CardKind.letters})), (c) => c.isWord);
      expect(words, greaterThan(base), reason: 'words: $base → $words');
      expect(letters, lessThan(base), reason: 'letters: $base → $letters');
    });

    test('more reviews mixes early reviews in when nothing is due', () {
      final states = acquired(const Duration(hours: 3));
      List<Card> run(PracticePreferences p) {
        final clock = Clock(start);
        return simulate(planner(clock, states: states, preferences: p), clock, 30);
      }

      bool early(Card c) => c.purpose == CardPurpose.consolidation;
      final base = count(run(PracticePreferences.none), early);
      final more = count(run(const PracticePreferences(kinds: {CardKind.reviews})), early);
      expect(more, greaterThan(base), reason: 'early reviews: $base → $more');
      expect(more, lessThanOrEqualTo(30 * 0.4));
    });

    test('due reviews still come first, whatever is preferred', () {
      final states = acquired(const Duration(days: 30));
      final clock = Clock(start);
      final p = planner(
        clock,
        states: states,
        preferences: const PracticePreferences(scripts: {'hebr'}, kinds: {CardKind.words, CardKind.newLetters}),
      );
      final cards = simulate(p, clock, 6);
      expect(cards.every((c) => c.isReview), isTrue, reason: '$cards');
    });

    test('more new letters never passes the session cap or the batch maximum', () {
      final clock = Clock(start);
      final p = planner(clock, preferences: const PracticePreferences(kinds: {CardKind.newLetters}));
      final cards = simulate(p, clock, 80);
      expect(p.introducedCount, lessThanOrEqualTo(const PacingConfig().sessionNewItemsAdult));
      expect(maxConsecutiveSameScript(cards), lessThanOrEqualTo(2));
      // The first batch is one bigger than without the preference.
      final c0 = Clock(start);
      final plain = simulate(planner(c0), c0, 8);
      expect(count(cards.take(8).toList(), (c) => c.isNew), greaterThanOrEqualTo(count(plain, (c) => c.isNew)));
    });

    test('a preference changed mid-run applies from the next card', () {
      final states = acquired(const Duration(hours: 3));
      final clock = Clock(start);
      final p = planner(clock, states: states);
      simulate(p, clock, 10);
      p.preferences = const PracticePreferences(scripts: {'arab'});
      final next = simulate(p, clock, 30);
      expect(count(next, (c) => c.script == 'arab'), greaterThan(count(next, (c) => c.script == 'hebr')));
    });
  });
}
