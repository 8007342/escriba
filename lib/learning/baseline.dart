import 'models.dart';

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
