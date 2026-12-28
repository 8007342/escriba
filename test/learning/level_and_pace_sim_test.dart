// Numbers the planner without a HandReader must reach (see level_and_pace_sim.dart).
import 'package:flutter_test/flutter_test.dart';

import 'level_and_pace_sim.dart';

void main() {
  setUpAll(loadDecks);

  // Medians and means over the five seeds. In brackets: the prototype, then
  // today's planner.
  group('find-your-level', () {
    final beginner = learners[0], quick = learners[1], slow = learners[2];
    final half = learners[3], patchy = learners[4], expert = learners[5];

    test('a returning expert is placed without being asked', () {
      final one = runs(single, expert, maxCards: 300);
      expect(med(one.map((r) => r.placed)), lessThanOrEqualTo(20)); // 12, 154
      expect(med(one.map((r) => r.lAll)), lessThanOrEqualTo(30)); // 20, 164
      expect(mean(one, (r) => r.wrongCredit), 0);
      final three = runs(several, expert, maxCards: 300);
      // One refused answer is enough to double it: many short runs.
      final all = [for (var seed = 1; seed <= 25; seed++) run([for (final s in several) decks[s]!], expert, seed: seed, maxCards: 120).lAll];
      expect(med(all), lessThanOrEqualTo(45)); // 28, 508
      expect(mean(three, (r) => r.acquiredAt300), greaterThanOrEqualTo(100)); // 106, 58
    });

    test('a learner who knows part of a script is placed, and nothing they do not know is credited', () {
      final h = runs(single, half, maxCards: 300);
      expect(med(h.map((r) => r.placed)), lessThanOrEqualTo(15)); // 8, 88
      expect(mean(h, (r) => r.wrongCredit), lessThanOrEqualTo(0.5)); // 0, 0
      final p = runs(single, patchy, asked: true, maxCards: 300);
      expect(mean(p, (r) => r.wrongCredit), lessThanOrEqualTo(1)); // 0.2, 11
      expect(med(p.map((r) => r.placed)), lessThanOrEqualTo(220)); // 169, 3 with 11 letters wrong
      final j = runs(['jpan'], half, maxCards: 300);
      expect(mean(j, (r) => r.shortRounds), lessThanOrEqualTo(3)); // 1.4, 0.4
      expect(mean(j, (r) => r.failed) / 300, lessThanOrEqualTo(0.20)); // 0.14, 0.07
    });

    test('a beginner gets new letters as fast as they are learned', () {
      final q = runs(single, quick);
      expect(mean(q, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(26)); // 31.2, 14.0
      expect(med(q.map((r) => r.lAll)), lessThanOrEqualTo(360)); // 284, over 900
      expect(med(q.map((r) => r.plateau)), lessThanOrEqualTo(80)); // 34, 339
      final b = runs(single, beginner);
      expect(mean(b, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(20)); // 24.2, 17.0
      expect(med(b.map((r) => r.lAll)), lessThanOrEqualTo(500)); // 398, over 900
    });

    test('one script alone is not far behind three', () {
      final one = mean(runs(single, quick, maxCards: 300), (r) => r.acquiredAt300);
      final three = mean(runs(several, quick, maxCards: 300), (r) => r.acquiredAt300);
      expect(one / three, greaterThanOrEqualTo(0.75)); // 0.84, 0.54
    });

    test('a second hand does not take the first hand\'s new letters', () {
      final q = runs(single, quick, hands: true, maxCards: 300, seeds: twentySeeds);
      // Five runs scatter by 1.5 letters; forty give 25.3 (standard error 0.5).
      expect(mean(q, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(23.5)); // 31.0, 12.6
    });

    test('a day does not open on a row of letters to review', () {
      final e = runs(single, expert, asked: true, maxCards: 600);
      expect(med(e.map((r) => r.openRun)), lessThanOrEqualTo(2)); // 0, 10
      expect(mean(e, (r) => r.letterReviewCards) / 300, lessThanOrEqualTo(0.03)); // 0.00, 0.13
      final h = runs(single, half, maxCards: 600, seeds: twentySeeds);
      expect(med(h.map((r) => r.openRun)), lessThanOrEqualTo(2)); // 0, 10
    });

    test('a learner who needs more time loses nothing', () {
      final s = runs(single, slow, maxCards: 300);
      expect(mean(s, (r) => r.acquiredRefAt300), greaterThanOrEqualTo(10)); // 11.6, 11.6
      expect(mean(s, (r) => r.failed) / 300, lessThanOrEqualTo(0.27)); // 0.25, 0.23
    });
  });
}
