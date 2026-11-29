import 'package:flutter/widgets.dart';

/// Colours of the notebook, the pens and the highlighters.
abstract final class NotebookPalette {
  static const desk = Color(0xFF8B5A2B);
  static const cover = Color(0xFF1B2333);
  static const coverEdge = Color(0xFF10151F);
  static const paper = Color(0xFFFFFEFB);
  static const paperBack = Color(0xFFF4F1EA);
  static const rule = Color(0xFFA9C8EC);
  static const margin = Color(0xFFE57373);

  /// Blue-black ballpoint: the learner's / app's normal writing.
  static const ink = Color(0xFF1F2E5A);

  /// Teacher's red pen: feedback.
  static const redPen = Color(0xFFC62828);

  /// Graphite pencil: hints, locked items, footnotes.
  static const pencil = Color(0xFF7D838C);

  // Pastel highlighters / sticky tabs (yellow, pink, light blue, lime, purple).
  static const yellow = Color(0xFFFFEE7A);
  static const pink = Color(0xFFFFA8C8);
  static const blue = Color(0xFF9FD8F5);
  static const lime = Color(0xFFC6EE7E);
  static const purple = Color(0xFFCDB3F2);
  static const orange = Color(0xFFFFC98A);

  static const tabColors = [yellow, pink, blue, lime, purple, orange];
}

/// Handwriting UI fonts bundled under `assets/fonts/ui/` (OFL).
abstract final class NotebookFonts {
  /// Body text: Kalam (Latin + Devanagari).
  static const hand = 'Kalam';

  /// Titles, tab labels: Caveat Bold (Latin + Cyrillic).
  static const title = 'Caveat';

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
  const RuleMetrics({this.lineSpacing = 32, this.marginX = 64, this.topLines = 1.5});

  /// Sizes the ruling to a page: about 20 lines per page, 24–36 px apart.
  /// [spiralEdge]: the spiral runs down the left edge (portrait), so the
  /// margin moves right to clear the coils.
  factory RuleMetrics.forPage(Size page, {bool spiralEdge = false}) {
    final spacing = (page.height / 21).clamp(24.0, 36.0);
    final margin = (page.width * 0.11).clamp(40.0, 76.0) + (spiralEdge ? 16 : 0);
    return RuleMetrics(lineSpacing: spacing.roundToDouble(), marginX: margin.roundToDouble());
  }

  /// Distance between ruled lines.
  final double lineSpacing;

  /// Distance from the page's left (outer) edge to the red margin line.
  final double marginX;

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
      other.topLines == topLines;

  @override
  int get hashCode => Object.hash(lineSpacing, marginX, topLines);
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
