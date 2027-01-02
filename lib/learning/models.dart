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
    this.components = const [],
    this.madeOf = const [],
    this.accentOf,
    this.text,
    this.joinedForms = const {},
    this.lookalike = Lookalike.none,
    this.unfamiliar = false,
    this.familiarity = 0,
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

  /// Word items: the state keys of the letters it is spelled with, in
  /// writing order (empty for glyph items). A word is offered only when
  /// every one of them is acquired.
  final List<String> components;

  /// Glyph items built from others (the Korean block 나): their state keys.
  /// Who knows those can write it, though it is a card of its own.
  final List<String> madeOf;

  /// The state key of the letter this one is with a mark added (ά of α).
  final String? accentOf;

  /// Word items: the text the learner writes.
  final String? text;

  /// Word items of a joined script: the letter forms the word needs that no
  /// letter card teaches (`ب:i`, `ت:m`). A word with one the learner has not
  /// written yet starts at trace instead of recall.
  final Set<String> joinedForms;

  /// Cyrillic letters that look (and sound) like Latin ones are easier;
  /// false friends harder (Elo difficulty prior, placement probe choice).
  final Lookalike lookalike;

  /// A letter no language the learner understands uses, in an alphabet they
  /// can write (ç for an English speaker): placement never credits it, and it
  /// is introduced with its model. Such letters form groups of their own,
  /// after the others.
  final bool unfamiliar;

  /// A word the learner understands on hearing it, from a language they know
  /// (музыка, music): 0 not at all, 1 the same word.
  final double familiarity;

  /// A word (or phrase) built from glyph items.
  bool get isWord => components.isNotEmpty;

  /// Little to rehearse: a word (its letters are known already) or a single
  /// stroke. It climbs the acquisition ladder in half the cards.
  bool get isQuick => isWord || strokeCount <= 1;

  /// Key under which this item's state is stored: [sharedId] when the item
  /// is shared across scripts, otherwise [id].
  String get stateKey => sharedId ?? id;

  @override
  String toString() => 'LearningItem($id, $script)';
}

/// How a glyph relates to the Latin letter it resembles.
enum Lookalike { none, trueFriend, falseFriend }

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
    this.initiationLatencyMs,
    this.rhythmVariance,
    this.smoothness,
    this.letters,
    this.skipped = false,
    this.hinted = false,
    this.scheduled = true,
    this.inOtherHand = false,
  });

  /// Written after a glimpse of the model; and whether the answer moves the
  /// review schedule (`HelpCredit`).
  final bool hinted, scheduled;

  /// Written in the other hand of the script than the card showed.
  final bool inOtherHand;

  /// Words: whether each letter (in [LearningItem.components] order) was
  /// legible, when the grader judged the letters apart.
  final List<bool>? letters;

  /// "I don't know this one".
  final bool skipped;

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

  /// Kinematic fluency telemetry (Group 7).
  final int? initiationLatencyMs;
  final double? rhythmVariance;
  final double? smoothness;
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
    this.gate = false,
    this.initiationLatencyMs,
    this.rhythmVariance,
    this.smoothness,
    this.hinted = false,
  });

  factory AttemptRecord.fromOutcome(
    AttemptOutcome o, {
    required String sessionId,
    required Duration expected,
    int? gap,
    bool gate = false,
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
        gate: gate,
        initiationLatencyMs: o.initiationLatencyMs,
        rhythmVariance: o.rhythmVariance,
        smoothness: o.smoothness,
        hinted: o.hinted,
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

  /// Whether this recall counts toward "recent recall accuracy" (the
  /// new-item gate): a review of an item that was already acquired, or a
  /// placement / probe-first recall. Acquisition-ladder recalls do not
  /// count. Absent in records stored before the flag existed (false).
  final bool gate;
  final int? initiationLatencyMs;
  final double? rhythmVariance;
  final double? smoothness;

  /// [AttemptOutcome.hinted].
  final bool hinted;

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
        gate: gate,
        initiationLatencyMs: initiationLatencyMs,
        rhythmVariance: rhythmVariance,
        smoothness: smoothness,
        hinted: hinted,
      );

  AttemptRecord withGate(bool g) => AttemptRecord(
        level: level,
        legible: legible,
        shapeScore: shapeScore,
        orderCorrect: orderCorrect,
        duration: duration,
        at: at,
        sessionId: sessionId,
        gap: gap,
        expected: expected,
        intervalDays: intervalDays,
        gate: g,
        initiationLatencyMs: initiationLatencyMs,
        rhythmVariance: rhythmVariance,
        smoothness: smoothness,
        hinted: hinted,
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
        if (gate) 'gate': true,
        if (initiationLatencyMs != null) 'latencyMs': initiationLatencyMs,
        if (rhythmVariance != null) 'rhythmVar': rhythmVariance,
        if (smoothness != null) 'smoothness': smoothness,
        if (hinted) 'hinted': true,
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
        gate: j['gate'] as bool? ?? false,
        initiationLatencyMs: (j['latencyMs'] as num?)?.toInt(),
        rhythmVariance: (j['rhythmVar'] as num?)?.toDouble(),
        smoothness: (j['smoothness'] as num?)?.toDouble(),
        hinted: j['hinted'] as bool? ?? false,
      );
}
