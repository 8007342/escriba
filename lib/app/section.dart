import 'package:flutter/painting.dart';

import '../notebook_ui/theme.dart';

/// The top-level sections of the notebook. Each one is a sticky tab on the
/// edge of the page and a spread (landscape) or page (portrait).
/// Add a value here to add a tab; the tab column makes room.
enum Section {
  practice('Practice', NotebookPalette.yellow),
  alphabets('Alphabets', NotebookPalette.pink),
  languages('Languages', NotebookPalette.blue),
  progress('Progress', NotebookPalette.lime),
  settings('Settings', NotebookPalette.purple);

  const Section(this.label, this.color);

  /// Handwritten on the tab and as the page title.
  final String label;

  /// Sticky-tab colour.
  final Color color;
}

/// The pages of a practice run, in page order: the run's first page (its
/// settings and "start over"), the run so far (with "more of …"), and the
/// active card. While Practice is open they are the sticky notes on the
/// top and bottom edges of the notebook (notepad-shell "Practice
/// bookmarks"): "start" and "so far" on the top edge, "now" on the bottom.
enum PracticeLeaf {
  start('start', NotebookPalette.lime, top: true),
  overview('so far', NotebookPalette.pink, top: true),
  now('now', NotebookPalette.yellow, top: false);

  const PracticeLeaf(this.label, this.color, {required this.top});

  /// Handwritten on the sticky note.
  final String label;
  final Color color;

  /// On the top edge (else the bottom edge).
  final bool top;

  /// Semantics identifier and key of its sticky note.
  String get tabId => 'tab-practice-${this == PracticeLeaf.overview ? 'sofar' : name}';
}
