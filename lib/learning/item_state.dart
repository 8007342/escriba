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
    this.recent = const [],
  });

  /// Number of recent attempts kept for accuracy/speed statistics.
  static const recentLimit = 20;

  final String key;
  final MasteryProgress progress;

  /// FSRS card; present once the item is acquired.
  final fsrs.Card? card;

  /// Most recent attempts (oldest first, at most [recentLimit]).
  final List<AttemptRecord> recent;

  MasteryState get state => progress.state;
  Assistance get level => progress.level;
  DateTime? get due => card?.due;

  bool isDue(DateTime now) => card != null && !card!.due.isAfter(now.toUtc());

  /// Applies one attempt: updates the FSRS card when the attempt is a
  /// recall on an acquired (or just-acquired) item, then folds the attempt
  /// into the mastery state. Pure: returns a new state.
  ItemState record(AttemptRecord r,
      {required ReviewScheduler scheduler,
      PacingConfig config = const PacingConfig()}) {
    var rec = r;
    var newCard = card;
    if (ReviewScheduler.feedsFsrs(r)) {
      final tentative = stepMastery(progress, r, config: config);
      if (tentative.state.isAcquiredOrBetter) {
        newCard = scheduler.review(card ?? scheduler.newCard(key, r.at), r);
        rec = r.withInterval(intervalDays(newCard));
      }
    }
    final p = stepMastery(progress, rec, config: config);
    final keep = [...recent, rec];
    return ItemState(
      key: key,
      progress: p,
      card: newCard,
      recent: keep.length <= recentLimit
          ? keep
          : keep.sublist(keep.length - recentLimit),
    );
  }

  Map<String, dynamic> toJson() => {
        'v': 1,
        'key': key,
        'progress': progress.toJson(),
        if (card != null) 'card': cardToJson(card!),
        'recent': recent.map((r) => r.toJson()).toList(),
      };

  factory ItemState.fromJson(Map<String, dynamic> j) => ItemState(
        key: j['key'] as String,
        progress: MasteryProgress.fromJson(
            Map<String, dynamic>.from(j['progress'] as Map)),
        card: j['card'] == null
            ? null
            : cardFromJson(Map<String, dynamic>.from(j['card'] as Map)),
        recent: [
          for (final r in (j['recent'] as List? ?? const []))
            AttemptRecord.fromJson(Map<String, dynamic>.from(r as Map))
        ],
      );
}
