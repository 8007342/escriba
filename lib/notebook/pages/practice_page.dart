import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/guide_heights.g.dart';
import '../../app/platform/viewport.dart' show platformPrefersCoarsePointer;
import '../../app/writing_size.dart';
import '../../app/view_models.dart';
import '../../ink/ink_surface.dart' show GuideKind;
import '../../ink/writing_canvas.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';
import 'card/ask_line.dart';
import 'card/card_ask.dart';
import 'card/card_layout.dart';
import 'card/card_theme.dart';
import 'card/erased_ink.dart';
import 'card/hand_fade.dart';
import 'card/kind_icons.dart';
import 'card/lift_hint.dart';
import 'card/look_alikes.dart';
import 'card/praise_note.dart';
import 'card/rail.dart';
import 'card/slot_layers.dart';
import 'card/spot.dart';
import 'card/word_art.dart';
import 'common.dart';
import 'error_highlight.dart';
import 'fluency_strip.dart';
import 'pages.dart';
import 'scene_illustration.dart';

export 'card/card_layout.dart' show arabicReach, lineFor, refEmBox, slotFrame;
export 'card/rail.dart' show PencilArcPainter, PendingCheckArc;
export 'common.dart' show FitLine, piecesSpan;

/// The card keeps its model hidden now: until the check on a memory card,
/// and once the pen is down on a cover-write-compare card.
bool hidesModelNow(PracticeViewModel vm, PromptCardView card) =>
    (card.hidesModel || (card.level == Assistance.coverWriteCompare && vm.cwcCovered)) && vm.feedback == null;

