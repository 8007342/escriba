import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../stroke_demo.dart' show reduceMotionOf;
import 'slot_layers.dart';

/// The warm edge around the box (`nf-ink-and-bling` D6). `Rewards.fire`
/// decides when it is lit; it is never lit for a child.
Widget? fireLayer(BuildContext context, SlotGeometry g, PracticeViewModel vm) =>
    FireLayer(key: const ValueKey('fire'), box: g.box, lit: vm.fire && !reduceMotionOf(context));

/// Fades in and out slowly and stands still between: no flicker, and no
/// frame while it holds.
class FireLayer extends StatefulWidget {
  const FireLayer({super.key, required this.box, required this.lit});

  final Rect box;
  final bool lit;

  @override
  State<FireLayer> createState() => _FireLayerState();
}

class _FireLayerState extends State<FireLayer> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
    reverseDuration: const Duration(seconds: 4),
  );
  late final CurvedAnimation _strength = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOut,
    reverseCurve: Curves.easeIn.flipped,
  );

  @override
  void initState() {
    super.initState();
    if (widget.lit) _c.forward();
  }

  @override
  void didUpdateWidget(FireLayer old) {
    super.didUpdateWidget(old);
    if (old.lit != widget.lit) widget.lit ? _c.forward() : _c.reverse();
  }

  @override
  void dispose() {
    _strength.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: FirePainter(widget.box, _strength)),
    ),
  );
}

class FirePainter extends CustomPainter {
  FirePainter(this.box, this.strength) : super(repaint: strength);

  final Rect box;
  final Animation<double> strength;

  static const color = Color(0xFFFFB45A);

  /// The strongest it gets, at the lower corners beside the box.
  static const most = 0.06;
  static const _width = 10;

  @override
  void paint(Canvas canvas, Size size) {
    if (strength.value == 0) return;
    // Rings outside the box, each fainter than the last, then thinned upwards
    // and towards the middle: the lower corners are left a little stronger.
    canvas.saveLayer(box.inflate(_width + 1), Paint());
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var i = 0; i < _width; i++) {
      final fade = 1 - i / _width;
      ring.color = color.withValues(alpha: fade * fade);
      canvas.drawRRect(RRect.fromRectAndRadius(box.inflate(i + 0.5), Radius.circular(i + 1)), ring);
    }
    void keep(Offset from, Offset to, List<double> shares) => canvas.drawRect(
      box.inflate(_width + 1),
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = ui.Gradient.linear(
          from,
          to,
          [for (final s in shares) Color.fromRGBO(0, 0, 0, s)],
          [for (var i = 0; i < shares.length; i++) i / (shares.length - 1)],
        ),
    );
    final top = most * strength.value;
    keep(box.topCenter, box.bottomCenter, [top * 0.6, top]);
    keep(box.centerLeft, box.centerRight, const [1, 0.7, 1]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(FirePainter old) => old.box != box;
}
