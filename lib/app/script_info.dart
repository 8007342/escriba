/// Per-script presentation data the engines don't own: fonts, model hands
/// (styles), reference-stroke sets, guides and display names.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../grading/hands.dart' show handGrading;
import '../ink/ink_surface.dart' show GuideKind;
import '../ink/render/brushes.dart' show Brush, BrushKind, brushFor;
import '../learning/learning.dart' show HandShape;
import '../notebook_ui/theme.dart';

/// Bundled script font families (assets/fonts/script, see SOURCES.txt).
abstract final class ScriptFontFamilies {
  static const notoSans = 'NotoSans';
  static const amiri = 'Amiri';
  static const wenKai = 'LXGWWenKai';
  static const wenKaiTC = 'LXGWWenKaiTC';
  static const kleeOne = 'KleeOne';
  static const notoSansHebrew = 'NotoSansHebrew';
  static const notoSansDevanagari = 'NotoSansDevanagari';
  static const gowunDodum = 'GowunDodum';
  static const telugu = 'NotoSansTelugu';

  /// Cursive hands: Hebrew, and Russian.
  static const gveretLevin = 'GveretLevin';
  static const marckScript = 'MarckScript';
}

/// The resolver installed at startup: ISO 15924 code → font family.
String? scriptFontResolver(String iso) => switch (iso) {
  'Latn' => NotebookFonts.hand,
  'Cyrl' || 'Grek' => ScriptFontFamilies.notoSans,
  'Telu' => ScriptFontFamilies.telugu,
  'Arab' => ScriptFontFamilies.amiri,
  'Hans' || 'Hani' => ScriptFontFamilies.wenKai,
  'Hant' => ScriptFontFamilies.wenKaiTC,
  'Jpan' || 'Hira' || 'Kana' => ScriptFontFamilies.kleeOne,
  'Hebr' => ScriptFontFamilies.notoSansHebrew,
  'Deva' => ScriptFontFamilies.notoSansDevanagari,
  'Hang' || 'Kore' => ScriptFontFamilies.gowunDodum,
  _ => null,
};

/// Installs [scriptFontResolver] as `ScriptFonts.resolver`.
void installScriptFonts() => ScriptFonts.resolver = scriptFontResolver;

/// The naskh pen's edge: 72° up to the right. Fitted to the thickness of
/// Amiri's strokes in every direction: lines along the baseline are thick,
/// alifs thin. It is an angle on the page, so it is the same for the left and
/// the right hand; no pen tilt is read.
const double _naskhNib = -72 * math.pi / 180;

/// A hand (font) a script can be modelled in. The learner's thumbs pick the
/// model hand: trace guides, calligraphy brush and grading references use it.
class ScriptStyle {
  const ScriptStyle(
    this.id,
    this.name,
    this.fontFamily, {
    this.brushKind = BrushKind.pressurePen,
    this.nibAngle,
  });

  final String id;
  final String name;
  final String fontFamily;
  final BrushKind brushKind;

  /// Nib edge angle in radians for [BrushKind.broadNib] styles.
  final double? nibAngle;

  /// Builds the ink brush for this hand in notebook ink colour.
  Brush createBrush({Color color = NotebookPalette.ink}) =>
      brushFor(brushKind, color: color, size: defaultBrushSize(brushKind), nibAngle: nibAngle);

  /// The pen tip for letters whose em is [unit] px: it follows the letters,
  /// so small boxes and long words get a finer tip. The broad nib keeps its
  /// proportion to the letter (0.08 em, as measured in Amiri); the others
  /// only get finer than their usual size ([scale]: less for a stylus).
  static double brushSizeFor(BrushKind kind, {required double unit, double scale = 1}) {
    final usual = defaultBrushSize(kind) * scale;
    final size = switch (kind) {
      BrushKind.monoline => math.min(usual, unit * 0.03),
      BrushKind.pressurePen => math.min(usual, unit * 0.04),
      BrushKind.pointedBrush => math.min(usual, unit * 0.06),
      BrushKind.broadNib => math.min(18.0, unit * 0.08),
    };
    return math.max(1.4, size);
  }

  static double defaultBrushSize(BrushKind kind) => switch (kind) {
    BrushKind.monoline => 4.5,
    BrushKind.pressurePen => 6.0,
    BrushKind.broadNib => 9.5,
    BrushKind.pointedBrush => 9.5,
  };
}

/// A second way of writing a script (cursive next to block or print), learned
/// beside the first with its own progress. [ScriptInfo.styles] are the models
/// of the first hand; the thumbs choose among those and never change the hand.
class ScriptHand {
  const ScriptHand({
    required this.id,
    required this.name,
    required this.style,
    required this.firstName,
    required this.sample,
    required this.same,
    required this.near,
    required this.fresh,
  });

