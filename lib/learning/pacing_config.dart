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
    this.newItemsAdult = 5,
    this.newItemsChild = 2,
    this.recentRecallWindow = 20,
    this.recallAccuracyGateAdult = 0.75,
    this.recallAccuracyGateChild = 0.85,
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
    this.minRecallsForGate = 8,
    this.batchMaxAdult = 8,
    this.batchMinAdult = 3,
    this.batchMaxChild = 3,
    this.batchGrowAccuracy = 0.95,
    this.batchQuickAbove = 6,
    this.batchQuickTimeRatio = 1.2,
    this.sessionNewItemsAdult = 24,
    this.sessionNewItemsChild = 4,
    this.sessionNewItemsStepAdult = 4,
    this.sessionNewItemsStepChild = 0,
    this.sessionNewItemsCeilingAdult = 32,
    this.sessionNewItemsCeilingChild = 4,
    this.roundCardsAdult = 30,
    this.roundCardsChild = 12,
    this.rungSkipAdult = 2,
    this.rungSkipChild = 1,
    this.rungSkipShape = 0.9,
    this.rungSkipTimeRatio = 1.2,
    this.quickRecallsToAcquire = 2,
    this.fastTrackRecalls = 2,
    this.fastTrackInterleaved = 1,
    this.cruisingRecallsToAcquire = 2,
    this.cruisingInterleavedRecalls = 1,
    this.probeFirstChance = 0.6,
    this.wordsMinAcquiredLetters = 3,
    this.wordShare = 0.25,
    this.wordShareProficient = 0.5,
    this.wordShareCruising = 0.5,
    this.wordShareMeeting = 0.25,
    this.letterInWordShare = 0.5,
    this.wordShareWriting = 0.85,
    this.passingLetterEvery = 5,
    this.rareLetterEvery = 15,
    this.falseFriendsAtOnce = 2,
    this.firstWords = 4,
    this.atSight = true,
    this.sightTimeRatio = 1.5,
    this.sightTimeRatioNew = 1.2,
    this.sightShape = 0.8,
    this.sightNear = 0.6,
    this.sightFrom = 0,
    this.sightDays = 5,
    this.sightNearDays = 15,
    this.sightAdapts = true,
    this.reviewsAtMost = 1 / 3,
    this.canWait = 0.85,
    this.waitingAtMost = 15,
    this.sightEasy = 1.5,
    this.sightMostDays = 21,
    this.newWordsAtOnce = 3,
    this.leftBehind = const Duration(days: 3),
    this.newWordsAfterMiss = 1,
    this.shownWordsUnder = 4,
    this.shownWordEvery = 6,
    this.shownWordMaxLetters = 5,
    this.wordOrderNudge = 1,
    this.probeMaxCardsAdult = 8,
    this.probeMaxCardsChild = 5,
    this.probePassScore = 0.7,
    this.probeBorderlineScore = 0.6,
    this.placedGoodScore = 0.85,
    this.placedMaxDueDays = 2,
    this.asksNewScripts = true,
    this.silentProbeAfter = 2,
    this.sweepMinLetters = 2,
    this.sweepWordMaxLetters = 7,
    this.sweepAloneGap = 2,
    this.presumedMissesToDrop = 2,
    this.reviewWordGap = 4,
    this.catchUpAfter = const Duration(days: 1),
    this.catchUpEvery = 5,
    this.recheckGap = 3,
    this.reviewRoundCards = 10,
    this.setAsideAfterFails = 3,
    this.metAfterCards = 3,
    this.metNotAcquiredMax = 12,
    this.shortLadderAccuracy = 0.85,
    this.metGap = 6,
    this.gapGrowth = 3,
    this.wordHelpsBeforeRest = 2,
    this.helpedGap = 4,
    this.untidyLow = 0.60,
    this.untidyCoverage = 0.65,
    this.untidyScripts = const {'arab', 'cyrl', 'hebr', 'grek', 'deva', 'telu', 'hang', 'hani', 'jpan', 'latn'},
    this.handFollowsAfter = 2,
    this.handReadingAfter = 5,
    this.handReadingEvery = 6,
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
  /// Letters an adult learns at once, to begin with (configurable 3–5).
  final int newItemsAdult;

  /// New items per session for children (spec: 2–3).
  final int newItemsChild;

  /// Graded recalls considered for "recent recall accuracy".
  final int recentRecallWindow;

  /// New items only when recent recall accuracy is at least this.
  final double recallAccuracyGateAdult, recallAccuracyGateChild;
  double recallAccuracyGate(LearnerProfile p) =>
      p == LearnerProfile.child ? recallAccuracyGateChild : recallAccuracyGateAdult;

  /// An adult's letter is met, and its place among those being learned free,
  /// once it was written from memory this many cards after its model was seen.
  final int metAfterCards;

  /// Letters met and not yet acquired: at this many no new one opens.
  final int metNotAcquiredMax;

  /// Adults whose recent recalls are right at least this often climb the
  /// ladder with fewer models (an order nobody judged costs no rung, a letter
  /// forgotten is copied once).
  final double shortLadderAccuracy;

  /// Cards on other items before a met letter is asked again.
  final int metGap;

  /// Cards added to that gap each time an adult is asked the same item again
  /// in one session, from the third time on.
  final int gapGrowth;

  /// Times a word may need its model before it rests until the next session.
  final int wordHelpsBeforeRest;

  // --- Help and untidy writing ---------------------------------------------
  /// Cards on other items after an answer that needed its model, or was
  /// "known, untidy".
  final int helpedGap;

  /// "Known, untidy": shape match from here up to the grader's own limit, with
  /// at least [untidyCoverage] of the letter written.
  final double untidyLow, untidyCoverage;

  /// Scripts whose wrong-letter tests allow that answer (design D4).
  final Set<String> untidyScripts;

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

  /// Words and single strokes: one legible trace and one copy lead straight
  /// to recall, and this many recalls (one of them interleaved) acquire.
  final int quickRecallsToAcquire;

  /// Of [recallsToAcquire], how many must come after other items.
  final int interleavedRecallsToAcquire;

  /// Cards on other items between two attempts for a recall to count as
  /// interleaved. The spec says "after other items were practised in
  /// between" (≥ 1); pedagogy §3.5 suggests 2, which would make a
  /// two-item child batch with no reviews unable to acquire, so the
  /// default is 1.
  final int interleaveMinGap;

  /// Failed or skipped cards of one item in a row after which it is set
  /// aside until the next session: nothing the learner (or the grader) keeps
  /// failing at may hold up the rest.
  final int setAsideAfterFails;

  // --- A second hand (cursive next to block or print) ----------------------
  /// Answers in a row in the other hand after which the model follows.
  final int handFollowsAfter;

  /// Letters met in the second hand before words are read in it.
  final int handReadingAfter;

  /// One card in this many words is a word to read in the second hand.
  final int handReadingEvery;

  /// Letters known in one hand and being learned in the other, at once.
  int handLearning(LearnerProfile p) => p == LearnerProfile.child ? 1 : 3;

  /// Such letters begun per session.
  int handNewItems(LearnerProfile p) => p == LearnerProfile.child ? 2 : 8;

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

  // --- Never-empty queue, batches and rounds -------------------------------
  /// The recall-accuracy gate blocks new items only once this many review
  /// or probe recalls are in its window.
  final int minRecallsForGate;

  /// Adaptive batch size bounds: +1 after a batch acquired with at least
  /// [batchGrowAccuracy] first-try accuracy, −1 after a batch with a
  /// drop-back.
  final int batchMaxAdult;
  final int batchMinAdult;
  final int batchMaxChild;
  final double batchGrowAccuracy;

  /// A batch grows past [batchQuickAbove] items only when the last one was
  /// written at this median time ratio or faster.
  final int batchQuickAbove;
  final double batchQuickTimeRatio;

  /// New items one session may introduce over its chained batches: at first,
  /// how much each clean and quick batch adds, and the most.
  final int sessionNewItemsAdult;
  final int sessionNewItemsChild;
  final int sessionNewItemsStepAdult;
  final int sessionNewItemsStepChild;
  final int sessionNewItemsCeilingAdult;
  final int sessionNewItemsCeilingChild;

  /// Cards per round; after a round the page offers "another round".
  final int roundCardsAdult;
  final int roundCardsChild;

  // --- Accelerated acquisition --------------------------------------------
  /// Extra rungs a first-try excellent trace or copy skips.
  final int rungSkipAdult;
  final int rungSkipChild;
  final double rungSkipShape;
  final double rungSkipTimeRatio;

  /// Legible recalls (of which interleaved) that acquire a probe-first item.
  final int fastTrackRecalls;
  final int fastTrackInterleaved;

  /// Legible recalls (of which interleaved) that acquire any item while an
  /// adult is cruising (the accelerate zone).
  final int cruisingRecallsToAcquire;
  final int cruisingInterleavedRecalls;

  /// A new item is introduced probe-first when the learner's estimated
  /// chance of writing it (Elo) is at least this.
  final double probeFirstChance;

  // --- Words ---------------------------------------------------------------
  /// Acquired letters a script needs before word cards are offered.
  final int wordsMinAcquiredLetters;

  /// Target share of word cards once words are available, for a learner
  /// whose word-tier proficiency is above the first words, and for an adult
  /// who is cruising.
  final double wordShare;
  final double wordShareProficient;
  final double wordShareCruising;

  /// The most words an adult gets while the script has letters left to meet.
  final double wordShareMeeting;

  /// An adult's met letter is asked inside a word, another one each time,
  /// while words are less than this share of the cards (0: always alone).
  final double letterInWordShare;

  // --- Pace by distance (r4-pace) -------------------------------------------
  /// For who writes the alphabet already: the share of words while letters new
  /// to them are left, the cards between two such letters, and between two
  /// letters asked alone because no word holds them.
  final double wordShareWriting;
  final int passingLetterEvery, rareLetterEvery;

  /// Letters that look like a known one and sound otherwise, begun and not met.
  final int falseFriendsAtOnce;

  /// Until this many short words can be written, the next letter is one that
  /// completes a word.
  final int firstWords;

  /// A word written right the first time it is asked, unaided, is learned
  /// (r4-pace D12): within [sightTimeRatio] of the learner's own time where
  /// they write the alphabet, [sightTimeRatioNew] in letters new to them, and
  /// with [sightShape]. From [sightNear] on a word is near to one the learner
  /// understands, and its first review waits longer.
  final bool atSight;
  final double sightTimeRatio, sightTimeRatioNew, sightShape, sightNear;

  /// The least likeness to a known word for which this holds at all.
  final double sightFrom;

  /// Days until the first review of such a word, a near one's
  /// [sightNearDays]. With [sightAdapts] up to twice as long, or shorter, as
  /// the learner's first reviews come out.
  /// Written as fast and well as the best: [sightEasy] times as long. Never
  /// over [sightMostDays].
  final double sightDays, sightNearDays, sightEasy, sightMostDays;
  final bool sightAdapts;

  /// The share of the cards that reviews take while new words go well, and the
  /// chance of still knowing a word from which its review can wait. With more
  /// than [waitingAtMost] words due, reviews come first.
  final double reviewsAtMost, canWait;
  final int waitingAtMost;

  /// New words offered at a time; after a missed word none, until
  /// [newWordsAfterMiss] more were written right (three at most).
  final int newWordsAtOnce, newWordsAfterMiss;

  /// A half-learned word not asked for so long comes before any new one.
  final Duration leftBehind;

  /// While fewer new words than this can be written, one card in
  /// [shownWordEvery] may be a word of at most [shownWordMaxLetters] letters,
  /// one of them not known yet, with the model in sight (0: never).
  final int shownWordsUnder;
  final int shownWordEvery;
  final int shownWordMaxLetters;

  /// How far, in letters of length, a session moves new words from their
  /// place in the list.
  final double wordOrderNudge;

  // --- Placement probe ------------------------------------------------------
  final int probeMaxCardsAdult;
  final int probeMaxCardsChild;

  /// Probe pass: score ≥ this (legible within 2.5× expected).
  final double probePassScore;

  /// Scores from this up to [probePassScore] are re-tested.
  final double probeBorderlineScore;

  /// Placed items get a Good first rating at or above this probe score,
  /// Hard below; their first review is due within [placedMaxDueDays].
  final double placedGoodScore;
  final int placedMaxDueDays;

  /// Legible probe-first recalls in a row that start a silent placement
  /// probe for a learner who gave no self-report.
  final int silentProbeAfter;

  /// An adult's script with no progress opens with the placement probe.
  final bool asksNewScripts;

  /// Letters a placement presumes known are confirmed in words that hold at
  /// least [sweepMinLetters] of them and have at most [sweepWordMaxLetters]
  /// letters; one asked alone comes back after [sweepAloneGap] cards.
  final int sweepMinLetters;
  final int sweepWordMaxLetters;
  final int sweepAloneGap;

  /// Misses in one teaching group that end its presumption.
  final int presumedMissesToDrop;

  /// Cards before the same word reviews due letters again.
  final int reviewWordGap;

  // --- Practice modes and early cards --------------------------------------
  /// In "letters" and "words", a review of the other kind that has been due
  /// for [catchUpAfter] comes in, at most one card in [catchUpEvery].
  final Duration catchUpAfter;
  final int catchUpEvery;

  /// Cards before a known item missed ahead of its due date is asked again;
  /// only a second miss counts against its schedule.
  final int recheckGap;

  /// Cards of a quick review.
  final int reviewRoundCards;

  /// First batch size (the adaptive batch starts here).
  int newItemsPerSession(LearnerProfile profile) =>
      profile == LearnerProfile.adult ? newItemsAdult : newItemsChild;

  int batchMin(LearnerProfile p) => p == LearnerProfile.adult ? batchMinAdult : newItemsChild;
  int batchMax(LearnerProfile p) => p == LearnerProfile.adult ? batchMaxAdult : batchMaxChild;
  int sessionNewItems(LearnerProfile p) =>
      p == LearnerProfile.adult ? sessionNewItemsAdult : sessionNewItemsChild;
  int sessionNewItemsStep(LearnerProfile p) =>
      p == LearnerProfile.adult ? sessionNewItemsStepAdult : sessionNewItemsStepChild;
  int sessionNewItemsCeiling(LearnerProfile p) =>
      p == LearnerProfile.adult ? sessionNewItemsCeilingAdult : sessionNewItemsCeilingChild;

  /// Whether quick, correct writing opens the shortcuts of the accelerated
  /// path (trace straight to recall, fewer recalls, more words, whole groups
  /// probed). Children keep the ordinary ladder.
  bool accelerates(LearnerProfile p) => p == LearnerProfile.adult;

  /// Whether the opening circuit holds one new item per selected script,
  /// beyond the batch size.
  bool opensEveryScript(LearnerProfile p) => p == LearnerProfile.adult;

  int roundCards(LearnerProfile p) => p == LearnerProfile.adult ? roundCardsAdult : roundCardsChild;
  int rungSkip(LearnerProfile p) => p == LearnerProfile.adult ? rungSkipAdult : rungSkipChild;
  int probeMaxCards(LearnerProfile p) =>
      p == LearnerProfile.adult ? probeMaxCardsAdult : probeMaxCardsChild;

  /// Whether a new script starts with guided writing, without placement.
  bool startsGuided(LearnerProfile p) => p == LearnerProfile.child;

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
