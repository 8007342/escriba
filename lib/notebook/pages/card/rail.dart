import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/hint_sequence.dart' show HintIcon, HintSequence;
import '../../../app/view_models.dart' show AutoCheckView;
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart' show BetaMark;
import 'card_layout.dart' show CardLayout;
import 'rail_icons.dart';

/// The quiet icons beside a writing box: check or next, the eraser, starting
/// again over the grey shape ([onShape]) where that is offered, and the hint
/// eye, which after the check compares with the model. A null
/// callback draws its icon faint.
class CardRail extends StatelessWidget {
  const CardRail({
    super.key,
    required this.checked,
    required this.onCheck,
    required this.onNext,
    required this.onErase,
    required this.hint,
    required this.onHint,
    this.canHint = false,
    this.strokesBeta = false,
    this.pending,
    this.modelShown = false,
    this.onModel,
    this.goesOn = true,
    this.shape = false,
    this.onShape,
    this.columns = 1,
  });

  /// Whether starting again over the shape is offered, and doing it.
  final bool shape;
  final VoidCallback? onShape;

  /// Icons beside each other: 1 or 2.
  final int columns;

  /// The tick becomes the way to the next card once it is checked.
  final bool goesOn;

  /// The attempt has its verdict.
  final bool checked;
  final VoidCallback? onCheck, onNext, onErase, onHint;

  /// Drives the third icon until the check.
  final HintSequence hint;

  /// There is something to show even when [hint] has nothing more.
  final bool canHint;

  /// The order of the strokes it shows rests on thin evidence.
  final bool strokesBeta;

  /// An automatic check waits: a pencil arc fills round the tick.
  final AutoCheckView? pending;

  /// After the check: the model lies on the attempt, and changing that
  /// (null: there is no model).
  final bool modelShown;
  final VoidCallback? onModel;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final check = PendingCheckArc(
      pending: checked ? null : pending,
      child: checked && goesOn
          ? RailButton(id: 'practice-next', label: 'next', icon: RailIcon.arrow, rtl: rtl, color: NotebookPalette.ink, onTap: onNext)
          : RailButton(id: 'practice-check', label: 'check', icon: RailIcon.tick, color: NotebookPalette.ink, onTap: onCheck),
    );
    final eraser = RailButton(id: 'ink-reset', label: 'erase', icon: RailIcon.eraser, onTap: onErase);
    final over = RailButton(id: 'practice-clear-trace', label: 'start again over the grey shape', icon: RailIcon.shape, onTap: onShape);
    final eye = checked
        ? RailButton(
            id: onModel == null ? null : 'practice-model',
            label: 'compare with the model',
            icon: modelShown ? RailIcon.openEye : RailIcon.closedEye,
            selected: modelShown,
            onTap: onModel,
          )
        : ListenableBuilder(
            listenable: hint,
            builder: (context, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                RailButton(
                  id: 'practice-hint',
                  label: 'show a hint',
                  icon: switch (hint.icon) {
                    HintIcon.closedEye => RailIcon.closedEye,
                    HintIcon.openEye => RailIcon.openEye,
                    HintIcon.pencil => RailIcon.pencil,
                  },
                  color: hint.icon == HintIcon.pencil ? NotebookPalette.redPen : NotebookPalette.pencil,
                  onTap: hint.canTap || canHint ? onHint : null,
                ),
                if (strokesBeta && hint.strokes)
                  const Positioned(right: -2, top: 0, child: IgnorePointer(child: BetaMark(key: Key('demo-beta'), small: true))),
              ],
            ),
          );
    // Two by two the erasers stay together, and the eye beside the tick.
    final icons = columns == 2 ? [check, eye, eraser, if (shape) over] : [check, eraser, if (shape) over, eye];
    return SizedBox(
      width: columns * CardLayout.tap,
      height: (icons.length / columns).ceil() * CardLayout.tap,
      child: Column(
        children: [
          for (var i = 0; i < icons.length; i += columns) Row(mainAxisSize: MainAxisSize.min, children: icons.sublist(i, i + columns)),
        ],
      ),
    );
  }
}

/// One icon in its tap area. The picture cross-fades when it changes; the
/// button is the new one at once.
class RailButton extends StatelessWidget {
  const RailButton({
    super.key,
    required this.id,
    required this.label,
    required this.icon,
    required this.onTap,
    this.color = NotebookPalette.pencil,
    this.rtl = false,
    this.selected,
  });

  /// Key and semantics identifier (null: nothing to press).
  final String? id;
  final String label;
  final RailIcon icon;
  final VoidCallback? onTap;
  final Color color;
  final bool rtl;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final shown = color.withValues(alpha: onTap == null ? 0.35 : 1);
    final picture = AnimatedSwitcher(
      duration: Duration(milliseconds: reduceMotion(context) ? 0 : 120),
      child: CustomPaint(
        key: ValueKey(icon),
        size: const Size.square(CardLayout.tap),
        painter: RailIconPainter(icon, shown, rtl: rtl),
      ),
    );
    return SizedBox.square(
      dimension: CardLayout.tap,
      child: Stack(
        children: [
          ExcludeSemantics(child: picture),
          if (id != null)
            Positioned.fill(
              child: Semantics(
                key: Key(id!),
                identifier: id,
                button: true,
                enabled: onTap != null,
                selected: selected,
                label: label,
                onTap: onTap,
                child: GestureDetector(behavior: HitTestBehavior.opaque, excludeFromSemantics: true, onTap: onTap),
              ),
            ),
        ],
      ),
    );
  }
}

/// The check tick while an automatic check is pending: a thin pencil arc
/// around it fills over the wait (practice-session spec, "Check tick as
/// check now"). Nothing animates when no check is pending.
class PendingCheckArc extends StatelessWidget {
  const PendingCheckArc({super.key, required this.pending, required this.child});

  final AutoCheckView? pending;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = pending;
    if (p == null) return child;
    if (p.held || p.wait <= Duration.zero) {
      return CustomPaint(foregroundPainter: PencilArcPainter(p.held ? 0.15 : 1), child: child);
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey(p),
      tween: Tween(begin: 0, end: 1),
      duration: p.wait,
      builder: (context, v, child) =>
          CustomPaint(key: const Key('practice-check-arc'), foregroundPainter: PencilArcPainter(v), child: child),
      child: child,
    );
  }
}

/// A thin pencil arc, [progress] of a loop around the child (clockwise from
/// the top left, as a pencil would circle it).
class PencilArcPainter extends CustomPainter {
  PencilArcPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final r = (Offset.zero & size).deflate(3);
    final paint = Paint()
      ..color = NotebookPalette.pencil
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, -math.pi * 0.8, 2 * math.pi * progress.clamp(0.0, 1.0), false, paint);
  }

  @override
  bool shouldRepaint(PencilArcPainter old) => old.progress != progress;
}
