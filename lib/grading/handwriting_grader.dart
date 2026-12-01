import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'assessment.dart';
import 'completion.dart';
import 'config.dart';
import 'highlight.dart';
import 'input.dart';
import 'neural_recognizer.dart';
import 'pipeline.dart';
import 'preference.dart';
import 'ref_strokes.dart';
import 'render/reference_renderer.dart';
import 'style_profile.dart';

/// The grading façade: renders (and caches) the reference and confusable
/// masks from the style font, then runs the pure [GradingPipeline].
class HandwritingGrader {
  HandwritingGrader({
    this.config = const GradingConfig(),
    ReferenceMaskRenderer? renderer,
    this.preference,
    this.neural,
  }) : renderer = renderer ?? ReferenceMaskRenderer();

  /// Stored with every assessment.
  static const String version = kGraderVersion;

  final GradingConfig config;
  final ReferenceMaskRenderer renderer;

  /// Optional client-side neural recognizer used on recall/fluency/cursive cards.
  final NeuralRecognizer? neural;

  /// The learner's preference model (stage 2), if any.
  PreferenceModel? preference;

  /// Grades [strokes] written in [frame] for [glyph] in the font of [style].
  ///
  /// Dual-evaluator routing:
  /// - Guided calligraphy stages (`guidedCalligraphy == true`: demo/trace/copy)
  ///   rely on the deterministic geometric pipeline for stroke-level coaching.
  /// - Recall, fluency, and cursive cards (`guidedCalligraphy == false`) also
  ///   consult [neural] (with Stage 0 as instant fallback): confident top-1
  ///   recognition above the confusable margin passes legibility even on fast
  ///   coarticulated strokes, keeping calligraphy tips non-blocking.
  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    List<String> competitors = const [],
    String? styleKey,
    StyleProfile? profile,
    RefGlyph? reference,
    PreferenceModel? preference,
    bool guidedCalligraphy = true,
    String? scriptId,
  }) async {
    final target = await renderer.render(glyph, style, frame, styleKey: styleKey);
    final confs = await Future.wait([
      for (final c in confusables)
        if (c != glyph) renderer.render(c, style, frame, styleKey: styleKey),
    ]);
    final comps = await Future.wait([
      for (final c in competitors)
        if (c != glyph && !confusables.contains(c)) renderer.render(c, style, frame, styleKey: styleKey),
    ]);
    final base = GradingPipeline(config: config).run(
      strokes: strokes,
      frame: frame,
      target: target,
      confusables: confs,
      competitors: comps,
      profile: profile,
      reference: reference,
      preference: preference ?? this.preference,
    );

    if (guidedCalligraphy || neural == null || scriptId == null) return base;
    if (base.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) return base;

    final rec = await neural!.recognizeGlyph(
      script: scriptId,
      strokes: strokes,
      frame: frame,
      candidates: confusables.isEmpty ? const [] : [glyph, ...confusables, ...competitors],
    );
    final best = rec?.best;
    if (!base.legible && best != null && best.glyph == glyph && best.score >= 0.72 && best.margin >= 0.08) {
      // Confident neural recognition decouples legibility from strict print-geometry coaching.
      final nonBlocking = [
        for (final k in base.feedbackKeys)
          if (k.startsWith('grading.quality.')) k,
      ];
      return Assessment(
        legible: true,
        scores: Stage0Scores(
          shape: best.score,
          proportion: base.scores.proportion,
          position: base.scores.position,
          coverage: base.scores.coverage,
          extraInk: base.scores.extraInk,
          iou: base.scores.iou,
          match: best.score,
        ),
        order: base.order,
        quality: base.quality,
        beauty: base.beauty,
        feedbackKeys: nonBlocking,
        highlight: InkHighlight.none,
      );
    }
    return base;
  }

  /// Completion estimate after a pen-up (design D11): stroke matching when
  /// [reference] strokes exist (no rendering), else stage-0 evidence against
  /// the cached target and confusable masks.
  Future<CompletionEstimate> estimate({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    String? styleKey,
    String? script,
    RefGlyph? reference,
  }) async {
    final estimator = CompletionEstimator(config: config);
    if (reference != null && reference.strokes.isNotEmpty) {
      return estimator.glyph(strokes: strokes, frame: frame, reference: reference, script: script);
    }
    final target = await renderer.render(glyph, style, frame, styleKey: styleKey);
    final confs = await Future.wait([
      for (final c in confusables)
        if (c != glyph) renderer.render(c, style, frame, styleKey: styleKey),
    ]);
    return estimator.glyph(strokes: strokes, frame: frame, target: target, confusables: confs, script: script);
  }

  /// Completion estimate of a written word (word cards): the estimator's
  /// word evidence against the whole word rendered in [frame].
  Future<CompletionEstimate> estimateWord({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String word,
    required TextStyle style,
    String? styleKey,
    String? script,
  }) async {
    final target = await renderer.render(word, style, frame, styleKey: styleKey);
    return CompletionEstimator(config: config).word(strokes: strokes, frame: frame, word: target, script: script);
  }

  /// Pre-renders references (call while a card animates in).
  Future<void> warmUp(List<String> glyphs, TextStyle style, GradingFrame frame, {String? styleKey}) =>
      Future.wait([for (final g in glyphs) renderer.render(g, style, frame, styleKey: styleKey)]);
}

/// Loads bundled reference strokes from `assets/refs/<set>/<codepoint>.json`
/// (sets: `han` = Make Me a Hanzi, `kanji` and `kana` = KanjiVG, `strokes` =
/// the Han basic strokes).
///
/// Each set's `index.json` lists its glyphs; a glyph not listed there is not
/// requested at all. Any failure (missing file, a server answering a missing
/// path with an HTML page, malformed JSON) means "no reference", never an
/// error: on the web a missing asset can come back as a 200 page whose
/// decoding throws a FormatException, not a FlutterError.
class RefGlyphLoader {
  RefGlyphLoader({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final Map<String, RefGlyph?> _cache = {};
  final Map<String, Future<Set<String>?>> _index = {};

  static String assetPath(String set, String glyph) =>
      'assets/refs/$set/${glyph.runes.map((r) => r.toRadixString(16).padLeft(4, '0')).join('_')}.json';

  /// Glyphs listed in the set's index (null: no readable index).
  Future<Set<String>?> _glyphs(String set) => _index.putIfAbsent(set, () async {
    try {
      final j = jsonDecode(await _bundle.loadString('assets/refs/$set/index.json', cache: false));
      return {for (final g in (j as Map)['glyphs'] as List) g as String};
    } catch (_) {
      return null;
    }
  });

  /// Returns null when no reference exists (order is then not graded).
  Future<RefGlyph?> load(String set, String glyph) async {
    final key = '$set/$glyph';
    if (_cache.containsKey(key)) return _cache[key];
    if (glyph.isEmpty) return null;
    RefGlyph? ref;
    final listed = await _glyphs(set);
    if (listed == null || listed.contains(glyph)) {
      try {
        final j = jsonDecode(await _bundle.loadString(assetPath(set, glyph), cache: false));
        ref = RefGlyph.fromJson(j as Map<String, dynamic>);
        if (ref.glyph != glyph || ref.strokes.isEmpty) ref = null;
      } catch (_) {
        ref = null;
      }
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