  /// The hand's id, also the style key of its attempts.
  final String id;

  /// "cursive".
  final String name;
  final ScriptStyle style;

  /// What the script's first hand is called next to this one ("block").
  final String firstName;

  /// Two letters that look different in the two hands, for the hand tag.
  final String sample;

  /// The letters by how far this hand's shape is from the first hand's, as
  /// measured with the grader (docs/research/writing-hands/measured.md).
  final String same, near, fresh;

  bool get joined => handGrading[id]?.joined ?? false;

  /// How far [letter] is from the first hand (null: not written in this one).
  HandShape? shapeOf(String letter) => same.contains(letter)
      ? HandShape.same
      : near.contains(letter)
      ? HandShape.near
      : fresh.contains(letter)
      ? HandShape.fresh
      : null;
}

/// What the learner does with a script's second hand.
enum HandChoice {
  /// Learned beside the first; most words are written in it.
  mostly,

  /// Learned beside the first; most words are written in the first.
  some,

  /// Not asked for now; what was learned is kept.
  paused,
}

class ScriptInfo {
  const ScriptInfo({
    required this.id,
    required this.iso,
    required this.styles,
    this.secondHand,
    this.refSets = const [],
    this.demoOnly = false,
    this.demoFont,
    this.gradingScript,
    this.cjk = false,
  });

  /// Catalog script id (`arab`, `cyrl`, ...).
  final String id;

  /// ISO 15924 code of the script (for `jpan`: the pack decides Hira/Kana/Jpan).
  final String iso;

  /// Model hands, the default first.
  final List<ScriptStyle> styles;

  /// The other way of writing it that can be learned beside the first.
  final ScriptHand? secondHand;

  /// `assets/refs/<set>` folders to look in for stroke data, in order.
  final List<String> refSets;

  /// The stroke data is shown but never judged: writers of Arabic, Latin,
  /// Cyrillic and Devanagari lift in many ways, so order must not reach the
  /// grader or the automatic check.
  final bool demoOnly;

  /// The model font the demo's strokes were fitted to: under another hand
  /// they would miss the letter, so no demo is offered (null: any hand).
  final String? demoFont;

  /// Script key for `StyleProfile.defaultFor` (defaults to [id]).
  final String? gradingScript;

  /// Square cells with a 米字格 guide, glyph centred.
  final bool cjk;

  String get gradingKey => gradingScript ?? id;

  GuideKind get guide => cjk ? GuideKind.miZiGe : GuideKind.box;

  /// The style a Latin language is learned in unless the learner chooses
  /// another: the print its stroke demos are drawn for.
  ScriptStyle get trackStyle => styles.firstWhere((s) => s.fontFamily == demoFont, orElse: () => styles.first);

  ScriptStyle style(String? id) => styles.firstWhere((s) => s.id == id, orElse: () => styles.first);

