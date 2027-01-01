import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../notebook_ui/notebook_ui.dart';
import '../../../scribbles/model.dart' show ScribbleTask;
import '../../../scribbles/scribble_controller.dart';
import '../common.dart';
import '../pages.dart' show Listen;
import 'quick_rows.dart' show SettingRow, touchRules;

/// The setting "Scribbles from" (`r2-scribbles` D8): the least a scribble asks
/// for, as four drawings with their names, and in plain words what the one in
/// force means.
class ScribblesFromRow extends StatelessWidget implements RuledRow, SettingRow {
  const ScribblesFromRow(this.c, {super.key, this.compact = false});

  final ScribbleController c;

  /// Where the topics need the room: only the drawings, after what they mean.
  final bool compact;

  static String nameOf(ScribbleTask t) => switch (t) {
    ScribbleTask.letter => 'crumb',
    ScribbleTask.word => 'bite',
    ScribbleTask.words => 'mouthful',
    ScribbleTask.sentence => 'feast',
  };

  static String meaningOf(ScribbleTask t) => switch (t) {
    ScribbleTask.letter => 'one letter and up',
    ScribbleTask.word => 'one word and up',
    ScribbleTask.words => 'several words and up',
    ScribbleTask.sentence => 'small sentences',
  };

  /// In few words, before the drawings where there is little room.
  static String shortOf(ScribbleTask t) => switch (t) {
    ScribbleTask.letter => 'from letters:',
    ScribbleTask.word => 'from words:',
    ScribbleTask.words => 'from phrases:',
    ScribbleTask.sentence => 'sentences:',
  };

  /// At least a fingertip for the drawings, and a rule for the words.
  static int rules(RuleMetrics m, {required bool compact}) => compact ? touchRules(m) : 1 + math.max(2, touchRules(m));

  @override
  int rulesOn(RuleMetrics m, double width, {required bool bold}) => rules(m, compact: compact);

  @override
  Widget build(BuildContext context) => Listen(
    listenable: c,
    builder: (context) => PageRow(child: _row(RulesScope.of(context))),
  );

