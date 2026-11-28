import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../ink/writing_canvas.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'pages.dart';

/// The practice spread. Landscape: the prompt card on the left page, the
/// two writing slots and the teacher's red-pen feedback on the right.
/// Portrait: the prompt at the top of the page, writing below.
class PracticePage extends StatelessWidget {
  const PracticePage({super.key, required this.vm, required this.side});

  final PracticeViewModel vm;
  final PageSide side;

  @override
  Widget build(BuildContext context) {
    return Listen(
      listenable: vm,
      builder: (context) {
        final card = vm.card;
        if (card == null) {
          return const RuledPage(children: [PageTitle('Practice'), PencilLine('nothing due today: well done!')]);
        }
        return switch (side) {
          PageSide.left => RuledPage(children: _promptRows(context, card)),
          PageSide.right => _WritingPage(vm: vm, card: card, compactPrompt: false),
          PageSide.single => _WritingPage(vm: vm, card: card, compactPrompt: true),
        };
      },
    );
  }

  List<Widget> _promptRows(BuildContext context, PromptCardView card) {
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    return [
      PageTitle('Practice', margin: MarginNote(card.level.label, key: const Key('assistance-level'))),
      PencilLine('you know  (${card.knownScriptName})'),
      PageRow(
        child: _GlyphBlock(
          glyph: k.glyph,
          scriptCode: k.scriptCode,
          lines: [
            _Line(k.names.join(' · '), key: const Key('known-names')),
            _Line.highlighted(k.exampleWord, k.glyph, NotebookPalette.yellow),
          ],
        ),
      ),
      const BlankLine(),
      PencilLine('new letter  (${t.scriptName})', margin: MarginNote(t.scriptName, color: NotebookPalette.pencil)),
      PageRow(
        child: _GlyphBlock(
          key: const Key('target-glyph'),
          glyph: t.glyph,
          scriptCode: t.scriptCode,
          direction: t.direction,
          lines: [
            _Line(t.name, scriptCode: t.scriptCode),
            _Line('sounds like “${t.transliteration}”'),
            _Line('${t.exampleWord}  (${t.exampleTransliteration})', scriptCode: t.scriptCode, direction: t.direction),
            _Line('= ${t.exampleMeaning}', pencil: true),
          ],
        ),
      ),
      const BlankLine(),
      PencilLine('which hand do you like?', margin: MarginNote('style', color: NotebookPalette.pencil)),
      for (final st in vm.styles) _StyleVote(vm: vm, style: st, size: m.lineSpacing * 0.95),
    ];
  }
}

class _Line {
  const _Line(this.text, {this.scriptCode, this.direction, this.pencil = false, this.key})
    : highlight = null,
      color = null;
  const _Line.highlighted(this.text, String this.highlight, this.color)
    : scriptCode = null,
      direction = null,
      pencil = false,
      key = null;

  final String text;
  final String? scriptCode;
  final TextDirection? direction;
  final bool pencil;
  final String? highlight;
  final Color? color;
  final Key? key;
}

/// A big glyph with its notes on the rules beside it.
class _GlyphBlock extends StatelessWidget {
  const _GlyphBlock({super.key, required this.glyph, required this.scriptCode, required this.lines, this.direction});

  final String glyph;
  final String scriptCode;
  final List<_Line> lines;
  final TextDirection? direction;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final big = m.lineSpacing * 2.4;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: big * 1.25,
          child: OnRules(
            child: Text(glyph, textDirection: direction, style: HandStyles.script(scriptCode, big)),
          ),
        ),
        SizedBox(width: m.lineSpacing * 0.3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final l in lines) _line(context, l)],
          ),
        ),
      ],
    );
  }

  Widget _line(BuildContext context, _Line l) {
    final m = RulesScope.of(context);
    var style = HandStyles.body(m, color: l.pencil ? NotebookPalette.pencil : NotebookPalette.ink);
    if (l.scriptCode != null) style = style.merge(HandStyles.script(l.scriptCode!, m.bodySize * 1.1));
    if (l.highlight != null && l.text.toLowerCase().startsWith(l.highlight!.toLowerCase())) {
      final n = l.highlight!.length;
      return OnRules(
        key: l.key,
        child: Row(
          children: [
            Highlighter(
              color: l.color!,
              seed: l.text,
              child: Text(l.text.substring(0, n), style: style),
            ),
            Flexible(
              child: Text(l.text.substring(n), style: style, maxLines: 1, overflow: TextOverflow.fade, softWrap: false),
            ),
          ],
        ),
      );
    }
    return OnRules(
      key: l.key,
      child: Text(
        l.text,
        style: style,
        textDirection: l.direction,
        maxLines: 1,
        overflow: TextOverflow.fade,
        softWrap: false,
      ),
    );
  }
}

