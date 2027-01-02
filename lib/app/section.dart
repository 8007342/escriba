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
  pen('Pen & ink', NotebookPalette.orange, 'ink: the pen and its colour', 'ink'),
  hand('My hand', NotebookPalette.purple, 'hand: left hand, finger, and the size of the box', 'hand'),
  pace('Pace', NotebookPalette.mint, 'pace: checking and going on, by itself or not, and how soon', 'pace'),
  voice('Voice', NotebookPalette.pink, 'voice: what is read aloud', 'voice'),
  eye('Help', NotebookPalette.blue, 'help: hints and notes on my writing', 'help'),
  ideas('What I practise', NotebookPalette.lime, 'topics: languages, and what Scribbles are about', 'topics'),

  /// The axolotl of the first launch: no tab leads there.
  hello('', NotebookPalette.yellow, '');

  const PracticeLeaf(this.label, this.color, this.spoken, [this.short = '']);

  /// The run's pages, with a tag on the side, in page order.
  static const tagged = [start, overview, now];

  /// The settings pages, in the order of their tabs.
  static const settings = [pen, hand, pace, voice, eye, ideas];

  bool get isSettings => settings.contains(this);

  /// Handwritten on the sticky note, or the title of a settings page.
  final String label;
  final Color color;

  /// The one word under the drawing of a settings page.
  final String short;

  /// Its accessibility label.
  final String spoken;

  /// Semantics identifier and key of its tab.
  String get tabId => 'tab-practice-${this == PracticeLeaf.overview ? 'sofar' : name}';
}