  Widget _row(RuleMetrics m) {
    final l = m.lineSpacing, now = c.from;
    return SizedBox(
      height: rules(m, compact: compact) * l,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!compact)
            SizedBox(
              height: l,
              child: FitLine('scribbles from: ${meaningOf(now)}', style: HandStyles.small(m)),
            ),
          Expanded(
            child: Row(
              children: [
                if (compact)
                  SizedBox(
                    width: l * 2.6,
                    height: rules(m, compact: true) * l,
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: SizedBox(height: l, child: FitLine(shortOf(now), style: HandStyles.small(m))),
                      ),
                    ),
                  ),
                for (final t in ScribbleTask.values)
                  Expanded(
                    child: Semantics(
                      identifier: 'quick-scribbles-from-${nameOf(t)}',
                      button: true,
                      selected: t == now,
                      label: 'scribbles from ${meaningOf(t)}',
                      excludeSemantics: true,
                      onTap: () => c.from = t,
                      child: GestureDetector(
                        key: Key('quick-scribbles-from-${nameOf(t)}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => c.from = t,
                        child: CustomPaint(
                          painter: _StepPainter(t, selected: t == now, named: !compact),
                          child: compact ? const SizedBox.expand() : Align(
                            alignment: Alignment.bottomCenter,
                            child: Padding(
                              padding: EdgeInsets.only(bottom: l * 0.06),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(nameOf(t), maxLines: 1, style: HandStyles.small(m, color: t == now ? NotebookPalette.ink : NotebookPalette.pencil)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Crumbs, a bitten biscuit, a full spoon, a cake: in ballpoint, the one in
/// force circled.
class _StepPainter extends CustomPainter {
  const _StepPainter(this.step, {required this.selected, required this.named});

  /// With its name below the drawing.
  final bool named;

  final ScribbleTask step;
  final bool selected;

  @override
  void paint(Canvas canvas, Size size) {
    final side = named ? math.min(size.height * 0.62, size.width * 0.6) : math.min(math.min(size.height * 0.72, 38.0), size.width * 0.68);
    final hand = Hand.of('step-${step.name}');
    final colour = selected ? NotebookPalette.ink : NotebookPalette.pencil;
    canvas
      ..save()
      ..translate(size.width / 2 - side / 2, named ? size.height * 0.03 : (size.height - side) / 2)
      ..scale(side / 32);
    final pen = penPaint(colour, width: 1.7);
    final fine = penPaint(colour, width: 1.2);
    void line(double x, double y, double x2, double y2, [Paint? p]) {
      final path = Path();
      hand.line(path, Offset(x, y), Offset(x2, y2), wobble: 0.5, overshoot: 0.4);
      canvas.drawPath(path, p ?? pen);
    }

    switch (step) {
      case ScribbleTask.letter:
        for (final (x, y, r) in const [(10.0, 19.0, 3.2), (18.0, 22.5, 2.2), (22.0, 14.5, 2.8), (14.5, 11.0, 1.7), (26.0, 21.0, 1.4)]) {
          final p = Path();
          for (var i = 0; i < 6; i++) {
            final a = i * math.pi / 3 + 0.4, q = Offset(x, y) + Offset(math.cos(a), math.sin(a)) * (r + hand.j(0.5));
            i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
          }
          canvas.drawPath(p..close(), pen);
        }
      case ScribbleTask.word:
        // A round biscuit with a bite out of its corner.
        final p = Path()
          ..moveTo(18, 4.5)
          ..cubicTo(8, 3, 3.5, 10, 4, 17)
          ..cubicTo(4.5, 25, 11, 29, 17, 28.5)
          ..cubicTo(24, 28, 28.5, 22.5, 28, 15.5)
          ..quadraticBezierTo(24, 17.5, 23.3, 13.6)
          ..quadraticBezierTo(18.6, 13.8, 19.6, 9.4)
          ..quadraticBezierTo(16.4, 8, 18, 4.5);
        canvas.drawPath(p, pen);
        for (final o in const [Offset(11, 12), Offset(10, 20), Offset(17, 19), Offset(16.5, 24.6), Offset(23, 21.6)]) {
          canvas.drawCircle(o + hand.jo(0.4), 1.2, Paint()..color = colour);
        }
      case ScribbleTask.words:
        // A spoon with a heap on it.
        canvas
          ..drawPath(
            Path()
              ..moveTo(2.5, 17)
              ..cubicTo(4, 27, 17.5, 27, 19.5, 17.5)
              ..close(),
            pen,
          )
          ..drawPath(
            Path()
              ..moveTo(4, 16.6)
              ..cubicTo(4, 11.5, 7, 11.5, 8, 12.2)
              ..cubicTo(8, 7, 14.5, 7, 14.6, 12)
              ..cubicTo(17.5, 11.5, 18.5, 14, 18, 16.8),
            pen,
          );
        line(19.4, 18.6, 30, 12.8);
        line(9, 5.4, 9.8, 2.6, fine);
        line(14, 5.2, 15.4, 2.6, fine);
      case ScribbleTask.sentence:
        // A cake on two floors with a candle.
        line(3, 28.5, 29, 28.2);
        canvas
          ..drawPath(Path()..addRRect(RRect.fromLTRBR(5, 19, 27, 28, const Radius.circular(1.5))), pen)
          ..drawPath(Path()..addRRect(RRect.fromLTRBR(9.5, 11.5, 22.5, 19, const Radius.circular(1.5))), pen)
          ..drawPath(
            Path()
              ..moveTo(5, 21.5)
              ..quadraticBezierTo(8.6, 26, 12.3, 21.8)
              ..quadraticBezierTo(16, 26, 19.7, 21.8)
              ..quadraticBezierTo(23.4, 26, 27, 21.5),
            fine,
          )
          ..drawPath(
            Path()
              ..moveTo(16, 7)
              ..cubicTo(13.8, 5, 15.8, 3.4, 16.2, 1.6)
              ..cubicTo(17.4, 3.4, 18.2, 5, 16, 7),
            fine,
          );
        line(16, 11, 16, 7.4);
    }
    canvas.restore();
    if (!selected) return;
    final r = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: math.min(size.width, 2 * side),
      height: named ? size.height : math.min(size.height, side * 1.6),
    );
    canvas.drawPath(Hand.of('from-${step.name}').loop(r.deflate(named ? 6 : 3)), penPaint(NotebookPalette.ink, width: 1.6));
  }

  @override
  bool shouldRepaint(_StepPainter old) => old.step != step || old.selected != selected;
}
