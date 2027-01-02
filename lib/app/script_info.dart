/// Per-script presentation data the engines don't own: fonts, model hands
/// (styles), reference-stroke sets, guides and display names.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../grading/hands.dart' show handGrading;
import '../ink/ink_surface.dart' show GuideKind;
import '../learning/learning.dart' show HandShape;
import '../notebook_ui/theme.dart';

export '../learning/learning.dart' show HandChoice;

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

  /// Latin cursive as schools teach it, by country. Not in the pubspec's font
  /// list: each is loaded when a language that uses it is learned.
  static const playwriteUS = 'PlaywriteUSModern';
  static const playwriteES = 'PlaywriteES';
  static const playwriteFR = 'PlaywriteFRModerne';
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

/// The usual angles of the other scripts' broad pens. General rules of the
/// craft, not yet looked at by a calligrapher of each script.
/// Latin, Greek and Cyrillic: stems thick, crossbars and upstrokes thin.
const double _romanNib = -35 * math.pi / 180;

/// Hebrew: thick along the line, thin downwards.
const double _hebrewNib = -62 * math.pi / 180;

/// Han, kana and Hangul: thin along the line, thick down, the falling stroke
/// to the right (㇏) thickest, as the brush leaves it in kai.
const double _kaiNib = -28 * math.pi / 180;

/// Devanagari: the reed is cut the other way round from the Latin pen.
const double _nagariNib = 45 * math.pi / 180;

/// A hand (font) a script can be modelled in. The learner's thumbs pick the
/// model hand: trace guides, calligraphy brush and grading references use it.
class ScriptStyle {
  const ScriptStyle(
    this.id,
    this.name,
    this.fontFamily, {
    this.nibAngle = _romanNib,
    this.nibWidth = 0.075,
  });

  final String id;
  final String name;
  final String fontFamily;

  /// The angle of the reed's edge on the page, in radians (y down).
  final double nibAngle;

  /// The reed's width in em: finer where a letter packs many strokes.
  final double nibWidth;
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
    this.fontOf = const {},
    this.onDemand = false,
  });

  /// The hand's id, also the style key of its attempts.
  final String id;

  /// "cursive".
  final String name;
  final ScriptStyle style;

  /// The font for some tracks, when not that of [style].
  final Map<String, String> fontOf;

  /// Its fonts are loaded only when they are needed.
  final bool onDemand;

  ScriptStyle styleFor(String track) => switch (fontOf[track]) {
    final font? => ScriptStyle(style.id, style.name, font, nibAngle: style.nibAngle, nibWidth: style.nibWidth),
    _ => style,
  };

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

