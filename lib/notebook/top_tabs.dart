import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../app/section.dart';
import '../app/view_models.dart' show PracticeMode;
import '../notebook_ui/drawn_icons.dart';
import '../notebook_ui/theme.dart';
import 'notebook.dart' show NotebookLayout, NotebookPlace;

/// Where a page stands among all pages, as their tabs do: the top edge from
/// left to right (the run's pages just before the card, as their tags are),
/// then the sections down the side. A card stands at its mode's tab.
int placeInBook(NotebookPlace p, PracticeMode mode) {
  if (p.section != Section.practice) return 20 + p.section.index;
  return switch (p.leaf) {
    PracticeLeaf.hello => -1,
    PracticeLeaf.scribble => 0,
    PracticeLeaf.start => 8,
    PracticeLeaf.overview => 9,
    PracticeLeaf.now => 10 + mode.index,
    final settings => 1 + PracticeLeaf.settings.indexOf(settings),
  };
}

/// A tab on the notebook's top edge.
@immutable
class TopTab {
  const TopTab._({
    required this.id,
    required this.spoken,
    required this.color,
    required this.left,
    required this.width,
    required this.edge,
    this.label,
    this.leaf,
    this.mode,
  });

  /// Its key and semantics identifier.
  final String id, spoken;
  final String? label;
  final Color color;
  final double left, width;

  /// Where the page begins.
  final double edge;

  /// What it opens: a page of Practice, or the card in a mode.
  final PracticeLeaf? leaf;
  final PracticeMode? mode;

  bool get isScribbles => leaf == PracticeLeaf.scribble;

  /// The drawing of a settings tab.
  DrawnIcon? get icon => switch (leaf) {
    PracticeLeaf.pen => DrawnIcon.pen,
    PracticeLeaf.hand => DrawnIcon.hand,
    PracticeLeaf.pace => DrawnIcon.rabbit,
    PracticeLeaf.voice => DrawnIcon.mouth,
    PracticeLeaf.eye => DrawnIcon.eye,
    PracticeLeaf.ideas => DrawnIcon.book,
    _ => null,
  };

  /// The name below the drawing, where the edge is high enough.
  bool named(double room) => leaf != null && !isScribbles && room >= 42;

  /// Pixels tucked under the page.
  static const double under = 10;

  /// How far it stands out of the page, of the [room] above.
  double out(double room, {required bool active}) =>
      room * (isScribbles || named(room) && active ? 0.98 : named(room) ? 0.9 : active ? 0.84 : 0.74);

  Rect rect(double room, {required bool active}) {
    final o = out(room, active: active);
    return Rect.fromLTWH(left, edge - o, width, o + under);
  }

  /// Where it is tapped: from the screen's edge, a fingertip high.
  Rect touch(double room, {required bool landscape}) {
    // In landscape the first rule of the page holds things to tap.
    final into = landscape ? math.min(math.max(0.0, 44 - room), 8.0) : math.max(0.0, 44 - room);
    return Rect.fromLTRB(left, edge - room, left + width, edge + into);
  }
}

/// Whether the settings pages share one tab: eleven tabs a fingertip wide
/// have no room on a phone or in a small window.
bool settingsShareOneTab(NotebookLayout layout) => layout.pages.first.width < (layout.landscape ? 410 : 600);

/// The tabs of the top edge, from left to right: the Scribbles label, the
/// settings pages, the practice [modes]. [scribbles]: a language learned has
/// some. [shared]: the settings page the one tab of a phone stands for.
List<TopTab> topTabs(
  NotebookLayout layout, {
  required bool scribbles,
  required List<PracticeMode> modes,
  Set<PracticeMode> closed = const {},
  PracticeLeaf shared = PracticeLeaf.pen,
}) {
  final settings = settingsShareOneTab(layout)
      ? [shared]
      : PracticeLeaf.settings;
  final first = layout.pages.first, last = layout.pages.last;
  final double label, icon, mode, gap;
  if (layout.landscape) {
    // The coils of the spine need their room.
    final width = first.width - 34;
    gap = width < 480 ? 6 : 10;
    label = math.min((width * 0.36).clamp(76.0, 196.0), width - settings.length * (44 + gap));
    icon = ((width - label - gap * settings.length) / settings.length).clamp(44.0, 60.0);
    mode = math.min((last.width - 40 - gap * 3) / 4, 92);
  } else {
    final width = first.width - 8;
    gap = width < 400 ? 5 : width < 640 ? 4 : 6;
    label = (width * 0.21).clamp(76.0, 160.0);
    icon = (width * 0.07).clamp(44.0, 58.0);
    final rest = width - (scribbles ? label + gap : 0) - settings.length * (icon + gap) - 3 * gap;
    mode = math.min(rest / 4, 92);
  }
  var x = first.left + (layout.landscape ? 8 : 4);
  final out = <TopTab>[];
  void add(double w, TopTab Function(double left) tab) {
    out.add(tab(x));
    x += w + gap;
  }

  if (scribbles) {
    add(
      label,
      (left) => TopTab._(
        id: 'scribble-sticker',
        spoken: PracticeLeaf.scribble.spoken,
        color: PracticeLeaf.scribble.color,
        left: left,
        width: label,
        edge: first.top,
        leaf: PracticeLeaf.scribble,
      ),
    );
  }
  for (final l in settings) {
    add(
      icon,
      (left) => TopTab._(id: l.tabId, spoken: l.spoken, color: l.color, left: left, width: icon, edge: first.top, leaf: l),
    );
  }
  final width = modes.length * mode + math.max(0, modes.length - 1) * gap;
  x = last.right - width - (layout.landscape ? 10 : 4);
  for (final m in modes) {
    add(
      mode,
      (left) => TopTab._(
        id: 'practice-mode-${m.name}',
        spoken: switch (m) {
          PracticeMode.mix => 'practise everything',
          PracticeMode.letters => 'practise letters only',
          PracticeMode.words => closed.contains(m) ? 'words, they open after three letters' : 'practise words only',
          PracticeMode.review => closed.contains(m) ? 'review, nothing learned yet' : 'quick review, ten cards',
        },
        label: m.name,
        color: switch (m) {
          PracticeMode.mix => NotebookPalette.blue,
          PracticeMode.letters => NotebookPalette.yellow,
          PracticeMode.words => NotebookPalette.lime,
          PracticeMode.review => NotebookPalette.pink,
        },
        left: left,
        width: mode,
        edge: last.top,
        mode: m,
      ),
    );
  }
  return out;
}
