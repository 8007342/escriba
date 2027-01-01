import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/arabic_joining.dart';
import '../../app/section.dart' show Section;
import '../../notebook_ui/notebook_ui.dart';

/// The page title, written large on the first rules with a black marker and
/// underlined twice in the section's colour.
class PageTitle extends StatelessWidget implements RuledRow {
  const PageTitle(this.text, {super.key, this.margin, this.color, this.sharpie = true});

  final String text;
  final Widget? margin;

  /// The underline (null: the section's of that name).
  final Color? color;

  /// Marker and highlighter; false: the plain pen of a note.
  final bool sharpie;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final sticker = StickerRoom.of(context);
    final note = margin;
    return PageRow(
      // Under a sticker the note goes to the free line below.
      margin: note == null || sticker == 0 ? note : Transform.translate(offset: Offset(0, m.lineSpacing), child: note),
      child: Padding(
        padding: EdgeInsets.only(bottom: m.lineSpacing, left: math.max(0, sticker - m.marginX - 10)),
        child: OnRules(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            widthFactor: 1,
            child: sharpie
                ? SharpieTitle(
                    text,
                    color: color ?? Section.values.where((s) => s.label == text).firstOrNull?.color ?? NotebookPalette.yellow,
                  )
                : HandUnderline(
                    seed: text,
                    child: Text(text, key: const Key('page-title'), style: HandStyles.title(m), maxLines: 1),
                  ),
          ),
        ),
      ),
    );
  }
}

/// How far a sticker on the page's top left corner reaches from its left
/// edge; the title and its note keep clear of it.
class StickerRoom extends InheritedWidget {
  const StickerRoom({super.key, required this.width, required super.child});

  final double width;

  static double of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StickerRoom>()?.width ?? 0;

  @override
  bool updateShouldNotify(StickerRoom oldWidget) => oldWidget.width != width;
}

/// A title in black marker, a little askew, over two strokes of a wide
/// highlighter.
class SharpieTitle extends StatelessWidget {
  const SharpieTitle(this.text, {super.key, required this.color});

  final String text;
  final Color color;

  static const _ink = Color(0xFF16161A);

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final s = stableSeed(text);
    return Transform.rotate(
      angle: -1.5 * math.pi / 180,
      alignment: Alignment.bottomLeft,
      child: CustomPaint(
        painter: SketchPainter(
          build: (size) {
            final h = Hand(s);
            final r = Offset.zero & size;
            // The second stroke starts late and runs a little past the first.
            return h.underline(r.translate(0, -3), amp: 1.1)
              ..addPath(h.underline(Rect.fromLTRB(r.left + size.width * 0.12, r.top, r.right + 8, r.bottom), amp: 0.9), Offset.zero);
          },
          color: color.withValues(alpha: 0.8),
          width: 5,
          blendMode: BlendMode.multiply,
          repaintKey: s,
        ),
        child: LayoutBuilder(
          builder: (context, c) {
            // Beside a sticker or in large letters it is written smaller.
            final style = HandStyles.title(m, color: _ink);
            final w = FitLine.widthOf(text, style, TextDirection.ltr);
            return Text(
              text,
              key: const Key('page-title'),
              style: w > c.maxWidth ? style.copyWith(fontSize: style.fontSize! * c.maxWidth / w * 0.98) : style,
              maxLines: 1,
              softWrap: false,
            );
          },
        ),
      ),
    );
  }
}

/// A page that needs a language to learn, when none is ticked: says so, with
/// the way to the Languages page.
class NothingToLearn extends StatelessWidget {
  const NothingToLearn({super.key, required this.title, this.onLanguages});

  final String title;
  final VoidCallback? onLanguages;

  @override
  Widget build(BuildContext context) => RuledPage(
    children: [
      PageTitle(title),
      const PencilLine('tick a language under “I\'m learning” to start', key: Key('nothing-to-learn')),
      PageRow(
        child: ScribbleButton(
          key: const Key('open-languages'),
          label: 'choose a language',
          onPressed: onLanguages,
        ),
      ),
    ],
  );
}

