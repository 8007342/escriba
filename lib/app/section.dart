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
/// settings and "start over"), the run so far, and the active card. While
/// Practice is open they are the sticky notes on the bottom edge of the
/// notebook; the top edge carries "quick" and the practice modes.
enum PracticeLeaf {
  start('start', NotebookPalette.lime, 'start of this run'),
  overview('so far', NotebookPalette.pink, 'this run so far'),
  now('now', NotebookPalette.yellow, 'back to the card'),
  pen('calligraphy', NotebookPalette.orange, 'calligraphy: your pen and ink'),

  /// A scribble: reached by its sticker, no tag of its own.
  scribble('scribbles', NotebookPalette.lime, 'a scribble');

  const PracticeLeaf(this.label, this.color, this.spoken);

  /// The pages with a tag, in page order.
  static const tagged = [start, overview, now, pen];

  /// Handwritten on the sticky note.
  final String label;
  final Color color;

  /// A slip of the pen, crossed out and written on: what comes before it, the
  /// slip, and the rest.
  (String, String, String)? get slip => this == PracticeLeaf.pen ? ('ca', 'li', 'lligraphy') : null;

  /// Its accessibility label.
  final String spoken;

  /// Semantics identifier and key of its sticky note.
  String get tabId => 'tab-practice-${this == PracticeLeaf.overview ? 'sofar' : name}';
}
