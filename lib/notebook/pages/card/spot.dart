import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';
import 'card_layout.dart' show arabicReach;
import 'card_theme.dart';
import 'hand_fade.dart';
import 'rail_icons.dart';

/// The one place that says what to write, over a highlighter swash: the
/// letter or word itself on a copy card, the clue on a memory card. A tap
/// says it aloud.
class WriteSpot extends StatelessWidget {
  const WriteSpot({super.key, required this.card, required this.mirrored, required this.covered, this.onSpeak, this.showNote = false});

  final PromptCardView card;

  /// Aligned to the right, for a left hand.
  final bool mirrored;

  /// A paper slip lies over it (cover, write, compare).
  final bool covered;

  /// Null: nothing to say, or it would give the answer away.
  final VoidCallback? onSpeak;

  /// A small note at the end says that it can be heard.
  final bool showNote;

  @override
  Widget build(BuildContext context) {
    final t = card.target;
    final theme = CardTheme.of(card);
    final key = switch (theme) {
      CardTheme.letter || CardTheme.word => const Key('target-glyph'),
      CardTheme.reading => const Key('reading-prompt'),
      _ => const Key('recall-prompt'),
    };
    final content = SpotContent.of(card);
    final said = content.text.isEmpty ? 'what you hear' : content.text;
    return Semantics(
      identifier: onSpeak == null ? null : _speakId,
      container: true,
      button: onSpeak != null,
      label: covered ? 'write it from memory' : theme == CardTheme.reading ? 'read this, then write it' : 'write $said',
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

  Widget _line(BuildContext context, Size size, SpotContent content, CardTheme theme, TargetGlyphView t) {
    final m = RulesScope.of(context);
    final l = m.lineSpacing;
    final small = HandStyles.small(m);
    final verb = theme == CardTheme.reading ? 'read' : 'write';
    final verbWidth = FitLine.widthOf(verb, small, TextDirection.ltr) + 14;
    final noteWidth = showNote ? l * 0.6 : 0.0;
    final inner = l * 0.75;
    final before = content.note ? inner + (content.text.isEmpty ? 0 : 6) : 0.0;
    // Six px of swash on each side of the text, and its ragged ends.
    final room = math.max(l, size.width - verbWidth - noteWidth - 16 - before);

    final direction = content.native ? t.direction : TextDirection.ltr;
    var style = content.native
        ? scriptIn(t.promptFont ?? t.modelFontFamily, t.scriptCode, content.size * l)
        : HandStyles.body(m).copyWith(fontSize: content.size * l);
    // Heights above and below the line, to centre what is written.
    final reach = content.native ? arabicReach(t.glyph) : null;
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
    final textWidth = content.text.isEmpty ? 0.0 : tp.width;
    final baseline = tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.dispose();

    final middle = size.height / 2;
    final swashWidth = textWidth + before + 12;
    final whole = verbWidth + swashWidth + noteWidth + 4;
    final start = mirrored ? size.width - whole : 0.0;
    final swash = Rect.fromLTWH(start + verbWidth, middle - 0.625 * l, swashWidth, 1.25 * l);
    final line = middle + (up - down) / 2 * style.fontSize!;
    final verbBaseline = middle + 0.2 * l;
    final seed = stableSeed('spot-${t.scriptCode}-${t.glyph}');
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
              repaintKey: (seed, swash.width),
            ),
          ),
        ),
        Positioned(
          left: start,
          top: verbBaseline - m.smallSize,
          child: Baseline(baseline: m.smallSize, baselineType: TextBaseline.alphabetic, child: Text(verb, style: small, maxLines: 1)),
        ),
        if (content.note)
          Positioned(
            left: swash.left + 6,
            top: middle - inner / 2,
            width: inner,
            height: inner,
            child: const CustomPaint(painter: NotePainter(NotebookPalette.ink)),
          ),
        if (content.text.isNotEmpty)
          Positioned(
            left: swash.left + 6 + before,
            top: line - baseline,
            child: HandFade(
              second: content.native && (card.hand?.second ?? false),
              builder: (context, shown) => Opacity(
                opacity: shown,
                child: Text.rich(piecesSpan(content.text, style), textDirection: direction, maxLines: 1, softWrap: false),
              ),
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
        // The slip slides in from the start of the swash, and is gone at once.
        if (covered)
          Positioned.fromRect(
            rect: swash.inflate(8),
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
