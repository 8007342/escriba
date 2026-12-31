/// What other features draw in the writing box, in one place.
library;

import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../ink/model.dart' show LessonFrame;
import '../../../ink/render/brushes.dart' show Brush;
import 'bling_layer.dart';
import 'breath_layer.dart';
import 'fire_layer.dart';
import 'wipe_layer.dart';

/// The writing box as it is laid out now, in the slot's coordinates.
@immutable
class SlotGeometry {
  const SlotGeometry({
    required this.frame,
    required this.box,
    required this.emRect,
    required this.reading,
    required this.direction,
    required this.ink,
    required this.brush,
    required this.text,
    required this.glyphStyle,
    required this.square,
    required this.leftHanded,
  });

  final LessonFrame frame;

  /// [frame] as a rectangle; the em square stroke data is drawn in; and the
  /// box with the margin whose ink is read.
  final Rect box, emRect, reading;
  final TextDirection direction;
  final InkController ink;

  /// The learner's pen, to draw the strokes again.
  final Brush brush;

  /// What is written, and the model's font at its size in the box.
  final String text;
  final TextStyle glyphStyle;

  /// Each character has a square cell.
  final bool square;
  final bool leftHanded;

  double get unit => frame.unit;
  double get baselineY => frame.baselineY;
}

/// Fills the slot, or null when it has nothing to draw. It must let the pen
/// through ([IgnorePointer]) and schedule nothing while idle.
typedef SlotLayerBuilder = Widget? Function(BuildContext context, SlotGeometry g, PracticeViewModel vm);

/// Under the ink and the guidelines, bottom first.
const List<SlotLayerBuilder> layersUnderInk = [fireLayer, breathLayer];

/// Over the ink, bottom first.
const List<SlotLayerBuilder> layersOverInk = [wipeLayer, blingLayer];
