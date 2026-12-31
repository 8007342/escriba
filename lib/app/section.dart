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

/// The pages of Practice: the run's first page (its settings and "start
/// over"), the run so far, the active card, a scribble, and the settings
/// pages behind the drawn tabs on the notebook's top edge.
enum PracticeLeaf {
  start('start', NotebookPalette.lime, 'start of this run'),
  overview('so far', NotebookPalette.pink, 'this run so far'),
  now('now', NotebookPalette.yellow, 'back to the card'),

  /// Reached by its own large label.
  scribble('scribbles', NotebookPalette.lime, 'scribbles'),
  pen('Pen & ink', NotebookPalette.orange, 'pen and ink'),
  hand('Hand', NotebookPalette.purple, 'hand: finger, left hand and checking'),
  voice('Voice', NotebookPalette.pink, 'voice and languages'),
  eye('Eye', NotebookPalette.blue, 'eye: size, hints and corrections'),
  ideas('Ideas', NotebookPalette.lime, 'what the scribbles are about');

  const PracticeLeaf(this.label, this.color, this.spoken);

  /// The run's pages, with a tag on the side, in page order.
  static const tagged = [start, overview, now];

  /// The settings pages, in the order of their tabs.
  static const settings = [pen, hand, voice, eye, ideas];

  bool get isSettings => settings.contains(this);

  /// Handwritten on the sticky note, or the title of a settings page.
  final String label;
  final Color color;

  /// Its accessibility label.
  final String spoken;

  /// Semantics identifier and key of its tab.
  String get tabId => 'tab-practice-${this == PracticeLeaf.overview ? 'sofar' : name}';
}