/// The practice spread. Landscape: about the card on the left page, writing
/// on the right. Portrait: all on one page.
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
        final round = vm.roundEnd;
        if (round != null) return _RoundEndPage(vm: vm, view: round, side: side);
        final card = vm.card;
        if (card == null) {
          return NothingToLearn(title: 'Practice', onLanguages: onLanguages);
        }
        return switch (side) {
          PageSide.left => LayoutBuilder(
            builder: (context, c) {
              final l = RulesScope.of(context).lineSpacing;
              // Whole rows only: what does not fit is below, not cut in half.
              final rows = (c.maxHeight / l + 0.01).floor();
              return Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  // With the last rule itself.
                  height: math.min(rows * l + 3, c.maxHeight),
                  child: RuledPage(children: _promptRows(context, card, hide: hidesModelNow(vm, card), tight: rows < 17)),
                ),
              );
            },
          ),
          PageSide.right => _WritingPage(vm: vm, card: card, portrait: false),
          PageSide.single => _WritingPage(vm: vm, card: card, portrait: true),
        };
      },
    );
  }

  /// [tight]: the page has few rows, so none stays blank.
  List<Widget> _promptRows(BuildContext context, PromptCardView card, {bool hide = false, bool tight = false}) {
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    final what = card.isWord ? 'new word' : 'new letter';
    final showKnown = card.knownReference == KnownReferenceMode.full || vm.hintRevealed;
    // On a page of few rows one line says it.
    final showKnownFull = showKnown && !tight;
    final showKnownSubtle = showKnown && tight || card.knownReference == KnownReferenceMode.subtle && !vm.hintRevealed;
    final theme = CardTheme.of(card);
    final asks = hide && !card.isReading;
    final more = [
      if ((!hide || card.isWord) && card.enrichment != null && !card.enrichment!.isEmpty) ..._enrichmentBlock(context, card.enrichment!),
    ];
    return [
      PageTitle(theme.titleOf(card), color: theme.color, margin: MarginNote(card.level.label, key: const Key('assistance-level'))),
      if (showKnownFull) ...[
        PencilLine(card.isWord ? 'in ${card.knownScriptName} letters' : 'you know  (${card.knownScriptName})'),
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
        beta: t.beta,
        margin: MarginNote(t.scriptName, color: NotebookPalette.pencil),
      ),
      if (card.clozeScene != null) ..._clozePrompt(context, card.clozeScene!, t.scriptCode),
      // Right under the word that was tapped.
      if (vm.activeMarginGloss != null) _marginGlossBanner(context, vm.activeMarginGloss!),
      if (card.morphLine != null) ..._morphLinePrompt(context, card.morphLine!, t.scriptCode),
      if (card.fluencyStrip != null) FluencyStripRow(strip: card.fluencyStrip!, scriptCode: t.scriptCode),
      PageRow(
        child: _GlyphBlock(
          // On a memory card the notes stand alone: the answer is hidden.
          glyph: asks ? null : t.glyph,
          lead: asks ? _KindLead(card: card) : null,
          fontFamily: t.promptFont,
          secondHand: card.hand?.second ?? false,
          scriptCode: t.scriptCode,
          direction: t.direction,
          lines: [
            if (card.isReading && hide) const _Line('what does it say?', pencil: true),
            if (asks && theme == CardTheme.hear) _Line(askOf(card), pencil: true),
            if (asks && theme == CardTheme.name) _Line('called ${spokenName(t)}'),
            if (card.hand?.twinFont != null && !hide) _Line('in ${card.hand!.twinName}: ${card.hand!.twinGlyph}', fontFamily: card.hand!.twinFont, key: const Key('hand-twin')),
            if (!card.isWord && !hide) _Line(t.name, scriptCode: t.scriptCode),
            if (!card.isWord && !hide && falseTwinOf(t.glyph) != null) _Line('looks like a Latin ${falseTwinOf(t.glyph)}, but is not', key: const Key('false-twin')),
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
            if (t.exampleMeaning.isNotEmpty && !(card.isReading && hide) && (card.isWord || card.hand?.twinFont == null))
              _Line(_meaningLine(card, theme, hide), pencil: true),
          ],
        ),
      ),
      if (!tight) ...more,
      if (!(card.isReading && hide)) PageRow(
        child: SizedBox(
          height: m.lineSpacing,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
              ScribbleButton(
                key: const Key('practice-hear'),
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
      ),
      if (vm.styles.isNotEmpty && !asks) ...[
        if (!tight) const BlankLine(),
        PencilLine('which hand do you like?', margin: MarginNote('style', color: NotebookPalette.pencil)),
        for (final st in vm.styles) _StyleVote(vm: vm, style: st, size: m.lineSpacing * 0.62),
      ],
      // What may not fit comes last; the page scrolls.
      if (tight) ...more,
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
              HandText(
                  'IPA  ${e.ipa!}',
                key: const Key('enrichment-ipa'),
                style: HandStyles.small(m, color: NotebookPalette.pencil),
              ),
            if ((e.etymology != null && e.etymology!.isNotEmpty) ||
                (e.morphology != null && e.morphology!.isNotEmpty))
              HandText(
                  [if (e.morphology != null) e.morphology!, if (e.etymology != null) e.etymology!].join(' · '),
                key: const Key('enrichment-etymology'),
                style: HandStyles.small(m, color: NotebookPalette.ink),
              ),
            if (e.echoes.isNotEmpty)
              HandText(
                  'echoes: ${e.echoes.map((x) => '${x.text} (${x.translit})').join(' ↔ ')}',
                key: const Key('enrichment-echoes'),
                style: HandStyles.small(m, color: NotebookPalette.pencil),
              ),
            if (e.idioms.isNotEmpty || e.examples.isNotEmpty)
              HandText(
                  e.idioms.isNotEmpty ? e.idioms.first : e.examples.first,
                key: const Key('enrichment-idioms'),
                style: HandStyles.small(m, color: NotebookPalette.pencil),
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
            HandText(
              [line.root, if (line.title.isNotEmpty) line.title].join('  ·  '),
              style: HandStyles.small(m, color: NotebookPalette.pencil),
            ),
            // Each on the rules, so that a second row falls on the next one.
            Wrap(
              spacing: 8,
              children: [
                for (final (i, st) in line.steps.indexed) ...[
                  if (i > 0) OnRules(hug: true, child: Text('→', style: HandStyles.small(m, color: NotebookPalette.pencil))),
                  OnRules(
                    hug: true,
                    child: Text(
                      st.meaning.isEmpty ? st.text : '${st.text} (${st.meaning})',
                      key: Key('morph-step-$i'),
                      style: HandStyles.script(
                        scriptCode,
                        m.smallSize * (i == line.activeIndex ? 1.15 : 0.95),
                        color: i == line.activeIndex ? NotebookPalette.ink : NotebookPalette.pencil,
                      ),
                    ),
                  ),
                ],
              ],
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
            Wrap(
              spacing: 6,
              children: [
                for (final (i, tok) in tokens.indexed)
                  if (tok.contains('_'))
                    OnRules(
                    hug: true,
                      child: Text(
                        tok,
                        key: Key('cloze-blank-$i'),
                        style: HandStyles.body(m, color: NotebookPalette.redPen),
                      ),
                    )
                  else
                    GestureDetector(
                      key: Key('reading-word-$i'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => vm.lookupReadingWord(tok.replaceAll(RegExp(r'[،。؟?!.,]'), '')),
                      child: OnRules(
                    hug: true,
                        child: Text(
                          tok,
                          style: HandStyles.script(scriptCode, m.bodySize, color: NotebookPalette.ink).copyWith(
                            decoration: TextDecoration.underline,
                            decorationStyle: TextDecorationStyle.dotted,
                            decorationColor: NotebookPalette.pencil,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
            HandText(
                'blank ${scene.activeBlankIndex + 1}/${scene.blanks.length}: ${scene.blanks[scene.activeBlankIndex]}  ·  ${scene.meaning}',
                style: HandStyles.small(m, color: NotebookPalette.pencil),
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
            child: HandText(
                '${gloss.word}${gloss.translit.isNotEmpty ? ' (${gloss.translit})' : ''}${gloss.meaning.isNotEmpty ? ' = ${gloss.meaning}' : ''}',
                style: HandStyles.small(m, color: NotebookPalette.ink),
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

/// What the word means. On a card that hides a letter it is said to be the
/// meaning of the example, not of the letter.
String _meaningLine(PromptCardView card, CardTheme theme, bool hide) {
  final t = card.target;
  if (card.isWord || !hide || t.exampleWord.isEmpty || theme == CardTheme.meaning) return '= ${t.exampleMeaning}';
  if (theme == CardTheme.missing) return 'the word means “${t.exampleMeaning}”';
  final word = card.hidesTransliteration ? '' : t.exampleTransliteration;
  return word.isEmpty ? 'it is in the word for “${t.exampleMeaning}”' : 'as in $word = ${t.exampleMeaning}';
}

/// In the place of a hidden letter: the card's icon on its marker.
class _KindLead extends StatelessWidget {
  const _KindLead({required this.card});

  final PromptCardView card;

  @override
  Widget build(BuildContext context) {
    final side = RulesScope.of(context).lineSpacing * 2;
    final theme = CardTheme.of(card);
    return SizedBox.square(
      dimension: side,
      child: Highlighter(
        color: theme.color,
        seed: 'lead-${theme.name}',
        child: Padding(padding: EdgeInsets.all(side * 0.1), child: CustomPaint(painter: KindIconPainter(theme))),
      ),
    );
  }
}

/// A big glyph with its notes on the rules beside it.
class _GlyphBlock extends StatelessWidget {
  const _GlyphBlock({
    required this.glyph,
    required this.scriptCode,
    required this.lines,
    this.direction,
    this.fontFamily,
    this.secondHand = false,
    this.lead,
  });

  /// Stands in the place of a hidden [glyph], two rules high.
  final Widget? lead;

  /// [glyph] is in the script's second hand.
  final bool secondHand;

  /// Font of [glyph] (null: the script's own).
  final String? fontFamily;

  /// Null: only the notes.
  final String? glyph;
  final String scriptCode;
  final List<_Line> lines;
  final TextDirection? direction;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final big = m.lineSpacing * 2.4;
    final glyph = this.glyph;
    if (glyph == null) {
      final notes = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [for (final l in lines) _line(context, l)]);
      if (lead == null) return notes;
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [lead!, SizedBox(width: m.lineSpacing * 0.4), Expanded(child: notes)],
      );
    }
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
              child: HandFade(
                second: secondHand,
                builder: (context, shown) => Opacity(
                  opacity: shown,
                  child: FitLine(glyph, direction: direction, style: scriptIn(fontFamily, scriptCode, big)),
                ),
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
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Highlighter(
                color: l.color!,
                seed: l.text,
                child: Text(l.text.substring(0, n), style: style),
              ),
              Text(l.text.substring(n), style: style, maxLines: 1, softWrap: false),
            ],
          ),
        ),
      );
    }
    if (l.scriptCode != null) {
      // A fading line is clipped above and below too, which cuts dots and
      // tails off: shrink it instead.
      return FitLine(l.text, key: l.key, style: style, direction: l.direction, minScale: 0.3);
    }
    // Long names and meanings go on to the next rule.
    return HandText(l.text, key: l.key, style: style, textDirection: l.direction);
  }
}

class _StyleVote extends StatelessWidget implements RuledRow {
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
              width: m.lineSpacing * 2.6,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(style.name, style: HandStyles.small(m), maxLines: 1),
              ),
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

/// The writing page: what to write, the box and its icons, all placed by
/// [CardLayout]. Never scrolls: the pen owns it.
class _WritingPage extends StatefulWidget {
  const _WritingPage({required this.vm, required this.card, required this.portrait});

  final PracticeViewModel vm;
  final PromptCardView card;

  /// The only page: it says in two lines what the left page says otherwise.
  final bool portrait;

  @override
  State<_WritingPage> createState() => _WritingPageState();
}

class _WritingPageState extends State<_WritingPage> {
  /// The learner's "show / hide model" choice for [_modelFor] (by default
  /// the model shows on a not-legible attempt only).
  bool? _modelChoice;
  AttemptFeedbackView? _modelFor;

  PromptCardView get card => widget.card;

  /// The lesson-box side in logical px (null: fill the slot), kept for the
  /// whole card (a reset included) and while either slot holds ink, so the
  /// box never resizes under the pen. Only the size setting changes it.
  double? _cellPx;
  PromptCardView? _cellCard;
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
      _cellSize = size;
      _cellCard = card;
    }
    return _cellPx;
  }

  /// The width of a word in its model font, in em (null: a letter).
  static double? _emsOf(String text, String font, TextDirection direction) => text.runes.length < 2
      ? null
      : FitLine.widthOf(text, _modelStyle(font).copyWith(fontSize: 100), direction) / 100;

  @override
  Widget build(BuildContext context) {
    final vm = widget.vm;
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    final pen = vm.quickSettings.pen;
    final left = pen.leftHanded;
    final fb = vm.feedback;
    final rtl = t.direction == TextDirection.rtl;
    if (!identical(_modelFor, fb)) {
      _modelFor = fb;
      _modelChoice = null;
    }
    final highlight = fb?.highlight;
    final hasModel = highlight != null && highlight.hasModel;
    final showModel = hasModel && (_modelChoice ?? (!fb!.legible || card.level == Assistance.coverWriteCompare && !highlight.ownShape));
    final hide = hidesModelNow(vm, card);
    final cell = _writingCell(context);
    final font = t.modelFontFamily ?? fontFamilyFor(t.scriptCode);
    final knownFont = fontFamilyFor(k.scriptCode);
    final canPeek = card.knownReference == KnownReferenceMode.hidden && !vm.hintRevealed;
    final sticker = StickerRoom.of(context);
    return LayoutBuilder(
      builder: (context, c) {
        final layout = CardLayout.of(
          page: c.biggest,
          m: m,
          marginX: m.marginX,
          leftHanded: left,
          portrait: widget.portrait,
          chars: t.glyph.runes.length,
          ems: _emsOf(t.glyph, font ?? '', t.direction),
          square: t.squareCell,
          cellPx: cell,
          reach: arabicReach(t.glyph),
          knownChars: card.showKnownSlot ? k.glyph.runes.length : 0,
          knownEms: card.showKnownSlot ? _emsOf(k.glyph, knownFont ?? '', TextDirection.ltr) : null,
        );
        // Never lets the answer of a card to read be heard before the check.
        final speaks = !(card.isReading && hide);
        final theme = CardTheme.of(card);
        Widget at(Rect r, Widget child) => Positioned.fromRect(rect: r, child: child);
        Widget margin(double top, Widget child) => Positioned(left: 0, top: top, width: m.marginX - 2, height: m.lineSpacing, child: child);
        final known = layout.known;
        return RuledSheet(
          clearings: layout.clearings,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (widget.portrait) ...[
                margin(sticker > 0 ? m.lineSpacing : 0, MarginNote(card.level.label, key: const Key('assistance-level'))),
                at(
                  Rect.fromLTRB(math.max(layout.title.left, sticker), layout.title.top, layout.title.right, layout.title.bottom),
                  OnRules(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      widthFactor: 1,
                      child: SharpieTitle(theme.titleOf(card), color: theme.color),
                    ),
                  ),
                ),
                at(layout.about, _About(card: card, vm: vm, hide: hide)),
              ],
              // A fingertip's height, over the free line below.
              at(
                Rect.fromLTRB(
                  layout.skips.left,
                  layout.skips.top,
                  layout.skips.right,
                  math.max(layout.skips.bottom, layout.skips.top + CardLayout.tap),
                ),
                _waysOut(context),
              ),
              margin(
                layout.notes.top,
                OnRules(
                  child: Align(
                    alignment: Alignment.centerRight,
                    heightFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text('${vm.done}/${vm.planned}', key: const Key('practice-tally'), style: HandStyles.small(m), maxLines: 1, softWrap: false),
                    ),
                  ),
                ),
              ),
              // Until the attempt is checked, the verdict's place holds the
              // question and the movement hint.
              at(
                layout.notes,
                IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: fb == null ? 1 : 0,
                    duration: Duration(milliseconds: fb == null || reduceMotion(context) ? 0 : 100),
                    child: AskLine(card: card, mirrored: left),
                  ),
                ),
              ),
              if (fb != null) at(layout.notes, _Feedback(fb: fb, vm: vm, portrait: widget.portrait)),
              if (known != null) ...[
                at(layout.knownLabel!, HandText('first ${k.glyph}, as you know it', maxLines: 1, style: HandStyles.small(m))),
                at(
                  known.surface,
                  PracticeSlotView(
                    key: const Key('slot-known'),
                    ink: vm.inkFor(PracticeSlot.known),
                    place: known,
                    direction: TextDirection.ltr,
                    text: k.glyph,
                    scriptCode: k.scriptCode,
                    guides: k.scriptCode == 'Latn' ? GuideKind.fourLine : null,
                    nibWidth: k.nibWidth,
                    nibAngle: k.nibAngle,
                    pen: pen,
                  ),
                ),
              ],
              at(
                layout.spot,
                WriteSpot(
                  key: const Key('write-spot'),
                  card: card,
                  mirrored: left,
                  covered: card.level == Assistance.coverWriteCompare && vm.cwcCovered && fb == null,
                  onSpeak: speaks ? vm.speakPrompt : null,
                  showArt: layout.drawing == null,
                  showNote: speaks && !const {CardTheme.hear, CardTheme.sound, CardTheme.name}.contains(theme) && !vm.quickSettings.ttsMuted,
                ),
              ),
              if ((layout.drawing, wordArtFor(card)) case (final room?, final art?)) at(room, WordArt(art)),
              at(layout.lift, LiftHint(key: const Key('lift-hint'), card: card)),
              at(
                layout.rail,
                CardRail(
                  columns: layout.railColumns,
                  shape: true,
                  onShape: vm.busy ? null : vm.startOverShape,
                  checked: fb != null,
                  pending: vm.autoCheck,
                  onCheck: vm.busy ? null : vm.submit,
                  onNext: vm.busy || fb == null || !(fb.legible || card.isReading || vm.inkFor(PracticeSlot.target).inkStrokes.isNotEmpty)
                      ? null
                      : vm.next,
                  onErase: vm.busy ? null : vm.resetInk,
                  hint: vm.hint,
                  canHint: canPeek,
                  strokesBeta: vm.demo?.beta ?? false,
                  onHint: () {
                    vm.hint.tap();
                    if (canPeek) vm.revealHint();
                  },
                  modelShown: showModel,
                  onModel: hasModel
                      ? () {
                          vm.cancelAutoAdvance();
                          setState(() => _modelChoice = !showModel);
                        }
                      : null,
                ),
              ),
              at(
                layout.target.surface,
                PracticeSlotView(
                  key: Key(rtl ? 'slot-target-rtl' : 'slot-target'),
                  ink: vm.inkFor(PracticeSlot.target),
                  place: layout.target,
                  direction: t.direction,
                  text: t.glyph,
                  scriptCode: t.scriptCode,
                  modelFont: t.modelFontFamily,
                  square: t.squareCell,
                  guides: t.guide,
                  vm: vm,
                  nibWidth: t.nibWidth,
                  nibAngle: t.nibAngle,
                  mark: fb,
                  showModel: showModel,
                  strokeHint: vm.strokeHint?.glyph == t.glyph ? vm.strokeHint : null,
                  pen: pen,
                ),
              ),
              if (known != null) BringBack.beside(known.box, ink: vm.inkFor(PracticeSlot.known), marginX: m.marginX),
              BringBack.beside(layout.box, ink: vm.inkFor(PracticeSlot.target), marginX: m.marginX),
            ],
          ),
        );
      },
    );
  }

  /// "I know this", "not now" and the hand asked for, at the far end of the
  /// title line, away from the writing hand; its line stays free when none
  /// is offered.
  Widget _waysOut(BuildContext context) {
    final m = RulesScope.of(context);
    final vm = widget.vm;
    final t = card.target;
    final hand = card.hand;
    Widget button(String id, String label, VoidCallback onPressed) => Padding(
      padding: EdgeInsets.only(right: m.lineSpacing * 0.5),
      child: ScribbleButton(small: true, key: Key(id), label: label, arrow: false, color: NotebookPalette.pencil, onPressed: onPressed),
    );
    final ways = [
      if (card.isReading) ...[
        if (vm.feedback == null) button('practice-cannot-read', "I can't read it", vm.cannotRead),
      ] else if (vm.canSkip) ...[
        if (!card.isClaim) button('practice-know', 'I know this', vm.claimKnown),
        button('practice-not-now', 'not now', vm.notNow),
      ],
      if (hand != null) _HandTag(hand: hand, scriptCode: t.scriptCode, direction: t.direction, onTap: vm.canSwitchHand ? vm.switchHand : null),
    ];
    if (ways.isEmpty) return const SizedBox.shrink();
    return Align(
      alignment: Alignment.topRight,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topRight,
        child: Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: ways),
      ),
    );
  }
}

