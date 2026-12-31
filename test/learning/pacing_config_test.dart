import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  group('PacingConfig', () {
    test('holds every spec threshold', () {
      const c = PacingConfig();
      expect(c.noveltyStart, 1.5);
      expect(c.noveltyEnd, 1.0);
      expect(c.newItemsPerSession(LearnerProfile.adult), 5);
      expect(c.newItemsPerSession(LearnerProfile.child), inInclusiveRange(2, 3));
      expect(c.recallAccuracyGate(LearnerProfile.child), 0.85);
      expect([c.wordShareMeeting, c.metAfterCards, c.metNotAcquiredMax, c.helpedGap, c.handFollowsAfter], [0.25, 3, 12, 4, 2]);
      expect([c.untidyLow, c.untidyCoverage], [0.60, 0.65]);
      expect(c.reviewShare, 0.70);
      expect(c.stopNewBelowAccuracy, 0.70);
      expect([
        c.tracesToAdvance,
        c.copiesToAdvance,
        c.coverWriteComparesToAdvance,
        c.recallsToAcquire
      ], [2, 2, 2, 3]);
      expect(c.interleavedRecallsToAcquire, 2);
      expect(c.masteryDays, 3);
      expect(c.masteryMinDaysAfterAcquisition, 3);
      expect(c.masteryShapeScore, 0.85);
      expect(c.masteryTimeRatio, 1.5);
      expect(c.fluentTimeRatio, 1.2);
      expect(c.fluentMinIntervalDays, 21);
      expect(c.dropBackConsecutiveFails, 2);
      expect(c.dropToCopyFails, 3);
      expect(c.dropToCopyWindow, const Duration(days: 7));
      expect(c.desiredRetention, 0.90);
      expect(c.wordsUnlockAcquiredShare, 0.80);
      expect(c.sentenceUnlockSpeedShare, 0.50);
      expect(c.paragraphUnlockSpeedShare, 0.70);
    });

    test('every number that depends on the profile', () {
      const c = PacingConfig();
      List<Object> of(LearnerProfile p) => [
            c.newItemsPerSession(p),
            c.batchMin(p),
            c.batchMax(p),
            c.sessionNewItems(p),
            c.sessionNewItemsStep(p),
            c.sessionNewItemsCeiling(p),
            c.roundCards(p),
            c.rungSkip(p),
            c.probeMaxCards(p),
            c.startsGuided(p),
            c.accelerates(p),
            c.opensEveryScript(p),
          ];
      expect(of(LearnerProfile.adult), [5, 3, 8, 24, 4, 32, 30, 2, 8, false, true, true]);
      expect(of(LearnerProfile.child), [2, 2, 3, 4, 0, 4, 12, 1, 5, true, false, false]);
    });

    test('the accelerated path', () {
      const c = PacingConfig();
      expect([c.batchGrowAccuracy, c.batchQuickAbove, c.batchQuickTimeRatio], [0.95, 6, 1.2]);
      expect([c.rungSkipShape, c.rungSkipTimeRatio], [0.9, 1.2]);
      expect([c.cruisingRecallsToAcquire, c.cruisingInterleavedRecalls], [2, 1]);
      expect([c.fastTrackRecalls, c.fastTrackInterleaved, c.quickRecallsToAcquire], [2, 1, 2]);
      expect([c.wordShare, c.wordShareProficient, c.wordShareCruising], [0.25, 0.5, 0.5]);
      expect(c.maxSessionCards, 80);
    });

    test('adult new items configurable 3–5', () {
      expect(const PacingConfig(newItemsAdult: 5).newItemsAdult, 5);
      expect(() => PacingConfig(newItemsAdult: 6), throwsA(isA<AssertionError>()));
    });

    test('novelty factor starts at 1.5 and decreases toward 1.0', () {
      const c = PacingConfig();
      expect(c.noveltyFactor(0), 1.5);
      expect(c.noveltyFactor(10), closeTo(1.25, 1e-9));
      expect(c.noveltyFactor(20), closeTo(1.125, 1e-9));
      var prev = c.noveltyFactor(0);
      for (var m = 1; m <= 200; m++) {
        final k = c.noveltyFactor(m);
        expect(k, lessThan(prev));
        expect(k, greaterThanOrEqualTo(1.0));
        prev = k;
      }
      expect(c.noveltyFactor(200), closeTo(1.0, 1e-3));
    });
  });

  group('Baseline', () {
    test('JSON round trip', () {
      final b = Baseline(
          lettersPerMinute: 72.5,
          secondsPerStroke: 0.42,
          measuredAt: DateTime.utc(2026, 1, 2));
      final c = Baseline.fromJson(b.toJson());
      expect(c.lettersPerMinute, 72.5);
      expect(c.secondsPerStroke, 0.42);
      expect(c.measuredAt, DateTime.utc(2026, 1, 2));
    });
  });

  group('expectedTime', () {
    test('Scenario: faster writer, tighter target', () {
      final glyph = item('g', 'arab', strokes: 3);
      const fast = Baseline(lettersPerMinute: 80, secondsPerStroke: 0.4);
      const slow = Baseline(lettersPerMinute: 40, secondsPerStroke: 0.8);
      expect(expectedTime(glyph, fast, 1.5), const Duration(milliseconds: 1800));
      expect(expectedTime(glyph, slow, 1.5), const Duration(milliseconds: 3600));
    });
  });
}
