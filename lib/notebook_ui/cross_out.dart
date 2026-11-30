import 'package:flutter/widgets.dart';

import 'gestures.dart';
import 'sketch.dart';
import 'theme.dart';

/// A list item you remove (or deselect) by drawing a line through it, or by
/// tapping it. A crossed-out item is struck through with an animated
/// hand-drawn line and greyed; tapping it or striking it again restores it
/// (the notebook's "stet").
class CrossOutItem extends StatefulWidget {
  const CrossOutItem({
    super.key,
    required this.crossedOut,
    required this.onChanged,
    required this.child,
    this.seed = 'cross',
    this.color = NotebookPalette.ink,
    this.tapToggles = true,
    this.semanticLabel,
  });

  final bool crossedOut;
  final ValueChanged<bool>? onChanged;
  final Widget child;
  final String seed;
  final Color color;

  /// When false only a drawn strike toggles (for destructive items).
  final bool tapToggles;
  final String? semanticLabel;

  @override
  State<CrossOutItem> createState() => _CrossOutItemState();
}

class _CrossOutItemState extends State<CrossOutItem> with SingleTickerProviderStateMixin {
  late final AnimationController _strike = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: widget.crossedOut ? 1 : 0,
  );

  @override
  void didUpdateWidget(CrossOutItem old) {
    super.didUpdateWidget(old);
    if (old.crossedOut != widget.crossedOut) {
      if (reduceMotion(context)) {
        _strike.value = widget.crossedOut ? 1 : 0;
      } else if (widget.crossedOut) {
        _strike.forward(from: 0);
      } else {
        _strike.reverse();
      }
    }
  }

  @override
  void dispose() {
    _strike.dispose();
    super.dispose();
  }

  void _onMark(List<Offset> points, Size size) {
    final cb = widget.onChanged;
    if (cb == null) return;
    final kind = classifyLineMark(points, Offset.zero & size);
    switch (kind) {
      case MarkKind.strike:
      case MarkKind.scribble:
        cb(!widget.crossedOut);
      case MarkKind.tap:
        if (widget.tapToggles) cb(!widget.crossedOut);
      case MarkKind.tick:
      case MarkKind.circle:
      case MarkKind.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final seed = stableSeed(widget.seed);
    return Semantics(
      identifier: semanticsIdOf(widget.key),
      label: widget.semanticLabel,
      value: widget.crossedOut ? 'crossed out' : null,
      onTap: widget.onChanged == null ? null : () => widget.onChanged!(!widget.crossedOut),
      child: MarkArea(
        eager: false,
        onMark: _onMark,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: AnimatedBuilder(
            animation: _strike,
            builder: (context, child) => CustomPaint(
              foregroundPainter: _strike.value > 0
                  ? SketchPainter(
                      build: (s) => Hand(seed).strike(Offset.zero & s),
                      color: widget.color.withValues(alpha: 0.9),
                      width: 2.2,
                      progress: _strike.value,
                      repaintKey: seed,
                    )
                  : null,
              child: Opacity(opacity: 1 - 0.45 * _strike.value, child: child),
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
