import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'assessment.dart';
import 'config.dart';
import 'input.dart';
import 'pipeline.dart';
import 'preference.dart';
import 'ref_strokes.dart';
import 'render/reference_renderer.dart';
import 'style_profile.dart';

/// The grading façade: renders (and caches) the reference and confusable
/// masks from the style font, then runs the pure [GradingPipeline].
class HandwritingGrader {
  HandwritingGrader({this.config = const GradingConfig(), ReferenceMaskRenderer? renderer, this.preference})
    : renderer = renderer ?? ReferenceMaskRenderer();

  /// Stored with every assessment.
  static const String version = kGraderVersion;

  final GradingConfig config;
  final ReferenceMaskRenderer renderer;

  /// The learner's preference model (stage 2), if any.
  PreferenceModel? preference;

  /// Grades [strokes] written in [frame] for [glyph] in the font of [style].
  ///
  /// [confusables] are glyph strings rendered in the same style (content-pack
  /// confusables and false friends). [reference] enables stroke order and
  /// direction checks; without it they are not graded.
  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    String? styleKey,
    StyleProfile? profile,
    RefGlyph? reference,
  }) async {
    final target = await renderer.render(glyph, style, frame, styleKey: styleKey);
    final confs = await Future.wait([
      for (final c in confusables)
        if (c != glyph) renderer.render(c, style, frame, styleKey: styleKey),
    ]);
    return GradingPipeline(config: config).run(
      strokes: strokes,
      frame: frame,
      target: target,
      confusables: confs,
      profile: profile,
      reference: reference,
      preference: preference,
    );
  }

  /// Pre-renders references (call while a card animates in).
  Future<void> warmUp(List<String> glyphs, TextStyle style, GradingFrame frame, {String? styleKey}) =>
      Future.wait([for (final g in glyphs) renderer.render(g, style, frame, styleKey: styleKey)]);
}

/// Loads bundled reference strokes from `assets/refs/<set>/<codepoint>.json`
/// (sets: `han` = Make Me a Hanzi, `kanji` and `kana` = KanjiVG).
class RefGlyphLoader {
  RefGlyphLoader({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<String, RefGlyph?> _cache = {};

  static String assetPath(String set, String glyph) =>
      'assets/refs/$set/${glyph.runes.first.toRadixString(16).padLeft(4, '0')}.json';

  /// Returns null when no reference exists (order is then not graded).
  Future<RefGlyph?> load(String set, String glyph) async {
    final key = '$set/$glyph';
    if (_cache.containsKey(key)) return _cache[key];
    RefGlyph? ref;
    try {
      ref = RefGlyph.fromJson(jsonDecode(await _bundle.loadString(assetPath(set, glyph))) as Map<String, dynamic>);
    } on FlutterError {
      ref = null;
    }
    return _cache[key] = ref;
  }

  /// Tries the sets in order (e.g. `['kanji', 'han']` for a Japanese kanji).
  Future<RefGlyph?> find(String glyph, List<String> sets) async {
    for (final s in sets) {
      final r = await load(s, glyph);
      if (r != null) return r;
    }
    return null;
  }
}
