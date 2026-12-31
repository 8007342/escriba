/// When the writing box helps: the steps of a card and the waits between
/// them (`nf-hint-breathing` D1, D2, which fills this file). Pure Dart.
library;

import 'mastery.dart';

/// The help in the writing box, from none to all of it. The order matters:
/// a later step is more help.
enum HintStep { blank, flash, blankAgain, fadeIn, full, strokes }

/// What the waits depend on: the item, the learner, and what the card allows.
class HintInputs {
  const HintInputs({
    required this.state,
    required this.strokes,
    required this.characters,
    required this.known,
    required this.fullShown,
    required this.patience,
    this.rtl = false,
    this.square = false,
    this.byItself = true,
  });

  final MasteryState state;

  /// Strokes and characters of what is written.
  final int strokes, characters;

  /// Share of the last five unaided tries that were legible, averaged over
  /// the item's characters (0.5 for one never tried).
  final double known;

  /// `ItemState.fullShown`, 0 to 3.
  final int fullShown;

  /// `HandReader.patience`.
  final Duration patience;

  /// The writing direction, and whether each character has a square cell.
  final bool rtl, square;

  /// False on a card that waits for the learner ("I know this", a card to
  /// read): nothing is shown unless the learner taps.
  final bool byItself;
}

/// How long each step lasts before the next one.
class HintWaits {
  const HintWaits({
    required this.blank,
    this.flash = Duration.zero,
    this.blankAgain = Duration.zero,
    this.fadeIn = Duration.zero,
    this.full = Duration.zero,
  });

  final Duration blank, flash, blankAgain, fadeIn, full;
}

/// Stub: only the wait of today. `nf-hint-breathing` D2 has the numbers.
HintWaits hintWaits(HintInputs i) => HintWaits(blank: i.patience);
