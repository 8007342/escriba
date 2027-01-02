import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Colours of the notebook, the pens and the highlighters.
abstract final class NotebookPalette {
  static const desk = Color(0xFF8B5A2B);
  static const cover = Color(0xFF1B2333);
  static const coverEdge = Color(0xFF10151F);
  static const paper = Color(0xFFFFFEFB);
  static const paperBack = Color(0xFFF4F1EA);
  static const rule = Color(0xFFBFD6F1);
  static const margin = Color(0xFFE57373);

  /// Blue-black ballpoint: the learner's / app's normal writing.
  static const ink = Color(0xFF1F2E5A);

  /// Teacher's red pen: feedback.
  static const redPen = Color(0xFFC62828);

  /// Graphite pencil: hints, locked items, footnotes.
  static const pencil = Color(0xFF7D838C);

  /// The second ink of a model written in two: the pieces of a joined word.
  static const secondInk = Color(0xFF3B82C4);

  // Pastel highlighters / sticky tabs (yellow, pink, light blue, lime, purple).
  static const yellow = Color(0xFFFFEE7A);
  static const pink = Color(0xFFFFA8C8);
  static const blue = Color(0xFF9FD8F5);
  static const lime = Color(0xFFC6EE7E);
  static const purple = Color(0xFFCDB3F2);
  static const orange = Color(0xFFFFC98A);

  /// The tab of "pace".
  static const mint = Color(0xFF9BE3CF);

  static const tabColors = [yellow, pink, blue, lime, purple, orange];
}

/// How a feedback item reads: a mistake, something that could be better,
/// a good result or an excellent one. Each tone has its own pen colour, so
/// a learner sees at a glance whether a note is praise or a correction.
enum FeedbackTone {
  /// A mistake (illegible, wrong stroke order): red pen.
  problem,

  /// Legible, but could be improved (shape, size, slant): amber ink on a
  /// yellow highlighter swash.
  maybe,

  /// Correct and legible: green pen.
  good,

  /// High quality or quick: blue fountain pen.
  excellent,
}

/// The coloured pens and highlighters of the teacher's feedback.
abstract final class FeedbackInk {
  static const red = NotebookPalette.redPen;

  /// Dark amber: a yellow that stays legible on white paper.
  static const amber = Color(0xFFA35A00);

  /// Yellow highlighter swash under amber notes.
  static const amberHighlight = Color(0xFFFFE45C);

  static const green = Color(0xFF2E7D32);

  /// Royal-blue fountain-pen ink (brighter than the blue-black writing ink).
  static const blue = Color(0xFF1565C0);

  static Color of(FeedbackTone tone) => switch (tone) {
    FeedbackTone.problem => red,
    FeedbackTone.maybe => amber,
    FeedbackTone.good => green,
    FeedbackTone.excellent => blue,
  };

  /// Highlighter colour behind a note of [tone] (only "maybe" notes).
  static Color? highlightOf(FeedbackTone tone) => tone == FeedbackTone.maybe ? amberHighlight : null;
}

/// Handwriting UI fonts bundled under `assets/fonts/ui/` (OFL).
abstract final class NotebookFonts {
  /// Body text: Kalam (Latin + Devanagari).
  static const hand = 'Kalam';

  /// Titles, tab labels: Caveat Bold (Latin + Cyrillic).
  static const title = 'Caveat';

  /// The signature on the Settings page, and only its letters: Great Vibes.
  static const signature = 'GreatVibes';

  /// Tried in order for characters the primary family lacks (then the
  /// bundled script fonts, so a native glyph inside a handwritten note still
  /// renders); the platform's own fonts come last.
  static const fallback = <String>[
    'Kalam',
    'Caveat',
    'NotoSans',
    'Amiri',
    'NotoSansHebrew',
    'NotoSansDevanagari',
    'KleeOne',
    'LXGWWenKai',
    'LXGWWenKaiTC',
    'GowunDodum',
    'NotoSansTelugu',
  ];
}

/// Maps an ISO 15924 script code ('Latn', 'Cyrl', 'Arab', 'Hebr', 'Deva',
/// 'Hans', 'Hant', 'Jpan', ...) to a font family, or null for the platform
/// font. Another module bundles the script fonts and replaces this.
typedef ScriptFontResolver = String? Function(String scriptCode);

/// The configurable hook: `ScriptFonts.resolver = (s) => ...;`.
abstract final class ScriptFonts {
  static ScriptFontResolver resolver = defaultResolver;

  static String? defaultResolver(String scriptCode) {
    switch (scriptCode) {
      case 'Latn':
      case 'Deva':
        return NotebookFonts.hand;
      case 'Cyrl':
        return NotebookFonts.title;
      default:
        return null; // platform font until script fonts are bundled
    }
  }
}

/// Font family for native-script text in [scriptCode] (null = platform font).
String? fontFamilyFor(String scriptCode) => ScriptFonts.resolver(scriptCode);

/// Geometry of a page, shared by the painters and the content so text sits
/// on the ruled lines. Provided by [RulesScope] for the current page.
@immutable
class RuleMetrics {
  const RuleMetrics({this.lineSpacing = 32, this.marginX = 64, this.topLines = 1.5, this.outer = 0});