class _StyleVote extends StatelessWidget {
  const _StyleVote({required this.vm, required this.style, required this.size});

  final PracticeViewModel vm;
  final StyleSampleView style;
  final double size;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return PageRow(
      child: SizedBox(
        height: m.lineSpacing,
        child: Row(
          children: [
            SizedBox(
              width: m.lineSpacing * 3.6,
              child: Text(style.name, style: HandStyles.small(m), maxLines: 1),
            ),
            Text(
              style.sample,
              style: HandStyles.script(
                style.scriptCode,
                size,
              ).copyWith(fontFamily: style.fontFamily ?? fontFamilyFor(style.scriptCode)),
            ),
            const Spacer(),
            ThumbDoodle(
              key: Key('practice-vote-up-${style.id}'),
              up: true,
              chosen: style.vote == true,
              size: m.lineSpacing * 0.8,
              onTap: () => vm.vote(style.id, style.vote == true ? null : true),
            ),
            SizedBox(width: m.lineSpacing * 0.3),
            ThumbDoodle(
              up: false,
              chosen: style.vote == false,
              size: m.lineSpacing * 0.8,
              onTap: () => vm.vote(style.id, style.vote == false ? null : false),
            ),
          ],
        ),
      ),
    );
  }
}

/// The writing page: two labelled slots on the rules (known script, then
/// target script; RTL slots for Arabic/Hebrew), red-pen feedback, and the
/// handwritten "check" / "next" actions. Never scrolls: the pen owns it.
class _WritingPage extends StatelessWidget {
  const _WritingPage({required this.vm, required this.card, required this.compactPrompt});

