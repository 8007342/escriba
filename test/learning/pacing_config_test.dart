import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  group('PacingConfig', () {
    test('holds every spec threshold', () {
      const c = PacingConfig();
      expect(c.noveltyStart, 1.5);
      expect(c.noveltyEnd, 1.0);
      expect(c.newItemsPerSession(LearnerProfile.adult), 4);
      expect(c.newItemsPerSession(LearnerProfile.child), inInclusiveRange(2, 3));
      expect(c.recallAccuracyGate, 0.85);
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
    test('letters per minute and mean time per stroke', () {
      final b = Baseline.fromCalibration(
        alphabetLetters: 40,
        alphabetDuration: const Duration(seconds: 30),
        samples: const [
          CalibrationSample(strokes: 2, duration: Duration(milliseconds: 1000)),
          CalibrationSample(strokes: 3, duration: Duration(milliseconds: 1000)),
        ],
      );
      expect(b.lettersPerMinute, closeTo(80, 1e-9));
      expect(b.secondsPerStroke, closeTo(0.4, 1e-9));
    });

    test('alphabet task capped at 60 s, at most 10 samples used', () {
      final b = Baseline.fromCalibration(
        alphabetLetters: 60,
        alphabetDuration: const Duration(seconds: 90),
        samples: [
          for (var i = 0; i < 10; i++)
            const CalibrationSample(
                strokes: 1, duration: Duration(milliseconds: 500)),
          const CalibrationSample(strokes: 1, duration: Duration(seconds: 50)),
        ],
      );
      expect(b.lettersPerMinute, closeTo(60, 1e-9));
      expect(b.secondsPerStroke, closeTo(0.5, 1e-9));
    });

    test('children without an alphabet task: lpm from the samples', () {
      final b = Baseline.fromCalibration(samples: const [
        CalibrationSample(strokes: 2, duration: Duration(seconds: 2)),
        CalibrationSample(strokes: 2, duration: Duration(seconds: 4)),
      ]);
      expect(b.lettersPerMinute, closeTo(20, 1e-9));
      expect(b.secondsPerStroke, closeTo(1.5, 1e-9));
    });

    test('rejects an empty calibration', () {
      expect(() => Baseline.fromCalibration(samples: const []),
          throwsArgumentError);
    });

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
