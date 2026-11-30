/// Per-script presentation data the engines don't own: fonts, model hands
/// (styles), reference-stroke sets, guides and display names.
library;

import 'package:flutter/painting.dart';

import '../ink/ink_surface.dart' show GuideKind;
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
}

/// The resolver installed at startup: ISO 15924 code → font family.
String? scriptFontResolver(String iso) => switch (iso) {
  'Latn' => NotebookFonts.hand,
  'Cyrl' => ScriptFontFamilies.notoSans,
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

/// A hand (font) a script can be modelled in. The learner's thumbs pick the
/// model hand: trace guides and grading references use it.
class ScriptStyle {
  const ScriptStyle(this.id, this.name, this.fontFamily);

  final String id;
  final String name;
  final String fontFamily;
}

class ScriptInfo {
  const ScriptInfo({
    required this.id,
    required this.iso,
    required this.styles,
    this.refSets = const [],
    this.gradingScript,
    this.cjk = false,
  });

  /// Catalog script id (`arab`, `cyrl`, ...).
  final String id;

  /// ISO 15924 code of the script (for `jpan`: the pack decides Hira/Kana/Jpan).
  final String iso;

  /// Model hands, the default first.
  final List<ScriptStyle> styles;

  /// `assets/refs/<set>` folders to look in for stroke data, in order.
  final List<String> refSets;

  /// Script key for `StyleProfile.defaultFor` (defaults to [id]).
  final String? gradingScript;

  /// Square cells with a 米字格 guide, glyph centred.
  final bool cjk;

  String get gradingKey => gradingScript ?? id;

  GuideKind get guide => cjk ? GuideKind.miZiGe : GuideKind.box;

  ScriptStyle style(String? id) => styles.firstWhere((s) => s.id == id, orElse: () => styles.first);

  static const _infos = <String, ScriptInfo>{
    'latn': ScriptInfo(
      id: 'latn',
      iso: 'Latn',
      styles: [
        ScriptStyle('latn-school', 'school hand', NotebookFonts.hand),
        ScriptStyle('latn-print', 'print', ScriptFontFamilies.notoSans),
        ScriptStyle('latn-quick', 'quick hand', NotebookFonts.title),
      ],
    ),
    'cyrl': ScriptInfo(
      id: 'cyrl',
      iso: 'Cyrl',
      styles: [
        ScriptStyle('cyrl-print', 'print', ScriptFontFamilies.notoSans),
        ScriptStyle('cyrl-hand', 'handwritten', NotebookFonts.title),
      ],
    ),
    'arab': ScriptInfo(id: 'arab', iso: 'Arab', styles: [ScriptStyle('arab-naskh', 'naskh', ScriptFontFamilies.amiri)]),
    'hans': ScriptInfo(
      id: 'hans',
      iso: 'Hans',
      styles: [ScriptStyle('hans-kai', 'kai (brush)', ScriptFontFamilies.wenKai)],
      refSets: ['han', 'strokes'],
      gradingScript: 'hani',
      cjk: true,
    ),
    'hant': ScriptInfo(
      id: 'hant',
      iso: 'Hant',
      styles: [ScriptStyle('hant-kai', 'kai (brush)', ScriptFontFamilies.wenKaiTC)],
      refSets: ['han', 'strokes'],
      gradingScript: 'hani',
      cjk: true,
    ),
    'jpan': ScriptInfo(
      id: 'jpan',
      iso: 'Jpan',
      styles: [ScriptStyle('jpan-textbook', 'textbook', ScriptFontFamilies.kleeOne)],
      refSets: ['kana', 'kanji', 'han'],
      cjk: true,
    ),
    'hebr': ScriptInfo(
      id: 'hebr',
      iso: 'Hebr',
      styles: [ScriptStyle('hebr-block', 'block print', ScriptFontFamilies.notoSansHebrew)],
    ),
    'deva': ScriptInfo(
      id: 'deva',
      iso: 'Deva',
      styles: [
        ScriptStyle('deva-print', 'print', ScriptFontFamilies.notoSansDevanagari),
        ScriptStyle('deva-hand', 'handwritten', NotebookFonts.hand),
      ],
    ),
    // Hangul blocks are square: one block per cell, like Han and kana.
    'hang': ScriptInfo(
      id: 'hang',
      iso: 'Hang',
      styles: [ScriptStyle('hang-print', 'handwritten print', ScriptFontFamilies.gowunDodum)],
      refSets: ['hangul'],
      cjk: true,
    ),
  };

  static ScriptInfo of(String scriptId) =>
      _infos[scriptId] ??
      ScriptInfo(id: scriptId, iso: 'Zyyy', styles: const [ScriptStyle('print', 'print', NotebookFonts.hand)]);

  /// Text direction for a catalog direction flag.
  static TextDirection direction(bool rtl) => rtl ? TextDirection.rtl : TextDirection.ltr;
}
