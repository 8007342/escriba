import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'pages.dart';

/// The practice run's first page (the "start" sticky note): what this run
/// practises, where the learner started in each script, the round length
/// and the checking pace, and "start over" (cross it out, then tick "yes,
/// really"; no dialog).
class RunStartPage extends StatefulWidget {
  const RunStartPage({super.key, required this.vm, required this.side, this.onLeaf});

  final PracticeViewModel vm;
  final PageSide side;
  final ValueChanged<PracticeLeaf>? onLeaf;

  @override
  State<RunStartPage> createState() => _RunStartPageState();
}

String _selfReportLabel(SelfReport? r) => switch (r) {
  SelfReport.never => 'never written it',
  SelfReport.little => 'a little',
  SelfReport.fluent => 'I can write it',
  null => 'nothing circled',
};

String _paceLabel(CheckPaceOption p) => switch (p) {
  CheckPaceOption.quick => 'quick',
  CheckPaceOption.normal => 'normal',
  CheckPaceOption.patient => 'patient',
};

class _RunStartPageState extends State<RunStartPage> {
  bool _crossed = false;

  void _confirm(bool yes) {
    if (!yes || !_crossed) return;
    widget.vm.restartRun();
    setState(() => _crossed = false);
    widget.onLeaf?.call(PracticeLeaf.now);
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    return Listen(
      listenable: vm,
      builder: (context) {
        final m = RulesScope.of(context);
        final run = vm.runSettings;
        final names = run.scripts.map((s) => s.name).join(' · ');
        final left = <Widget>[
          const PageTitle('Practice', margin: MarginNote('start')),
          const Heading('This run', highlight: NotebookPalette.lime),
          PageRow(
            child: HandText(
              run.pinnedName != null ? 'only ${run.pinnedName}' : 'in turn: ${names.isEmpty ? 'no script yet' : names}',
              key: const Key('run-scripts'),
            ),
          ),
          PageRow(
            child: HandText(
              'rounds of ${run.roundCards} cards · round ${run.round}, ${run.cards} so far',
              key: const Key('run-rounds'),
            ),
          ),
          PageRow(
            child: HandText(
              run.autoCheck ? 'checked when it looks finished, ${_paceLabel(run.checkPace)} wait' : 'checked when I tick "check"',
              key: const Key('run-check'),
            ),
          ),
          const PencilLine('(the checking pace is on the Settings page)'),
          const Heading('Where you started', highlight: NotebookPalette.yellow),
          for (final s in run.scripts)
            _NoteRow(
              key: Key('run-start-${s.id}'),
              label: s.name,
              note: '${_selfReportLabel(s.selfReport)} · ${s.placement}',
            ),
        ];
        final right = <Widget>[
          const Heading('Start over', highlight: NotebookPalette.pink),
          PageRow(
            margin: const MarginNote('careful!'),
            child: OnRules(
              child: CrossOutItem(
                key: const Key('run-start-over'),
                crossedOut: _crossed,
                tapToggles: false,
                color: NotebookPalette.redPen,
                seed: 'start-over',
                semanticLabel: 'Start this run over (cross it out to start)',
                onChanged: (v) => setState(() => _crossed = v),
                child: Text('Start this run over', style: HandStyles.body(m, color: NotebookPalette.redPen)),
              ),
            ),
          ),
          if (_crossed)
            CheckLine(
              key: const Key('run-start-over-confirm'),
              boxKey: const Key('run-start-over-confirm-box'),
              label: 'yes, really: start over',
              value: false,
              onChanged: _confirm,
            )
          else
            const PencilLine('to start over, cross the line above out'),
          const PencilLine('your letters stay learned: only the run and its tally start again'),
          const BlankLine(),
          _BackToCard(onLeaf: widget.onLeaf),
        ];
        return switch (widget.side) {
          PageSide.left => RuledPage(key: const Key('run-start'), children: left),
          PageSide.right => RuledPage(children: [const BlankLine(lines: 2), ...right]),
          PageSide.single => RuledPage(key: const Key('run-start'), children: [...left, const BlankLine(), ...right]),
        };
      },
    );
  }
}

/// The run so far (the "so far" sticky note): cards per script and per
/// kind, with accuracy and pace, and a "more" to circle on each row; the
/// planner weights the next cards toward what is circled.
class RunOverviewPage extends StatelessWidget {
  const RunOverviewPage({super.key, required this.vm, required this.side, this.onLeaf});

  final PracticeViewModel vm;
  final PageSide side;
  final ValueChanged<PracticeLeaf>? onLeaf;

