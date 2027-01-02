/// Ink rubbed out by scribbling over it (`r2-card` D6): an arrow in the
/// margin brings it back. The ink itself is gone in the next frame and never
/// painted again (`r4-ink` D2).
library;

import 'package:flutter/widgets.dart';

import '../../../ink/ink_controller.dart';
import '../../../notebook_ui/notebook_ui.dart' show NotebookPalette;
import 'card_layout.dart' show CardLayout;
import 'rail.dart' show RailButton;
import 'rail_icons.dart' show RailIcon;

/// The arrow beside a writing box, from the moment ink is rubbed out until
/// the next stroke. Off, it is not there: the margin takes the pen.
class BringBack extends StatelessWidget {
  const BringBack({super.key, required this.ink});

  /// In the red margin, a little below the top of [box]: there it is free on
  /// every page, for either hand, and off the ✓ on the box's corner.
  static Widget beside(Rect box, {required InkController ink, required double marginX}) => Positioned(
    left: (marginX - CardLayout.tap) / 2,
    top: box.top + box.height * 0.4,
    child: BringBack(ink: ink),
  );

  final InkController ink;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: ink,
    builder: (context, _) => ink.canRestore
        ? RailButton(id: 'ink-bring-back', label: 'bring back', icon: RailIcon.back, color: NotebookPalette.ink, onTap: ink.restore)
        : const SizedBox.shrink(),
  );
}
