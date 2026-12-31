import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';
import 'card_ask.dart';
import 'card_layout.dart' show arabicReach;
import 'card_theme.dart';
import 'hand_fade.dart';
import 'kind_icons.dart';
import 'look_alikes.dart';
import 'rail_icons.dart';
import 'word_art.dart';

/// The one place that says what to write: the icon of the card's kind and
/// the clue, on its marker. A tap says it aloud.
class WriteSpot extends StatelessWidget {
  const WriteSpot({super.key, required this.card, required this.mirrored, required this.covered, this.onSpeak, this.showNote = false, this.showArt = false});

  final PromptCardView card;

  /// Aligned to the right, for a left hand.
  final bool mirrored;

  /// A paper slip lies over it (cover, write, compare).
  final bool covered;

  /// Null: nothing to say, or it would give the answer away.
  final VoidCallback? onSpeak;

  /// A small note at the end says that it can be heard.
  final bool showNote;

  /// The drawing of a meaning, when room is left: there is none elsewhere.
  final bool showArt;

  @override
  Widget build(BuildContext context) {
    final t = card.target;
    final theme = CardTheme.of(card);
    final key = switch (theme) {
      CardTheme.copy => const Key('target-glyph'),
      CardTheme.reading => const Key('reading-prompt'),
      _ => const Key('recall-prompt'),
    };
    final content = SpotContent.of(card);
    return Semantics(
      identifier: onSpeak == null ? null : _speakId,
      container: true,
      button: onSpeak != null,
      label: covered ? 'write it from memory' : [askOf(card), if (content.text.isNotEmpty) content.text].join(' '),
      hint: onSpeak == null ? null : 'hear it',
      onTap: onSpeak,
      excludeSemantics: true,
      child: GestureDetector(
        key: onSpeak == null ? null : Key(_speakId),
        behavior: HitTestBehavior.opaque,
        onTap: onSpeak,
        child: LayoutBuilder(
          builder: (context, c) => KeyedSubtree(key: key, child: _line(context, c.biggest, content, theme, t)),
        ),
      ),
    );
  }

  String get _speakId => card.isDictation ? 'dictation-replay' : 'practice-speak';