class ScriptInfo {
  const ScriptInfo({
    required this.id,
    required this.iso,
    required this.styles,
    this.secondHand,
    this.refSets = const [],
    this.wordRefSets = const [],
    this.joinedWords = false,
    this.demoOnly = false,
    this.betaStrokes = '',
    this.demoFont,
    this.gradingScript,
    this.cjk = false,
    this.guide = GuideKind.box,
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

  /// Folders looked in first for the characters of a word: shown, never handed
  /// to the grader.
  final List<String> wordRefSets;

  /// Letters change with their neighbours: a word's strokes come from a file
  /// of the whole word, never from those of its letters.
  final bool joinedWords;

  /// The stroke data is shown but never judged: writers of Arabic, Latin,
  /// Cyrillic and Devanagari lift in many ways, so order must not reach the
  /// grader or the automatic check.
  final bool demoOnly;

  /// Letters whose stroke demo rests on thin or divided evidence.
  final String betaStrokes;

  /// The model font the demo's strokes were fitted to: under another hand
  /// they would miss the letter, so no demo is offered (null: any hand).
  final String? demoFont;

  /// Script key for `StyleProfile.defaultFor` (defaults to [id]).
  final String? gradingScript;

  /// Square cells with a 米字格 guide, glyph centred.
  final bool cjk;

  String get gradingKey => gradingScript ?? id;

  /// The guidelines in the writing box.
  final GuideKind guide;

  /// The style a Latin language is learned in unless the learner chooses
  /// another: the print its stroke demos are drawn for.
  ScriptStyle get trackStyle => styles.firstWhere((s) => s.fontFamily == demoFont, orElse: () => styles.first);

  ScriptStyle style(String? id) => styles.firstWhere((s) => s.id == id, orElse: () => styles.first);

  static const _infos = <String, ScriptInfo>{
    'latn': ScriptInfo(
      id: 'latn',
      iso: 'Latn',
      guide: GuideKind.fourLine,
      styles: [
        ScriptStyle('latn-school', 'school hand', NotebookFonts.hand),
        ScriptStyle('latn-print', 'print', ScriptFontFamilies.notoSans),
        ScriptStyle('latn-quick', 'quick hand', NotebookFonts.title, nibWidth: 0.055),
      ],
      secondHand: ScriptHand(
        id: 'latn-cursive',
        name: 'cursive',
        firstName: 'print',
        sample: 'fk',
        style: ScriptStyle('latn-cursive', 'cursive', ScriptFontFamilies.playwriteUS, nibWidth: 0.055),
        fontOf: {'latn-es': ScriptFontFamilies.playwriteES, 'latn-fr': ScriptFontFamilies.playwriteFR},
        onDemand: true,
        same: 'acdgimnqtuzçàâáíîïúùûüñæœ',
        near: 'ehjlopsvwxyéèêëóôÿ',
        fresh: 'bfkr',
      ),
      refSets: ['latn'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSans,
    ),
    'cyrl': ScriptInfo(
      id: 'cyrl',
      iso: 'Cyrl',
      guide: GuideKind.fourLine,
      styles: [
        ScriptStyle('cyrl-print', 'print', ScriptFontFamilies.notoSans),
      ],
      secondHand: ScriptHand(
        id: 'cyrl-cursive',
        name: 'cursive',
        firstName: 'print',
        sample: 'дт',
        style: ScriptStyle('cyrl-cursive', 'cursive', ScriptFontFamilies.marckScript, nibWidth: 0.055),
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
      guide: GuideKind.fourLine,
      styles: [
        ScriptStyle('cyrl-print', 'print', ScriptFontFamilies.notoSans),
      ],
      refSets: ['cyrl'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSans,
    ),
    'grek': ScriptInfo(
      id: 'grek',
      iso: 'Grek',
      guide: GuideKind.fourLine,
      styles: [
        ScriptStyle('grek-print', 'print', ScriptFontFamilies.notoSans),
      ],
      refSets: ['grek'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSans,
    ),
    'telu': ScriptInfo(
      id: 'telu',
      iso: 'Telu',
      guide: GuideKind.headline,
      styles: [
        ScriptStyle('telu-print', 'print', ScriptFontFamilies.telugu),
      ],
    ),
    'arab': ScriptInfo(
      id: 'arab',
      iso: 'Arab',
      guide: GuideKind.baselineHeights,
      styles: [ScriptStyle('arab-naskh', 'naskh', ScriptFontFamilies.amiri, nibAngle: _naskhNib, nibWidth: 0.08)],
      betaStrokes: 'هةءكفق',
      refSets: ['arab'],
      joinedWords: true,
      demoOnly: true,
    ),
    'hans': ScriptInfo(
      id: 'hans',
      iso: 'Hans',
      styles: [ScriptStyle('hans-kai', 'kai (brush)', ScriptFontFamilies.wenKai, nibAngle: _kaiNib, nibWidth: 0.062)],
      refSets: ['han', 'strokes'],
      gradingScript: 'hani',
      cjk: true,
      guide: GuideKind.miZiGe,
    ),
    'hant': ScriptInfo(
      id: 'hant',
      iso: 'Hant',
      styles: [ScriptStyle('hant-kai', 'kai (brush)', ScriptFontFamilies.wenKaiTC, nibAngle: _kaiNib, nibWidth: 0.062)],
      // The Taiwan order first, where it differs.
      refSets: ['hant', 'han', 'strokes'],
      gradingScript: 'hani',
      cjk: true,
      guide: GuideKind.miZiGe,
    ),
    'jpan': ScriptInfo(
      id: 'jpan',
      iso: 'Jpan',
      styles: [ScriptStyle('jpan-textbook', 'textbook', ScriptFontFamilies.kleeOne, nibAngle: _kaiNib, nibWidth: 0.062)],
      // Never 'han': a kanji without its own file shows no order rather than
      // the Chinese one.
      refSets: ['kana', 'kanji'],
      wordRefSets: ['kanji_words'],
      cjk: true,
      guide: GuideKind.tianZiGe,
    ),
    'hebr': ScriptInfo(
      id: 'hebr',
      iso: 'Hebr',
      guide: GuideKind.baselineHeights,
      styles: [
        ScriptStyle('hebr-block', 'block print', ScriptFontFamilies.notoSansHebrew, nibAngle: _hebrewNib, nibWidth: 0.08),
      ],
      secondHand: ScriptHand(
        id: 'hebr-cursive',
        name: 'cursive',
        firstName: 'block',
        sample: 'אש',
        style: ScriptStyle('hebr-cursive', 'cursive', ScriptFontFamilies.gveretLevin, nibWidth: 0.055),
        same: 'סוירןכ',
        near: 'נהחתקךדטפ',
        fresh: 'אבגזלמםעצץףש',
      ),
      // One open source, with nothing to check it against.
      betaStrokes: 'אבגדהוזחטיכךלמםנןסעפףצץקרשת',
      refSets: ['hebr'],
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSansHebrew,
    ),
    'deva': ScriptInfo(
      id: 'deva',
      iso: 'Deva',
      guide: GuideKind.headline,
      styles: [
        ScriptStyle('deva-print', 'print', ScriptFontFamilies.notoSansDevanagari, nibAngle: _nagariNib),
        ScriptStyle('deva-hand', 'handwritten', NotebookFonts.hand, nibAngle: _nagariNib),
      ],
      refSets: ['deva'],
      wordRefSets: ['deva_words'],
      joinedWords: true,
      demoOnly: true,
      demoFont: ScriptFontFamilies.notoSansDevanagari,
    ),
    // Hangul blocks are square: one block per cell, like Han and kana.
    'hang': ScriptInfo(
      id: 'hang',
      iso: 'Hang',
      styles: [ScriptStyle('hang-print', 'handwritten print', ScriptFontFamilies.gowunDodum, nibAngle: _kaiNib, nibWidth: 0.062)],
      refSets: ['hangul'],
      wordRefSets: ['hangul_words'],
      cjk: true,
      guide: GuideKind.tianZiGe,
    ),
  };

  /// Reference-stroke folders the grader may use for a track, or for a grading
  /// key. The track says more: `hani` stands for both Han scripts, and means
  /// Simplified here.
  static List<String> refSetsForGrading(String key) => [
    for (final i in [?_infos[key], ..._infos.values])
      if ((i.id == key || i.gradingKey == key) && !i.demoOnly) i.refSets,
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
