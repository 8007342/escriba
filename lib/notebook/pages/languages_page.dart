import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'pages.dart';
import 'practice_page.dart' show FitLine;

/// The table "I understand | Language | I'm learning", and the interests
/// list. The table's header stays in view while its rows scroll.
class LanguagesPage extends StatelessWidget {
  const LanguagesPage({super.key, required this.vm, required this.side});

  final LanguagesViewModel vm;
  final PageSide side;

  @override
  Widget build(BuildContext context) {
    return Listen(
      listenable: vm,
      builder: (context) => switch (side) {
        PageSide.left => _LanguageTable(vm: vm),
        PageSide.right => RuledPage(children: [const BlankLine(lines: 2), ..._interests()]),
        PageSide.single => _LanguageTable(vm: vm, below: [const BlankLine(), ..._interests()]),
      },
    );
  }

  List<Widget> _interests() => [
    const Heading('I like to read about:', highlight: NotebookPalette.blue),
    PageRow(
      child: ScribbleButton(key: const Key('mix-all-topics'), label: 'all topics', onPressed: vm.selectAllTopics),
    ),
    for (final o in vm.interests.where((i) => !i.hobby)) _interest(o),
    const BlankLine(),
    const Heading('Hobbies', highlight: NotebookPalette.lime),
    for (final o in vm.interests.where((i) => i.hobby)) _interest(o),
    const PencilLine('words and texts come from the topics you tick'),
    if (vm.topicsNote case final note?) PencilLine(note),
  ];

  Widget _interest(InterestOption o) => CheckLine(
    key: Key('interest-${o.id}'),
    boxKey: Key('interest-box-${o.id}'),
    label: o.label,
    value: o.selected,
    onChanged: (v) => vm.setInterest(o.id, v),
  );
}

const _understand = 'I understand', _learning = "I'm learning";

/// Column widths and row heights of the table on a page row of a given width.
class _Columns {
  factory _Columns(double width, RuleMetrics m, TextStyle header, TextDirection direction) {
    double measure(String s) => FitLine.widthOf(s, header, direction) + 6;
    final wanted = math.max(measure(_understand), measure(_learning));
    // The name column comes first: it never gets less than [_minName].
    final most = math.max(_minTick, math.min(width * 0.3, (width - _minName) / 2));
    final tick = wanted.clamp(_minTick, most).toDouble();
    final name = width - 2 * tick;
    final stacked = name < _bothNames;
    return _Columns._(
      tick: tick,
      name: name,
      headerLines: wanted > most ? 2 : 1,
      stacked: stacked,
      rowLines: math.max(stacked ? 2 : 1, (_minTarget / m.lineSpacing).ceil()),
    );
  }

  const _Columns._({
    required this.tick,
    required this.name,
    required this.headerLines,
    required this.stacked,
    required this.rowLines,
  });

  static const _minTick = 48.0, _minName = 120.0, _minTarget = 44.0;

  /// Room for a language's two names side by side.
  static const _bothNames = 260.0;

  /// Width of the narrowest table that keeps both minimums.
  static const narrowest = _minName + 2 * _minTick;

  /// Kept free between a tick's touch area and the name.
  static const gap = 8.0;

  final double tick;
  final double name;
  final int headerLines;

  /// The second name goes under the first.
  final bool stacked;
  final int rowLines;
}

class _LanguageTable extends StatelessWidget {
  const _LanguageTable({required this.vm, this.below = const []});

  final LanguagesViewModel vm;

