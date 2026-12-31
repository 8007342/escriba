/// What an answer counts for, by the help used (`nf-hint-breathing` D5, D7,
/// which fills this file).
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

/// Stub with today's rule: a recall written after its model was shown counts
/// as a trace. [known]: the item is acquired or better.
HelpCredit creditFor(Assistance cardLevel, HintStep reached, {required bool known}) => HelpCredit(
  level: cardLevel == Assistance.recall && reached.index >= HintStep.full.index ? Assistance.trace : cardLevel,
);

/// `ItemState.fullShown` after a card's first try. Stub: unchanged.
int fullShownAfter(int before, HintStep reached, {required bool legible}) => before;