  final PracticeViewModel vm;
  final PromptCardView card;
  final bool compactPrompt;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    final fb = vm.feedback;
    final rtl = t.direction == TextDirection.rtl;
    Widget label(String s) => SizedBox(height: m.lineSpacing, child: PencilLine(s, maxLines: 1));
    // The slots take what is left, in whole lines, so every row below
    // them stays on the rules.
    final slots = LayoutBuilder(
      builder: (context, c) {
        final lines = (c.maxHeight / m.lineSpacing).floor();
        final slot = math.max(1, (lines - 2) ~/ 2) * m.lineSpacing;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label('1. write ${k.glyph}  (${card.knownScriptName})'),
            SizedBox(
              height: slot,
              child: _Slot(
                key: const Key('slot-known'),
                direction: TextDirection.ltr,
                guide: k.glyph,
                guideScript: k.scriptCode,
                level: card.level,
              ),
            ),
            label(
              rtl
                  ? '2. write ${t.glyph}  (${t.scriptName}, ← right to left)'
                  : '2. write ${t.glyph}  (${t.scriptName})',
            ),
            SizedBox(
              height: slot,
              child: _Slot(
                key: Key(rtl ? 'slot-target-rtl' : 'slot-target'),
                direction: t.direction,
                guide: t.glyph,
                guideScript: t.scriptCode,
                level: card.level,
              ),
            ),
          ],
        );
      },
    );
    return RuledSheet(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compactPrompt) ..._compactPrompt(context) else const BlankLine(),
          Expanded(child: slots),
          SizedBox(
            height: 2 * m.lineSpacing,
            child: fb == null ? null : _Feedback(fb: fb),
          ),
          PageRow(
            child: SizedBox(
              height: m.lineSpacing,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.bottomStart,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    ScribbleButton(
                      key: const Key('practice-check'),
                      label: 'check',
                      onPressed: fb == null ? vm.submit : null,
                    ),
                    SizedBox(width: m.lineSpacing),
                    ScribbleButton(key: const Key('practice-next'), label: 'next', onPressed: vm.next),
                    SizedBox(width: m.lineSpacing),
                    Text('${vm.done} / ${vm.planned}', style: HandStyles.small(m)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _compactPrompt(BuildContext context) {
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    final big = m.lineSpacing * 1.9;
    Widget glyph(String g, String script, TextDirection? d) => OnRules(
      child: Text(g, textDirection: d, style: HandStyles.script(script, big)),
    );
    Widget line(String s, {String? script, Color? color}) => OnRules(
      child: Text(
        s,
        maxLines: 1,
        overflow: TextOverflow.fade,
        softWrap: false,
        style: script == null
            ? HandStyles.body(m, color: color ?? NotebookPalette.ink)
            : HandStyles.body(m).merge(HandStyles.script(script, m.bodySize * 1.05)),
      ),
    );
    return [
      PageTitle('Practice', margin: MarginNote(card.level.label, key: const Key('assistance-level'))),
      PageRow(
        child: SizedBox(
          height: m.lineSpacing * 3,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              glyph(k.glyph, k.scriptCode, null),
              SizedBox(width: m.lineSpacing * 0.25),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    line(k.names.join(' · ')),
                    line(k.exampleWord, color: NotebookPalette.pencil),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: m.lineSpacing * 0.2),
                child: Text('→', style: HandStyles.title(m, color: NotebookPalette.pencil)),
              ),
              KeyedSubtree(key: const Key('target-glyph'), child: glyph(t.glyph, t.scriptCode, t.direction)),
              SizedBox(width: m.lineSpacing * 0.25),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    line(t.name, script: t.scriptCode),
                    line('${t.exampleWord} = ${t.exampleMeaning}', script: t.scriptCode),
                    line('“${t.transliteration}”', color: NotebookPalette.pencil),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }
}

/// One writing slot: the ink canvas over the rules, with a faint model to
/// trace (trace level), the model in the margin (copy level), and a start
/// arrow on the right for right-to-left scripts.
class _Slot extends StatelessWidget {
  const _Slot({
    super.key,
    required this.direction,
    required this.guide,
    required this.guideScript,
    required this.level,
  });

  final TextDirection direction;
  final String guide;
  final String guideScript;
  final AssistanceLevel level;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final rtl = direction == TextDirection.rtl;
    final guideSize = m.lineSpacing * 1.8;
    return PageRow(
      margin: level == AssistanceLevel.copy
          ? Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Text(
                  guide,
                  style: HandStyles.script(guideScript, guideSize * 0.8, color: NotebookPalette.pencil),
                ),
              ),
            )
          : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (level == AssistanceLevel.trace)
            IgnorePointer(
              child: Align(
                alignment: rtl ? Alignment.topRight : Alignment.topLeft,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: m.lineSpacing * 0.4),
                  child: Text(
                    guide,
                    style: HandStyles.script(
                      guideScript,
                      guideSize,
                      color: NotebookPalette.ink.withValues(alpha: 0.13),
                    ),
                  ),
                ),
              ),
            ),
          const WritingCanvas(),
          if (rtl)
            IgnorePointer(
              child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text('←', style: HandStyles.small(m)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The teacher's red pen: ✓ / ✗, pace, at most two circled hints.
class _Feedback extends StatelessWidget {
  const _Feedback({required this.fb});

  final AttemptFeedbackView fb;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final pace = fb.paceRatio == null ? null : '${fb.paceRatio!.toStringAsFixed(1)}× your pace';
    return PageRow(
      key: const Key('feedback'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RedPenMark(correct: fb.legible, size: m.lineSpacing * 1.6),
          SizedBox(width: m.lineSpacing * 0.3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                OnRules(
                  child: Text(
                    [if (fb.legible) 'good!' else 'not yet', ?pace, ?fb.paceNote].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    softWrap: false,
                    style: HandStyles.body(m, color: NotebookPalette.redPen),
                  ),
                ),
                OnRules(
                  child: Wrap(spacing: 8, children: [for (final h in fb.hints.take(2)) RedPenNote(h, circled: true)]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