/// A sub-heading: "I know:", "Interests", written in pen, a little larger.
class Heading extends StatelessWidget implements RuledRow {
  const Heading(this.text, {super.key, this.margin, this.highlight});

  final String text;
  final Widget? margin;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    Widget t = Text(text, style: HandStyles.title(m).copyWith(fontSize: m.lineSpacing * 0.85), maxLines: 1);
    if (highlight != null) t = Highlighter(color: highlight!, seed: text, child: t);
    return PageRow(
      margin: margin,
      child: OnRules(
        child: Align(alignment: AlignmentDirectional.centerStart, widthFactor: 1, child: t),
      ),
    );
  }
}

/// A pencil note line (hints, explanations).
class PencilLine extends StatelessWidget implements RuledRow {
  const PencilLine(this.text, {super.key, this.margin, this.maxLines, this.beta = false});

  /// Followed by a small red "beta".
  final bool beta;

  final String text;
  final Widget? margin;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return PageRow(
      margin: margin,
      child: beta
          ? OnRules(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(child: FitLine(text, style: _style(m))),
                  const BetaMark(),
                ],
              ),
            )
          : maxLines == 1
          ? FitLine(text, style: _style(m))
          : HandText(text, maxLines: maxLines, style: _style(m)),
    );
  }

  /// As [HandText] writes it.
  TextStyle _style(RuleMetrics m) => HandStyles.small(m).copyWith(fontSize: m.bodySize * 0.9);
}

/// A small red "beta": new, and it may be wrong.
class BetaMark extends StatelessWidget {
  const BetaMark({super.key});

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Padding(
      padding: EdgeInsets.only(left: m.lineSpacing * 0.15),
      child: Transform.translate(
        offset: Offset(0, -m.lineSpacing * 0.16),
        child: Transform.rotate(
          angle: -0.08,
          child: Text(
            'beta',
            style: HandStyles.small(m, color: NotebookPalette.redPen).copyWith(fontSize: m.lineSpacing * 0.42, height: 1),
            maxLines: 1,
            softWrap: false,
          ),
        ),
      ),
    );
  }
}

/// A few choices on a line; the one in force is circled.
class ChoiceRow<T> extends StatelessWidget implements RuledRow {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.values,
    required this.selected,
    required this.textOf,
    required this.keyPrefix,
    required this.onSelected,
    this.childOf,
  });

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T) textOf;

  /// What is shown for a choice, instead of its text.
  final Widget Function(T)? childOf;
  final String keyPrefix;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    // Whole rules, however many lines the choices take.
    Widget line(Widget child) => SizedBox(height: m.lineSpacing, child: Center(widthFactor: 1, child: child));
    return PageRow(
      child: Wrap(
        spacing: m.lineSpacing * 0.35,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          line(Text(label, style: HandStyles.small(m))),
          for (final v in values)
            line(
              Circled(
                key: Key('$keyPrefix-${textOf(v).replaceAll(' ', '-')}'),
                selected: v == selected,
                seed: '$keyPrefix-${textOf(v)}',
                semanticLabel: '$label ${textOf(v)}',
                onSelected: () => onSelected(v),
                child: childOf?.call(v) ?? Text(textOf(v), style: HandStyles.body(m)),
              ),
            ),
        ],
      ),
    );
  }
}

/// A row snapped to the rules holding arbitrary widgets in a line (wraps
/// onto the next rules when narrow).
class InlineRow extends StatelessWidget implements RuledRow {
  const InlineRow({super.key, required this.children, this.margin, this.spacing});

  final List<Widget> children;
  final Widget? margin;
  final double? spacing;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return PageRow(
      margin: margin,
      child: Wrap(
        spacing: spacing ?? m.lineSpacing * 0.6,
        children: [
          for (final c in children)
            SizedBox(
              height: m.lineSpacing,
              child: Center(widthFactor: 1, child: c),
            ),
        ],
      ),
    );
  }
}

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

/// The style of native text in [font] (null: the script's own).
TextStyle scriptIn(String? font, String scriptCode, double size) {
  final style = HandStyles.script(scriptCode, size);
  return font == null ? style : style.copyWith(fontFamily: font);
}