  /// "3 cards · 100% right · 0.8× the time" ([short]: "3 cards · 100% · 0.8×").
  static String stats(RunTallyView t, {bool short = false}) {
    final parts = ['${t.cards} card${t.cards == 1 ? '' : 's'}'];
    final a = t.accuracy;
    if (a != null) parts.add('${(a * 100).round()}%${short ? '' : ' right'}');
    if (t.pace != null) parts.add('${t.pace!.toStringAsFixed(1)}×${short ? '' : ' the time'}');
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    return Listen(
      listenable: vm,
      builder: (context) {
        final o = vm.runOverview;
        final left = <Widget>[
          const PageTitle('Practice', margin: MarginNote('so far')),
          const Heading('This run so far', highlight: NotebookPalette.pink),
          PageRow(child: HandText('round ${o.round} · ${stats(o.total)}', key: const Key('run-total'))),
          const BlankLine(),
          const PencilLine('scripts: circle "more" for more of one'),
          for (final s in o.scripts)
            _TallyRow(
              tally: s,
              moreKey: Key('more-script-${s.scriptId}'),
              onMore: () => vm.moreOfScript(s.scriptId!, !s.more),
            ),
        ];
        final right = <Widget>[
          const Heading('Kinds of cards', highlight: NotebookPalette.blue),
          for (final k in o.kinds)
            _TallyRow(
              tally: k,
              moreKey: Key('more-kind-${k.kind!.jsonName}'),
              onMore: () => vm.moreOfKind(k.kind!, !k.more),
            ),
          const PencilLine('due reviews still come first; new letters wait for the ones you are learning'),
          const BlankLine(),
          _BackToCard(onLeaf: onLeaf),
        ];
        return switch (side) {
          PageSide.left => RuledPage(key: const Key('run-overview'), children: left),
          PageSide.right => RuledPage(children: [const BlankLine(lines: 2), ...right]),
          PageSide.single => RuledPage(key: const Key('run-overview'), children: [...left, const BlankLine(), ...right]),
        };
      },
    );
  }
}

/// One tally row: the label (in its script's font for a script), its
/// numbers in pencil, and a "more" to circle at the end.
class _TallyRow extends StatelessWidget implements RuledRow {
  const _TallyRow({required this.tally, required this.moreKey, required this.onMore});

  final RunTallyView tally;
  final Key moreKey;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    Text label() =>
        Text(tally.label, style: HandStyles.body(m), maxLines: 1, softWrap: false, overflow: TextOverflow.ellipsis);
    Text stats() => Text(
      RunOverviewPage.stats(tally, short: true),
      style: HandStyles.small(m),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.fade,
    );
    final more = Circled(
      key: moreKey,
      seed: 'more-${tally.label}',
      selected: tally.more,
      semanticLabel: 'more ${tally.label}',
      onSelected: onMore,
      child: Text('more', style: HandStyles.small(m, color: NotebookPalette.ink)),
    );
    return PageRow(
      child: LayoutBuilder(
        builder: (context, c) {
          // Narrow pages (phone portrait): the numbers go on the next rule.
          final narrow = c.maxWidth < m.lineSpacing * 11;
          final first = SizedBox(
            height: m.lineSpacing,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: OnRules(
                    child: narrow
                        ? label()
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(child: label()),
                              SizedBox(width: m.lineSpacing * 0.3),
                              Flexible(child: stats()),
                            ],
                          ),
                  ),
                ),
                more,
              ],
            ),
          );
          if (!narrow) return first;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              first,
              SizedBox(
                height: m.lineSpacing,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(start: m.lineSpacing * 0.5),
                  child: OnRules(child: stats()),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A label in pen and a note in pencil after it, wrapping onto the rules.
class _NoteRow extends StatelessWidget implements RuledRow {
  const _NoteRow({super.key, required this.label, required this.note});

  final String label;
  final String note;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final body = HandStyles.body(m);
    return PageRow(
      child: OnRules(
        child: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: label, style: body),
              TextSpan(text: '  $note', style: HandStyles.small(m)),
            ],
          ),
          strutStyle: StrutStyle(
            fontFamily: body.fontFamily,
            fontSize: body.fontSize,
            height: m.lineSpacing / body.fontSize!,
            leading: 0,
            forceStrutHeight: true,
          ),
        ),
      ),
    );
  }
}

/// "back to my card →": the same as the "now" sticky note.
class _BackToCard extends StatelessWidget implements RuledRow {
  const _BackToCard({required this.onLeaf});

  final ValueChanged<PracticeLeaf>? onLeaf;

  @override
  Widget build(BuildContext context) => PageRow(
    child: OnRules(
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        widthFactor: 1,
        child: ScribbleButton(
          key: const Key('run-back-to-card'),
          label: 'back to my card',
          onPressed: onLeaf == null ? null : () => onLeaf!(PracticeLeaf.now),
        ),
      ),
    ),
  );
}
