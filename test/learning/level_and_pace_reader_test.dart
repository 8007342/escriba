// The planner with a HandReader, for uneven people (see level_and_pace_sim.dart).
import 'package:flutter_test/flutter_test.dart';

import 'level_and_pace_sim.dart';

void main() {
  setUpAll(loadDecks);

  test('uneven people: asked and fixed rules, then read from the hand', () {
    final lines = <String>[header];
    for (final who in learners) {
      for (final scripts in [single, several]) {
        for (final reads in [false, true]) {
          lines.add(row('${reads ? 'READ ' : 'asked'} ${who.name}/${scripts.length}', runs(scripts, who, reads: reads, friendly: true, real: true, maxCards: 600)));
        }
      }
    }
    for (final reads in [false, true]) {
      for (final who in learners) {
        final r = runs(several, who, reads: reads, friendly: true, real: true, maxCards: 300);
        lines.add('F reads=$reads ${who.name}: understood words in 150 cards ${mean(r, (x) => x.friendlyWords)}, wrong credit ${mean(r, (x) => x.wrongCredit)}');
      }
    }
    // ignore: avoid_print
    print(lines.join('\n'));
  }, timeout: const Timeout(Duration(minutes: 5)));

  group('reads-your-hand', () {
    final byName = {for (final w in learners) w.name: w};
    List<Result> go(String who, List<String> scripts, bool reads, {int cards = 300}) => runs(scripts, byName[who]!,
        reads: reads, friendly: true, real: true, maxCards: cards, seeds: [for (var i = 1; i <= 12; i++) i]);

    test('beginners learn as fast as with fixed rules, and fail less', () {
      for (final who in ['complete beginner', 'quick beginner', 'slow learner']) {
        final fixed = go(who, single, false), read = go(who, single, true);
        expect(mean(read, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(0.88 * mean(fixed, (r) => r.acquiredRefAt300)), reason: who);
        expect(mean(read, (r) => r.failed), lessThanOrEqualTo(0.85 * mean(fixed, (r) => r.failed)), reason: who);
      }
    });

    test('words the learner already understands come soon', () {
      final fixed = go('complete beginner', several, false, cards: 150), read = go('complete beginner', several, true, cards: 150);
      expect(mean(read, (r) => r.friendlyWords), greaterThanOrEqualTo(5));
      expect(mean(read, (r) => r.friendlyWords), greaterThanOrEqualTo(2 * mean(fixed, (r) => r.friendlyWords)));
    });

    test('who knows the letters is found out without a question, and nothing is credited wrongly', () {
      final expert = go('returning expert', single, true);
      expect(med(expert.map((r) => r.placed)), lessThanOrEqualTo(30));
      expect(med(expert.map((r) => r.lAll)), lessThanOrEqualTo(45));
      for (final who in ['returning expert', 'half-knower', 'patchy knower', 'complete beginner']) {
        expect(mean(go(who, single, true), (r) => r.wrongCredit), lessThanOrEqualTo(0.5), reason: who);
      }
    });
  });
}