  /// The icon of the card's kind and its clue, on one swash of its marker.
  /// The clue stands in the form of its kind: a bubble, a tag, a wave.
  Widget _line(BuildContext context, Size size, SpotContent content, CardTheme theme, TargetGlyphView t) {
    final m = RulesScope.of(context);
    final l = m.lineSpacing;
    final icon = l * 1.25;
    final noteWidth = showNote ? l * 0.6 : 0.0;
    final form = ClueFormPainter.roomFor(theme);
    final formWidth = (form.start + form.end) * l;
    const edge = 5.0;
    final gap = l * 0.18;
    // The swash with its ragged ends, less all that is not the clue.
    final room = math.max(l * 0.8, size.width - icon - gap - noteWidth - 3 * edge - formWidth);

    final direction = content.native ? t.direction : TextDirection.ltr;
    var style = content.native
        ? scriptIn(t.promptFont ?? t.modelFontFamily, t.scriptCode, content.size * l)
        : HandStyles.body(m).copyWith(fontSize: content.size * l * (formWidth > 0 ? 0.9 : 1));
    // Heights above and below the line, to centre what is written.
    final reach = content.native ? arabicReach(content.text) : null;
    final (:up, :down) = reach ?? (t.squareCell && content.native ? (up: 0.86, down: 0.10) : (up: 0.72, down: 0.0));
    if (reach != null) style = style.copyWith(fontSize: math.min(style.fontSize!, 1.8 * l / (up + down)));
    final tp = TextPainter(text: piecesSpan(content.text, style), textDirection: direction, maxLines: 1)..layout();
    final scale = math.min(1.0, room / math.max(tp.width, 1));
    if (scale < 1) {
      style = style.copyWith(fontSize: style.fontSize! * scale * 0.99);
      tp
        ..text = piecesSpan(content.text, style)
        ..layout();
    }
    final heard = content.text.isEmpty;
    final textWidth = heard ? math.min(room, l * 2) : tp.width;
    final baseline = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.dispose();

    // What it is taken for, beside a look-alike in sight: "≠ p".
    final twin = theme == CardTheme.copy && !card.isWord ? falseTwinOf(t.glyph) : null;
    final twinStyle = HandStyles.body(m, color: NotebookPalette.pencil);
    var twinWidth = twin == null ? 0.0 : FitLine.widthOf(twin, twinStyle, TextDirection.ltr) + l * 0.85;
    if (textWidth + twinWidth > room) twinWidth = 0;

    final middle = size.height / 2;
    final swashWidth = edge + icon + gap + formWidth + textWidth + twinWidth + edge;
    final whole = swashWidth + noteWidth + 4;
    final start = mirrored ? size.width - whole : 0.0;
    final swash = Rect.fromLTWH(start, middle - 0.68 * l, swashWidth, 1.36 * l);
    final clue = Rect.fromLTWH(swash.left + edge + icon + gap, middle - 0.56 * l, formWidth + textWidth, 1.12 * l);
    final line = middle + (up - down) / 2 * style.fontSize!;
    final seed = stableSeed('spot-${t.scriptCode}-${t.glyph}');
    final left = size.width - whole;
    final art = showArt && left > l * 1.3 ? wordArtFor(card) : null;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fromRect(
          rect: swash,
          child: CustomPaint(
            key: const Key('spot-swash'),
            painter: SketchPainter(
              build: (size) => Hand(seed).swash(Offset.zero & size),
              color: theme.color.withValues(alpha: 0.7),
              fill: true,
              blendMode: BlendMode.multiply,
              repaintKey: (seed, swash.width, theme),
            ),
          ),
        ),
        Positioned(
          left: swash.left + edge,
          top: middle - icon / 2,
          width: icon,
          height: icon,
          child: CustomPaint(key: Key('kind-${theme.name}'), painter: KindIconPainter(theme)),
        ),
        if (formWidth > 0 || heard)
          Positioned.fromRect(
            rect: clue,
            child: CustomPaint(painter: ClueFormPainter(theme)),
          ),
        if (!heard)
          Positioned(
            left: clue.left + form.start * l,
            top: line - baseline,
            child: HandFade(
              second: content.native && (card.hand?.second ?? false),
              builder: (context, shown) => Opacity(
                opacity: shown,
                child: Text.rich(piecesSpan(content.text, style), textDirection: direction, maxLines: 1, softWrap: false),
              ),
            ),
          ),
        if (twinWidth > 0)
          Positioned(
            left: clue.right + l * 0.35,
            top: middle - l * 0.2,
            width: l * 0.36,
            height: l * 0.4,
            child: const CustomPaint(painter: UnequalPainter(NotebookPalette.pencil)),
          ),
        if (twinWidth > 0)
          Positioned(
            left: clue.right + l * 0.8,
            top: middle + 0.36 * twinStyle.fontSize! - m.bodySize,
            child: Baseline(
              baseline: m.bodySize,
              baselineType: TextBaseline.alphabetic,
              child: Text(twin!, key: const Key('spot-twin'), style: twinStyle, maxLines: 1, softWrap: false),
            ),
          ),
        if (showNote)
          Positioned(
            left: swash.right + 6,
            top: middle - l * 0.2,
            width: l * 0.42,
            height: l * 0.42,
            child: const CustomPaint(painter: NotePainter(NotebookPalette.pencil)),
          ),
        if (art != null)
          Positioned(
            left: mirrored ? 0 : whole + 6,
            right: mirrored ? whole + 6 : 0,
            top: l * 0.25,
            bottom: 0,
            child: WordArt(art, alignment: mirrored ? Alignment.centerRight : Alignment.centerLeft),
          ),
        // The slip slides in from the start of the clue, and is gone at once.
        if (covered)
          Positioned.fromRect(
            rect: Rect.fromLTRB(clue.left - 2, swash.top - 8, swash.right + 8, swash.bottom + 8),
            child: TweenAnimationBuilder<double>(
              key: const Key('spot-slip'),
              duration: Duration(milliseconds: reduceMotion(context) ? 0 : 160),
              curve: Curves.easeOut,
              tween: Tween(begin: 0, end: 1),
              builder: (context, v, child) => Align(
                alignment: Alignment.centerLeft,
                widthFactor: null,
                child: FractionallySizedBox(widthFactor: math.max(0.02, v), heightFactor: 1, child: child),
              ),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: NotebookPalette.paperBack,
                  boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 3, offset: Offset(1, 2))],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
