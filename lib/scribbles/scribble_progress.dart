/// What a right answer on a scribble does to the item asked for
/// (`nf-scribbles` D6). A wrong one does nothing.
library;

import 'dart:math' as math;

import '../app/help_credit.dart';
import '../learning/learning.dart';

/// The state of [item] after [attempt], a right answer written with the help
/// of [reached]. [before] is null for an item never met. [key]: where it is
/// kept, a second hand's own place included; [hand]: that hand, for a word.
///
/// [attempt] gives the record its level and whether it was hinted.
ItemState afterScribble(
  ItemState? before, {
  required String key,
  required LearningItem item,
  required HintStep reached,
  required SessionPlanner planner,
  required ReviewScheduler scheduler,
  required AttemptOutcome Function(Assistance level, {required bool hinted, required bool scheduled}) attempt,
  String? hand,
  double? beauty,
}) {
  final credit = creditFor(Assistance.recall, reached, known: before?.state.isAcquiredOrBetter ?? false);
  final recalled = credit.level == Assistance.recall;
  final outcome = attempt(
    // Never met and written after its model: the first copy card.
    before == null && !recalled ? Assistance.copy : credit.level,
    hinted: credit.hinted,
    scheduled: credit.scheduled,
  );
  final config = planner.config;
  final last = before?.recent.lastOrNull?.at;
  final record = AttemptRecord.fromOutcome(
    outcome,
    sessionId: planner.sessionId,
    expected: expectedTime(item, planner.baseline, config.noveltyFactor(planner.masteredCount(item.script))),
    // Other things were written since, unless it was just asked for.
    gap: last == null || outcome.at.difference(last) > const Duration(minutes: 1) ? config.interleaveMinGap : 0,
  );
  final start =
      before ??
      ItemState(
        key: key,
        progress: !recalled
            ? const MasteryProgress(level: Assistance.copy)
            : item.isWord
            ? MasteryProgress.wordStart
            : MasteryProgress.probeFirst(fallback: Assistance.trace),
      );
  // Practice ahead of the due date leaves the schedule alone, as on a card.
  final early = recalled && start.state.isAcquiredOrBetter && start.card != null && !start.isDue(outcome.at);
  var after = start.record(
    record,
    scheduler: scheduler,
    config: config,
    rungSkip: planner.effectiveRungSkip,
    quick: item.isQuick,
    cruising: planner.isCruising,
    schedule: !early,
  );
  if (hand != null && item.isWord && recalled) after = after.withFacetReview('form@$hand', record, scheduler);
  return after.copyWith(
    met: after.met || recalled,
    fullShown: fullShownAfter(after.fullShown, reached, legible: true),
    bestBeauty: beauty == null ? null : math.max(beauty, after.bestBeauty ?? 0),
  );
}
