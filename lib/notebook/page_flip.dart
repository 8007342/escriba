import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'paper_painter.dart';

/// The turning leaf of a page flip: a 2.5D rotation about the binding with
/// perspective, shading on the leaf as it tilts away from the light, and a
/// shadow cast on the page underneath.
///
/// Fills the notebook's stack; positions itself from the page rectangles.
class PageFlip extends StatelessWidget {
  /// Landscape spread. Forward: the right page turns over to the left and
  /// [back] (the new left page) lands there. Backward: the mirror image.
  const PageFlip({
    super.key,
    required this.animation,
    required Rect this.leftRect,
    required Rect this.rightRect,
    required this.forward,
    required this.front,
    required Widget this.back,
  }) : mirrored = false,
       pageRect = null,
       single = false;

  /// Portrait single page, hinged on the spiral at its left edge. Forward:
  /// [front] (the old page) lifts and turns away over the spiral. Backward:
  /// [front] (the new page) turns back in over the old one. [mirrored]: the
  /// spiral is on the right.
  const PageFlip.single({
    super.key,
    required this.animation,
    required Rect this.pageRect,
    required this.forward,
    required this.front,
    this.mirrored = false,
  }) : leftRect = null,
       rightRect = null,
       back = null,
       single = true;

  final Animation<double> animation;
  final Rect? leftRect;
  final Rect? rightRect;
  final Rect? pageRect;
  final bool forward;
  final bool single;
  final bool mirrored;
  final Widget front;
  final Widget? back;

  static const _perspective = 0.00042;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(animation.value);
        return single ? _single(t) : _spread(t);
      },
    );
  }

  Widget _spread(double t) {
    final l = leftRect!, r = rightRect!;
    final theta = t * math.pi;
    final lift = math.sin(theta);
    final firstHalf = theta < math.pi / 2;
    // Forward: hinge on the right page's left edge; backward: on the left
    // page's right edge. After 90° the leaf shows its back on the other side.
    final Rect rect;
    final Alignment hinge;
    final double angle;
    final Widget face;
    if (forward) {
      rect = firstHalf ? r : l;
      hinge = firstHalf ? Alignment.centerLeft : Alignment.centerRight;
      angle = firstHalf ? theta : theta - math.pi;
      face = firstHalf ? front : back!;
    } else {
      rect = firstHalf ? l : r;
      hinge = firstHalf ? Alignment.centerRight : Alignment.centerLeft;
      angle = firstHalf ? -theta : math.pi - theta;
      face = firstHalf ? front : back!;
    }
    // The page being uncovered (where the leaf lifts from) gets a shadow
    // near the spine; the page being covered gets one ahead of the leaf.
    final uncovered = forward ? r : l;
    final covered = forward ? l : r;
    final spineOnLeftOfUncovered = forward;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fromRect(
          rect: uncovered,
          child: IgnorePointer(child: _castShadow(lift * (firstHalf ? 1 : 0.5), fromLeft: spineOnLeftOfUncovered)),
        ),
        if (!firstHalf)
          Positioned.fromRect(
            rect: covered,
            child: IgnorePointer(child: _castShadow(lift * 0.6, fromLeft: !spineOnLeftOfUncovered)),
          ),
        Positioned.fromRect(
          rect: rect,
          child: IgnorePointer(
            child: Transform(
              alignment: hinge,
              transform: Matrix4.identity()
                ..setEntry(3, 2, _perspective)
                ..rotateY(angle),
              child: _shaded(face, lift, hingeOnLeft: hinge == Alignment.centerLeft, backFace: !firstHalf),
            ),
          ),
        ),
      ],
    );
  }

  Widget _single(double t) {
    final p = pageRect!;
    // Forward: 0 → 150°; backward: 150° → 0.
    const maxTheta = math.pi * 0.83;
    final theta = (forward ? t : 1 - t) * maxTheta;
    final lift = math.sin(math.min(theta, math.pi / 2));
    final firstHalf = theta < math.pi / 2;
    final fade = firstHalf ? 1.0 : (1 - (theta - math.pi / 2) / (maxTheta - math.pi / 2)).clamp(0.0, 1.0);
    final backRect = p.shift(Offset(mirrored ? p.width : -p.width, 0));
    final way = mirrored ? -1 : 1;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fromRect(
          rect: p,
          child: IgnorePointer(child: _castShadow(lift * fade, fromLeft: !mirrored)),
        ),
        Positioned.fromRect(
          rect: firstHalf ? p : backRect,
          child: IgnorePointer(
            child: Opacity(
              opacity: fade,
              child: Transform(
                alignment: firstHalf != mirrored ? Alignment.centerLeft : Alignment.centerRight,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, _perspective)
                  ..rotateY(way * (firstHalf ? theta : theta - math.pi)),
                child: _shaded(
                  firstHalf ? front : const CustomPaint(painter: PaperBackPainter(), child: SizedBox.expand()),
                  lift,
                  hingeOnLeft: firstHalf != mirrored,
                  backFace: !firstHalf,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The leaf darkens as it tilts, most near the hinge where it bends, with
  /// a highlight along the lifted edge.
  Widget _shaded(Widget face, double lift, {required bool hingeOnLeft, required bool backFace}) {
    final dark = (backFace ? 0.22 : 0.3) * lift;
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            boxShadow: [BoxShadow(color: Color(0x44000000), blurRadius: 10, offset: Offset(0, 3))],
          ),
          child: face,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: hingeOnLeft ? Alignment.centerLeft : Alignment.centerRight,
              end: hingeOnLeft ? Alignment.centerRight : Alignment.centerLeft,
              colors: [
                Color.fromRGBO(0, 0, 0, dark),
                Color.fromRGBO(0, 0, 0, dark * 0.35),
                Color.fromRGBO(255, 255, 255, 0.18 * lift),
              ],
              stops: const [0, 0.55, 1],
            ),
          ),
        ),
      ],
    );
  }

  Widget _castShadow(double strength, {required bool fromLeft}) {
    if (strength <= 0.01) return const SizedBox.expand();
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: fromLeft ? Alignment.centerLeft : Alignment.centerRight,
          end: fromLeft ? Alignment.centerRight : Alignment.centerLeft,
          colors: [
            Color.fromRGBO(0, 0, 0, 0.32 * strength),
            Color.fromRGBO(0, 0, 0, 0.08 * strength),
            const Color(0x00000000),
          ],
          stops: const [0, 0.4, 1],
        ),
      ),
    );
  }
}