  static const _infos = <String, ScriptInfo>{
    'latn': ScriptInfo(
      id: 'latn',
      iso: 'Latn',
      styles: [
        ScriptStyle('latn-school', 'school hand', NotebookFonts.hand, brushKind: BrushKind.pressurePen),
        ScriptStyle('latn-print', 'print', ScriptFontFamilies.notoSans, brushKind: BrushKind.monoline),
        ScriptStyle('latn-quick', 'quick hand', NotebookFonts.title, brushKind: BrushKind.pressurePen),
      ],
      refSets: ['latn'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSans,
    ),
    'cyrl': ScriptInfo(
      id: 'cyrl',
      iso: 'Cyrl',
      styles: [
        ScriptStyle('cyrl-print', 'print', ScriptFontFamilies.notoSans, brushKind: BrushKind.monoline),
      ],
      secondHand: ScriptHand(
        id: 'cyrl-cursive',
        name: 'cursive',
        firstName: 'print',
        sample: 'дт',
        style: ScriptStyle('cyrl-cursive', 'cursive', ScriptFontFamilies.marckScript, brushKind: BrushKind.pressurePen),
        same: 'осеёху',
        near: 'акмнрлзыьъэючшщцжфяб',
        fresh: 'тдгийпв',
      ),
      refSets: ['cyrl'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSans,
    ),
    // Cyrillic beside Russian: the second hand above is the Russian cursive.
    'cyrl-': ScriptInfo(
      id: 'cyrl',
      iso: 'Cyrl',
      styles: [
        ScriptStyle('cyrl-print', 'print', ScriptFontFamilies.notoSans, brushKind: BrushKind.monoline),
      ],
      refSets: ['cyrl'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSans,
    ),
    'grek': ScriptInfo(
      id: 'grek',
      iso: 'Grek',
      styles: [
        ScriptStyle('grek-print', 'print', ScriptFontFamilies.notoSans, brushKind: BrushKind.monoline),
      ],
      refSets: ['grek'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSans,
    ),
    'telu': ScriptInfo(
      id: 'telu',
      iso: 'Telu',
      styles: [
        ScriptStyle('telu-print', 'print', ScriptFontFamilies.telugu, brushKind: BrushKind.monoline),
      ],
    ),
    'arab': ScriptInfo(
      id: 'arab',
      iso: 'Arab',
      styles: [ScriptStyle('arab-naskh', 'naskh', ScriptFontFamilies.amiri, brushKind: BrushKind.broadNib, nibAngle: _naskhNib)],
      refSets: ['arab'],
      demoOnly: true,
    ),
    'hans': ScriptInfo(
      id: 'hans',
      iso: 'Hans',
      styles: [ScriptStyle('hans-kai', 'kai (brush)', ScriptFontFamilies.wenKai, brushKind: BrushKind.pointedBrush)],
      refSets: ['han', 'strokes'],
      gradingScript: 'hani',
      cjk: true,
    ),
    'hant': ScriptInfo(
      id: 'hant',
      iso: 'Hant',
      styles: [ScriptStyle('hant-kai', 'kai (brush)', ScriptFontFamilies.wenKaiTC, brushKind: BrushKind.pointedBrush)],
      refSets: ['han', 'strokes'],
      gradingScript: 'hani',
      cjk: true,
    ),
    'jpan': ScriptInfo(
      id: 'jpan',
      iso: 'Jpan',
      styles: [ScriptStyle('jpan-textbook', 'textbook', ScriptFontFamilies.kleeOne, brushKind: BrushKind.pointedBrush)],
      refSets: ['kana', 'kanji', 'han'],
      cjk: true,
    ),
    'hebr': ScriptInfo(
      id: 'hebr',
      iso: 'Hebr',
      styles: [
        ScriptStyle('hebr-block', 'block print', ScriptFontFamilies.notoSansHebrew, brushKind: BrushKind.broadNib, nibAngle: 0.52),
      ],
      secondHand: ScriptHand(
        id: 'hebr-cursive',
        name: 'cursive',
        firstName: 'block',
        sample: 'אש',
        style: ScriptStyle('hebr-cursive', 'cursive', ScriptFontFamilies.gveretLevin, brushKind: BrushKind.pressurePen),
        same: 'סוירןכ',
        near: 'נהחתקךדטפ',
        fresh: 'אבגזלמםעצץףש',
      ),
    ),
    'deva': ScriptInfo(
      id: 'deva',
      iso: 'Deva',
      styles: [
        ScriptStyle('deva-print', 'print', ScriptFontFamilies.notoSansDevanagari, brushKind: BrushKind.monoline),
        ScriptStyle('deva-hand', 'handwritten', NotebookFonts.hand, brushKind: BrushKind.pressurePen),
      ],
      refSets: ['deva'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSansDevanagari,
    ),
    // Hangul blocks are square: one block per cell, like Han and kana.
    'hang': ScriptInfo(
      id: 'hang',
      iso: 'Hang',
      styles: [ScriptStyle('hang-print', 'handwritten print', ScriptFontFamilies.gowunDodum, brushKind: BrushKind.pressurePen)],
      refSets: ['hangul'],
      cjk: true,
    ),
  };

  /// Reference-stroke folders for a grading key (`hani` for both Han scripts).
  static List<String> refSetsForGrading(String key) => [
    for (final i in _infos.values)
      if (i.gradingKey == key && !i.demoOnly) i.refSets,
  ].firstOrNull ?? const [];

  /// Fonts, hands and guides of a track or script. The Latin tracks
  /// (`latn-en`, `latn-fr`, ...) are named after their writing system and all
  /// share its entry; so do the Cyrillic ones beside Russian (`cyrl-mk`).
  static ScriptInfo of(String scriptId) =>
      _infos[scriptId] ??
      (scriptId.startsWith('latn-') ? _infos['latn'] : null) ??
      (scriptId.startsWith('cyrl-') ? _infos['cyrl-'] : null) ??
      ScriptInfo(id: scriptId, iso: 'Zyyy', styles: const [ScriptStyle('print', 'print', NotebookFonts.hand)]);

  /// Text direction for a catalog direction flag.
  static TextDirection direction(bool rtl) => rtl ? TextDirection.rtl : TextDirection.ltr;
}
