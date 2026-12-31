/// What an answer counts for, by the help used (`nf-hint-breathing` D5, D7).
library;

import '../learning/assistance.dart';
import '../learning/hint_timing.dart';

class HelpCredit {
  const HelpCredit({required this.level, this.hinted = false, this.strains = false, this.scheduled = true});

  /// The level the attempt is recorded at.
  final Assistance level;

  /// A recall after a glimpse of the model.
  final bool hinted;

  /// Tells the Director that the learner struggles.
  final bool strains;

  /// Moves the review schedule.
  final bool scheduled;
}

/// The credit of an answer on a card of [cardLevel] written with the help of
/// [reached]: the lower of the card's own level and what the help makes it.
/// [known]: the item is acquired or better, so needing its whole model says
/// that the learner struggles.
HelpCredit creditFor(Assistance cardLevel, HintStep reached, {required bool known}) {
  final helped = reached.index >= HintStep.fadeIn.index;
  final implied = switch (reached) {
    HintStep.blank || HintStep.flash || HintStep.blankAgain => Assistance.recall,
    HintStep.fadeIn => Assistance.coverWriteCompare,
    HintStep.full => Assistance.copy,
    HintStep.strokes => Assistance.trace,
  };
  // Free writing is not on the ladder.
  final level = cardLevel == Assistance.free || cardLevel.index < implied.index ? cardLevel : implied;
  return HelpCredit(
    level: level,
    hinted: level == Assistance.recall && (reached == HintStep.flash || reached == HintStep.blankAgain),
    strains: known && reached.index >= HintStep.full.index,
    scheduled: !helped,
  );
}

/// `ItemState.fullShown` after a card's first try: one more when the whole
/// model had to be shown, one less when the item was missed.
int fullShownAfter(int before, HintStep reached, {required bool legible}) =>
    (before + (reached.index >= HintStep.full.index ? 1 : 0) - (legible ? 0 : 1)).clamp(0, 3);
