/// Ink rubbed out by scribbling over it (`r2-card` D6): it fades, and an
/// arrow in the margin brings it back.
library;

import 'package:flutter/widgets.dart';

import '../../../ink/ink_controller.dart';
import '../../../ink/model.dart' show InkStroke;
import '../../../ink/render/brushes.dart' show Brush;
import '../../../notebook_ui/notebook_ui.dart' show NotebookPalette, reduceMotion;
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

/// The strokes just rubbed out, going.
class ErasedInk extends StatefulWidget {
  const ErasedInk({super.key, required this.ink, required this.brush});

  static const Duration fade = Duration(milliseconds: 200);

  final InkController ink;
  final Brush brush;

  @override
  State<ErasedInk> createState() => _ErasedInkState();
}

class _ErasedInkState extends State<ErasedInk> with SingleTickerProviderStateMixin {
  late final AnimationController _gone = AnimationController(vsync: this, duration: ErasedInk.fade, value: 1);
  List<InkStroke> _strokes = const [];

  @override
  void initState() {
    super.initState();
    widget.ink.addListener(_look);
  }

  @override
  void didUpdateWidget(ErasedInk old) {
    super.didUpdateWidget(old);
    if (identical(old.ink, widget.ink)) return;
    old.ink.removeListener(_look);
    widget.ink.addListener(_look);
    _strokes = const [];
    _gone.value = 1;
  }

  void _look() {
    final now = widget.ink.erased;
    if (identical(now, _strokes)) return;
    _strokes = now;
    if (now.isEmpty || reduceMotion(context)) {
      _gone.value = 1;
    } else {
      _gone.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.ink.removeListener(_look);
    _gone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(painter: _ErasedPainter(_gone, () => _strokes, widget.brush), size: Size.infinite),
  );
}

class _ErasedPainter extends CustomPainter {
  _ErasedPainter(this.gone, this.strokes, this.brush) : super(repaint: gone);

  final Animation<double> gone;
  final List<InkStroke> Function() strokes;
  final Brush brush;

  @override
  void paint(Canvas canvas, Size size) {
    if (gone.value >= 1) return;
    canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, 1 - gone.value));
    for (final s in strokes()) {
      brush.paintStroke(canvas, s.samples);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ErasedPainter old) => old.brush != brush || !identical(old.gone, gone);
}
