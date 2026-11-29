import 'assistance.dart';

/// The learning engine's own view of a practice item (glyph, form or word).
///
/// Built by the content layer; the engine never imports `lib/content`.
class LearningItem {
  const LearningItem({
    required this.id,
    required this.script,
    required this.strokeCount,
    required this.order,
    this.teachingGroup,
    this.sharedId,
    this.variantOf,
  });

  /// Unique item id.
  final String id;

  /// Target script id (e.g. `arab`, `cyrl`, `hans`, `hant`, `jpan-kanji`).
  final String script;

  /// Number of strokes (Han standard count; Arabic body strokes + dot groups).
  final int strokeCount;

  /// Teaching order within the script, as the content pack declares it.
  final int order;

  /// Teaching group (shape family, kana row, ...). The group of the item
  /// with the lowest [order] is the script's first teaching group.
  final String? teachingGroup;

  /// Items identical across scripts (Simplified/Traditional 人) share this
  /// id: they are practised once and share one item state.
  final String? sharedId;

  /// Id of the item this one is a variant of (Traditional 學 → Simplified
  /// 学). Scheduled only after that item is acquired, when both scripts are
  /// selected targets.
  final String? variantOf;

  /// Key under which this item's state is stored: [sharedId] when the item
  /// is shared across scripts, otherwise [id].
  String get stateKey => sharedId ?? id;

  @override
  String toString() => 'LearningItem($id, $script)';
}

/// The graded result of one attempt, as reported by grading/UX.
class AttemptOutcome {
  const AttemptOutcome({
    required this.itemId,
    required this.script,
    required this.level,
    required this.legible,
    required this.shapeScore,
    this.orderCorrect,
    required this.duration,
    required this.at,
  });

  final String itemId;
  final String script;
  final Assistance level;
  final bool legible;

  /// 0..1 shape score.
  final double shapeScore;

  /// Stroke-order verdict; null when the item has no stroke data.
  final bool? orderCorrect;
  final Duration duration;
  final DateTime at;
}

/// An attempt as the engine stores it: the outcome plus the context the
/// mastery rules need (session, interleaving gap, expected time, and the
/// FSRS interval after the attempt).
class AttemptRecord {
  const AttemptRecord({
    required this.level,
    required this.legible,
    required this.shapeScore,
    this.orderCorrect,
    required this.duration,
    required this.at,
    required this.sessionId,
    this.gap,
    required this.expected,
    this.intervalDays,
  });

  factory AttemptRecord.fromOutcome(
    AttemptOutcome o, {
    required String sessionId,
    required Duration expected,
    int? gap,
  }) =>
      AttemptRecord(
        level: o.level,
        legible: o.legible,
        shapeScore: o.shapeScore,
        orderCorrect: o.orderCorrect,
        duration: o.duration,
        at: o.at,
        sessionId: sessionId,
        gap: gap,
        expected: expected,
      );

  final Assistance level;
  final bool legible;
  final double shapeScore;
  final bool? orderCorrect;
  final Duration duration;
  final DateTime at;
  final String sessionId;

  /// Number of cards on other items since this item's previous attempt in
  /// the same session; null for the first attempt of the session.
  final int? gap;

  /// Expected writing time at the moment of the attempt.
  final Duration expected;

  /// FSRS interval (days, fractional) scheduled after this attempt, when it
  /// updated the card.
  final double? intervalDays;

  /// Attempt time divided by expected time.
  double get timeRatio => expected.inMicroseconds <= 0
      ? 1.0
      : duration.inMicroseconds / expected.inMicroseconds;

  AttemptRecord withInterval(double? days) => AttemptRecord(
        level: level,
        legible: legible,
        shapeScore: shapeScore,
        orderCorrect: orderCorrect,
        duration: duration,
        at: at,
        sessionId: sessionId,
        gap: gap,
        expected: expected,
        intervalDays: days,
      );

  Map<String, dynamic> toJson() => {
        'level': level.toJson(),
        'legible': legible,
        'shape': shapeScore,
        if (orderCorrect != null) 'order': orderCorrect,
        'ms': duration.inMilliseconds,
        'at': at.toIso8601String(),
        'session': sessionId,
        if (gap != null) 'gap': gap,
        'expectedMs': expected.inMilliseconds,
        if (intervalDays != null) 'intervalDays': intervalDays,
      };

  factory AttemptRecord.fromJson(Map<String, dynamic> j) => AttemptRecord(
        level: Assistance.fromJson(j['level'] as String),
        legible: j['legible'] as bool,
        shapeScore: (j['shape'] as num).toDouble(),
        orderCorrect: j['order'] as bool?,
        duration: Duration(milliseconds: (j['ms'] as num).toInt()),
        at: DateTime.parse(j['at'] as String),
        sessionId: j['session'] as String,
        gap: (j['gap'] as num?)?.toInt(),
        expected: Duration(milliseconds: (j['expectedMs'] as num).toInt()),
        intervalDays: (j['intervalDays'] as num?)?.toDouble(),
      );
}
