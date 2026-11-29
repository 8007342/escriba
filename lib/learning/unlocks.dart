import 'baseline.dart';
import 'fluency.dart';
import 'item_state.dart';
import 'models.dart';
import 'pacing_config.dart';

/// Content tiers, in order (content-ladder spec, "Progression tiers").
enum ContentTier {
  strokes,
  glyphs,
  formsInContext,
  shortWords,
  words,
  phrases,
  sentences,
  quotes,
  verses,
  shortParagraphs,
  domainParagraphs,
  freeWriting,
}

/// How a tier is shown in Progress.
enum TierStatus { locked, available, inProgress }

/// Which gate a tier needs.
enum UnlockGate { none, knownLetters, firstGroup, sentenceSpeed, paragraphSpeed }

/// Gates per tier. Tiers are cumulative (each needs every earlier gate),
/// except short words, which come early:
/// - strokes, glyphs: always available;
/// - shortWords (2–3 glyphs): at least 3 acquired letters, the words spelled
///   with them (mastery-pacing "Content unlocks");
/// - formsInContext, words, phrases: ≥ 80% of the script's first teaching
///   group acquired;
/// - sentences, quotes, verses: recent speed ≥ 50% of baseline letters per
///   minute;
/// - shortParagraphs, domainParagraphs, freeWriting: ≥ 70%.
UnlockGate gateFor(ContentTier t) {
  if (t.index <= ContentTier.glyphs.index) return UnlockGate.none;
  if (t == ContentTier.shortWords) return UnlockGate.knownLetters;
  if (t.index <= ContentTier.phrases.index) return UnlockGate.firstGroup;
  if (t.index <= ContentTier.verses.index) return UnlockGate.sentenceSpeed;
  return UnlockGate.paragraphSpeed;
}

/// Evaluates content unlocks for one target script.
class UnlockEvaluator {
  const UnlockEvaluator({this.config = const PacingConfig()});

  final PacingConfig config;

  /// The script's first teaching group: the items sharing the
  /// `teachingGroup` of the lowest-`order` item. Without teaching groups,
  /// the first [PacingConfig.defaultFirstGroupSize] items in order.
  List<LearningItem> firstTeachingGroup(List<LearningItem> scriptItems) {
    if (scriptItems.isEmpty) return const [];
    final sorted = [...scriptItems]..sort((a, b) => a.order.compareTo(b.order));
    final group = sorted.first.teachingGroup;
    if (group == null) {
      return sorted.take(config.defaultFirstGroupSize).toList();
    }
    return sorted.where((i) => i.teachingGroup == group).toList();
  }

  /// Share of the first teaching group that is acquired or better.
  double firstGroupAcquiredShare(
      List<LearningItem> scriptItems, Map<String, ItemState> states) {
    final group = firstTeachingGroup(scriptItems);
    if (group.isEmpty) return 0;
    final acquired = group
        .where((i) => states[i.stateKey]?.state.isAcquiredOrBetter ?? false)
        .length;
    return acquired / group.length;
  }

  /// Tiers unlocked for the script of [scriptItems].
  ///
  /// Speed is the relative fluency F of the script's recent recalls
  /// (correct letters per minute ÷ baseline, `tierFluency` in fluency.dart),
  /// credited only while their accuracy is at least 85%.
  /// [recentLettersPerMinute] (with [recentAccuracy]) overrides it.
  Set<ContentTier> unlockedTiers({
    required List<LearningItem> scriptItems,
    required Map<String, ItemState> states,
    required Baseline baseline,
    double? recentLettersPerMinute,
    double? recentAccuracy,
  }) {
    final groupOk = firstGroupAcquiredShare(scriptItems, states) >=
        config.wordsUnlockAcquiredShare;
    final known = {
      for (final i in scriptItems)
        if (states[i.stateKey]?.state.isAcquiredOrBetter ?? false) i.stateKey
    }.length;
    final double speedShare;
    if (recentLettersPerMinute != null) {
      final ok = recentAccuracy == null || recentAccuracy >= fluencyMinAccuracy;
      speedShare = !ok || baseline.lettersPerMinute <= 0
          ? 0
          : recentLettersPerMinute / baseline.lettersPerMinute;
    } else {
      speedShare = scriptFluency({for (final i in scriptItems) i.stateKey}, states, baseline,
                  window: config.recentSpeedWindow)
              ?.creditedRelative ??
          0;
    }
    final out = <ContentTier>{};
    for (final t in ContentTier.values) {
      final ok = switch (gateFor(t)) {
        UnlockGate.none => true,
        UnlockGate.knownLetters => known >= config.wordsMinAcquiredLetters,
        UnlockGate.firstGroup => groupOk,
        UnlockGate.sentenceSpeed =>
          groupOk && speedShare >= config.sentenceUnlockSpeedShare,
        UnlockGate.paragraphSpeed =>
          groupOk && speedShare >= config.paragraphUnlockSpeedShare,
      };
      if (ok) out.add(t);
    }
    return out;
  }

  /// Status of every tier: locked, available, or in progress (unlocked and
  /// listed in [inProgress] by the caller).
  Map<ContentTier, TierStatus> tierStatuses({
    required List<LearningItem> scriptItems,
    required Map<String, ItemState> states,
    required Baseline baseline,
    double? recentLettersPerMinute,
    double? recentAccuracy,
    Set<ContentTier> inProgress = const {},
  }) {
    final unlocked = unlockedTiers(
        scriptItems: scriptItems,
        states: states,
        baseline: baseline,
        recentLettersPerMinute: recentLettersPerMinute,
        recentAccuracy: recentAccuracy);
    return {
      for (final t in ContentTier.values)
        t: !unlocked.contains(t)
            ? TierStatus.locked
            : inProgress.contains(t)
                ? TierStatus.inProgress
                : TierStatus.available,
    };
  }

}
