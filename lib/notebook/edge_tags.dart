import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../app/section.dart';
import 'notebook.dart' show NotebookLayout;

/// Where a run tag (start, so far, now, calligraphy) sticks out.
@immutable
class EdgeTag {
  const EdgeTag({required this.leaf, required this.left, required this.width});

  final PracticeLeaf leaf;
  final double left, width;
}

/// The run's tags, in page order. Still today's row on the bottom edge:
/// `nf-practice-page` group 5 moves it to the tab edge, where [leftHanded]
/// counts.
List<EdgeTag> edgeTags(NotebookLayout layout, {required bool leftHanded}) {
  final bottom = layout.pages.first;
  final gap = NotebookLayout.noteGap(layout.pages.last.width);
  final w = NotebookLayout.noteWidth(layout.pages.last.width);
  const leaves = PracticeLeaf.tagged;
  // The last one is wider: it has a longer word, with a slip in it.
  final start = bottom.left + math.min(bottom.width * 0.2, bottom.width - 8 - (leaves.length + 0.45) * w - (leaves.length - 1) * gap);
  return [
    for (final (i, leaf) in leaves.indexed)
      EdgeTag(leaf: leaf, left: start + i * (w + gap), width: leaf.slip == null ? w : w * 1.45),
  ];
}
