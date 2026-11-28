import 'dart:math' as math;

/// Learner profile, which sets the new-item batch size.
enum LearnerProfile { adult, child }

/// Every pacing threshold from the `mastery-pacing`, `practice-session` and
/// `content-ladder` specs (and `docs/research/pedagogy.md` §3) in one place.
class PacingConfig {
  const PacingConfig({
    this.noveltyStart = 1.5,
    this.noveltyEnd = 1.0,
    this.noveltyHalfLifeMastered = 10,
    this.newItemsAdult = 4,
    this.newItemsChild = 2,
    this.recentRecallWindow = 20,
    this.recallAccuracyGate = 0.85,
    this.reviewShare = 0.70,
    this.stopNewBelowAccuracy = 0.70,
    this.minAttemptsForStopNew = 5,
    this.closingEasyCards = 5,
    this.maxSessionCards = 80,
    this.tracesToAdvance = 2,
    this.copiesToAdvance = 2,
    this.coverWriteComparesToAdvance = 2,
    this.recallsToAcquire = 3,
    this.interleavedRecallsToAcquire = 2,
    this.interleaveMinGap = 1,
    this.masteryDays = 3,
    this.masteryMinDaysAfterAcquisition = 3,
    this.masteryShapeScore = 0.85,
    this.masteryTimeRatio = 1.5,
    this.fluentTimeRatio = 1.2,
    this.fluentMinIntervalDays = 21,
    this.fluentRecallWindow = 3,
    this.dropBackConsecutiveFails = 2,
    this.dropToCopyFails = 3,
    this.dropToCopyWindow = const Duration(days: 7),
    this.hardTimeRatio = 1.5,
    this.easyTimeRatio = 1.0,
    this.easyShapeScore = 0.9,
    this.desiredRetention = 0.90,
    this.wordsUnlockAcquiredShare = 0.80,
    this.sentenceUnlockSpeedShare = 0.50,
    this.paragraphUnlockSpeedShare = 0.70,
    this.defaultFirstGroupSize = 6,
    this.recentSpeedWindow = 20,
  })  : assert(newItemsAdult >= 3 && newItemsAdult <= 5),
        assert(newItemsChild >= 2 && newItemsChild <= 3);

  // --- Personal expected time ---------------------------------------------
  /// Novelty factor for a script with no mastered items.
  final double noveltyStart;

  /// Asymptote of the novelty factor.
  final double noveltyEnd;

  /// Mastered items in a script after which the novelty factor has covered
  /// half the distance from [noveltyStart] to [noveltyEnd].
  final double noveltyHalfLifeMastered;

  // --- New-item limits and gates ------------------------------------------
  /// New items per session for adults (spec: default 4, configurable 3–5).
  final int newItemsAdult;

  /// New items per session for children (spec: 2–3).
  final int newItemsChild;

  /// Graded recalls considered for "recent recall accuracy".
  final int recentRecallWindow;

  /// New items only when recent recall accuracy is at least this.
  final double recallAccuracyGate;

  // --- Session shape -------------------------------------------------------
  /// Minimum share of review cards while reviews are available.
  final double reviewShare;

  /// Stop introducing new items when session accuracy falls below this.
  final double stopNewBelowAccuracy;

  /// Graded attempts needed before the stop-new rule can trigger.
  final int minAttemptsForStopNew;

  /// Easy known items presented to close a struggling session.
  final int closingEasyCards;

  /// Hard cap on cards per session (adult 10–15 min ≈ 40–80 attempts).
  final int maxSessionCards;

  // --- Acquisition ladder --------------------------------------------------
  final int tracesToAdvance;
  final int copiesToAdvance;
  final int coverWriteComparesToAdvance;
  final int recallsToAcquire;

  /// Of [recallsToAcquire], how many must come after other items.
  final int interleavedRecallsToAcquire;

  /// Cards on other items between two attempts for a recall to count as
  /// interleaved. The spec says "after other items were practised in
  /// between" (≥ 1); pedagogy §3.5 suggests 2, which would make a
  /// two-item child batch with no reviews unable to acquire, so the
  /// default is 1.
  final int interleaveMinGap;

  // --- Mastery and fluency -------------------------------------------------
  final int masteryDays;
  final int masteryMinDaysAfterAcquisition;
  final double masteryShapeScore;
  final double masteryTimeRatio;
  final double fluentTimeRatio;
  final double fluentMinIntervalDays;
  final int fluentRecallWindow;

  // --- Drop back -----------------------------------------------------------
  /// Consecutive illegible recalls that return an item to cover-write-compare.
  final int dropBackConsecutiveFails;

  /// Failures within [dropToCopyWindow] that return an item to copy.
  final int dropToCopyFails;
  final Duration dropToCopyWindow;

  // --- FSRS grade mapping --------------------------------------------------
  /// Legible but slower than this × expected → Hard; otherwise Good.
  final double hardTimeRatio;

  /// Within this × expected and shape ≥ [easyShapeScore] → Easy.
  final double easyTimeRatio;
  final double easyShapeScore;
  final double desiredRetention;

  // --- Content unlocks -----------------------------------------------------
  final double wordsUnlockAcquiredShare;
  final double sentenceUnlockSpeedShare;
  final double paragraphUnlockSpeedShare;

  /// First-group size used when a script declares no teaching groups.
  final int defaultFirstGroupSize;

  /// Legible recalls considered for "recent writing speed".
  final int recentSpeedWindow;

  int newItemsPerSession(LearnerProfile profile) =>
      profile == LearnerProfile.adult ? newItemsAdult : newItemsChild;

  /// Novelty factor for a script in which the learner has mastered
  /// [masteredInScript] items.
  ///
  /// Curve: `k(m) = end + (start − end) · 0.5^(m / halfLife)`. With the
  /// defaults (1.5 → 1.0, half-life 10 mastered items): k(0) = 1.5,
  /// k(10) = 1.25, k(20) = 1.125, k(30) ≈ 1.06, k(50) ≈ 1.016. It is
  /// monotonically decreasing and never below [noveltyEnd].
  double noveltyFactor(int masteredInScript) {
    final m = math.max(0, masteredInScript);
    return noveltyEnd +
        (noveltyStart - noveltyEnd) *
            math.pow(0.5, m / noveltyHalfLifeMastered).toDouble();
  }
}