  /// More rows of the page, scrolling with the table's.
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final header = HandStyles.title(m).copyWith(fontSize: m.lineSpacing * 0.72);
    final rows = vm.rows;
    // Like a [PageRow]; a narrow page gives its side gaps to the columns.
    Widget table(Widget Function(_Columns c) build) => FullWidth(
      child: LayoutBuilder(
        builder: (context, page) {
          final start = m.marginX - 2 + m.lineSpacing * 0.35, end = m.lineSpacing * 0.5;
          final narrow = page.maxWidth - start - end < _Columns.narrowest;
          return Padding(
            padding: EdgeInsets.only(left: narrow ? m.marginX + 1 : start, right: narrow ? 0 : end),
            child: LayoutBuilder(
              builder: (context, c) => build(_Columns(c.maxWidth, m, header, Directionality.of(context))),
            ),
          );
        },
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RuledSheet(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [const PageTitle('Languages'), table((c) => _header(m, c, header))],
          ),
        ),
        Expanded(
          child: RuledPage(
            children: [
              for (final r in rows.where((r) => !r.beta)) table((c) => _row(m, c, r)),
              if (rows.any((r) => r.beta)) ...[
                const BlankLine(),
                const Heading('Beta', key: Key('beta-heading'), highlight: NotebookPalette.orange),
                const PageRow(
                  child: HandText(
                    'New and not checked by a native writer yet: some letters or words may be wrong.',
                    key: Key('beta-warning'),
                    color: NotebookPalette.redPen,
                  ),
                ),
                for (final r in rows.where((r) => r.beta)) table((c) => _row(m, c, r)),
              ],
              const PencilLine('untick to pause a language: your progress is kept'),
              if (rows.any((r) => r.note != null))
                PencilLine('grey box: ${rows.firstWhere((r) => r.note != null).note}', key: const Key('understand-note')),
              if (rows.where((r) => r.understood).length == 1)
                const PencilLine('keep at least one language you understand', key: Key('keep-one-note')),
              PageRow(
                child: ScribbleButton(
                  key: const Key('learn-all-languages'),
                  label: 'learn all',
                  onPressed: vm.learnAllLanguages,
                ),
              ),
              ...below,
            ],
          ),
        ),
      ],
    );
  }

  Widget _header(RuleMetrics m, _Columns c, TextStyle style) {
    // On two lines each word has its own, both headers at one size.
    final wrap = c.headerLines > 1;
    if (wrap) {
      final longest = _understand.split(' ').last;
      final fit = (c.tick - 4) / FitLine.widthOf(longest, style, TextDirection.ltr);
      style = style.copyWith(fontSize: style.fontSize! * math.min(1, fit));
    }
    Widget cell(String s, double width, [Color? color]) {
      final text = Text(
        wrap ? s.replaceFirst(' ', '\n') : s,
        textAlign: TextAlign.center,
        maxLines: c.headerLines,
        style: style.copyWith(height: wrap ? m.lineSpacing * 0.8 / style.fontSize! : null),
      );
      return SizedBox(
        width: width,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: color == null ? text : Highlighter(color: color, seed: s, child: text),
          ),
        ),
      );
    }

    return Container(
      key: const Key('language-table-header'),
      height: c.headerLines * m.lineSpacing,
      foregroundDecoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: NotebookPalette.ink, width: 1.4)),
      ),
      child: Row(
        children: [
          cell(_understand, c.tick, NotebookPalette.yellow),
          cell('Language', c.name),
          cell(_learning, c.tick, NotebookPalette.pink),
        ],
      ),
    );
  }

  Widget _row(RuleMetrics m, _Columns c, LanguageRow r) {
    final height = c.rowLines * m.lineSpacing;
    Widget tick(Key key, bool left, String label, bool value, bool enabled, ValueChanged<bool> onChanged) => Padding(
      // The free gap is on the name's side; the target takes the rest.
      padding: EdgeInsets.only(right: left ? _gapIn(c) : 0, left: left ? 0 : _gapIn(c)),
      child: InkCheckbox(
        key: key,
        value: value,
        enabled: enabled,
        onChanged: onChanged,
        seed: '$label ${r.tag}',
        semanticLabel: '$label ${r.name}${enabled || r.note == null ? '' : ' (${r.note})'}',
        target: Size(c.tick - _gapIn(c), height),
      ),
    );
    return Container(
      key: Key('language-row-${r.tag}'),
      height: height,
      foregroundDecoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: NotebookPalette.pencil.withValues(alpha: 0.35))),
      ),
      child: Row(
        children: [
          tick(Key('understand-box-${r.tag}'), true, _understand, r.understood, r.canUnderstand,
              (v) => vm.setUnderstood(r.tag, v)),
          Container(
            key: Key('language-name-${r.tag}'),
            width: c.name,
            height: height,
            foregroundDecoration: BoxDecoration(
              border: Border.symmetric(vertical: BorderSide(color: NotebookPalette.pencil.withValues(alpha: 0.35))),
            ),
            padding: EdgeInsets.symmetric(horizontal: math.max(4, _Columns.gap - (c.tick - _target(c)))),
            child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: _names(m, c, r))),
          ),
          tick(Key('learn-box-${r.tag}'), false, _learning, r.learning, true, (v) => vm.setLearning(r.tag, v)),
        ],
      ),
    );
  }

  /// A 48 px column gives 44 px to the finger; the name keeps the rest away.
  static double _target(_Columns c) => math.max(_Columns._minTarget, c.tick - _Columns.gap);
  static double _gapIn(_Columns c) => c.tick - _target(c);

  Widget _names(RuleMetrics m, _Columns c, LanguageRow r) {
    final own = Text(
      r.ownName,
      textDirection: r.direction,
      style: HandStyles.body(m).merge(HandStyles.script(r.scriptCode, m.bodySize * 1.05)),
    );
    if (r.name.toLowerCase() == r.ownName.toLowerCase()) return own;
    final name = Text(r.name, style: HandStyles.small(m));
    return c.stacked
        ? Column(mainAxisSize: MainAxisSize.min, children: [own, name])
        : Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.ltr,
            children: [own, SizedBox(width: m.lineSpacing * 0.4), name],
          );
  }
}