  /// Sizes the ruling to a page: about 20 lines per page, 24–36 px apart.
  /// [spiralEdge]: the spiral runs down the left edge (portrait), or the
  /// coloured tabs stand there (portrait, left hand), so the margin moves
  /// right to clear them.
  /// The spacing grows with the page (up to 60 px on large screens), so the
  /// content scales with a notebook that fills the screen, but never gets
  /// wider than about a tenth of the page width (narrow pages keep room
  /// for a line of text).
  ///
  /// [textScale]: the system's text size ([PaperScale]). Rules, rows and text
  /// grow with it together, as long as the page keeps [leastLines] rules and
  /// is [leastWidth] of them wide: with fewer, a writing card has no room
  /// (`test/notebook/card_overlap_test.dart`). A phone's page is there already.
  factory RuleMetrics.forPage(Size page, {bool spiralEdge = false, double textScale = 1}) {
    final plain = math.min(page.height / 21, math.max(24.0, page.width / 9.5)).clamp(24.0, 60.0);
    final most = math.min(page.height / leastLines, page.width / leastWidth);
    final spacing = textScale <= 1 ? plain : math.max(plain, math.min(plain * textScale, most));
    final margin = (page.width * 0.11).clamp(40.0, 96.0) + (spiralEdge ? 16 : 0);
    return RuleMetrics(lineSpacing: spacing.roundToDouble(), marginX: margin.roundToDouble(), outer: spiralEdge ? 18 : 0);
  }

  static const double leastLines = 16, leastWidth = 9.5;

  /// Distance between ruled lines.
  final double lineSpacing;

  /// Distance from the page's left (outer) edge to the red margin line.
  final double marginX;

  /// How much of the margin the spiral or the tabs take: no note goes there.
  final double outer;

  /// Blank band above the first rule, in lines.
  final double topLines;

  double get topBand => lineSpacing * topLines;

  /// Body text size for this ruling.
  double get bodySize => lineSpacing * 0.6;

  /// Small text (footnotes, margin notes).
  double get smallSize => lineSpacing * 0.48;

  /// Title size (Caveat runs small, so it is larger than one line).
  double get titleSize => lineSpacing * 1.15;

  @override
  bool operator ==(Object other) =>
      other is RuleMetrics &&
      other.lineSpacing == lineSpacing &&
      other.marginX == marginX &&
      other.outer == outer &&
      other.topLines == topLines;

  @override
  int get hashCode => Object.hash(lineSpacing, marginX, outer, topLines);
}

/// The system's text size, which the paper grows with ([RuleMetrics.forPage]).
/// The texts themselves are not scaled again: every row has the height of a
/// rule, and larger text would leave it.
class PaperScale extends InheritedWidget {
  const PaperScale({super.key, required this.scale, required super.child});

  /// Takes the text size from the [MediaQuery] and gives it to the paper.
  static Widget fromSystem({required Widget child}) => Builder(
    builder: (context) => PaperScale(
      scale: MediaQuery.textScalerOf(context).scale(20) / 20,
      child: MediaQuery.withNoTextScaling(child: child),
    ),
  );

  final double scale;

  static double of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<PaperScale>()?.scale ?? 1;

  @override
  bool updateShouldNotify(PaperScale oldWidget) => oldWidget.scale != scale;
}

/// Provides the [RuleMetrics] of the page being built.
class RulesScope extends InheritedWidget {
  const RulesScope({super.key, required this.metrics, required super.child});

  final RuleMetrics metrics;

  static RuleMetrics of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RulesScope>()?.metrics ?? const RuleMetrics();

  @override
  bool updateShouldNotify(RulesScope oldWidget) => oldWidget.metrics != metrics;
}

/// Text styles in the handwriting fonts.
abstract final class HandStyles {
  static TextStyle body(RuleMetrics m, {Color color = NotebookPalette.ink}) => TextStyle(
    fontFamily: NotebookFonts.hand,
    fontFamilyFallback: NotebookFonts.fallback,
    fontSize: m.bodySize,
    height: 1.0,
    color: color,
  );

  static TextStyle small(RuleMetrics m, {Color color = NotebookPalette.pencil}) =>
      body(m, color: color).copyWith(fontSize: m.smallSize);

  static TextStyle title(RuleMetrics m, {Color color = NotebookPalette.ink}) => TextStyle(
    fontFamily: NotebookFonts.title,
    fontFamilyFallback: NotebookFonts.fallback,
    fontWeight: FontWeight.w700,
    fontSize: m.titleSize,
    height: 1.0,
    color: color,
  );

  /// Style for native-script text, using [fontFamilyFor].
  static TextStyle script(String scriptCode, double size, {Color color = NotebookPalette.ink}) => TextStyle(
    fontFamily: fontFamilyFor(scriptCode),
    fontFamilyFallback: NotebookFonts.fallback,
    fontSize: size,
    height: 1.0,
    color: color,
  );
}

/// Whether animations should be skipped (platform "reduce motion").
bool reduceMotion(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// A semantics identifier taken from a widget's string key, so browser
/// end-to-end scripts can find the control in the DOM (Flutter web renders
/// it as `flt-semantics-identifier` while semantics are on).
String? semanticsIdOf(Key? key) => key is ValueKey<String> ? key.value : null;
