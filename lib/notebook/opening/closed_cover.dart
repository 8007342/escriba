import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../notebook_ui/raster_paint.dart';
import '../notebook.dart' show NotebookLayout;
import '../spiral_painter.dart';
import '../wood_painter.dart';

/// One of the two pictures of the cover, in its own pixels.
enum CoverArt {
  /// An iPad, or a window.
  wide(Size(976, 1380), Rect.fromLTWH(181, 344, 710, 592)),

  /// A phone held upright.
  tall(Size(620, 1380), Rect.fromLTWH(143, 440, 432, 360));

  const CoverArt(this.size, this.engraving);

  final Size size;

  /// Where the axolotl and the pen are pressed in.
  final Rect engraving;

  String get cover => 'assets/cover/cover-$name.webp';
  String get press => 'assets/cover/press-$name.webp';
}

/// Where the closed notebook lies: exactly on its half of the open one, so
/// that nothing moves when the cover turns.
///
/// `web/index.html` draws the same notebook before the app is there
/// (`coverRect`, `layout`): change one, change the other.
@immutable
class ClosedCoverLayout {
  const ClosedCoverLayout._({
    required this.landscape,
    required this.mirrored,
    required this.cover,
    required this.open,
    required this.coils,
    required this.art,
    required this.press,
  });

  /// [padding] is what the desk keeps free of the notebook (`SafeArea`).
  factory ClosedCoverLayout.of(Size screen, {bool leftHanded = false, EdgeInsets padding = EdgeInsets.zero}) {
    final o = NotebookLayout.of(padding.deflateSize(screen), leftHanded: leftHanded);
    final page = o.pages.last;
    final at = Offset(padding.left, padding.top);
    final cover = (o.landscape
            ? Rect.fromLTRB(page.left, o.cover.top, o.cover.right, o.cover.bottom)
            : o.cover.expandToInclude(page))
        .shift(at);
    double off(double a, double b) => math.max(a / b, b / a) - 1;
    final shape = cover.width / cover.height;
    final art = off(shape, CoverArt.wide.size.aspectRatio) <= off(shape, CoverArt.tall.size.aspectRatio)
        ? CoverArt.wide
        : CoverArt.tall;
    final sx = cover.width / art.size.width, sy = cover.height / art.size.height;
    // The engraving keeps its shape where the leather is stretched much.
    var press = cover;
    if (off(sx, sy) > 0.12) {
      final s = math.min(sx, sy), c = art.engraving.center;
      press = Offset(cover.left + c.dx * (sx - s), cover.top + c.dy * (sy - s)) & (art.size * s);
    }
    return ClosedCoverLayout._(
      landscape: o.landscape,
      mirrored: o.mirrored,
      cover: cover,
      open: o.cover.shift(at),
      coils: (page.top + at.dy, page.bottom + at.dy),
      art: art,
      press: press,
    );
  }

  final bool landscape;

  /// Portrait for a left hand: the spine is on the right.
  final bool mirrored;

  /// The closed cover; its left edge is the spine (but see [mirrored]).
  final Rect cover;

  /// The open notebook's cover.
  final Rect open;

  /// Landscape: the open notebook's left page, which comes over on the back of
  /// the cover.
  Rect get leftPage => Rect.fromLTRB(open.left, cover.top, cover.left, cover.bottom);

  /// Top and bottom of the spiral.
  final (double, double) coils;
  final CoverArt art;

  /// Where the picture of the engraving is drawn.
  final Rect press;

  /// The spiral's box, as the open notebook has it.
  Rect get spiral => landscape
      ? Rect.fromLTRB(cover.left - 26, coils.$1, cover.left + 26, coils.$2)
      : mirrored
      ? Rect.fromLTRB(cover.right - 30, coils.$1, cover.right + 18, coils.$2)
      : Rect.fromLTRB(cover.left - 18, coils.$1, cover.left + 30, coils.$2);

  Radius get corner => Radius.circular(cover.width * 0.026);
}

/// The desk and what lies on it under the cover: its shadow and, in
/// landscape, the wires' way back under it. [reach] is how far the notebook
/// has opened to the left of the spine, 0 to 1.
class ClosedDesk extends StatelessWidget {
  const ClosedDesk({super.key, required this.layout, this.reach = 0});

  final ClosedCoverLayout layout;
  final double reach;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const RasterizedPaint(painter: WoodPainter()),
      CustomPaint(painter: _UnderCover(layout, reach)),
    ],
  );
}

class _UnderCover extends CustomPainter {
  const _UnderCover(this.layout, this.reach);

  final ClosedCoverLayout layout;
  final double reach;

  @override
  void paint(Canvas canvas, Size size) {
    final c = layout.cover;
    final r = Rect.fromLTRB(c.left + (layout.open.left - c.left) * reach, c.top, c.right, c.bottom);
    canvas.drawRRect(
      RRect.fromRectAndRadius(r.shift(const Offset(5, 9)), layout.corner),
      Paint()
        ..color = const Color(0x66000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
    );
    if (!layout.landscape) return;
    const pitch = 24.0;
    final h = layout.spiral.height;
    final count = ((h - pitch * 0.6) / pitch).floor();
    final wires = Path();
    for (var i = 0; i < count; i++) {
      final y = layout.spiral.top + (h - (count - 1) * pitch) / 2 + i * pitch;
      wires
        ..moveTo(c.left - 15, y)
        ..cubicTo(c.left - 16, y + 5, c.left - 8, y + 8, c.left + 4, y + 8);
    }
    for (final (width, color) in const [(3.4, Color(0xFF4A4F56)), (1.2, Color(0xFF8A9097))]) {
      canvas.drawPath(
        wires,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_UnderCover old) => old.reach != reach || old.layout.cover != layout.cover || old.layout.open != layout.open;
}

/// The leather with its engraving, filling its box (which is
/// [ClosedCoverLayout.cover]). Without its picture it is plain dark leather.
class CoverFace extends StatelessWidget {
  const CoverFace({super.key, required this.layout});

  final ClosedCoverLayout layout;

  @override
  Widget build(BuildContext context) {
    final press = layout.press.shift(-layout.cover.topLeft);
    final plain = DecoratedBox(
      decoration: BoxDecoration(color: const Color(0xFF272F3F), borderRadius: BorderRadius.all(layout.corner)),
      child: const SizedBox.expand(),
    );
    Widget engraving(double opacity) => Positioned.fromRect(
      rect: press,
      child: Image.asset(
        layout.art.press,
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        opacity: AlwaysStoppedAnimation(opacity),
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        Image.asset(
          layout.art.cover,
          fit: BoxFit.fill,
          filterQuality: FilterQuality.medium,
          gaplessPlayback: true,
          excludeFromSemantics: true,
          frameBuilder: (_, child, frame, _) => frame == null ? plain : child,
          errorBuilder: (_, _, _) => plain,
        ),
        // Dark on dark: twice, so that it reads on a dim screen.
        engraving(1),
        engraving(0.4),
      ],
    );
  }
}

/// The coils, over the cover.
class CoverCoils extends StatelessWidget {
  const CoverCoils({super.key, required this.layout});

  final ClosedCoverLayout layout;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fromRect(
        rect: layout.spiral,
        child: Transform.flip(
          flipX: layout.mirrored,
          child: RasterizedPaint(
            painter: layout.landscape
                ? const SpiralPainter(mode: SpiralMode.center, closed: true)
                : const SpiralPainter(mode: SpiralMode.left, paperEdgeX: 18, holeInset: 11),
          ),
        ),
      ),
    ],
  );
}