/// Portrait: what the left page says in landscape, on two pencil lines, with
/// the parts hidden that the card hides.
class _About extends StatelessWidget {
  const _About({required this.card, required this.vm, required this.hide});

  final PromptCardView card;
  final PracticeViewModel vm;
  final bool hide;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final k = card.known, t = card.target;
    final hand = card.hand;
    final small = HandStyles.small(m).copyWith(fontSize: m.bodySize * 0.9);
    final asks = card.isReading && hide;
    final sound = t.transliteration.isNotEmpty && !asks && !(hide && card.hidesTransliteration);
    final facts = [
      if (!hide && !card.isReading && !card.isWord && t.exampleWord.isNotEmpty) t.exampleWord,
      if (sound) '“${card.isWord || t.exampleTransliteration.isEmpty ? t.transliteration : t.exampleTransliteration}”',
    ].join(' ');
    final first = [
      [t.scriptName, if (facts.isNotEmpty) facts].join(' · '),
      if (t.exampleMeaning.isNotEmpty && !asks)
        if (card.isWord || !hide || facts.isNotEmpty || CardTheme.of(card) == CardTheme.meaning)
          '= ${t.exampleMeaning}'
        // The question says it.
        else if (CardTheme.of(card) != CardTheme.missing)
          '· in the word for “${t.exampleMeaning}”',
    ].join(' ');
    final showKnown = card.knownReference == KnownReferenceMode.full || vm.hintRevealed;
    final Widget second;
    if (hand?.twinFont != null && !hide) {
      second = FitLine(
        'in ${hand!.twinName}: ${hand.twinGlyph}',
        key: const Key('hand-twin'),
        direction: TextDirection.ltr,
        style: small.copyWith(fontFamilyFallback: [hand.twinFont!, ...NotebookFonts.fallback]),
      );
    } else if (asks) {
      second = FitLine('write it in ${hand?.name ?? 'your own hand'}', style: small);
    } else if (card.isWord || card.knownReference == KnownReferenceMode.none) {
      second = const SizedBox.shrink();
    } else if (showKnown) {
      second = FitLine('you know ${k.glyph}: ${k.names.toSet().join(' · ')}', key: const Key('known-names'), style: small);
    } else if (card.knownReference == KnownReferenceMode.subtle) {
      second = FitLine('${card.knownScriptName}: ${k.glyph}  (${k.names.first})', key: const Key('known-subtle'), style: small);
    } else {
      second = const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: m.lineSpacing,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(child: FitLine(first, direction: TextDirection.ltr, style: small)),
              if (t.beta) const BetaMark(),
            ],
          ),
        ),
        SizedBox(height: m.lineSpacing, child: second),
      ],
    );
  }
}

