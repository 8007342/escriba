import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';

const _names = {
  'baseline': 'on the line',
  'size': 'size',
  'aspect': 'proportions',
  'slant': 'slant',
  'fluency': 'flow',
  'smoothness': 'smooth line',
  'width': 'thick and thin',
  'match': 'shape',
  'order': 'stroke order',
};

/// "My hand, at its best", from [ProgressViewModel.bestQualities]: a
/// thermometer lying on the rule for each quality. No numbers.
List<Widget> thermometer(BuildContext context, ProgressViewModel vm) {
  final rows = vm.bestQualities;
  if (rows.isEmpty) return const [];
  final m = RulesScope.of(context);
  return [
    const Heading('my hand, at its best', highlight: NotebookPalette.lime),
    for (final q in rows)
      PageRow(
        key: Key('thermometer-${q.feature}'),
        child: OnRules(
          child: LayoutBuilder(
            builder: (context, box) => Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Text(
                    _names[q.feature] ?? q.feature,
                    style: HandStyles.body(m),
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                  ),
                ),
                if (q.value case final v?)
                  CustomPaint(
                    size: Size((box.maxWidth * 0.38).clamp(60.0, 220.0), m.lineSpacing * 0.5),
                    painter: ThermometerPainter(v.clamp(0.0, 1.0), _names[q.feature] ?? q.feature),
                  )
                else
                  Text(box.maxWidth < 300 ? 'not measured' : 'not measured with this pen', style: HandStyles.small(m)),
              ],
            ),
          ),
        ),
      ),
    const BlankLine(),
  ];
}

/// A thermometer on its side, the bulb at the left, drawn by hand and filled
/// with ink up to [value].
class ThermometerPainter extends CustomPainter {
  const ThermometerPainter(this.value, this.label);

  final double value;
  final String label;

  static const _bulb = 8.0, _tube = 7.0;

  @override
  void paint(Canvas canvas, Size size) {
    final hand = Hand.of(label);
    final y = size.height - _bulb - 1;
    final start = _bulb * 2 - 2, end = size.width - 2;
    double at(double v) => start + (end - start - _tube / 2) * v;
    final glass = penPaint(NotebookPalette.ink.withValues(alpha: 0.75), width: 1.2);

    final ink = Paint()..color = NotebookPalette.ink;
    canvas.drawCircle(Offset(_bulb, y), _bulb - 2.2, ink);
    final top = Path()
      ..moveTo(_bulb, y - 1.9 + hand.j(0.3))
      ..quadraticBezierTo(at(value * 0.5), y - 1.9 + hand.j(0.7), at(value), y - 1.7)
      ..quadraticBezierTo(at(value) + 2.4, y, at(value), y + 1.7)
      ..quadraticBezierTo(at(value * 0.5), y + 1.9 + hand.j(0.7), _bulb, y + 1.9)
      ..close();
    canvas.drawPath(top, ink);

    // The glass, in one go: over the tube, round its end and the bulb.
    final outline = Path()
      ..moveTo(start - 1.5, y - _tube / 2)
      ..quadraticBezierTo(at(0.5), y - _tube / 2 + hand.j(1), end - 3, y - _tube / 2 + hand.j(0.5))
      ..quadraticBezierTo(end + 2, y, end - 3, y + _tube / 2 + hand.j(0.5))
      ..quadraticBezierTo(at(0.5), y + _tube / 2 + hand.j(1), start - 1.5, y + _tube / 2)
      ..arcToPoint(Offset(start - 1, y - _tube / 2 - 0.4), radius: const Radius.circular(_bulb - 0.5), largeArc: true);
    canvas.drawPath(outline, glass);
    for (final tick in const [0.5, 0.75, 0.9]) {
      final x = at(tick) + hand.j(0.5);
      canvas.drawLine(Offset(x, y - _tube / 2 - 4), Offset(x + hand.j(0.6), y - _tube / 2 - 0.5), glass);
    }
  }

  @override
  bool shouldRepaint(ThermometerPainter old) => old.value != value || old.label != label;
}
