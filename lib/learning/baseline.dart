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

  /// [Baseline.fromCalibration] with a sanity check for the copy task
  /// alone (no alphabet task), so one slow run cannot skew every expected
  /// time that follows:
  ///
  /// 1. samples slower than [maxLetterTime] for one familiar letter are
  ///    discarded (the learner paused, or the device lagged); if every
  ///    sample is that slow, all are kept and step 2 applies;
  /// 2. letters per minute is clamped to [minLpm]..[maxLpm] (adults:
  ///    10–120), and seconds per stroke is scaled by the same factor so the
  ///    two stay consistent.
  ///
  /// [CalibrationResult.unusual] is true when either step changed anything
  /// (the app suggests measuring again later).
  static CalibrationResult calibrate({
    required List<CalibrationSample> samples,
    DateTime? measuredAt,
    Duration maxLetterTime = const Duration(seconds: 8),
    double minLpm = 10,
    double maxLpm = 120,
    int maxSamples = 10,
  }) {
    final usable = samples.take(maxSamples).where((s) => s.strokes > 0).toList();
    if (usable.isEmpty) {
      throw ArgumentError('Calibration needs at least one timed letter');
    }
    final kept = usable.where((s) => s.duration <= maxLetterTime).toList();
    final used = kept.isEmpty ? usable : kept;
    final raw = Baseline.fromCalibration(samples: used, measuredAt: measuredAt, maxSamples: maxSamples);
    final lpm = raw.lettersPerMinute.clamp(minLpm, maxLpm).toDouble();
    final clamped = lpm != raw.lettersPerMinute;
    final b = clamped
        ? Baseline(
            lettersPerMinute: lpm,
            secondsPerStroke: raw.secondsPerStroke * raw.lettersPerMinute / lpm,
            measuredAt: measuredAt)
        : raw;
    return CalibrationResult(
      baseline: b,
      raw: raw,
      discarded: usable.length - used.length,
      clamped: clamped,
    );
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

/// A sanity-checked calibration (see [Baseline.calibrate]).
class CalibrationResult {
  const CalibrationResult({
    required this.baseline,
    required this.raw,
    required this.discarded,
    required this.clamped,
  });

  /// The baseline to store.
  final Baseline baseline;

  /// The baseline as measured from the kept samples, before clamping.
  final Baseline raw;

  /// Samples dropped as too slow.
  final int discarded;

  /// Whether letters per minute was outside the plausible range.
  final bool clamped;

  /// The pace looked unusual: measure again later.
  bool get unusual => discarded > 0 || clamped;
}

/// Expected writing time: strokes × baseline seconds per stroke × novelty.
Duration expectedTime(
    LearningItem item, Baseline baseline, double noveltyFactor) {
  final strokes = item.strokeCount < 1 ? 1 : item.strokeCount;
  final seconds = strokes * baseline.secondsPerStroke * noveltyFactor;
  return Duration(microseconds: (seconds * 1e6).round());
}
