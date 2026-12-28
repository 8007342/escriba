import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/arabic_joining.dart';
import '../../app/platform/viewport.dart' show platformPrefersCoarsePointer;
import '../../app/script_info.dart' show ScriptStyle;
import '../../app/writing_size.dart';
import '../../app/view_models.dart';
import '../../ink/ink_surface.dart' show GuideKind;
import '../../ink/model.dart' show LessonFrame;
import '../../ink/render/brushes.dart' show brushFor;
import '../../ink/writing_canvas.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'common.dart';
import 'error_highlight.dart';
import 'fluency_strip.dart';
import 'pages.dart';
import 'recall_cue.dart';
import 'reset_ink.dart';
import 'scene_illustration.dart';
import 'stroke_demo.dart';

/// The practice spread. Landscape: the prompt card on the left page, the
/// two writing slots and the teacher's red-pen feedback on the right.
/// Portrait: the prompt at the top of the page, writing below.
class PracticePage extends StatelessWidget {
  const PracticePage({super.key, required this.vm, required this.side, this.onLanguages});

  /// Opens the Languages page.
  final VoidCallback? onLanguages;

  final PracticeViewModel vm;
  final PageSide side;

  @override
  Widget build(BuildContext context) {
    return Listen(
      listenable: vm,
      builder: (context) {
        final cal = vm.calibration;
        if (cal != null) {
          return switch (side) {
            PageSide.left => const RuledPage(children: _calibrationIntro),
            PageSide.right => _CalibrationPage(vm: vm, cal: cal, intro: false),
            PageSide.single => _CalibrationPage(vm: vm, cal: cal, intro: true),
          };
        }
        final placement = vm.placement;
        if (placement != null) return _PlacementPage(vm: vm, view: placement, side: side);
        final round = vm.roundEnd;
        if (round != null) return _RoundEndPage(vm: vm, view: round, side: side);
        final card = vm.card;
        if (card == null) {
          return NothingToLearn(title: 'Practice', onLanguages: onLanguages);
        }
        final hideModel = (card.hidesModel || (card.level == Assistance.coverWriteCompare && vm.cwcCovered)) && vm.feedback == null;
        return switch (side) {
          PageSide.left => RuledPage(children: _promptRows(context, card, hide: hideModel)),
          PageSide.right => _WritingPage(vm: vm, card: card, compactPrompt: false),
          PageSide.single => _WritingPage(vm: vm, card: card, compactPrompt: true),
        };
      },
    );
  }

  List<Widget> _promptRows(BuildContext context, PromptCardView card, {bool hide = false}) {
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    final what = card.isWord ? 'new word' : 'new letter';
    final showKnownFull = card.knownReference == KnownReferenceMode.full || vm.hintRevealed;
    final showKnownSubtle = card.knownReference == KnownReferenceMode.subtle && !vm.hintRevealed;
    return [
      PageTitle('Practice', margin: MarginNote(card.level.label, key: const Key('assistance-level'))),
      if (showKnownFull) ...[
        PencilLine('you know  (${card.knownScriptName})'),
        PageRow(
          child: _GlyphBlock(
            glyph: k.glyph,
            scriptCode: k.scriptCode,
            lines: [
              _Line(k.names.join(' · '), key: const Key('known-names')),
              if (k.exampleWord.isNotEmpty) _Line.highlighted(k.exampleWord, k.glyph, NotebookPalette.yellow),
            ],
          ),
        ),
        const BlankLine(),
      ] else if (showKnownSubtle) ...[
        PencilLine(
          '${card.knownScriptName}: ${k.glyph}  (${k.names.first})',
          key: const Key('known-subtle'),
          maxLines: 1,
        ),
      ],
      PencilLine(
        card.isReading && hide
            ? 'read this, then write it in ${card.hand?.name ?? 'your own hand'}'
            : card.isDictation && hide
            ? 'listen & write  (${t.scriptName})'
            : (card.hidesTransliteration && hide
                ? 'from meaning  (${t.scriptName})'
                : (hide ? 'from memory  (${t.scriptName})' : '$what  (${t.scriptName})')),
        margin: MarginNote(t.scriptName, color: NotebookPalette.pencil),
      ),
      if (card.clozeScene != null) ..._clozePrompt(context, card.clozeScene!, t.scriptCode),
      if (card.morphLine != null) ..._morphLinePrompt(context, card.morphLine!, t.scriptCode),
      if (card.fluencyStrip != null) FluencyStripRow(strip: card.fluencyStrip!, scriptCode: t.scriptCode),
      PageRow(
        child: _GlyphBlock(
          key: const Key('target-glyph'),
          glyph: hide && !card.isReading ? recallCue(t.exampleMeaning) : t.glyph,
          hidden: hide && !card.isReading,
          fontFamily: t.promptFont,
          scriptCode: t.scriptCode,
          direction: t.direction,
          lines: [
            if (card.isReading && hide) const _Line('what does it say?', pencil: true, key: Key('reading-prompt')),
            if (hide && !card.isReading) _Line(recallPrompt(card), pencil: true, key: const Key('recall-prompt')),
            if (card.hand?.twinFont != null && !hide) _Line('in ${card.hand!.twinName}: ${card.hand!.twinGlyph}', fontFamily: card.hand!.twinFont, key: const Key('hand-twin')),
            if (!card.isWord && !hide) _Line(t.name, scriptCode: t.scriptCode),
            if (t.transliteration.isNotEmpty && !((card.hidesTransliteration || card.isReading) && hide))
              _Line('sounds like “${t.transliteration}”'),
            // The known shape matters more here than an example.
            if (t.exampleWord.isNotEmpty && !hide && card.hand?.twinFont == null)
              _Line(
                t.exampleTransliteration.isEmpty ? t.exampleWord : '${t.exampleWord}  (${t.exampleTransliteration})',
                scriptCode: t.scriptCode,
                // The note reads left to right; the word itself stays RTL.
                direction: TextDirection.ltr,
              ),
            if (hide && t.recallHint.isNotEmpty) _Line(t.recallHint, scriptCode: t.scriptCode),
            if (t.exampleMeaning.isNotEmpty && !(card.isReading && hide) && (card.isWord || card.hand?.twinFont == null)) _Line('= ${t.exampleMeaning}', pencil: true),
          ],
        ),
      ),
      if ((!hide || card.isWord) && card.enrichment != null && !card.enrichment!.isEmpty) ..._enrichmentBlock(context, card.enrichment!),
      if (vm.activeMarginGloss != null) _marginGlossBanner(context, vm.activeMarginGloss!),
      if (!(card.isReading && hide)) PageRow(
        child: SizedBox(
          height: m.lineSpacing,
          child: Row(
            children: [
              ScribbleButton(
                key: Key(card.isDictation ? 'dictation-replay' : 'practice-speak'),
                label: card.isDictation ? 'listen again' : 'hear it',
                arrow: false,
                color: NotebookPalette.pencil,
                onPressed: vm.speakPrompt,
              ),
              if (t.exampleWord.isNotEmpty && !hide) ...[
                SizedBox(width: m.lineSpacing * 0.8),
                ScribbleButton(
                  key: const Key('practice-speak-example'),
                  label: 'hear example',
                  arrow: false,
                  color: NotebookPalette.pencil,
                  onPressed: vm.speakExample,
                ),
              ],
            ],
          ),
        ),
      ),
      if (vm.styles.isNotEmpty) ...[
        const BlankLine(),
        PencilLine('which hand do you like?', margin: MarginNote('style', color: NotebookPalette.pencil)),
      ],
      for (final st in vm.styles) _StyleVote(vm: vm, style: st, size: m.lineSpacing * 0.95),
    ];
  }