/// The hand asked for, at the end of the title line: two letters in it and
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
          height: math.max(m.lineSpacing, CardLayout.tap),
          constraints: const BoxConstraints(minWidth: 72),
          padding: EdgeInsets.symmetric(horizontal: m.lineSpacing * 0.3),
          alignment: Alignment.topCenter,
          child: SizedBox(height: m.lineSpacing, child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hand.sample,
                textDirection: direction,
                style: scriptIn(hand.fontFamily, scriptCode, m.lineSpacing * 0.6).copyWith(color: color),
              ),
              SizedBox(width: m.lineSpacing * 0.2),
              if (hand.changed) Highlighter(color: NotebookPalette.yellow, seed: hand.name, child: name) else name,
            ],
          )),
        ),
      ),
    );
  }
}

TextStyle _modelStyle(String? font) => TextStyle(fontFamily: font, fontFamilyFallback: NotebookFonts.fallback, height: 1.0);

/// One writing box: its guidelines, the ink over it, what other features
/// draw there, and the teacher's marks on the attempt.
class PracticeSlotView extends StatelessWidget {
  const PracticeSlotView({
    super.key,
    required this.ink,
    required this.place,
    required this.direction,
    required this.text,
    required this.scriptCode,
    this.modelFont,
    this.square = false,
    this.guides,
    this.vm,
    this.nibAngle = -0.61,
    this.nibWidth = 0.075,
    this.pen = const PenSettings(),
    this.mark,
    this.strokeHint,
    this.showModel = false,
    this.amongText = false,
  });

