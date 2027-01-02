import 'package:fsrs/fsrs.dart' as fsrs;

import 'assistance.dart';
import 'mastery.dart';
import 'models.dart';
import 'pacing_config.dart';
import 'scheduling.dart';

/// A learner's state for one item, stored by `lib/storage` as a JSON map
/// keyed by [key] (`LearningItem.stateKey`: `sharedId ?? id`).
class ItemState {
  const ItemState({
    required this.key,
    this.progress = MasteryProgress.initial,
    this.card,
    this.facets = const {},
    this.recent = const [],
    this.fullShown = 0,
    this.met = false,
    this.bestBeauty,
  });

  /// Number of recent attempts kept for accuracy/speed statistics.
  static const recentLimit = 20;

  final String key;
  final MasteryProgress progress;

  /// Primary FSRS card; present once the item is acquired.
  final fsrs.Card? card;

  /// Per-facet FSRS cards (`form`, `dictation`, `meaningToWrite`, `reading`).
  final Map<String, fsrs.Card> facets;

  /// Most recent attempts (oldest first, at most [recentLimit]).
  final List<AttemptRecord> recent;

  /// How often the whole model had to be shown, 0 to 3 (`nf-hint-breathing`).
  final int fullShown;

  /// Recalled once some cards after its model was last seen: its place among
  /// the letters being learned is free (`nf-pace-and-hands`).
  final bool met;

  /// Best beauty so far, 0..1 (`nf-ink-and-bling`; null: none yet).
  final double? bestBeauty;

  MasteryState get state => progress.state;
  Assistance get level => progress.level;
  DateTime? get due => card?.due;

  fsrs.Card? facetCard(String facet) => facets[facet];

  bool isDue(DateTime now) => card != null && !card!.due.isAfter(now.toUtc());

  bool isFacetDue(String facet, DateTime now) {
    final c = facets[facet];
    return c != null && !c.due.isAfter(now.toUtc());
  }

  /// An item credited by the placement probe: acquired (placed), at recall,
  /// with an FSRS card rated Good when the probe score was at least
  /// [PacingConfig.placedGoodScore] (Hard otherwise) and due within
  /// [PacingConfig.placedMaxDueDays].
  factory ItemState.placed(String key, DateTime at,
      {required double score,
      required ReviewScheduler scheduler,
      PacingConfig config = const PacingConfig()}) =>
      ItemState(
        key: key,
        progress: MasteryProgress(
            state: MasteryState.acquired,
            level: Assistance.recall,
            acquiredAt: at,
            placed: true),
        card: scheduler.placedCard(key, at,
            good: score >= config.placedGoodScore,
            maxDue: Duration(days: config.placedMaxDueDays)),
      );

  /// Applies one attempt: updates the FSRS card when the attempt is a
  /// recall on an acquired (or just-acquired) item, then folds the attempt
  /// into the mastery state. Pure: returns a new state.
  ///
  /// The stored record is flagged for the recall-accuracy gate when it is
  /// a recall of an item that was already acquired (a review). An answer to
  /// a question that finds out what the learner knows is not one.
  ///
  /// Without [schedule] (extra practice before a review is due) the main card
  /// stays exactly as it is, and so does a facet card that is not due either;
  /// everything else is recorded.
  ItemState record(AttemptRecord r,
      {required ReviewScheduler scheduler,
      PacingConfig config = const PacingConfig(),
      int rungSkip = 0,
      bool quick = false,
      bool cruising = false,
      bool adult = false,
      bool schedule = true,
      String facet = 'form'}) {
    var rec = r.level == Assistance.recall &&
            progress.state.isAcquiredOrBetter
        ? r.withGate(true)
        : r;
    var newCard = card;
    final newFacets = Map<String, fsrs.Card>.of(facets);
    if (ReviewScheduler.feedsFsrs(r)) {
      final tentative = stepMastery(progress, rec, config: config, rungSkip: rungSkip, quick: quick, cruising: cruising, adult: adult);
      if (tentative.state.isAcquiredOrBetter) {
        if (schedule || card == null) newCard = scheduler.review(card ?? scheduler.newCard(key, r.at), r);
        final priorFacet = newFacets[facet];
        if (schedule || (priorFacet == null ? r.legible : isFacetDue(facet, r.at))) {
          newFacets[facet] = scheduler.review(priorFacet ?? scheduler.newCard('$key:$facet', r.at), r);
        }
        rec = rec.withInterval(intervalDays(newCard!));
      }
    }
    final p = stepMastery(progress, rec, config: config, rungSkip: rungSkip, quick: quick, cruising: cruising, adult: adult);
    final keep = [...recent, rec];
    return copyWith(
      progress: p,
      card: newCard,
      facets: Map.unmodifiable(newFacets),
      recent: keep.length <= recentLimit
          ? keep
          : keep.sublist(keep.length - recentLimit),
    );
  }

