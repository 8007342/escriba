import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../ink/ink_surface.dart' show GuideKind;
import '../../ink/model.dart' show InkSample;
import '../../ink/writing_canvas.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'pages.dart';
import 'run_pages.dart' show BackToCard;

/// The learner's pen (the "calligraphy" sticky note): hand, pressure, tilt,
/// tip and ink, and a piece of the page to try them on.
class PenPage extends StatefulWidget {
  const PenPage({super.key, required this.vm, required this.side, this.onLeaf});

  final PracticeViewModel vm;
  final PageSide side;
  final ValueChanged<PracticeLeaf>? onLeaf;

  @override
  State<PenPage> createState() => _PenPageState();
}

class _PenPageState extends State<PenPage> {
  final InkController _ink = InkController();

  @override
  void dispose() {
    _ink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listen(
    listenable: widget.vm,
    builder: (context) {
      final vm = widget.vm;
      final m = RulesScope.of(context);
      final pen = vm.quickSettings.pen;
      final choices = <Widget>[
        ChoiceRow<bool>(
          label: 'hand:',
          values: const [false, true],
          selected: pen.leftHanded,
          textOf: (left) => left ? 'left' : 'right',
          keyPrefix: 'pen-hand',
          onSelected: (v) => vm.setPen(pen.copyWith(leftHanded: v)),
        ),
        ChoiceRow<PenTip>(
          label: 'tip:',
          values: PenTip.values,
          selected: pen.tip,
          textOf: (v) => v.label,
          keyPrefix: 'pen-tip',
          onSelected: (v) => vm.setPen(pen.copyWith(tip: v)),
        ),
        ChoiceRow<TipSize>(
          label: 'size:',
          values: TipSize.values,
          selected: pen.size,
          textOf: (v) => v.label,
          keyPrefix: 'pen-size',
          onSelected: (v) => vm.setPen(pen.copyWith(size: v)),
        ),
        CheckLine(
          key: const Key('pen-pressure'),
          boxKey: const Key('pen-pressure-box'),
          label: 'feel how hard I press',
          value: pen.pressure,
          onChanged: (v) => vm.setPen(pen.copyWith(pressure: v)),
        ),
        CheckLine(
          key: const Key('pen-tilt'),
          boxKey: const Key('pen-tilt-box'),
          label: 'feel how the pen leans',
          value: pen.tilt,
          onChanged: (v) => vm.setPen(pen.copyWith(tilt: v)),
        ),
        const Heading('Ink', highlight: NotebookPalette.blue),
        ChoiceRow<InkColor>(
          label: 'colour:',
          values: InkColor.values,
          selected: pen.color,
          textOf: (v) => v.label,
          childOf: (v) => InkDab(pen.copyWith(color: v, shimmer: Shimmer.none)),
          keyPrefix: 'pen-ink',
          onSelected: (v) => vm.setPen(pen.copyWith(color: v)),
        ),
        ChoiceRow<Shimmer>(
          label: 'a drop of:',
          values: Shimmer.values,
          selected: pen.shimmer,
          textOf: (v) => v.label,
          keyPrefix: 'pen-shimmer',
          onSelected: (v) => vm.setPen(pen.copyWith(shimmer: v)),
        ),
      ];
      // Held as for the card that is open, and as wide as there.
      final target = vm.card?.target;
      final brush = pen.brushOn(
        unit: vm.inkFor(PracticeSlot.target).frame?.unit ?? 96,
        nibWidth: target?.nibWidth ?? 0.075,
        nibAngle: target?.nibAngle ?? -0.61,
      );
      // Under the title (or two blank lines) and the line that names it: the
      // rules stop around the paper to try the pen on.
      List<RuleClearing> clearing(double width, int lines) {
        final r = Rect.fromLTRB(m.marginX - 2 + m.lineSpacing * 0.35, 3 * m.lineSpacing, width - m.lineSpacing * 0.5, (3 + lines) * m.lineSpacing);
        return [RuleClearing(r.inflate(r.height * 0.1))];
      }

      List<Widget> tryIt(int lines) => [
        PencilLine(
          target == null ? 'try it here' : 'try it here, held as for ${target.scriptName}',
          maxLines: 1,
        ),
        PageRow(
          child: SizedBox(
            key: const Key('pen-try'),
            height: lines * m.lineSpacing,
            child: WritingCanvas(
              controller: _ink,
              brush: brush,
              guide: GuideKind.none,
              semanticsIdentifier: 'pen-try',
            ),
          ),
        ),
        PageRow(
          child: SizedBox(
            height: m.lineSpacing,
            child: Align(
              alignment: pen.leftHanded ? Alignment.centerRight : Alignment.centerLeft,
              child: ScribbleButton(
                key: const Key('pen-try-clear'),
                small: true,
                label: 'clean paper',
                arrow: false,
                color: NotebookPalette.pencil,
                onPressed: _ink.clear,
              ),
            ),
          ),
        ),
      ];
      final back = BackToCard(onLeaf: widget.onLeaf);
      const title = PageTitle('Calligraphy', margin: MarginNote('pen'));
      return switch (widget.side) {
        PageSide.left => RuledPage(key: const Key('pen-page'), children: [title, ...choices]),
        PageSide.right => LayoutBuilder(
          builder: (context, c) {
            final lines = ((c.maxHeight / m.lineSpacing).floor() - 7).clamp(4, 14);
            return RuledPage(
              clearings: clearing(c.maxWidth, lines),
              children: [const BlankLine(lines: 2), ...tryIt(lines), back],
            );
          },
        ),
        PageSide.single => LayoutBuilder(
          builder: (context, c) => RuledPage(
            key: const Key('pen-page'),
            clearings: clearing(c.maxWidth, 4),
            children: [title, ...tryIt(4), ...choices, back],
          ),
        ),
      };
    },
  );
}

/// A short wave of ink, written with [pen].
class InkDab extends StatelessWidget {
  const InkDab(this.pen, {super.key});

  final PenSettings pen;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return SizedBox(
      width: m.lineSpacing * 1.1,
      height: m.lineSpacing * 0.7,
      child: CustomPaint(painter: _DabPainter(pen)),
    );
  }
}

class _DabPainter extends CustomPainter {
  const _DabPainter(this.pen);

  final PenSettings pen;

  @override
  void paint(Canvas canvas, Size size) {
    const n = 24;
    final wave = [
      for (var i = 0; i <= n; i++)
        InkSample(
          x: size.width * (0.14 + 0.72 * i / n),
          y: size.height * (0.5 - 0.26 * math.sin(i / n * math.pi * 2)),
          tMicros: i * 12000,
          pressure: 0.6,
        ),
    ];
    pen.brushOn(unit: size.height * 3.4, nibWidth: 0.075, nibAngle: -0.61).paintStroke(canvas, wave);
  }

  @override
  bool shouldRepaint(_DabPainter old) => old.pen != pen;
}
