import 'models.dart';

/// One timed familiar letter from the calibration copy task.
class CalibrationSample {
  const CalibrationSample({required this.strokes, required this.duration});
  final int strokes;
  final Duration duration;
}

/// The learner's personal writing speed in a known script.
class Baseline {
  const Baseline({
    required this.lettersPerMinute,
    required this.secondsPerStroke,
    this.measuredAt,
  });

  /// Known-script alphabet-task letters per minute (`ALPM_known`).
  final double lettersPerMinute;

  /// Mean time per stroke, including pen-up transitions (`t_stroke`).
  final double secondsPerStroke;
  final DateTime? measuredAt;

  /// Computes a baseline from a calibration run.
  ///
  /// - [alphabetLetters] legible letters written in [alphabetDuration]
  ///   (≤ 60 s) of the alphabet task. Omit both for children who cannot
  ///   yet write letters: letters per minute is then derived from the copy
  ///   samples (60 / mean seconds per letter).
  /// - [samples]: up to 10 timed familiar letters (extra samples are
  ///   ignored). Seconds per stroke is the *mean* (total time / total
  ///   strokes), as the practice-session spec states.
  factory Baseline.fromCalibration({
    int? alphabetLetters,
    Duration? alphabetDuration,
    required List<CalibrationSample> samples,
    DateTime? measuredAt,
    int maxSamples = 10,
    Duration maxAlphabetDuration = const Duration(seconds: 60),
  }) {
    final used = samples.take(maxSamples).where((s) => s.strokes > 0).toList();
    if (used.isEmpty) {
      throw ArgumentError('Calibration needs at least one timed letter');
    }
    final totalStrokes = used.fold<int>(0, (a, s) => a + s.strokes);
    final totalSeconds =
        used.fold<double>(0, (a, s) => a + s.duration.inMicroseconds / 1e6);
    final sps = totalSeconds / totalStrokes;

    double lpm;
    if (alphabetLetters != null && alphabetDuration != null) {
      var d = alphabetDuration;
      if (d > maxAlphabetDuration) d = maxAlphabetDuration;
      final minutes = d.inMicroseconds / 6e7;
      if (minutes <= 0) throw ArgumentError('Alphabet duration must be > 0');
      lpm = alphabetLetters / minutes;
    } else {
      lpm = 60 / (totalSeconds / used.length);
    }
    return Baseline(
        lettersPerMinute: lpm, secondsPerStroke: sps, measuredAt: measuredAt);
  }

  Map<String, dynamic> toJson() => {
        'lpm': lettersPerMinute,
        'secondsPerStroke': secondsPerStroke,
        if (measuredAt != null) 'measuredAt': measuredAt!.toIso8601String(),
      };

  factory Baseline.fromJson(Map<String, dynamic> j) => Baseline(
        lettersPerMinute: (j['lpm'] as num).toDouble(),
        secondsPerStroke: (j['secondsPerStroke'] as num).toDouble(),
        measuredAt: j['measuredAt'] == null
            ? null
            : DateTime.parse(j['measuredAt'] as String),
      );
}

/// Expected writing time: strokes × baseline seconds per stroke × novelty.
Duration expectedTime(
    LearningItem item, Baseline baseline, double noveltyFactor) {
  final strokes = item.strokeCount < 1 ? 1 : item.strokeCount;
  final seconds = strokes * baseline.secondsPerStroke * noveltyFactor;
  return Duration(microseconds: (seconds * 1e6).round());
}
