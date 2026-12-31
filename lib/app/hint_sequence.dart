/// The help of the open card, step by step (`nf-hint-breathing` D3 to D5,
/// which fills this file).
library;

import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../learning/hint_timing.dart';

export '../learning/hint_timing.dart' show HintInputs, HintStep;

/// What the third icon of the rail shows.
enum HintIcon { closedEye, openEye, pencil }

/// Stub: the box stays blank and nothing is ever scheduled. The writing page
/// still runs today's fade-in and demo by itself.
///
/// `PracticeController` makes the calls below; the rail's third icon calls
/// [tap] and the breath layer listens.
class HintSequence extends ChangeNotifier {
  HintStep get step => HintStep.blank;

  /// The most help that was on the page before the pen needed it.
  HintStep get reached => HintStep.blank;

  /// Opacity of the grey model, 0 to 1 of its full grey.
  double get model => 0;

  /// How far the model has appeared along the writing direction, 0 to 1.
  double get sweep => 0;

  /// The red strokes are shown.
  bool get strokes => false;

  HintIcon get icon => HintIcon.closedEye;

  /// False when a tap has nothing more to show.
  bool get canTap => true;

  /// The name stored as the attempt's `meta.help` (null: not stored).
  String? get help => null;

  /// Whether the time to the first pen-down of this card tells how long the
  /// learner usually needs to start (design D9).
  bool get startCounts => true;

  /// Set by the breath layer from `reduceMotionOf(context)`.
  bool reduceMotion = false;

  /// A card appears.
  void start(HintInputs i) {}

  /// The card is gone, and no other is there yet.
  void stop() {}

  /// The eraser cleared the box: the steps begin again and [reached] stays.
  void restart() {}

  /// The card is on screen, or not: hidden, the sequence stands still.
  void setShown(bool shown) {}

  /// Stroke data for the open card has arrived.
  void strokesReady() {}

  /// A tap on the eye: the next help at once.
  void tap() {}

  /// The pen comes down at [at], as fractions of the box (0,0 its top left;
  /// null: the box is not laid out).
  void penDown(Offset? at) {}

  /// The pen went up and the item still looks unfinished.
  void penRest() {}

  /// The writing is complete: what is left of the help fades. Completes when
  /// it is gone. Ink that follows reopens the attempt through [penDown].
  Future<void> finish() async {}
}
