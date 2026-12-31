import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app/section.dart';
import 'notebook.dart' show NotebookLayout;

/// Where a run tag (start, so far, now, calligraphy) sticks out: below the
/// section tabs, smaller than them.
@immutable
class EdgeTag {
  const EdgeTag({
    required this.leaf,
    required this.slot,
    required this.edge,
    required this.atLeft,
    required this.protrude,
    required this.vertical,
    required this.labelSize,
  });

  /// How far the open page's tag sticks out, and the others, as shares of a
  /// section tab.
  static const double activeOut = 0.82, restOut = 0.72;

  /// Pixels tucked under the page.
  static const double under = 10;

  final PracticeLeaf leaf;

  /// Top and height of its part of the edge.
  final (double, double) slot;

  /// The page's edge, and whether it is the left one.
  final double edge;
  final bool atLeft;

  /// How far a section tab sticks out.
  final double protrude;
  final bool vertical;
  final double labelSize;

  double out({bool active = false}) => math.max(18.0, protrude * (active ? activeOut : restOut));

  Rect _past(double out, double into, double top, double height) =>
      Rect.fromLTWH(atLeft ? edge - out : edge - into, top, out + into, height);

  /// The tag, with the part under the page.
  Rect rect({bool active = false}) => _past(out(active: active), under, slot.$1 + slot.$2 * 0.15, slot.$2 * 0.70);

  /// Where it is tapped: its whole slot, from its outer end to a little
  /// inside the page, and never narrower than a fingertip on [screen].
  Rect touch(Size screen) {
    final room = atLeft ? edge : screen.width - edge;
    final double outer = math.min(room, math.max(out(active: true), 32.0));
    return _past(outer, math.max(12.0, 44 - outer), slot.$1 + 0.5, slot.$2 - 1);
  }
}

/// The run's tags, in page order, on the lower third of the edge with the
/// section tabs. For a left hand in landscape they are on the left edge; in
/// portrait the spiral is there, and they stay.
List<EdgeTag> edgeTags(NotebookLayout layout, {required bool leftHanded}) {
  final atLeft = leftHanded && layout.landscape;
  final page = atLeft ? layout.pages.first : layout.tabPage;
  const leaves = PracticeLeaf.tagged;
  final height = page.height * (0.97 - 0.66) / leaves.length;
  return [
    for (final (i, leaf) in leaves.indexed)
      EdgeTag(
        leaf: leaf,
        slot: (page.top + page.height * 0.66 + i * height, height),
        edge: atLeft ? page.left : page.right,
        atLeft: atLeft,
        protrude: layout.tabProtrude,
        vertical: layout.verticalTabLabels,
        labelSize: math.max(11, layout.tabLabelSize * 0.8),
      ),
  ];
}
