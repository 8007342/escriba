/// When the writing box helps: the steps of a card, the waits between them
/// and every number of the breathing box (`nf-hint-breathing` D1 to D3, D6).
/// Pure Dart.
library;

import 'dart:math' as math;

import 'mastery.dart';

/// The help in the writing box, from none to all of it. The order matters:
/// a later step is more help.
enum HintStep { blank, flash, blankAgain, fadeIn, full, strokes }

/// How fast the help comes, as the learner chose it: a share of the waits.
enum HintSpeed {
  slow(1.7),
  normal(1),
  fast(0.55);

  const HintSpeed(this.waits);
  final double waits;
}

/// The last step that comes by itself; a tap on the eye shows more.
enum HintProgress { tap, glimpse, letter, strokes }

/// The learner's choices for the help, from the stored settings.
class HintPrefs {
  const HintPrefs({this.speed = HintSpeed.normal, this.progress = HintProgress.strokes});

  factory HintPrefs.of(Object? Function(String key) setting) => HintPrefs(
    speed: HintSpeed.values.asNameMap()[setting(speedKey)] ?? HintSpeed.normal,
    progress: HintProgress.values.asNameMap()[setting(progressKey)] ?? HintProgress.strokes,
  );

  static const speedKey = 'hint.speed', progressKey = 'hint.progress';

  final HintSpeed speed;
  final HintProgress progress;

  bool upTo(HintProgress p) => progress.index >= p.index;
}

/// Every timing and size of the breathing box, to tune in one place. Times
/// are in seconds unless they say milliseconds; lengths are in ems of the
/// letters in the box.
class HintTimingConfig {
  const HintTimingConfig({
    this.stateNew = 0.45,
    this.stateLearning = 0.8,
    this.stateAcquired = 1.0,
    this.stateMastered = 1.2,
    this.stateFluent = 1.3,
    this.perStroke = 0.04,
    this.perCharacter = 0.12,
    this.knownBase = 0.8,
    this.knownShare = 0.4,
    this.blankMin = 0.8,
    this.blankMax = 6,
    this.flashBase = 0.35,
    this.flashPerStroke = 0.03,
    this.flashPerCharacter = 0.10,
    this.flashMax = 0.9,
    this.againShare = 0.6,
    this.againMin = 0.6,
    this.againMax = 4,
    this.fadePerCharacter = 0.25,
    this.fadePerStroke = 0.05,
    this.fadeMin = 0.6,
    this.fadeMax = 3,
    this.fullBase = 1.2,
    this.fullBaseNew = 0.8,
    this.fullMax = 6,
    this.flashRampMs = 150,
    this.goneMs = 180,
    this.sweepEdge = 0.35,
    this.wipeAhead = 0.08,
    this.wipeHalfLength = 0.24,
    this.wipeHalfHeight = 0.14,
    this.wipeSquareRadius = 0.14,
    this.wipeEdge = 0.06,
    this.wipeSpacing = 0.05,
  });

  /// Step 1, the blank box: the learner's patience times these. The first
  /// five by mastery; then what each stroke above two and each character
  /// above one adds; then [knownBase] plus [knownShare] of how often the
  /// characters came without help.
  final double stateNew, stateLearning, stateAcquired, stateMastered, stateFluent;
  final double perStroke, perCharacter;
  final double knownBase, knownShare;
  final double blankMin, blankMax;

  /// Step 2, the glimpse, with its way in and out.
  final double flashBase, flashPerStroke, flashPerCharacter, flashMax;

  /// Step 3, blank again: a share of step 1.
  final double againShare, againMin, againMax;

  /// Step 4, the model appearing along the writing direction.
  final double fadePerCharacter, fadePerStroke, fadeMin, fadeMax;

  /// Step 5, the whole model before the strokes. It doubles with every time
  /// the item's whole model had to be shown.
  final double fullBase, fullBaseNew, fullMax;

  /// The glimpse comes in, and goes out, in this many milliseconds.
  final int flashRampMs;

  /// The grey model and the red strokes go in this many milliseconds once
  /// the writing is complete.
  final int goneMs;

  /// Width of the soft edge of step 4.
  final double sweepEdge;

  /// The shape that wipes the red strokes: how far ahead of the nib its
  /// centre lies along the writing direction, its half sizes along and
  /// across it, the radius of the circle for square cells, its soft edge, and
  /// how far the pen travels between two places.
  final double wipeAhead, wipeHalfLength, wipeHalfHeight, wipeSquareRadius, wipeEdge, wipeSpacing;

  double _state(MasteryState s) => switch (s) {
    MasteryState.newItem => stateNew,
    MasteryState.learning => stateLearning,
    MasteryState.acquired => stateAcquired,
    MasteryState.mastered => stateMastered,
    MasteryState.fluent => stateFluent,
  };
}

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

/// The waits of a card (design D2).
HintWaits hintWaits(HintInputs i, [HintTimingConfig c = const HintTimingConfig()]) {
  Duration of(double seconds, double min, double max) =>
      Duration(milliseconds: (seconds.clamp(min, max) * 1000).round());
  final strokes = math.max(1, i.strokes), more = math.max(0, i.characters - 1);
  final complexity = 1 + c.perStroke * (strokes - 2).clamp(0, 10) + c.perCharacter * math.min(5, more);
  final blank = (i.patience.inMilliseconds / 1000 *
          c._state(i.state) *
          complexity *
          (c.knownBase + c.knownShare * i.known.clamp(0.0, 1.0)))
      .clamp(c.blankMin, c.blankMax)
      .toDouble();
  final full = (i.state == MasteryState.newItem ? c.fullBaseNew : c.fullBase) * math.pow(2, i.fullShown.clamp(0, 3));
  return HintWaits(
    blank: of(blank, c.blankMin, c.blankMax),
    flash: of(c.flashBase + c.flashPerStroke * strokes + c.flashPerCharacter * more, c.flashBase, c.flashMax),
    blankAgain: of(c.againShare * blank, c.againMin, c.againMax),
    fadeIn: of(c.fadePerCharacter * (more + 1) + c.fadePerStroke * strokes, c.fadeMin, c.fadeMax),
    full: of(full, 0, c.fullMax),
  );
}