  /// A word written right the first time it was asked, as [r]: learned, and
  /// the next time is its first review, after [days].
  ItemState learnedAtSight(AttemptRecord r, {required double days, required ReviewScheduler scheduler}) {
    return copyWith(
      progress: MasteryProgress(
        state: MasteryState.acquired,
        level: Assistance.recall,
        attempts: 1,
        legibleAttempts: 1,
        recalls: 1,
        acquiredAt: r.at,
        lastRecallRatios: [r.timeRatio],
      ),
      recent: [r],
    ).firstReviewIn(r, days: days, scheduler: scheduler);
  }

  /// Learned with the answer [r], the last one: its first review in [days].
  ItemState firstReviewIn(AttemptRecord r, {required double days, required ReviewScheduler scheduler}) {
    final next = scheduler.firstCard(key, r, days: days);
    return copyWith(
      card: next,
      facets: {...facets, 'form': next},
      recent: [...recent.take(recent.length - 1), recent.last.withInterval(intervalDays(next))],
    );
  }

  ItemState withProgress(MasteryProgress p) => copyWith(progress: p);

  ItemState copyWith({
    MasteryProgress? progress,
    fsrs.Card? card,
    Map<String, fsrs.Card>? facets,
    List<AttemptRecord>? recent,
    int? fullShown,
    bool? met,
    double? bestBeauty,
  }) => ItemState(
        key: key,
        progress: progress ?? this.progress,
        card: card ?? this.card,
        facets: facets ?? this.facets,
        recent: recent ?? this.recent,
        fullShown: fullShown ?? this.fullShown,
        met: met ?? this.met,
        bestBeauty: bestBeauty ?? this.bestBeauty,
      );

  /// This state in the place of [before]: what is remembered about the item
  /// beside its mastery goes on.
  ItemState following(ItemState? before) => before == null
      ? this
      : copyWith(fullShown: before.fullShown, met: before.met, bestBeauty: before.bestBeauty);

  /// This state with [facet] reviewed by [r]; the main card and the ladder
  /// stay as they are.
  ItemState withFacetReview(String facet, AttemptRecord r, ReviewScheduler scheduler) => copyWith(
        facets: Map.unmodifiable({
          ...facets,
          facet: scheduler.review(facets[facet] ?? scheduler.newCard('$key:$facet', r.at), r),
        }),
      );

  /// Softly credits a component letter when a word containing it is recalled
  /// legibly: gently refreshes its FSRS schedule if it is already due without
  /// artificially mutating mastery rungs.
  ItemState softCredit(DateTime at, ReviewScheduler scheduler) {
    final c = card;
    if (c == null || !state.isAcquiredOrBetter) return this;
    if (!isDue(at)) return this;
    final synthetic = AttemptRecord(
      level: Assistance.recall,
      legible: true,
      shapeScore: 0.85,
      duration: const Duration(milliseconds: 800),
      at: at,
      sessionId: 'word-credit',
      expected: const Duration(milliseconds: 800),
    );
    return copyWith(card: scheduler.review(c, synthetic));
  }

  Map<String, dynamic> toJson() => {
        'v': 2,
        'key': key,
        'progress': progress.toJson(),
        if (card != null) 'card': cardToJson(card!),
        if (facets.isNotEmpty)
          'facets': {for (final e in facets.entries) e.key: cardToJson(e.value)},
        'recent': recent.map((r) => r.toJson()).toList(),
        if (fullShown != 0) 'fullShown': fullShown,
        if (met) 'met': true,
        if (bestBeauty != null) 'bestBeauty': bestBeauty,
      };

  factory ItemState.fromJson(Map<String, dynamic> j) => ItemState(
        key: j['key'] as String,
        progress: MasteryProgress.fromJson(
            Map<String, dynamic>.from(j['progress'] as Map)),
        card: j['card'] == null
            ? null
            : cardFromJson(Map<String, dynamic>.from(j['card'] as Map)),
        facets: {
          for (final e in (j['facets'] as Map? ?? const {}).entries)
            '${e.key}': cardFromJson(Map<String, dynamic>.from(e.value as Map)),
        },
        recent: [
          for (final r in (j['recent'] as List? ?? const []))
            AttemptRecord.fromJson(Map<String, dynamic>.from(r as Map))
        ],
        fullShown: (j['fullShown'] as num?)?.toInt() ?? 0,
        met: j['met'] as bool? ?? false,
        bestBeauty: (j['bestBeauty'] as num?)?.toDouble(),
      );
}
