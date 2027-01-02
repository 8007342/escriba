import 'package:fsrs/fsrs.dart' as fsrs;

import 'assistance.dart';
import 'models.dart';
import 'pacing_config.dart';

/// FSRS grade mapping (design D7):
/// Again = illegible; Easy = within 1.0× expected and shape ≥ 0.9;
/// Good = legible within 1.5×; Hard = legible but slower than 1.5×,
/// or written after a glimpse of the model.
fsrs.Rating gradeFor(AttemptRecord r,
    {PacingConfig config = const PacingConfig()}) {
  if (!r.legible) return fsrs.Rating.again;
  if (r.hinted) return fsrs.Rating.hard;
  final ratio = r.timeRatio;
  if (ratio <= config.easyTimeRatio && r.shapeScore >= config.easyShapeScore) {
    return fsrs.Rating.easy;
  }
  if (ratio <= config.hardTimeRatio) return fsrs.Rating.good;
  return fsrs.Rating.hard;
}

/// Wraps `package:fsrs` at the configured desired retention (0.90).
///
/// Learning steps are empty: the in-session ladder already does the
/// short-term learning, so an acquired item's first review lands days out.
/// A lapse relearns after 10 minutes so the item comes back in the session.
class ReviewScheduler {
  ReviewScheduler({
    this.config = const PacingConfig(),
    bool enableFuzzing = true,
    List<Duration> relearningSteps = const [Duration(minutes: 10)],
  })  : _scheduler = fsrs.Scheduler(
          desiredRetention: config.desiredRetention,
          learningSteps: const [],
          relearningSteps: relearningSteps,
          enableFuzzing: enableFuzzing,
        );

  final PacingConfig config;
  final fsrs.Scheduler _scheduler;

  /// Only recall-level attempts feed FSRS.
  static bool feedsFsrs(AttemptRecord r) => r.level == Assistance.recall;

  /// Creates a new card for [stateKey] (stable id derived from the key).
  fsrs.Card newCard(String stateKey, DateTime at) => fsrs.Card(
      cardId: stableCardId(stateKey), due: at.toUtc());

  /// Reviews [card] (or a new card) with the grade of [r].
  fsrs.Card review(fsrs.Card card, AttemptRecord r) => _scheduler
      .reviewCard(card, gradeFor(r, config: config),
          reviewDateTime: r.at.toUtc(),
          reviewDuration: r.duration.inMilliseconds)
      .card;

  /// The card of something learned with the one answer [r], that comes back
  /// after [days], give or take a tenth, so that words of one day part.
  fsrs.Card firstCard(String stateKey, AttemptRecord r, {required double days}) {
    final c = review(newCard(stateKey, r.at), r);
    final apart = days * (0.9 + 0.2 * (stableCardId(stateKey) % 101) / 100);
    return fsrs.Card(
      cardId: c.cardId,
      state: c.state,
      step: c.step,
      stability: apart,
      difficulty: c.difficulty,
      due: r.at.toUtc().add(Duration(minutes: (apart * 1440).round())),
      lastReview: c.lastReview,
    );
  }

  /// The card of an item credited by placement: reviewed once as Good
  /// ([good]) or Hard at [at], its due date clamped to at most [maxDue]
  /// later so a real review verifies the placement soon.
  fsrs.Card placedCard(String stateKey, DateTime at,
      {required bool good, required Duration maxDue}) {
    final c = _scheduler
        .reviewCard(newCard(stateKey, at), good ? fsrs.Rating.good : fsrs.Rating.hard,
            reviewDateTime: at.toUtc())
        .card;
    final latest = at.toUtc().add(maxDue);
    if (!c.due.isAfter(latest)) return c;
    return fsrs.Card(
      cardId: c.cardId,
      state: c.state,
      step: c.step,
      stability: c.stability,
      difficulty: c.difficulty,
      due: latest,
      lastReview: c.lastReview,
    );
  }

  double retrievability(fsrs.Card card, DateTime now) =>
      _scheduler.getCardRetrievability(card, currentDateTime: now.toUtc());
}

/// Interval (days, fractional) from the card's last review to its due date.
double? intervalDays(fsrs.Card card) {
  final last = card.lastReview;
  if (last == null) return null;
  return card.due.difference(last).inMinutes / (60 * 24);
}

/// FNV-1a 32-bit hash of [key], as a positive int: a card id stable across
/// runs and platforms (String.hashCode is not guaranteed to be).
int stableCardId(String key) {
  var h = 0x811c9dc5;
  for (final c in key.codeUnits) {
    h ^= c;
    h = (h * 0x01000193) & 0xffffffff;
  }
  return h;
}

Map<String, dynamic> cardToJson(fsrs.Card c) => c.toMap();

fsrs.Card cardFromJson(Map<String, dynamic> j) => fsrs.Card(
      cardId: (j['cardId'] as num).toInt(),
      state: fsrs.State.fromValue((j['state'] as num).toInt()),
      step: (j['step'] as num?)?.toInt(),
      stability: (j['stability'] as num?)?.toDouble(),
      difficulty: (j['difficulty'] as num?)?.toDouble(),
      due: DateTime.parse(j['due'] as String),
      lastReview: j['lastReview'] == null
          ? null
          : DateTime.parse(j['lastReview'] as String),
    );
