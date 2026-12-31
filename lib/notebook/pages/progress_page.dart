import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'pages.dart';
import 'progress/thermometer.dart';

/// Hand-drawn bars and tally marks per script, and the tier map as a
/// checklist (locked tiers in pencil grey).
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, required this.vm, required this.side});

  final ProgressViewModel vm;
  final PageSide side;

  @override
  Widget build(BuildContext context) {
    return Listen(
      listenable: vm,
      builder: (context) {
        final m = RulesScope.of(context);
        final left = <Widget>[
          const PageTitle('Progress'),
          PageRow(
            child: OnRules(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('practice days  ', style: HandStyles.body(m)),
                  Flexible(child: TallyMarks(count: vm.sessions)),
                ],
              ),
            ),
          ),
          const BlankLine(),
          for (final s in vm.scripts) ..._script(context, s),
        ];
        final right = <Widget>[
          ...thermometer(context, vm),
          ..._fluency(context, vm.fluency),
          Heading('${vm.tierScriptName}: the road ahead', highlight: NotebookPalette.lime),
          for (final t in vm.tiers)
            CheckLine(
              key: Key('tier-${t.number}'),
              label: '${t.number}. ${t.name}',
              value: t.done,
              enabled: t.unlocked,
              detail: t.unlocked ? null : (t.hint == null ? 'locked' : 'locked: ${t.hint}'),
              onChanged: null,
            ),
        ];
        return switch (side) {
          PageSide.left => RuledPage(children: left),
          PageSide.right => RuledPage(children: [const BlankLine(lines: 2), ...right]),
          PageSide.single => RuledPage(children: [...left, const BlankLine(), ...right]),
        };
      },
    );
  }

  /// Accuracy and speed as two separate bars, fluency as the headline
  /// (practice-session spec, "Proficiency display").
  List<Widget> _fluency(BuildContext context, FluencyView? f) {
    if (f == null) return const [];
    final m = RulesScope.of(context);
    String pct(double v) => '${(v * 100).round()}%';
    Widget bar(String label, double? v, Color color, Key key) => PageRow(
      key: key,
      child: OnRules(
        child: LayoutBuilder(
          builder: (context, box) => Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  '$label  ${v == null ? '—' : pct(v)}',
                  style: HandStyles.body(m),
                  maxLines: 1,
                  overflow: TextOverflow.fade,
                  softWrap: false,
                ),
              ),
              HandBar(fraction: v ?? 0, width: (box.maxWidth * 0.38).clamp(60.0, 220.0), color: color, seed: label),
            ],
          ),
        ),
      ),
    );
    return [
      Heading('${vm.tierScriptName}: fluency ${pct(f.proficiency)}', highlight: NotebookPalette.yellow),
      bar('accuracy', f.accuracy, NotebookPalette.lime, const Key('fluency-accuracy')),
      bar('speed', f.speed, NotebookPalette.blue, const Key('fluency-speed')),
      PencilLine(
        '${f.lettersPerMinute.toStringAsFixed(f.lettersPerMinute < 10 ? 1 : 0)} correct letters/min'
        ' · ${pct(f.relative)} of my pace${f.speedCounts ? '' : ' (accuracy first: speed counts from 85%)'}',
        key: const Key('fluency-rate'),
      ),
      const BlankLine(),
    ];
  }

  List<Widget> _script(BuildContext context, ScriptProgressView s) {
    final m = RulesScope.of(context);
    int c(MasteryState st) => s.counts[st] ?? 0;
    final seen =
        c(MasteryState.learning) + c(MasteryState.acquired) + c(MasteryState.mastered) + c(MasteryState.fluent);
    final strong = c(MasteryState.mastered) + c(MasteryState.fluent);
    return [
      PageRow(
        child: OnRules(
          child: LayoutBuilder(
            builder: (context, box) {
              final barW = (box.maxWidth * 0.38).clamp(60.0, 220.0);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      s.name,
                      style: HandStyles.body(m),
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                    ),
                  ),
                  Stack(
                    children: [
                      HandBar(
                        fraction: seen / s.total,
                        width: barW,
                        color: NotebookPalette.yellow,
                        seed: '${s.name}-seen',
                      ),
                      HandBar(
                        fraction: strong / s.total,
                        width: barW,
                        color: NotebookPalette.lime,
                        seed: '${s.name}-strong',
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
      PencilLine('$seen seen · $strong mastered / ${s.total}'),
    ];
  }
}
