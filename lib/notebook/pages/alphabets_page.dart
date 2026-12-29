import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'pages.dart';

/// Highlighter colour for each mastery state (unseen: none).
Color? masteryColor(MasteryState s) => switch (s) {
  MasteryState.unseen => null,
  MasteryState.learning => NotebookPalette.pink,
  MasteryState.acquired => NotebookPalette.yellow,
  MasteryState.mastered => NotebookPalette.lime,
  MasteryState.fluent => NotebookPalette.blue,
};

/// Per-script page of practice-grid cells coloured by mastery, the script
/// picker (circle a script), and style samples with doodled thumbs.
class AlphabetsPage extends StatelessWidget {
  const AlphabetsPage({super.key, required this.vm, required this.side, this.onLanguages});

  final VoidCallback? onLanguages;
  final AlphabetsViewModel vm;
  final PageSide side;

  @override
  Widget build(BuildContext context) {
    return Listen(
      listenable: vm,
      builder: (context) {
        if (vm.scripts.isEmpty) return NothingToLearn(title: 'Alphabets', onLanguages: onLanguages);
        final m = RulesScope.of(context);
        final script = vm.scripts.firstWhere((s) => s.id == vm.selectedId, orElse: () => vm.scripts.first);
        final picker = <Widget>[
          const PageTitle('Alphabets'),
          const PencilLine('circle the script to open its page:'),
          PageRow(
            child: Wrap(
              spacing: m.lineSpacing * 0.3,
              children: [
                for (final s in vm.scripts)
                  SizedBox(
                    height: m.lineSpacing,
                    child: Center(
                      widthFactor: 1,
                      child: Circled(
                        key: Key('script-${s.id}'),
                        selected: s.id == vm.selectedId,
                        onSelected: () => vm.select(s.id),
                        seed: s.id,
                        semanticLabel: s.name,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(s.nativeName, style: HandStyles.script(s.scriptCode, m.bodySize * 1.05)),
                            if (s.beta) const BetaMark(),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const BlankLine(),
          const Heading('Key'),
          InlineRow(
            children: [
              for (final st in MasteryState.values.skip(1))
                Center(
                  widthFactor: 1,
                  child: Highlighter(
                    color: masteryColor(st)!,
                    seed: st.name,
                    child: Text(' ${st.name} ', style: HandStyles.body(m)),
                  ),
                ),
            ],
          ),
          const BlankLine(),
          if (vm.hands != null) ..._hands(context, script.name, vm.hands!),
          // Two hands and one model of the first: nothing to choose by thumb.
          if (vm.hands == null || vm.styles.length > 1) ...[
            Heading('${script.name} in other hands', highlight: NotebookPalette.purple),
            const PencilLine('thumbs up the hand you want as your model'),
            for (final st in vm.styles) _styleRow(context, st),
          ],
        ];
        final grid = <Widget>[
          Heading('${script.name}  ${script.nativeName}', highlight: masteryColor(MasteryState.acquired)),
          if (vm.selectedGlyph != null) _detailStrip(context, vm.selectedGlyph!),
          PageRow(
            child: _Grid(
              glyphs: vm.glyphs,
              scriptCode: script.scriptCode,
              direction: script.direction,
              selectedId: vm.selectedGlyph?.id,
              onSelect: vm.inspectGlyph,
            ),
          ),
        ];
        return switch (side) {
          PageSide.left => RuledPage(children: picker),
          PageSide.right => RuledPage(children: [const BlankLine(), ...grid]),
          PageSide.single => RuledPage(children: [...picker.take(3), const BlankLine(), ...grid, ...picker.skip(3)]),
        };
      },
    );
  }

  /// The two ways of writing the script, and how much of the second.
  List<Widget> _hands(BuildContext context, String name, HandsView h) {
    final m = RulesScope.of(context);
    Widget sample(String font) => Text(
      h.sample,
      style: HandStyles.script(h.scriptCode, m.lineSpacing * 0.8).copyWith(fontFamily: font),
    );
    final choices = {
      HandChoice.mostly: 'both, words mostly in ${h.second}',
      HandChoice.some: 'both, words mostly in ${h.first}',
      HandChoice.paused: 'only ${h.first} for now',
    };
    return [
      Heading('$name: ${h.first} and ${h.second}', highlight: NotebookPalette.lime),
      InlineRow(
        children: [
          Text('${h.first} ', style: HandStyles.small(m)),
          sample(h.firstFont),
          Text('   ${h.second} ', style: HandStyles.small(m)),
          sample(h.secondFont),
        ],
      ),
      PencilLine(
        h.choice == HandChoice.paused
            ? '${h.second}: ${h.known} of ${h.total} letters, kept for later'
            : h.open
            ? '${h.second}: ${h.known} of ${h.total} letters'
            : '${h.second} starts after ${h.opensAfter} letters in ${h.first}',
        key: const Key('hands-status'),
        maxLines: 1,
      ),
      for (final e in choices.entries)
        PageRow(
          child: SizedBox(
            height: m.lineSpacing,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Circled(
                key: Key('hands-${e.key.name}'),
                selected: h.choice == e.key,
                onSelected: () => vm.chooseHands(e.key),
                seed: e.key.name,
                semanticLabel: e.value,
                child: Text(e.value, style: HandStyles.small(m)),
              ),
            ),
          ),
        ),
      const BlankLine(),
    ];
  }

  Widget _detailStrip(BuildContext context, GlyphDetailView d) {
    final m = RulesScope.of(context);
    return PageRow(
      key: const Key('alphabet-glyph-detail'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: NotebookPalette.paper,
          border: Border.all(color: NotebookPalette.rule, width: 1.2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(d.glyph, style: HandStyles.script(d.scriptCode, m.lineSpacing * 1.4)),
                SizedBox(width: m.lineSpacing * 0.5),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${d.name}${d.translit.isNotEmpty ? '  “${d.translit}”' : ''}${d.ipa != null && d.ipa!.isNotEmpty ? '  ${d.ipa}' : ''}',
                        style: HandStyles.body(m),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (d.examples.isNotEmpty)
                        Text(
                          d.examples.take(2).join('  ·  '),
                          style: HandStyles.small(m, color: NotebookPalette.pencil),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      if (d.forms.isNotEmpty)
                        Text(
                          d.forms.entries.map((e) => '${e.key}: ${e.value}').join('  '),
                          style: HandStyles.script(d.scriptCode, m.smallSize, color: NotebookPalette.pencil),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              children: [
                ScribbleButton(
                  key: const Key('alphabet-speak'),
                  label: 'hear it',
                  arrow: false,
                  color: NotebookPalette.pencil,
                  onPressed: vm.speakInspectedGlyph,
                ),
                ScribbleButton(
                  key: const Key('alphabet-practice-this'),
                  label: 'practice this',
                  color: FeedbackInk.green,
                  onPressed: vm.practiceInspectedGlyph,
                ),
                ScribbleButton(
                  label: 'close',
                  arrow: false,
                  color: NotebookPalette.pencil,
                  onPressed: () => vm.inspectGlyph(null),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _styleRow(BuildContext context, StyleSampleView st) {
    final m = RulesScope.of(context);
    final thumb = m.lineSpacing * 0.8;
    return PageRow(
      child: SizedBox(
        height: m.lineSpacing,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: m.lineSpacing * 3.6,
              child: Text(
                st.name,
                style: HandStyles.small(m),
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
              ),
            ),
            Expanded(
              child: Text(
                st.sample,
                maxLines: 1,
                overflow: TextOverflow.fade,
                softWrap: false,
                style: HandStyles.script(
                  st.scriptCode,
                  m.lineSpacing * 0.95,
                ).copyWith(fontFamily: st.fontFamily ?? fontFamilyFor(st.scriptCode)),
              ),
            ),
            ThumbDoodle(
              key: Key('vote-up-${st.id}'),
              up: true,
              chosen: st.vote == true,
              size: thumb,
              onTap: () => vm.vote(st.id, st.vote == true ? null : true),
            ),
            SizedBox(width: m.lineSpacing * 0.3),
            ThumbDoodle(
              key: Key('vote-down-${st.id}'),
              up: false,
              chosen: st.vote == false,
              size: thumb,
              onTap: () => vm.vote(st.id, st.vote == false ? null : false),
            ),
          ],
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  const _Grid({
    required this.glyphs,
    required this.scriptCode,
    required this.direction,
    this.selectedId,
    this.onSelect,
  });

  final List<GlyphCellView> glyphs;
  final String scriptCode;
  final TextDirection direction;
  final String? selectedId;
  final void Function(String id)? onSelect;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final cell = m.lineSpacing * 2;
    return Directionality(
      textDirection: direction,
      child: Wrap(
        children: [
          for (final g in glyphs)
            GestureDetector(
              onTap: onSelect == null ? null : () => onSelect!(g.id),
              child: SizedBox.square(
                key: Key('glyph-${g.id}'),
                dimension: cell,
                child: CustomPaint(
                  painter: _CellPainter(
                    g.id == selectedId ? NotebookPalette.yellow : masteryColor(g.state),
                    stableSeed(g.id),
                  ),
                  child: Center(
                    child: Semantics(
                      button: true,
                      label: '${g.glyph}, ${g.state.name}',
                      child: Text(
                        g.glyph,
                        style: HandStyles.script(
                          scriptCode,
                          cell * 0.55,
                          color: g.state == MasteryState.unseen ? NotebookPalette.pencil : NotebookPalette.ink,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A practice-grid cell: blue square with a dashed centre cross, tinted by
/// a highlighter swash for its mastery state.
class _CellPainter extends CustomPainter {
  _CellPainter(this.color, this.seed);

  final Color? color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(2);
    canvas.drawRect(r, Paint()..color = NotebookPalette.paper);
    if (color != null) {
      canvas.drawPath(
        Hand(seed).swash(r.deflate(3)),
        Paint()
          ..color = color!.withValues(alpha: 0.65)
          ..blendMode = BlendMode.multiply,
      );
    }
    final grid = Paint()
      ..color = NotebookPalette.rule
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawRect(r, grid);
    final dash = Paint()
      ..color = NotebookPalette.rule.withValues(alpha: 0.6)
      ..strokeWidth = 0.8;
    for (var x = r.left; x < r.right; x += 6) {
      canvas.drawLine(Offset(x, r.center.dy), Offset(x + 3, r.center.dy), dash);
    }
    for (var y = r.top; y < r.bottom; y += 6) {
      canvas.drawLine(Offset(r.center.dx, y), Offset(r.center.dx, y + 3), dash);
    }
  }

  @override
  bool shouldRepaint(_CellPainter old) => old.color != color || old.seed != seed;
}
