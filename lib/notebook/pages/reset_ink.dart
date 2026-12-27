import 'package:material_ui/material_ui.dart' show Tooltip;
import 'package:flutter/widgets.dart';

import '../../notebook_ui/notebook_ui.dart';

/// A pair of paper scraps in the writing margin. Each has its own 44 px hit area.
class ResetInkButtons extends StatelessWidget {
  const ResetInkButtons({super.key, required this.onBlank, required this.onTrace});

  final VoidCallback? onBlank;
  final VoidCallback? onTrace;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: 44, height: 88, child: Column(children: [_button(false, onBlank), _button(true, onTrace)]));

  Widget _button(bool trace, VoidCallback? action) {
    final key = trace ? 'practice-clear-trace' : 'practice-clear-blank';
    final label = trace ? 'Clear ink and trace the model' : 'Clear ink and write from memory';
    return Semantics(
      key: Key(key),
      identifier: key,
      button: true,
      enabled: action != null,
      label: label,
      onTap: action,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: action,
          child: Opacity(
            opacity: action == null ? 0.38 : 1,
            child: CustomPaint(size: const Size.square(44), painter: _ResetSketch(trace)),
          ),
        ),
      ),
    );
  }
}

class _ResetSketch extends CustomPainter {
  const _ResetSketch(this.trace);
  final bool trace;

  @override
  void paint(Canvas canvas, Size size) {
    final hand = Hand.of(trace ? 'trace' : 'blank');
    final ink = Paint()
      ..color = NotebookPalette.ink
      ..strokeWidth = 1.65
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.translate(22, 22);
    canvas.rotate(trace ? 0.06 : -0.07);
    const page = Rect.fromLTRB(-14, -16, 11, 14);
    canvas.drawRect(
      page.shift(const Offset(2, 2)),
      Paint()..color = trace ? NotebookPalette.blue : NotebookPalette.pink,
    );
    canvas.drawRect(page, Paint()..color = NotebookPalette.paper);
    canvas.drawPath(hand.box(page, wobble: 0.65), ink);

    // A dotted tracing path gives the hint without exposing any letter.
    if (trace) {
      final curve = Path()
        ..moveTo(-10, 6)
        ..cubicTo(-9, -7, 7, -16, 5, -7)
        ..cubicTo(3, 0, -10, -1, -3, 5)
        ..quadraticBezierTo(-1, 7, 5, 1);
      final path = curve.computeMetrics().first;
      final graphite = Paint()..color = NotebookPalette.pencil;
      for (double d = 0; d < path.length; d += 3.6) {
        canvas.drawCircle(path.getTangentForOffset(d)!.position, 1.1, graphite);
      }
    }

    canvas.translate(10, 10);
    canvas.rotate(-0.83);
    const rubber = Rect.fromLTRB(-8, -5, 9, 5);
    canvas.drawRRect(RRect.fromRectAndRadius(rubber, const Radius.circular(2)), Paint()..color = NotebookPalette.paper);
    canvas.drawRect(
      const Rect.fromLTRB(-1, -5, 9, 5),
      Paint()..color = trace ? NotebookPalette.blue : NotebookPalette.pink,
    );
    final edges = hand.box(rubber, wobble: 0.45);
    hand.line(edges, const Offset(-1, -5), const Offset(-1, 5), wobble: 0.3);
    canvas.drawPath(edges, ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ResetSketch oldDelegate) => trace != oldDelegate.trace;
}
