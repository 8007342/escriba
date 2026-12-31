/// Levels, praise and effects (`nf-ink-and-bling` D2 to D7, which fills this
/// file).
library;

import '../grading/assessment.dart';
import '../learning/hint_timing.dart';
import '../learning/mastery.dart';
import 'services.dart';

enum RewardLevel { pass, good, woah }

/// One checked attempt, as the rewards and the toned feedback see it.
class AttemptFacts {
  const AttemptFacts({
    required this.assessment,
    required this.script,
    required this.itemKey,
    required this.text,
    required this.isWord,
    required this.square,
    required this.strokes,
    required this.firstTry,
    required this.reached,
    required this.recall,
    required this.state,
    this.met = false,
    this.bestBeauty,
  });

  final Assessment assessment;

  /// Track id, and the key the item's state is stored under.
  final String script, itemKey;

  /// What was asked for.
  final String text;
  final bool isWord;

  /// Written in square cells.
  final bool square;

  /// Strokes written.
  final int strokes;
  final bool firstTry;
  final HintStep reached;

  /// The card asked for it from memory.
  final bool recall;

  /// The item before this attempt: its state, `ItemState.met` and
  /// `ItemState.bestBeauty`.
  final MasteryState state;
  final bool met;
  final double? bestBeauty;
}

/// What the page shows for an attempt.
class RewardView {
  const RewardView({required this.level, this.note, this.gloss, this.scriptCode, this.effect, this.hold = Duration.zero});

  final RewardLevel level;

  /// The praise in the language learned, its script (ISO 15924), and its
  /// gloss in a language understood.
  final String? note, scriptCode, gloss;

  /// Id of the effect to play (null: none).
  final String? effect;

  /// The next card waits at least this long.
  final Duration hold;
}

/// Stub: nothing is ever praised, played or stored.
class Rewards {
  Rewards(this.services);

  /// Settings, the learner's profile and the clock.
  final AppServices services;

  /// What to show for [f]. Called when the verdict appears. It must store
  /// nothing: the learner may reopen the attempt and be judged again.
  RewardView? decide(AttemptFacts f) => null;

  /// The first try [f] counts now, with what was shown for it: the place to
  /// store the backoff and the thermometer. [hot]: `Heat.hot` after it.
  void recorded(AttemptFacts f, RewardView? shown, {required bool hot}) {}

  /// Added to the stored attempt's `meta` (`level`, `effect`).
  Map<String, Object?> metaOf(RewardView? shown) => const {};

  /// `ItemState.bestBeauty` after a first try.
  double? bestBeautyAfter(double? before, Assessment a) => before;

  /// The warm edge is lit.
  bool get fire => false;

  /// A new card is open.
  void cardShown() {}

  /// A new round starts.
  void roundStarted() {}
}