  List<Widget> _enrichmentBlock(BuildContext context, CardEnrichmentView e) {
    final m = RulesScope.of(context);
    return [
      PageRow(
        key: const Key('card-enrichment'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (e.ipa != null && e.ipa!.isNotEmpty)
              OnRules(
                child: Text(
                  'IPA  ${e.ipa!}',
                  key: const Key('enrichment-ipa'),
                  style: HandStyles.small(m, color: NotebookPalette.pencil),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if ((e.etymology != null && e.etymology!.isNotEmpty) ||
                (e.morphology != null && e.morphology!.isNotEmpty))
              OnRules(
                child: Text(
                  [if (e.morphology != null) e.morphology!, if (e.etymology != null) e.etymology!].join(' · '),
                  key: const Key('enrichment-etymology'),
                  style: HandStyles.small(m, color: NotebookPalette.ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (e.echoes.isNotEmpty)
              OnRules(
                child: Text(
                  'echoes: ${e.echoes.map((x) => '${x.text} (${x.translit})').join(' ↔ ')}',
                  key: const Key('enrichment-echoes'),
                  style: HandStyles.small(m, color: NotebookPalette.pencil),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (e.idioms.isNotEmpty || e.examples.isNotEmpty)
              OnRules(
                child: Text(
                  e.idioms.isNotEmpty ? e.idioms.first : e.examples.first,
                  key: const Key('enrichment-idioms'),
                  style: HandStyles.small(m, color: NotebookPalette.pencil),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _morphLinePrompt(BuildContext context, MorphMiniLineView line, String scriptCode) {
    final m = RulesScope.of(context);
    return [
      PageRow(
        key: const Key('morph-mini-line'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OnRules(
              child: Text(
                [line.root, if (line.title.isNotEmpty) line.title].join('  ·  '),
                style: HandStyles.small(m, color: NotebookPalette.pencil),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            OnRules(
              child: Wrap(
                spacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final (i, st) in line.steps.indexed) ...[
                    if (i > 0) Text('→', style: HandStyles.small(m, color: NotebookPalette.pencil)),
                    Text(
                      st.meaning.isEmpty ? st.text : '${st.text} (${st.meaning})',
                      key: Key('morph-step-$i'),
                      style: HandStyles.script(
                        scriptCode,
                        m.smallSize * (i == line.activeIndex ? 1.15 : 0.95),
                        color: i == line.activeIndex ? NotebookPalette.ink : NotebookPalette.pencil,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _clozePrompt(BuildContext context, ClozeSceneView scene, String scriptCode) {
    final m = RulesScope.of(context);
    final tokens = scene.sentence.split(' ');
    return [
      PageRow(
        key: const Key('cloze-scene'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TlatoaniMacronScene(sceneKey: scene.sceneKey, title: scene.title, height: m.lineSpacing * 3.0),
            const SizedBox(height: 4),
            Wrap(
              spacing: 6,
              runSpacing: 2,
              children: [
                for (final (i, tok) in tokens.indexed)
                  if (tok.contains('_'))
                    Text(
                      tok,
                      key: Key('cloze-blank-$i'),
                      style: HandStyles.body(m, color: NotebookPalette.redPen),
                    )
                  else
                    GestureDetector(
                      key: Key('reading-word-$i'),
                      onTap: () => vm.lookupReadingWord(tok.replaceAll(RegExp(r'[،。؟?!.,]'), '')),
                      child: Text(
                        tok,
                        style: HandStyles.script(scriptCode, m.bodySize, color: NotebookPalette.ink).copyWith(
                          decoration: TextDecoration.underline,
                          decorationStyle: TextDecorationStyle.dotted,
                          decorationColor: NotebookPalette.pencil,
                        ),
                      ),
                    ),
              ],
            ),
            OnRules(
              child: Text(
                'blank ${scene.activeBlankIndex + 1}/${scene.blanks.length}: ${scene.blanks[scene.activeBlankIndex]}  ·  ${scene.meaning}',
                style: HandStyles.small(m, color: NotebookPalette.pencil),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _marginGlossBanner(BuildContext context, ReadingGlossView gloss) {
    final m = RulesScope.of(context);
    return PageRow(
      key: const Key('margin-word-gloss'),
      child: Row(
        children: [
          Expanded(
            child: OnRules(
              child: Text(
                '${gloss.word}${gloss.translit.isNotEmpty ? ' (${gloss.translit})' : ''}${gloss.meaning.isNotEmpty ? ' = ${gloss.meaning}' : ''}',
                style: HandStyles.small(m, color: NotebookPalette.ink),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          ScribbleButton(
            label: 'ok',
            arrow: false,
            color: NotebookPalette.pencil,
            onPressed: vm.dismissMarginGloss,
          ),
        ],
      ),
    );
  }
}

class _Line {
  const _Line(this.text, {this.scriptCode, this.direction, this.pencil = false, this.fontFamily, this.key})
    : highlight = null,
      color = null;
  const _Line.highlighted(this.text, String this.highlight, this.color)
    : scriptCode = null,
      direction = null,
      pencil = false,
      fontFamily = null,
      key = null;

  final String text;
  final String? scriptCode;
  final TextDirection? direction;
  final bool pencil;
  final String? highlight;
  final Color? color;

  /// Font of the letters the notebook hand does not have.
  final String? fontFamily;
  final Key? key;
}

/// What a card that hides its model asks for, in pencil beside the "?".
String recallPrompt(PromptCardView card) => card.isDictation
    ? 'listen and write what you hear'
    : (card.isWord ? 'write this word from memory' : 'write this letter from memory');

/// The "?" of a card that hides its model: a pencilled question mark in the
/// handwriting font, so it reads as a question, not as a missing glyph.
Widget recallMark(RuleMetrics m, double size, String cue) => Text(
  cue,
  key: const Key('recall-mark'),
  style: HandStyles.title(m, color: NotebookPalette.pencil).copyWith(fontSize: size),
);

/// [text] on one line in [style], shrunk (never wrapped or clipped) to the
/// width it is given, so a long word, a wide glyph or a right-to-left word
/// stays inside its cell right of the red margin; its baseline stays on
/// the rule.
class FitLine extends StatelessWidget {
  const FitLine(this.text, {super.key, required this.style, this.direction, this.minScale = 0});

  final String text;
  final TextStyle style;
  final TextDirection? direction;

  /// Smallest scale to shrink to; longer text then fades out at the end.
  final double minScale;

  /// [text]'s width in [style] (one line).
  static double widthOf(String text, TextStyle style, TextDirection direction) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: direction,
      maxLines: 1,
    )..layout();
    final w = tp.width;
    tp.dispose();
    return w;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        var s = style;
        var overflow = TextOverflow.visible;
        if (c.hasBoundedWidth) {
          final w = widthOf(text, style, direction ?? Directionality.of(context));
          if (w > c.maxWidth && w > 0) {
            final k = c.maxWidth / w * 0.98;
            s = style.copyWith(fontSize: style.fontSize! * math.max(k, minScale));
            if (k < minScale) overflow = TextOverflow.fade;
          }
        }
        return OnRules(
          child: Text.rich(
            piecesSpan(text, s),
            textDirection: direction,
            maxLines: 1,
            softWrap: false,
            overflow: overflow,
          ),
        );
      },
    );
  }
}

/// [text] in [style], the connected pieces of an Arabic word in alternating
/// inks: where the ink changes, the pen lifts. Letters never join across
/// such a break, so splitting the text there leaves its shapes alone.
TextSpan piecesSpan(String text, TextStyle style) {
  final pieces = text.contains(' ') ? const <String>[] : arabicPieces(text);
  if (pieces.length < 2 || !text.runes.every((r) => r >= 0x0621 && r <= 0x06D3)) {
    return TextSpan(text: text, style: style);
  }
  return TextSpan(
    style: style,
    children: [
      for (final (i, p) in pieces.indexed)
        TextSpan(text: p, style: i.isOdd ? const TextStyle(color: NotebookPalette.secondInk) : null),
    ],
  );
}

/// A big glyph with its notes on the rules beside it.
TextStyle _scriptIn(String? font, String scriptCode, double size) {
  final style = HandStyles.script(scriptCode, size);
  return font == null ? style : style.copyWith(fontFamily: font);
}

class _GlyphBlock extends StatelessWidget {
  const _GlyphBlock({
    super.key,
    required this.glyph,
    required this.scriptCode,
    required this.lines,
    this.direction,
    this.hidden = false,
    this.fontFamily,
  });

  /// Font of [glyph] (null: the script's own).
  final String? fontFamily;
  final String glyph;
  final String scriptCode;
  final List<_Line> lines;
  final TextDirection? direction;

  /// The model is hidden (recall): [glyph] is the pencilled "?".
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final big = m.lineSpacing * 2.4;
    return LayoutBuilder(
      builder: (context, c) {
        // A word gets up to half of the row; the notes keep the rest.
        final want = big * (glyph.runes.length > 1 ? 2.6 : 1.25);
        final width = c.hasBoundedWidth ? math.min(want, c.maxWidth * 0.5) : want;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: width,
              child: hidden
                  ? OnRules(child: recallMark(m, big, glyph))
                  : FitLine(glyph, direction: direction, style: _scriptIn(fontFamily, scriptCode, big)),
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
      },
    );
  }

  Widget _line(BuildContext context, _Line l) {
    final m = RulesScope.of(context);
    var style = HandStyles.body(m, color: l.pencil ? NotebookPalette.pencil : NotebookPalette.ink);
    if (l.fontFamily != null) style = style.copyWith(fontFamilyFallback: [l.fontFamily!, ...NotebookFonts.fallback]);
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
    if (l.scriptCode != null) {
      // A fading line is clipped above and below too, which cuts dots and
      // tails off: shrink it instead.
      return FitLine(l.text, key: l.key, style: style, direction: l.direction, minScale: 0.6);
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
            // A long word shrinks to fit between the name and the thumbs.
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  style.sample,
                  maxLines: 1,
                  softWrap: false,
                  style: HandStyles.script(
                    style.scriptCode,
                    size,
                  ).copyWith(fontFamily: style.fontFamily ?? fontFamilyFor(style.scriptCode)),
                ),
              ),
            ),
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
class _WritingPage extends StatefulWidget {
  const _WritingPage({required this.vm, required this.card, required this.compactPrompt});

  final PracticeViewModel vm;
  final PromptCardView card;
  final bool compactPrompt;

  @override
  State<_WritingPage> createState() => _WritingPageState();
}

class _WritingPageState extends State<_WritingPage> {
  /// Times the learner asked for the demo on this card.
  int _demoRuns = 0;
  Timer? _idle;
  bool _revealed = false;
  bool? _traceOverride;
  InkController? _observedInk;
  bool _inkStarted = false;
  bool _autoDemoStarted = false;

  void _reset(bool trace) {
    _idle?.cancel();
    widget.vm.resetInk();
    if (trace) widget.vm.markModelRevealed();
    setState(() {
      _traceOverride = trace;
      _demoRuns = 0;
      _autoDemoStarted = false;
      _autoplay = _revealed = false;
    });
  }
  bool _autoplay = false;

  @override
  void initState() {
    super.initState();
    _startHints();
  }

  @override
  void didUpdateWidget(_WritingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.card, card) || !identical(oldWidget.vm, widget.vm)) _startHints();
  }

  void _startHints() {
    _idle?.cancel();
    _demoRuns = 0;
    _autoDemoStarted = false;
    _traceOverride = null;
    _revealed = _autoplay = false;
    final vm = widget.vm;
    final ink = vm.inkFor(PracticeSlot.target);
    _observedInk?.removeListener(_inkChanged);
    _observedInk = ink;
    _inkStarted = ink.activeStroke != null || ink.inkStrokes.isNotEmpty;
    ink.addListener(_inkChanged);
    bool idle() => mounted && !_inkStarted && vm.cardShown && vm.feedback == null;
    void scheduleDemo() {
      _idle = Timer(const Duration(milliseconds: 800), () {
        if (idle()) setState(() => _autoplay = true);
      });
    }

    if (card.isClaim || card.isReading) return;
    if (card.hidesModel && card.level == Assistance.recall) {
      _idle = Timer(const Duration(milliseconds: 2200), () {
        // A question takes all the thinking it needs: the model would answer
        // it, and "I don't know this one" is there for that.
        if (!idle() || vm.canNotKnow) return;
        vm.markModelRevealed();
        setState(() => _revealed = true);
        scheduleDemo();
      });
    } else if (card.level == Assistance.trace || card.level == Assistance.demo) {
      scheduleDemo();
    }
  }

  void _inkChanged() {
    final ink = _observedInk;
    if (ink != null &&
        (ink.activeStroke != null || ink.inkStrokes.isNotEmpty)) {
      _inkStarted = true;
      _idle?.cancel();
    }
  }

  @override
  void dispose() {
    _idle?.cancel();
    _observedInk?.removeListener(_inkChanged);
    super.dispose();
  }

  /// The learner's "show / hide model" choice for [_modelFor] (by default
  /// the model shows on a not-legible attempt only).
  bool? _modelChoice;
  AttemptFeedbackView? _modelFor;

  PromptCardView get card => widget.card;

  /// Lines kept for the verdict under the actions, so nothing moves when it
  /// appears.
  static const _feedbackLines = 2;

  /// The lesson-box side in logical px (null: fill the slot), kept for the
  /// whole card (a reset included) and while either slot holds ink, so the
  /// box never resizes under the pen. Only the size setting changes it.
  double? _cellPx;
  PromptCardView? _cellCard;
  double _brushScale = 1;
  WritingSize? _cellSize;
  static final bool? _platformCoarse = platformPrefersCoarsePointer();

  double? _writingCell(BuildContext context) {
    final vm = widget.vm;
    final size = vm.quickSettings.writingSize;
    bool idle(InkController c) => c.activeStroke == null && c.strokes.isEmpty;
    final empty = idle(vm.inkFor(PracticeSlot.target)) && idle(vm.inkFor(PracticeSlot.known));
    if (_cellCard == null || empty && !identical(card, _cellCard) || size != _cellSize) {
      // iPads advertise a coarse primary pointer even with Pencil. Start
      // single glyphs at notebook size until an actual finger is observed.
      final shortest = MediaQuery.sizeOf(context).shortestSide;
      final tabletGlyph = !card.isWord && shortest >= kPhoneShortestSide;
      final input = resolveInputClass(
        observed: vm.observedInput,
        platformCoarse: tabletGlyph && size == WritingSize.auto ? false : _platformCoarse,
        shortestSide: shortest,
      );
      _cellPx = writingCellPx(size, input);
      _brushScale = input == InputClass.fine ? 0.55 : 1;
      _cellSize = size;
      _cellCard = card;
    }
    return _cellPx;
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    final fb = vm.feedback;
    final rtl = t.direction == TextDirection.rtl;
    if (!identical(_modelFor, fb)) {
      _modelFor = fb;
      _modelChoice = null;
    }
    final highlight = fb?.highlight;
    final showModel =
        highlight != null && highlight.hasModel && (_modelChoice ?? (!fb!.legible || card.level == Assistance.coverWriteCompare));
    final demo = vm.demo;
    final resetButtons = ResetInkButtons(
      onBlank: vm.busy ? null : () => _reset(false),
      onTrace: vm.busy ? null : () => _reset(true),
    );
    final hasDemo = demo != null && demo.glyph == t.glyph;
    // References may finish loading after the idle timer. Only start an
    // automatic demo while the learner is still idle; keep one already shown.
    if (hasDemo && _autoplay && !_inkStarted && fb == null && vm.cardShown) {
      _autoDemoStarted = true;
    }
    final showDemo =
        hasDemo && (_demoRuns > 0 || (_autoDemoStarted && fb == null));
    // Recall (and Cover-Write-Compare once pen touches down): hide model until checked.
    final hide = (card.hidesModel || (card.level == Assistance.coverWriteCompare && vm.cwcCovered)) && fb == null;
    final shown = card.isReading && hide ? 'what you read' : hide ? 'it from memory' : t.glyph;
    Widget label(String s, {bool tag = true}) {
      final line = SizedBox(height: m.lineSpacing, child: PencilLine(s, maxLines: 1));
      final hand = card.hand;
      if (hand == null || !tag) return line;
      return Row(
        children: [
          Expanded(child: line),
          _HandTag(hand: hand, scriptCode: t.scriptCode, direction: t.direction, onTap: vm.canSwitchHand ? vm.switchHand : null),
        ],
      );
    }
    final cell = _writingCell(context);
    // Right under the writing box, where the hand already is: small "check"
    // and "next", then the other tools, on one line.
    final actions = PageRow(
      child: SizedBox(
        height: m.lineSpacing,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    PendingCheckArc(
                      pending: vm.autoCheck,
                      child: ScribbleButton(
                        small: true,
                        key: const Key('practice-check'),
                        label: vm.busy ? 'checking…' : 'check',
                        onPressed: fb == null && !vm.busy ? vm.submit : null,
                      ),
                    ),
                    if (fb != null && (fb.legible || card.isReading || vm.inkFor(PracticeSlot.target).inkStrokes.isNotEmpty)) ...[
                      SizedBox(width: m.lineSpacing * 0.6),
                      ScribbleButton(small: true, key: const Key('practice-next'), label: 'next', onPressed: vm.busy ? null : vm.next),
                    ],
                    if (card.knownReference == KnownReferenceMode.hidden && !vm.hintRevealed && fb == null) ...[
                      SizedBox(width: m.lineSpacing * 0.6),
                      ScribbleButton(
                        small: true,
                        key: const Key('practice-hint'),
                        label: 'hint',
                        arrow: false,
                        color: NotebookPalette.pencil,
                        onPressed: vm.revealHint,
                      ),
                    ],
                    if (highlight != null && highlight.hasModel) ...[
                      SizedBox(width: m.lineSpacing * 0.6),
                      ScribbleButton(
                        small: true,
                        key: const Key('practice-model'),
                        label: showModel ? 'hide model' : 'compare with model',
                        arrow: false,
                        color: FeedbackInk.green,
                        onPressed: () {
                          vm.cancelAutoAdvance();
                          setState(() => _modelChoice = !showModel);
                        },
                      ),
                    ],
                    if (demo != null && demo.glyph == t.glyph) ...[
                      SizedBox(width: m.lineSpacing * 0.6),
                      ScribbleButton(
                        small: true,
                        key: const Key('practice-demo'),
                        label: 'show me',
                        arrow: false,
                        color: NotebookPalette.redPen,
                        onPressed: () {
                          _idle?.cancel();
                          vm.markModelRevealed();
                          setState(() {
                            _demoRuns++;
                            _autoplay = true;
                          });
                        },
                      ),
                    ],
                    if (widget.compactPrompt && !(card.isReading && hide)) ...[
                      SizedBox(width: m.lineSpacing * 0.6),
                      ScribbleButton(
                        small: true,
                        key: Key(card.isDictation ? 'dictation-replay' : 'practice-speak'),
                        label: card.isDictation ? 'listen again' : 'hear it',
                        arrow: false,
                        color: NotebookPalette.pencil,
                        onPressed: vm.speakPrompt,
                      ),
                    ],
                    SizedBox(width: m.lineSpacing * 0.6),
                    Text('${vm.done} / ${vm.planned}', key: const Key('practice-tally'), style: HandStyles.small(m)),
                  ],
                ),
        ),
      ),
    );
    final feedback = SizedBox(
      height: _feedbackLines * m.lineSpacing,
      // Until the attempt is checked, its place holds the movement hint.
      child: fb != null
          ? _Feedback(fb: fb, vm: vm)
          : card.movementHint == null
          ? null
          : PencilLine(card.movementHint!, key: const Key('movement-hint'), maxLines: _feedbackLines),
    );
    // The slots take what is left, in whole lines, so every row below
    // them stays on the rules. Once calibrated, the ungraded known-script slot
    // auto-collapses so 100% of the writing area belongs to the target script.
    final slots = LayoutBuilder(
      builder: (context, c) {
        // The labels, the writing slots, then the actions and the feedback.
        final lines = (c.maxHeight / m.lineSpacing).floor() - 1 - _feedbackLines;
        if (!card.showKnownSlot) {
          final maxLines = math.max(2, ((c.maxWidth * 0.78) / m.lineSpacing).floor());
          final slot =
              slotLinesFor(cell, m.lineSpacing, math.max(2, math.min(lines - 1, maxLines))) * m.lineSpacing;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The hand tag needs its part of the line.
              label(
                card.hand != null
                    ? 'write $shown${rtl ? '  ←' : ''}'
                    : rtl
                    ? 'write $shown  (${t.scriptName}, ← right to left)'
                    : 'write $shown  (${t.scriptName})',
              ),
              SizedBox(
                height: slot,
                child: PracticeSlotView(
                  key: Key(rtl ? 'slot-target-rtl' : 'slot-target'),
                  ink: vm.inkFor(PracticeSlot.target),
                  direction: t.direction,
                  guide: t.glyph,
                  guideScript: t.scriptCode,
                  modelFont: t.modelFontFamily,
                  square: t.squareCell,
                  level: card.level,
                  brushKind: t.brushKind,
                  nibAngle: t.nibAngle,
                  resetButtons: resetButtons,
                  traceOverride: _traceOverride,
                  revealGuide: _revealed,
                  demo: showDemo ? demo : null,
                  demoRun: _demoRuns,
                  mark: fb,
                  showModel: showModel,
                  strokeHint: vm.strokeHint?.glyph == t.glyph ? vm.strokeHint : null,
                  cellPx: cell,
                  brushScale: _brushScale,
                ),
              ),
              actions,
              feedback,
            ],
          );
        }
        final slot = slotLinesFor(cell, m.lineSpacing, math.max(1, (lines - 2) ~/ 2)) * m.lineSpacing;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            label('1. write ${k.glyph}  (${card.knownScriptName})', tag: false),
            SizedBox(
              height: slot,
              child: PracticeSlotView(
                key: const Key('slot-known'),
                ink: vm.inkFor(PracticeSlot.known),
                direction: TextDirection.ltr,
                guide: k.glyph,
                guideScript: k.scriptCode,
                level: card.level,
                brushKind: k.brushKind,
                nibAngle: k.nibAngle,
                cellPx: cell,
                brushScale: _brushScale,
              ),
            ),
            label(
              rtl
                  ? '2. write $shown  (${t.scriptName}, ← right to left)'
                  : '2. write $shown  (${t.scriptName})',
            ),
            SizedBox(
              height: slot,
              child: PracticeSlotView(
                key: Key(rtl ? 'slot-target-rtl' : 'slot-target'),
                ink: vm.inkFor(PracticeSlot.target),
                direction: t.direction,
                guide: t.glyph,
                guideScript: t.scriptCode,
                modelFont: t.modelFontFamily,
                square: t.squareCell,
                level: card.level,
                brushKind: t.brushKind,
                nibAngle: t.nibAngle,
                resetButtons: resetButtons,
                traceOverride: _traceOverride,
                revealGuide: _revealed,
                demo: showDemo ? demo : null,
                demoRun: _demoRuns,
                mark: fb,
                showModel: showModel,
                strokeHint: vm.strokeHint?.glyph == t.glyph ? vm.strokeHint : null,
                cellPx: cell,
                brushScale: _brushScale,
              ),
            ),
            actions,
            feedback,
          ],
        );
      },
    );
    return RuledSheet(
      child: LayoutBuilder(
        builder: (context, c) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (widget.compactPrompt)
              SizedBox(
                height: _promptLines(c.biggest, m) * m.lineSpacing,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _compactPrompt(context),
                ),
              )
            else
              SizedBox(height: m.lineSpacing, child: _skips(context)),
            Expanded(child: slots),
          ],
        ),
      ),
    );
  }

  /// "I know this" (on a card that asks what the learner knows, "I don't
  /// know this one") and "not now", near the top right of the writing page,
  /// away from the writing hand; their line stays free when not offered.
  Widget _skips(BuildContext context) {
    final m = RulesScope.of(context);
    final vm = widget.vm;
    if (card.isReading) {
      if (vm.feedback != null) return const SizedBox.shrink();
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: EdgeInsets.only(right: m.lineSpacing * 0.5),
          child: ScribbleButton(
            small: true,
            key: const Key('practice-cannot-read'),
            label: "I can't read it",
            arrow: false,
            color: NotebookPalette.pencil,
            onPressed: vm.cannotRead,
          ),
        ),
      );
    }
    final asks = vm.canNotKnow && !card.isClaim;
    if (!vm.canSkip && !asks) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(right: m.lineSpacing * 0.5),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (asks)
              ScribbleButton(
                small: true,
                key: const Key('practice-dont-know'),
                label: "I don't know this one",
                arrow: false,
                color: NotebookPalette.pencil,
                onPressed: vm.dontKnow,
              )
            else if (!card.isClaim)
              ScribbleButton(
                small: true,
                key: const Key('practice-know'),
                label: 'I know this',
                arrow: false,
                color: NotebookPalette.pencil,
                onPressed: vm.claimKnown,
              ),
            if (vm.canSkip) ...[
              if (asks || !card.isClaim) SizedBox(width: m.lineSpacing * 0.6),
              ScribbleButton(
                small: true,
                key: const Key('practice-not-now'),
                label: 'not now',
                arrow: false,
                color: NotebookPalette.pencil,
                onPressed: vm.notNow,
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Lines kept above the writing box for the title and the prompt, set by
  /// the page's size alone: whatever the prompt shows, hides or adds while
  /// the learner writes, the box stays where it is. What a page-filling box
  /// (at most 78% of the width) leaves free goes to the prompt, for longer
  /// words, examples and pictures.
  int _promptLines(Size page, RuleMetrics m) {
    // The title (2), both glyph blocks (4) and a line for deep tails.
    const least = 7, most = 11;
    if (card.showKnownSlot) return least;
    final lines = (page.height / m.lineSpacing).floor();
    final slot = (page.width * 0.78 / m.lineSpacing).floor();
    return (lines - 2 - _feedbackLines - slot).clamp(least, most);
  }

  /// The title at the top, the word to write right above the box, and the
  /// free lines between them: what comes and goes never moves the rest.
  List<Widget> _compactPrompt(BuildContext context) {
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    final hide = (card.hidesModel || (card.level == Assistance.coverWriteCompare && widget.vm.cwcCovered)) && widget.vm.feedback == null;
    final big = m.lineSpacing * 1.4;
    final target = _scriptIn(t.promptFont, t.scriptCode, big);
    Widget glyph(String g, TextStyle style, TextDirection? d) => FitLine(g, direction: d, style: style);
    // Shrunk rather than faded: fading clips the dots below the line too.
    Widget line(String s, {String? script, Color? color}) => FitLine(
      s,
      direction: TextDirection.ltr,
      minScale: 0.6,
      style: script == null
          ? HandStyles.body(m, color: color ?? NotebookPalette.ink)
          : HandStyles.body(m).merge(HandStyles.script(script, m.bodySize * 1.05)),
    );
    // The glyph cell: bounded both horizontally (up to 45% of the row) and
    // vertically (height * lineSpacing) so tall script metrics like Amiri
    // never collide with the writing slot header below on phone portrait.
    Widget block(Widget g, String text, TextStyle style, TextDirection? d, List<Widget> lines, int height) => PageRow(
      child: SizedBox(
        height: m.lineSpacing * height,
        child: LayoutBuilder(
          builder: (context, c) {
            final need = FitLine.widthOf(text, style, d ?? Directionality.of(context)) * 1.05;
            final width = math.max(big * 1.15, math.min(need, c.maxWidth * 0.45));
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: width,
                  height: m.lineSpacing * height,
                  // Never clipped: the dots and tails of ج ي ر hang below the
                  // rule, like on paper.
                  child: Align(alignment: AlignmentDirectional.centerStart, child: g),
                ),
                SizedBox(width: m.lineSpacing * 0.25),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: lines),
                ),
              ],
            );
          },
        ),
      ),
    );
    final showKnownFull = card.knownReference == KnownReferenceMode.full || widget.vm.hintRevealed;
    final showKnownSubtle = card.knownReference == KnownReferenceMode.subtle && !widget.vm.hintRevealed;
    return [
      Stack(
        children: [
          PageTitle('Practice', margin: MarginNote(card.level.label, key: const Key('assistance-level'))),
          // On the free line under the title.
          PositionedDirectional(end: 0, bottom: 0, height: m.lineSpacing, child: _skips(context)),
        ],
      ),
      const Spacer(),
      if (showKnownFull)
        block(glyph(k.glyph, HandStyles.script(k.scriptCode, big), null), k.glyph, HandStyles.script(k.scriptCode, big), null, [
          line(k.names.join(' · ')),
          line(k.exampleWord, color: NotebookPalette.pencil),
        ], 2)
      else if (showKnownSubtle)
        PencilLine('${card.knownScriptName}: ${k.glyph} (${k.names.first})', key: const Key('known-subtle'), maxLines: 1),
      block(
        KeyedSubtree(
          key: const Key('target-glyph'),
          child: hide && !card.isReading
              ? OnRules(child: recallMark(m, big, recallCue(t.exampleMeaning)))
              : glyph(t.glyph, target, t.direction),
        ),
        hide && !card.isReading ? '?' : t.glyph,
        target,
        t.direction,
        [
          if (card.isReading && hide) ...[
            line('what does it say?'),
            line('write it in ${card.hand?.name ?? 'your own hand'}', color: NotebookPalette.pencil),
          ] else ...[
          line(
            hide && card.hidesTransliteration
                ? (card.isDictation ? 'listen & write' : 'from meaning')
                : [
                    if (!hide && !card.isWord) t.name,
                    if (t.transliteration.isNotEmpty) '“${t.transliteration}”',
                  ].join('   '),
            script: card.isDictation && hide ? null : t.scriptCode,
          ),
          if (card.hand?.twinFont != null && !hide)
            FitLine(
              'in ${card.hand!.twinName}: ${card.hand!.twinGlyph}${card.isReading ? '   = ${t.exampleMeaning}' : ''}',
              key: const Key('hand-twin'),
              direction: TextDirection.ltr,
              minScale: 0.6,
              style: HandStyles.body(m).copyWith(fontFamilyFallback: [card.hand!.twinFont!, ...NotebookFonts.fallback]),
            )
          else
          line(
            [
              if (hide && !card.isDictation) 'from memory',
              if (hide && t.recallHint.isNotEmpty) t.recallHint,
              if (t.exampleWord.isNotEmpty && !hide) t.exampleWord,
              if (t.exampleTransliteration.isNotEmpty && !hide) '(${t.exampleTransliteration})',
              if (t.exampleMeaning.isNotEmpty) '= ${t.exampleMeaning}',
            ].join(' '),
            script: t.scriptCode,
          ),
          ],
        ],
        2,
      ),
      // For tails that hang below the line (م ي ح).
      const BlankLine(),
    ];
  }
}

/// The hand asked for, at the end of the label line: two letters in it and
/// its name. A tap asks the card in the other hand; written there already or
/// not, nothing is counted for the hand left.
class _HandTag extends StatelessWidget {
  const _HandTag({required this.hand, required this.scriptCode, required this.direction, this.onTap});

  final HandTagView hand;
  final String scriptCode;
  final TextDirection direction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final color = onTap == null ? NotebookPalette.pencil : NotebookPalette.ink;
    final written = Text(hand.name, style: HandStyles.small(m, color: color));
    // Underlined like the other things to tap.
    final name = onTap == null ? written : HandUnderline(arrow: false, color: color, seed: hand.name, child: written);
    return Semantics(
      identifier: 'hand-tag',
      button: onTap != null,
      onTap: onTap,
      label: onTap == null ? 'in ${hand.name}' : 'in ${hand.name}, write it in ${hand.otherName} instead',
      excludeSemantics: true,
      child: GestureDetector(
        key: const Key('hand-tag'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: m.lineSpacing,
          constraints: const BoxConstraints(minWidth: 72),
          padding: EdgeInsets.symmetric(horizontal: m.lineSpacing * 0.3),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hand.sample,
                textDirection: direction,
                style: _scriptIn(hand.fontFamily, scriptCode, m.lineSpacing * 0.6).copyWith(color: color),
              ),
              SizedBox(width: m.lineSpacing * 0.2),
              if (hand.changed) Highlighter(color: NotebookPalette.yellow, seed: hand.name, child: name) else name,
            ],
          ),
        ),
      ),
    );
  }
}

/// How far an Arabic [text] reaches above and below its line, in em
/// (measured on Amiri), or null when it stays within the usual box: a tail
/// goes deep only on the last letter (م ي ح), a hamza tops an alef.
({double up, double down})? arabicReach(String text) {
  if (!text.runes.any((r) => r >= 0x0621 && r <= 0x06D3)) return null;
  final last = text.substring(text.length - 1);
  final up = text.contains(RegExp('[أإ]')) ? 1.03 : (text.contains(RegExp('[آك]')) ? 0.93 : 0.82);
  final down = text.endsWith('لم') ? 0.74 : 'جحخعغمي'.contains(last) ? 0.6 : ('سشلنىئ'.contains(last) ? 0.38 : 0.3);
  return (up: up, down: down);
}

/// The letter size and the ruled line, as shares of the lesson box's side,
/// that keep a text of this [reach] inside it. The usual box: letters of 0.8,
/// the line at 0.75.
({double unit, double line}) lineFor(({double up, double down})? reach) {
  if (reach == null) return (unit: 0.8, line: 0.75);
  final total = reach.up + reach.down;
  final unit = math.min(0.8, 0.96 / total);
  final slack = 0.96 - total * unit;
  return (unit: unit, line: 0.02 + slack / 2 + reach.up * unit);
}

/// The lesson box of a writing slot of [size]: a square at the left side,
/// for right-to-left scripts too (the page's right edge leaves the hand no
/// room to rest). [square]: Han/kana cell, glyph centred, CJK
/// baseline (≈ 0.88 em below the em top).
///
/// A word ([chars] > 1) gets a box as wide as the word needs, shrunk to
/// fit the slot: the grader renders the whole word into the same frame.
/// [ems]: the word's measured width in its model font, in em (the trace
/// and the grader's reference then stay inside the box, whatever the
/// letters' widths); without it about 0.6 em a letter, 1 em for Han and
/// kana.
///
/// [reach]: how far the text goes above and below its line ([arabicReach]):
/// the line and the letter size are set so that tails, dots and hamzas stay
/// inside the box, for the learner and for the grader's model alike.
///
/// [maxSide]: the physical writing size (`writing_size.dart`) in logical
/// px; the box is no taller than that, centred in the slot.
///
/// [inset]: keeps the box's top-left corner this far below the slot's top
/// (four times that from its left) instead, so boxes of all sizes start at
/// the same place on the page.
LessonFrame slotFrame(
  Size size, {
  bool square = false,
  ({double up, double down})? reach,
  int chars = 1,
  double? ems,
  double? maxSide,
  double? inset,
}) {
  final pad = size.height * 0.05;
  final side = math.max(
    1.0,
    math.min(math.min(size.height - 2 * pad, size.width - 2 * pad), maxSide ?? double.infinity),
  );
  final centred = (size.height - side) / 2;
  final top = inset == null ? centred : math.min(inset, centred);
  final leftGap = inset == null ? pad * 2 : inset * 4;
  final (unit: share, :line) = lineFor(reach);
  final size0 = side * share;
  if (chars > 1) {
    final em = square ? 1.0 : 0.6;
    var unit = size0;
    var width = (ems ?? chars * em) * unit + unit * 0.5;
    final maxWidth = math.max(side, size.width - 4 * pad);
    if (width > maxWidth) {
      unit *= maxWidth / width;
      width = maxWidth;
    }
    width = math.max(width, side);
    final left = math.min(leftGap, math.max(0.0, size.width - width));
    return LessonFrame(
      left: left,
      top: top,
      width: width,
      height: side,
      baselineY: square ? top + (side - unit) / 2 + unit * 0.88 : top + side * line,
      unit: unit,
    );
  }
  final left = math.min(leftGap, math.max(0.0, size.width - side));
  final unit = size0;
  return LessonFrame(
    left: left,
    top: top,
    width: side,
    height: side,
    baselineY: square ? top + side * 0.1 + unit * 0.88 : top + side * line,
    unit: unit,
  );
}

/// The em square inside [f] where `GuidePainter` draws the `0.8 * side` trace
/// font and `ReferenceMask.fromStrokes` maps em-space 0..1 stroke medians.
Rect refEmBox(LessonFrame f) => Rect.fromLTWH(f.centerX - f.unit / 2, f.baselineY - 0.88 * f.unit, f.unit, f.unit);

/// One writing slot: the ink surface over the rules, with a faint model to
/// trace (demo/trace levels), the model in the margin (copy level), the
/// stroke-order demo when asked, and a start arrow for right-to-left scripts.
class PracticeSlotView extends StatelessWidget {
  const PracticeSlotView({
    super.key,
    required this.ink,
    required this.direction,
    required this.guide,
    required this.guideScript,
    required this.level,
    this.modelFont,
    this.square = false,
    this.brushKind = BrushKind.pressurePen,
    this.nibAngle,
    this.cellPx,
    this.brushScale = 1,
    this.demo,
    this.demoRun = 0,
    this.revealGuide = false,
    this.traceOverride,
    this.resetButtons,
    this.mark,
    this.strokeHint,
    this.showModel = false,
  });

  final InkController ink;
  final TextDirection direction;
  final String guide;
  final String guideScript;
  final AssistanceLevel level;
  final String? modelFont;
  final bool square;
  final BrushKind brushKind;
  final double? nibAngle;

  /// The lesson box's side in logical px (null: fill the slot).
  final double? cellPx;
  final double brushScale;
  final StrokeDemoView? demo;
  final int demoRun;
  final bool revealGuide;
  final bool? traceOverride;
  final Widget? resetButtons;

  /// Feedback on the attempt in this slot: its ✓ / ✗ is marked on the
  /// attempt itself, at the outer top corner of the lesson box, in the
  /// verdict's pen.
  final AttemptFeedbackView? mark;
  /// Trace-level hint: the expected next stroke, in pencil.
  final StrokeHintView? strokeHint;

  /// Show the model placed on the checked attempt ([mark]'s highlight).
  final bool showModel;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final rtl = direction == TextDirection.rtl;
    final guideSize = m.lineSpacing * 1.8;
    final font = modelFont ?? fontFamilyFor(guideScript);
    final trace = traceOverride ?? (level == Assistance.trace || level == Assistance.demo);
    final glyphStyle = TextStyle(fontFamily: font, fontFamilyFallback: NotebookFonts.fallback, height: 1.0);
    final chars = guide.runes.length;
    // A word's box is measured in its model font (at 100 px: em = w / 100).
    final ems = chars > 1 ? FitLine.widthOf(guide, glyphStyle.copyWith(fontSize: 100), direction) / 100 : null;
    return PageRow(
      margin: resetButtons != null
          ? Align(alignment: Alignment.topRight, child: FittedBox(fit: BoxFit.scaleDown, child: resetButtons))
          : level == Assistance.copy
          ? Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 6),
                // A word shrinks to the margin's width instead of wrapping
                // down the page.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topRight,
                  child: Text.rich(
                    piecesSpan(
                      guide,
                      HandStyles.script(
                        guideScript,
                        guideSize * 0.8,
                        color: NotebookPalette.pencil,
                      ).copyWith(fontFamily: font),
                    ),
                    key: const Key('copy-model'),
                    textDirection: direction,
                    maxLines: 1,
                    softWrap: false,
                  ),
                ),
              ),
            )
          : null,
      child: LayoutBuilder(
        builder: (context, c) {
          final frame = slotFrame(c.biggest, square: square, reach: arabicReach(guide), chars: chars, ems: ems, maxSide: cellPx, inset: m.lineSpacing * 0.1);
          final box = Rect.fromLTWH(frame.left, frame.top, frame.width, frame.height);
          final emRect = refEmBox(frame);
          final brush = brushFor(
            brushKind,
            color: NotebookPalette.ink,
            size: ScriptStyle.brushSizeFor(brushKind, unit: frame.unit, scale: brushScale),
            nibAngle: nibAngle,
          );
          return Stack(
            fit: StackFit.expand,
            children: [
              TweenAnimationBuilder<double>(
                duration: Duration(milliseconds: reduceMotionOf(context) ? 0 : 360),
                tween: Tween(end: revealGuide ? 1.0 : 0.0),
                builder: (context, opacity, _) => WritingCanvas(
                controller: ink,
                brush: brush,
                guide: square ? GuideKind.miZiGe : GuideKind.box,
                frame: frame,
                semanticsIdentifier: semanticsIdOf(key),
                traceGlyph: trace || (revealGuide && opacity > 0) ? guide : null,
                glyphDirection: direction,
                glyphStyle: glyphStyle.copyWith(
                  fontSize: frame.unit,
                  color: Color.fromARGB(trace ? 51 : (opacity * 51).round(), 0, 0, 0),
                ),
                ),
              ),
              if (mark?.highlight case final h? when h.hasErrors || showModel && h.hasModel)
                IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      key: const Key('error-highlight'),
                      painter: ErrorHighlightPainter(
                        highlight: h,
                        box: box,
                        unit: frame.unit,
                        baselineY: frame.baselineY,
                        showModel: showModel,
                        modelFont: font,
                        direction: direction,
                      ),
                      size: Size.infinite,
                    ),
                  ),
                ),
              if (demo != null)
                StrokeOrderDemo(
                  key: ValueKey('stroke-demo-$demoRun'),
                  demo: demo!,
                  box: demo!.cellSpace ? box : emRect,
                ),
              if (strokeHint != null && traceOverride != false)
                IgnorePointer(
                  child: CustomPaint(
                    key: Key('stroke-hint-${strokeHint!.index}'),
                    painter: StrokeHintPainter(strokeHint!.median, strokeHint!.cellSpace ? box : emRect),
                    size: Size.infinite,
                  ),
                ),
              if (mark case final fb?)
                Positioned(
                  left: math.min(box.right - box.height * 0.1, c.maxWidth - box.height * 0.4),
                  top: box.top,
                  width: box.height * 0.4,
                  height: box.height * 0.4,
                  child: IgnorePointer(
                    child: PenMark(
                      key: const Key('attempt-mark'),
                      correct: fb.legible,
                      tone: fb.verdictTone,
                      size: box.height * 0.4,
                    ),
                  ),
                ),
              // Where a right-to-left line starts: beside the box, low, clear
              // of the ✓ at its top corner.
              if (rtl)
                Positioned(
                  left: math.min(box.right + 4, c.maxWidth - m.smallSize * 1.2),
                  top: box.bottom - m.smallSize * 1.6,
                  child: IgnorePointer(child: Text('←', style: HandStyles.small(m))),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// The teacher's coloured pens: ✓ / ✗ and the verdict, the pace, at most
/// two notes, and the learner's thumbs on how the attempt looks (trains the
/// preference model). Each item is written in the pen of its tone: red
/// mistakes, amber maybes on a highlighter swash, green good, blue
/// excellent. The verdict line has the full width; the thumbs sit at the
/// end of the notes line, and both lines shrink to fit rather than clip.
class _Feedback extends StatelessWidget {
  const _Feedback({required this.fb, required this.vm});

  final AttemptFeedbackView fb;
  final PracticeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final pace = fb.paceRatio == null ? null : '${fb.paceRatio!.toStringAsFixed(1)}× the expected time';
    final paceText = [?pace, ?fb.paceNote].join(' · ');
    TextStyle pen(FeedbackTone t) => HandStyles.body(m, color: FeedbackInk.of(t));
    Widget fit(Widget child) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: child,
    );
    return PageRow(
      key: const Key('feedback'),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PenMark(
            key: Key(fb.legible ? 'verdict-correct' : 'verdict-wrong'),
            correct: fb.legible,
            tone: fb.verdictTone,
            size: m.lineSpacing * 1.6,
          ),
          SizedBox(width: m.lineSpacing * 0.3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OnRules(
                  child: fit(
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: fb.verdictWord, style: pen(fb.verdictTone)),
                          if (paceText.isNotEmpty) ...[
                            TextSpan(text: ' · ', style: HandStyles.body(m, color: NotebookPalette.pencil)),
                            TextSpan(text: paceText, style: pen(fb.paceTone)),
                          ],
                        ],
                      ),
                      key: const Key('feedback-verdict'),
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
                // One line, shrunk to fit: the feedback box is two lines
                // high, and wrapped notes would be clipped on a phone.
                OnRules(
                  child: Row(
                    children: [
                      Expanded(
                        child: fit(
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (final (i, h) in fb.hints.take(2).indexed) ...[
                                if (i > 0) SizedBox(width: m.lineSpacing * 0.6),
                                PenNote(h.text, key: Key('feedback-note-$i'), tone: h.tone, circled: true),
                              ],
                              if (fb.spokenGloss != null && fb.spokenGloss!.isNotEmpty) ...[
                                if (fb.hints.isNotEmpty) SizedBox(width: m.lineSpacing * 0.6),
                                Text(
                                  fb.spokenGloss!,
                                  key: const Key('feedback-spoken-gloss'),
                                  style: HandStyles.small(m, color: NotebookPalette.pencil),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (fb.legible) ...[
                        SizedBox(width: m.lineSpacing * 0.3),
                        ThumbDoodle(
                          key: const Key('rate-up'),
                          up: true,
                          chosen: vm.rating == true,
                          size: m.lineSpacing * 0.8,
                          onTap: () => vm.rate(vm.rating == true ? null : true),
                        ),
                        SizedBox(width: m.lineSpacing * 0.2),
                        ThumbDoodle(
                          key: const Key('rate-down'),
                          up: false,
                          chosen: vm.rating == false,
                          size: m.lineSpacing * 0.8,
                          onTap: () => vm.rate(vm.rating == false ? null : false),
                        ),
                      ],
                    ],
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

// ------------------------------------------------------------ placement and rounds

/// "Where do you start?": for each new script the learner circles "never
/// written it", "a little" or "I can write it", then ticks "start writing".
/// Nothing circled is fine: the first cards find the level.
class _PlacementPage extends StatelessWidget {
  const _PlacementPage({required this.vm, required this.view, required this.side});

  final PracticeViewModel vm;
  final PlacementView view;
  final PageSide side;

  static const _choices = [
    (SelfReport.never, 'never written it'),
    (SelfReport.little, 'a little'),
    (SelfReport.fluent, 'I can write it'),
  ];

  @override
  Widget build(BuildContext context) {
    final intro = <Widget>[
      const PageTitle('Practice', margin: MarginNote('new!')),
      const Heading('Where do you start?', highlight: NotebookPalette.yellow),
      const PencilLine('circle how well you write each script; a few letters will check it.'),
      const PencilLine('not sure? just start: the first cards find your level.'),
    ];
    final start = CheckLine(
      key: const Key('placement-start'),
      boxKey: const Key('placement-start-box'),
      label: 'start writing',
      value: false,
      onChanged: (_) => vm.startPractice(),
    );
    final rows = <Widget>[
      for (final s in view.scripts) ...[
        PageRow(
          child: OnRules(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: s.name, style: HandStyles.body(RulesScope.of(context))),
                  TextSpan(
                    text: '   ${s.sample}',
                    style: HandStyles.script(s.scriptCode, RulesScope.of(context).bodySize, color: NotebookPalette.pencil),
                  ),
                ],
              ),
              maxLines: 1,
            ),
          ),
        ),
        InlineRow(
          children: [
            for (final (r, label) in _choices)
              Circled(
                key: Key('placement-${s.id}-${r.jsonName}'),
                seed: '${s.id}$label',
                selected: s.choice == r,
                semanticLabel: '${s.name}: $label',
                onSelected: () => vm.choosePlacement(s.id, s.choice == r ? null : r),
                child: Text(label, style: HandStyles.small(RulesScope.of(context))),
              ),
          ],
        ),
      ],
      const BlankLine(),
      start,
    ];
    return switch (side) {
      PageSide.left => RuledPage(children: intro),
      PageSide.right => RuledPage(key: const Key('placement'), children: [const BlankLine(), ...rows]),
      PageSide.single => RuledPage(key: const Key('placement'), children: [...intro, ...rows]),
    };
  }
}

/// The end of a round: what was done, and a box to tick for another round
/// (practice never runs dry).
class _RoundEndPage extends StatelessWidget {
  const _RoundEndPage({required this.vm, required this.view, required this.side});

  final PracticeViewModel vm;
  final RoundEndView view;
  final PageSide side;

  @override
  Widget build(BuildContext context) {
    final summary = <Widget>[
      const PageTitle('Practice', margin: MarginNote('well done!')),
      const Heading('Round done', highlight: NotebookPalette.lime),
      PencilLine('${view.cards} cards written', key: const Key('round-cards')),
      if (view.learned > 0) ...[
        PencilLine('${view.learned} new letter${view.learned == 1 ? '' : 's'} learned'),
        PageRow(child: _LearnedGlyphs(view.learnedGlyphs)),
      ],
      if (view.words > 0) PencilLine('${view.words} words written'),
      if (view.waiting.isNotEmpty) PencilLine('also waiting: ${view.waiting.join(' · ')}', key: const Key('round-waiting')),
    ];
    final more = <Widget>[
      const BlankLine(),
      CheckLine(
        key: const Key('another-round'),
        boxKey: const Key('another-round-box'),
        label: 'another round',
        value: false,
        onChanged: (_) => vm.anotherRound(),
      ),
      const PencilLine('or turn to another page: your progress is saved'),
    ];
    return switch (side) {
      PageSide.left => RuledPage(children: summary),
      PageSide.right => RuledPage(key: const Key('round-end'), children: more),
      PageSide.single => RuledPage(key: const Key('round-end'), children: [...summary, ...more]),
    };
  }
}

/// The letters learned this round, written out under a highlighter stroke.
class _LearnedGlyphs extends StatelessWidget {
  const _LearnedGlyphs(this.glyphs);

  final List<(String, String)> glyphs;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Wrap(
        key: const Key('round-learned'),
        spacing: m.lineSpacing * 0.3,
        children: [
          for (final (glyph, script) in glyphs)
            Highlighter(
              seed: 'learned-$glyph',
              color: NotebookPalette.lime,
              child: HandText(glyph, scriptCode: script, maxLines: 1),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------ calibration

const _calibrationIntro = <Widget>[
  PageTitle('Practice', margin: MarginNote('first!')),
  Heading('My pace', highlight: NotebookPalette.yellow),
  PencilLine('before the first lesson, write a few letters you know, at your normal speed.'),
  PencilLine('this sets how long a new letter should take you: nobody is timed against anyone else.'),
];

/// The calibration task: one familiar letter at a time in a writing slot,
/// "done" after each (practice-session spec, "Baseline calibration").
class _CalibrationPage extends StatelessWidget {
  const _CalibrationPage({required this.vm, required this.cal, required this.intro});

  final PracticeViewModel vm;
  final CalibrationView cal;
  final bool intro;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return RuledSheet(
      child: Column(
        key: const Key('calibration'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (intro) ...[
            const PageTitle('Practice', margin: MarginNote('first!')),
            const PencilLine('write each letter you know, at your normal speed'),
          ] else ...[
            const BlankLine(),
            const Heading('Measure my pace', highlight: NotebookPalette.yellow),
          ],
          PageRow(
            margin: MarginNote('${cal.index + 1}/${cal.total}', color: NotebookPalette.pencil),
            child: OnRules(
              child: Text(
                'write  ${cal.letter}',
                key: const Key('calibration-letter'),
                style: HandStyles.body(m).copyWith(fontSize: m.lineSpacing * 0.9),
              ),
            ),
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                // A roughly square writing box: as tall as about three
                // quarters of the width allows (so it grows on tablets), at
                // least three lines, in whole lines so the rows below stay
                // on the rules, and never more than the page has left.
                final room = math.max(2, (c.maxHeight / m.lineSpacing).floor() - 1);
                final wanted = math.max(3, (c.maxWidth * 0.75 / m.lineSpacing).floor());
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: math.min(room, wanted) * m.lineSpacing,
                    child: PracticeSlotView(
                      key: const Key('slot-calibration'),
                      ink: vm.inkFor(PracticeSlot.target),
                      direction: TextDirection.ltr,
                      guide: cal.letter,
                      guideScript: 'Latn',
                      level: Assistance.recall,
                    ),
                  ),
                );
              },
            ),
          ),
          PageRow(
            child: SizedBox(
              height: m.lineSpacing,
              child: Align(
                alignment: AlignmentDirectional.bottomStart,
                child: ScribbleButton(
                  key: const Key('calibration-done'),
                  label: cal.index + 1 == cal.total ? 'done: start!' : 'done',
                  onPressed: vm.calibrationNext,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The check tick while an automatic check is pending: a thin pencil arc
/// around it fills over the wait (practice-session spec, "Check tick as
/// check now"). Nothing animates when no check is pending.
class PendingCheckArc extends StatelessWidget {
  const PendingCheckArc({super.key, required this.pending, required this.child});

  final AutoCheckView? pending;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = pending;
    if (p == null) return child;
    if (p.held || p.wait <= Duration.zero) {
      return CustomPaint(foregroundPainter: PencilArcPainter(p.held ? 0.15 : 1), child: child);
    }
    return TweenAnimationBuilder<double>(
      key: ValueKey(p),
      tween: Tween(begin: 0, end: 1),
      duration: p.wait,
      builder: (context, v, child) =>
          CustomPaint(key: const Key('practice-check-arc'), foregroundPainter: PencilArcPainter(v), child: child),
      child: child,
    );
  }
}

/// A thin pencil arc, [progress] of a loop around the child (clockwise from
/// the top left, as a pencil would circle a word).
class PencilArcPainter extends CustomPainter {
  PencilArcPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final r = Rect.fromLTWH(-4, -2, size.width + 8, size.height + 4);
    final paint = Paint()
      ..color = NotebookPalette.pencil
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, -math.pi * 0.8, 2 * math.pi * progress.clamp(0.0, 1.0), false, paint);
  }

  @override
  bool shouldRepaint(PencilArcPainter old) => old.progress != progress;
}

/// The expected next stroke of the trace-level hint, in [box]: a graphite
/// pencil line over the "maybe" highlighter swash (the same amber marker as
/// a maybe note), with the pen-down point dotted in the amber pen.
class StrokeHintPainter extends CustomPainter {
  StrokeHintPainter(this.median, this.box);

  final List<Offset> median;
  final Rect box;

  @override
  void paint(Canvas canvas, Size size) {
    if (median.length < 2) return;
    final path = Path();
    Offset map(Offset p) => Offset(box.left + p.dx * box.width, box.top + p.dy * box.height);
    path.moveTo(map(median.first).dx, map(median.first).dy);
    for (final p in median.skip(1)) {
      final q = map(p);
      path.lineTo(q.dx, q.dy);
    }
    final w = math.max(3.0, box.width * 0.05);
    final swash = FeedbackInk.highlightOf(FeedbackTone.maybe);
    if (swash != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = swash.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 2.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = NotebookPalette.pencil.withValues(alpha: 0.7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    // The start, where the pen goes down.
    canvas.drawCircle(map(median.first), math.max(3, box.width * 0.035), Paint()..color = FeedbackInk.of(FeedbackTone.maybe));
  }

  @override
  bool shouldRepaint(StrokeHintPainter old) => old.median != median || old.box != box;
}
