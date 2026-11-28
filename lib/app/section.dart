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