  /// Words stand close beside the box: the ✓ / ✗ stays off them.
  final bool amongText;

  final InkController ink;

  /// Where the box is; this widget fills its [CardBox.surface].
  final CardBox place;
  final TextDirection direction;

  /// What is written, its script and its model font (null: the script's).
  final String text, scriptCode;
  final String? modelFont;
  final bool square;

  /// The guidelines (null: by [square]).
  final GuideKind? guides;

  /// Feeds [layersUnderInk] and [layersOverInk]; null for the known slot,
  /// which has none.
  final WritingBoxView? vm;
  final double nibAngle;
  final double nibWidth;
  final PenSettings pen;

  /// Feedback on the attempt in this slot: its ✓ / ✗ is marked on the
  /// attempt itself, at the top corner of the box away from the icons, in
  /// the verdict's pen.
  final AttemptFeedbackView? mark;

  /// Trace-level hint: the expected next stroke, in pencil.
  final StrokeHintView? strokeHint;

  /// Show the model placed on the checked attempt ([mark]'s highlight).
  final bool showModel;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final font = modelFont ?? fontFamilyFor(scriptCode);
    final frame = place.local;
    final box = place.box.shift(-place.surface.topLeft);
    final emRect = refEmBox(frame);
    final glyphStyle = _modelStyle(font).copyWith(fontSize: frame.unit);
    final brush = pen.brushOn(unit: frame.unit, nibWidth: nibWidth, nibAngle: nibAngle);
    final geometry = SlotGeometry(
      frame: frame,
      box: box,
      emRect: emRect,
      reading: place.reading.shift(-place.surface.topLeft),
      direction: direction,
      ink: ink,
      brush: brush,
      text: text,
      glyphStyle: glyphStyle,
      square: square,
      leftHanded: pen.leftHanded,
    );
    List<Widget> layers(List<SlotLayerBuilder> of) => [
      if (vm != null)
        for (final l in of) ?l(context, geometry, vm!),
    ];
    final markSide = box.height * 0.4;
    final pageLeft = -place.surface.left;
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        ...layers(layersUnderInk),
        WritingCanvas(
          framed: false,
          controller: ink,
          brush: brush,
          guide: guides ?? (square ? GuideKind.miZiGe : GuideKind.box),
          guideHeights: guideHeightsFor(scriptCode, font),
          frame: frame,
          semanticsIdentifier: semanticsIdOf(key),
          glyphDirection: direction,
          glyphStyle: glyphStyle,
        ),
        ErasedInk(ink: ink, brush: brush),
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
        if (strokeHint != null)
          IgnorePointer(
            child: CustomPaint(
              key: Key('stroke-hint-${strokeHint!.index}'),
              painter: StrokeHintPainter(strokeHint!.median, strokeHint!.cellSpace ? box : emRect),
              size: Size.infinite,
            ),
          ),
        ...layers(layersOverInk),
        if (mark case final fb?)
          Positioned(
            left: amongText
                ? (pen.leftHanded ? box.right - markSide * 0.9 : box.left - markSide * 0.1)
                : pen.leftHanded
                // The coloured tabs begin right behind the box.
                ? box.right - markSide * 0.9
                : math.max(pageLeft + 2, box.left - markSide * 0.6),
            top: box.top,
            width: markSide,
            height: markSide,
            child: IgnorePointer(
              child: PenMark(key: const Key('attempt-mark'), correct: fb.legible, untidy: fb.untidy, tone: fb.verdictTone, size: markSide, open: fb.compare),
            ),
          ),
        // A right-to-left line, on the side away from the icons, low.
        if (direction == TextDirection.rtl)
          Positioned(
            // In the red margin for a right hand.
            left: pen.leftHanded ? box.right - m.smallSize * 1.3 : box.left - 14 - m.smallSize * 1.2,
            top: box.bottom - m.smallSize * 1.6,
            child: IgnorePointer(
              // The arrow that brings ink back has its place meanwhile.
              child: ListenableBuilder(
                listenable: ink,
                builder: (context, child) => ink.canRestore ? const SizedBox.shrink() : child!,
                child: Text('←', key: const Key('rtl-arrow'), style: HandStyles.small(m)),
              ),
            ),
          ),
      ],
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
  const _Feedback({required this.fb, required this.vm, required this.portrait});

  /// The lines above already say what the word sounds like and means.
  final bool portrait;

  final AttemptFeedbackView fb;
  final PracticeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final pace = fb.paceRatio == null ? null : '${fb.paceRatio!.toStringAsFixed(1)}× the expected time';
    TextStyle pen(FeedbackTone t) => HandStyles.body(m, color: FeedbackInk.of(t));
    Widget fit(Widget child) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: child,
    );
    final reward = vm.reward;
    final praised = [?reward?.gloss, ?reward?.bestYet].join(' · ');
    Widget pencil(String text, String key) =>
        Text(text, key: Key(key), style: HandStyles.small(m, color: NotebookPalette.pencil));
    // One line, shrunk to fit: the feedback box is two lines high, and
    // wrapped notes would be clipped on a phone.
    Widget line(List<Widget> parts) =>
        fit(Row(mainAxisSize: MainAxisSize.min, spacing: m.lineSpacing * 0.6, children: parts));
    // Praise takes the place of the verdict's words and the pace, never of
    // the notes: with notes below, its gloss stands beside it.
    final note = reward?.note == null ? null : praiseText(m, reward!);
    final woah = note != null && reward!.level == RewardLevel.woah;
    final beside = note != null && !woah && fb.hints.isNotEmpty;
    final gloss = praised.isEmpty ? null : pencil(praised, 'praise-gloss');
    Widget under({required bool withGloss}) => line([
      if (withGloss) ?gloss,
      for (final (i, h) in fb.hints.take(2).indexed)
        PenNote(h.text, key: Key('feedback-note-$i'), tone: h.tone, circled: true),
      if (fb.spokenGloss case final g? when g.isNotEmpty && !portrait) pencil(g, 'feedback-spoken-gloss'),
    ]);
    Widget verdict(String paceText) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: fb.verdictWord, style: fb.compare ? HandStyles.body(m, color: NotebookPalette.pencil) : pen(fb.verdictTone)),
          if (paceText.isNotEmpty) ...[
            TextSpan(text: ' · ', style: HandStyles.body(m, color: NotebookPalette.pencil)),
            TextSpan(text: paceText, style: pen(fb.paceTone)),
          ],
        ],
      ),
      key: const Key('feedback-verdict'),
      maxLines: 1,
      softWrap: false,
    );
    final thumbs = [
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
    ];
    PenMark mark(double size) => PenMark(
      key: Key(fb.compare ? 'verdict-compare' : fb.untidy ? 'verdict-untidy' : fb.legible ? 'verdict-correct' : 'verdict-wrong'),
      correct: fb.legible,
      untidy: fb.untidy,
      open: fb.compare,
      tone: fb.verdictTone,
      size: m.lineSpacing * size,
    );
    return LayoutBuilder(
      key: const Key('feedback'),
      builder: (context, c) {
        // On a phone the second line has the whole width, so that it can be
        // read: the thumbs go up beside the praise, which is short.
        if (c.maxWidth < m.lineSpacing * 9) {
          // The word for the pace says enough.
          final short = fb.paceNote ?? pace ?? '';
          final first = m.lineSpacing * (woah ? 1.2 : 1);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: first,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    mark(1),
                    SizedBox(width: m.lineSpacing * 0.3),
                    Expanded(
                      child: woah
                          ? FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: WoahNote(note))
                          : OnRules(child: note == null ? fit(verdict(short)) : line([note])),
                    ),
                    if (fb.legible && note != null) OnRules(child: Row(mainAxisSize: MainAxisSize.min, children: thumbs)),
                  ],
                ),
              ),
              SizedBox(
                height: 2 * m.lineSpacing - first,
                child: Row(
                  children: [
                    Expanded(child: under(withGloss: true)),
                    if (fb.legible && note == null) ...thumbs,
                  ],
                ),
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            mark(portrait ? 1.1 : 1.6),
            SizedBox(width: m.lineSpacing * 0.3),
            if (woah) ...[
              Expanded(child: WoahPraise(note: note, under: under(withGloss: true))),
              Padding(
                padding: EdgeInsets.only(top: m.lineSpacing),
                child: OnRules(child: Row(mainAxisSize: MainAxisSize.min, children: thumbs)),
              ),
            ] else
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OnRules(
                      child: note == null ? fit(verdict([?pace, ?fb.paceNote].join(' · '))) : line([note, if (beside) ?gloss]),
                    ),
                    OnRules(
                      child: Row(
                        children: [
                          Expanded(child: under(withGloss: !beside)),
                          if (fb.legible) ...thumbs,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

// ------------------------------------------------------------ rounds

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
