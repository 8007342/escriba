import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

ItemState withRecent(ItemState s, List<AttemptRecord> recent) =>
    ItemState(key: s.key, progress: s.progress, card: s.card, recent: recent);

void main() {
  const sec = Duration(seconds: 1);
  Duration x(double r) => Duration(microseconds: (1e6 * r).round());

  group('speed score', () {
    test('Scenario: speed score values (1×, 1.5×, 2×, 3×)', () {
      expect(speedScore(sec, sec), 1);
      expect(speedScore(x(0.5), sec), 1, reason: 'racing does not pay');
      expect(speedScore(x(1.5), sec), closeTo(0.631, 0.001));
      expect(speedScore(x(2), sec), closeTo(0.369, 0.001));
      expect(speedScore(x(3), sec), closeTo(0, 1e-9));
      expect(speedScore(x(4), sec), 0);
    });

    test('Scenario: distracted learner — outliers have no speed score', () {
      expect(speedScore(x(6.5), sec), isNull);
      expect(speedScore(x(1.2), sec, longestPause: const Duration(seconds: 12)), isNull);
      expect(speedScore(Duration.zero, sec), isNull);
    });

    test('depends only on the ratio to the expected time', () {
      // Only the ratio T / T_exp matters.
      final s2 = speedScore(x(2), sec)!, s4 = speedScore(x(4), x(2))!;
      expect(s2, closeTo(s4, 1e-12));
    });
  });

  group('accuracy and proficiency', () {
    test('accuracy is 0 when illegible and renormalises missing parts', () {
      expect(accuracyScore(legible: false, shape: 1), 0);
      expect(accuracyScore(legible: true, shape: 0.9), closeTo(0.9, 1e-12));
      expect(
        accuracyScore(legible: true, shape: 1, proportion: 0.5, position: 0.5, orderCorrect: false),
        closeTo(0.6 + 0.1, 1e-12),
      );
    });

    test('Scenario: speed weighs more for sentences (A = 1 at 2×)', () {
      final s = speedScore(x(2), sec);
      expect(proficiency(1, s, FluencyTier.letters), closeTo(0.842, 0.001));
      expect(proficiency(1, s, FluencyTier.words), closeTo(0.779, 0.001));
      expect(proficiency(1, s, FluencyTier.sentences), closeTo(0.684, 0.001));
    });

    test('Scenario: speed cannot buy accuracy', () {
      expect(proficiency(0, speedScore(x(0.5), sec), FluencyTier.sentences), 0);
      expect(proficiency(0.8, null, FluencyTier.sentences), 0.8);
      expect(FluencyTier.letters.speedWeight, 0.25);
      expect(FluencyTier.words.speedWeight, 0.35);
      expect(FluencyTier.sentences.speedWeight, 0.5);
    });
  });

  group('fluency per tier', () {
    final t0 = DateTime.utc(2026, 5, 1, 9);
    const baseline = Baseline(lettersPerMinute: 60, secondsPerStroke: 0.5);
    // rec(): expected 2 s; ratio scales the duration.
    List<AttemptRecord> recalls(int n, {int illegible = 0, double ratio = 1.0}) => [
      for (var i = 0; i < n; i++)
        rec(
          Assistance.recall,
          t0.add(Duration(minutes: i)),
          legible: i >= illegible,
          ratio: ratio,
        ),
    ];

    test('CUPM is correct units per minute over the last 20 recalls', () {
      final f = tierFluency([...recalls(25), rec(Assistance.copy, t0)], baseline)!;
      expect(f.attempts, 20);
      expect(f.correctUnitsPerMinute, closeTo(30, 1e-9)); // 20 letters in 40 s
      expect(f.relative, closeTo(0.5, 1e-9));
      expect(f.accuracy, 1);
      expect(f.speedCounts, isTrue);
      expect(f.medianSpeed, 1);
    });

    test('Scenario: fast but sloppy — speed is not credited below 85% accuracy', () {
      // 80% legible at 1 s per letter: 16 correct in 20 s = 48 cpm (80%).
      final f = tierFluency(recalls(20, illegible: 4, ratio: 0.5), baseline)!;
      expect(f.accuracy, closeTo(0.8, 1e-9));
      expect(f.relative, closeTo(0.8, 1e-9));
      expect(f.speedCounts, isFalse);
      expect(f.creditedRelative, 0);
    });

    test('Scenario: fast and accurate — sentence tiers unlock', () {
      // 18 of 20 legible (90%) at 1.6 s per letter: 18 / 32 s = 33.75 cpm (56%).
      final rs = recalls(20, illegible: 2, ratio: 0.8);
      final f = tierFluency(rs, baseline)!;
      expect(f.accuracy, closeTo(0.9, 1e-9));
      expect(f.relative, closeTo(18 / 32 * 60 / 60, 1e-9)); // 33.75 cpm / 60
      expect(f.speedCounts, isTrue);

      final items = [for (var i = 0; i < 6; i++) item('arab-$i', 'arab', order: i, group: 'g1')];
      final states = {
        for (final (i, it) in items.indexed)
          it.stateKey: withRecent(acquiredState(it.stateKey, t0), [
            for (var k = 0; k < rs.length; k++)
              if (k % items.length == i) rs[k],
          ]),
      };
      final tiers = const UnlockEvaluator().unlockedTiers(scriptItems: items, states: states, baseline: baseline);
      expect(tiers, contains(ContentTier.sentences));
      expect(tiers, isNot(contains(ContentTier.shortParagraphs)));

      final sloppy = recalls(20, illegible: 4, ratio: 0.5);
      final sloppyStates = {
        for (final (i, it) in items.indexed)
          it.stateKey: withRecent(acquiredState(it.stateKey, t0), [
            for (var k = 0; k < sloppy.length; k++)
              if (k % items.length == i) sloppy[k],
          ]),
      };
      final locked = const UnlockEvaluator().unlockedTiers(
        scriptItems: items,
        states: sloppyStates,
        baseline: baseline,
      );
      expect(locked, isNot(contains(ContentTier.sentences)));
    });

    test('outliers are left out of the time sum', () {
      final f = tierFluency([
        ...recalls(5),
        rec(Assistance.recall, t0.add(const Duration(hours: 1)), ratio: 10),
      ], baseline)!;
      expect(f.attempts, 6);
      expect(f.correctUnitsPerMinute, closeTo(30, 1e-9));
    });
  });
}
