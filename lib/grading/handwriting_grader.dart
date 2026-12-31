import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'assessment.dart';
import 'completion.dart';
import 'config.dart';
import 'geometry/geometry.dart';
import 'hands.dart';
import 'highlight.dart';
import 'input.dart';
import 'latin_judge.dart';
import 'neural_recognizer.dart';
import 'pipeline.dart';
import 'preference.dart';
import 'ref_strokes.dart';
import 'reference_mask.dart';
import 'render/reference_renderer.dart';
import 'style_profile.dart';

/// Another hand of the script an attempt may have been written in.
class OtherHand {
  const OtherHand(this.id, this.style, {this.confusables = const []});

  /// The hand's id and style key.
  final String id;
  final TextStyle style;

  /// Look-alikes in that hand beyond those of [handGrading].
  final List<String> confusables;
}

/// The grading façade: renders (and caches) the reference and confusable
/// masks from the style font, then runs the pure [GradingPipeline].
class HandwritingGrader {
  HandwritingGrader({
    this.config = const GradingConfig(),
    ReferenceMaskRenderer? renderer,
    this.preference,
    this.neural,
    this.judgesLatin = LatinJudgeConfig.enabled,
    AssetBundle? bundle,
  }) : renderer = renderer ?? ReferenceMaskRenderer(),
       _bundle = bundle ?? rootBundle;

  /// Single Latin letters are judged against real people's letters.
  final bool judgesLatin;
  final AssetBundle _bundle;
  Future<LatinJudge?>? _latin;

  /// The judge for [glyph], loaded with the first Latin letter (null: another
  /// script, a letter it does not know, or its letters cannot be read; the
  /// next letter tries again).
  Future<LatinJudge?> _latinFor(String glyph, String? script) async {
    if (!judgesLatin || script != 'latn') return null;
    final judge = await (_latin ??= () async {
      try {
        return LatinJudge.parse(await _bundle.load(LatinJudgeConfig.asset));
      } catch (_) {
        return null;
      }
    }());
    if (judge == null) _latin = null;
    return judge != null && judge.knows(glyph) ? judge : null;
  }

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
    List<OtherHand> otherHands = const [],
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
    final latin = await _latinFor(glyph, profile?.script);
    final forms = latin == null
        ? const <ReferenceMask>[]
        : await Future.wait([
            for (final MapEntry(key: id, value: family) in LatinJudgeConfig.forms.entries)
              if (family != style.fontFamily)
                renderer.render(glyph, TextStyle(fontFamily: family, fontSize: style.fontSize), frame, styleKey: id),
            for (final hand in otherHands) renderer.render(glyph, hand.style, frame, styleKey: hand.id),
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
      latin: latin,
      forms: forms,
    );

    // The right letter, written in another hand of the script?
    if (!base.legible && !base.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) {
      for (final hand in otherHands) {
        if (await _isRightIn(hand, strokes, frame, glyph, [...confs, ...comps], competitors, profile)) {
          return Assessment(legible: false, scores: base.scores, feedbackKeys: const [], otherHand: hand.id);
        }
      }
    }

    if (guidedCalligraphy || scriptId == null || !(neural?.canRead(scriptId) ?? false)) return base;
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

  /// Whether [strokes] clearly are [glyph] in [hand]: legible there, and a
  /// better fit than any other letter ([others]) of the hand asked for, so
  /// that a wrong letter is never excused as another hand.
  Future<bool> _isRightIn(
    OtherHand hand,
    List<GradingStroke> strokes,
    GradingFrame frame,
    String glyph,
    List<ReferenceMask> others,
    List<String> letters,
    StyleProfile? profile,
  ) async {
    Future<ReferenceMask> draw(String g) => renderer.render(g, hand.style, frame, styleKey: hand.id);
    final alike = {...hand.confusables, ...?handGrading[hand.id]?.lookalikesOf(glyph)}..remove(glyph);
    final pipeline = GradingPipeline(config: config);
    final there = pipeline.run(
      strokes: strokes,
      frame: frame,
      target: await draw(glyph),
      confusables: [for (final c in alike) await draw(c)],
      competitors: [
        for (final c in letters)
          if (c != glyph && !alike.contains(c)) await draw(c),
      ],
      profile: profile,
    );
    if (!there.legible) return false;
    return others.every((o) {
      final a = pipeline.run(strokes: strokes, frame: frame, target: o, profile: profile);
      return a.scores.match + otherHandLead < there.scores.match;
    });
  }

  /// How much better the other hand's letter must fit than any other
  /// letter of the hand asked for.
  static const otherHandLead = 0.05;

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
    final e = estimator.glyph(strokes: strokes, frame: frame, target: target, confusables: confs, script: script);
    if (e.completeness == Completeness.complete || e.missing.contains(MissingKeys.dots)) return e;
    if (strokes.every((s) => s.points.isEmpty)) return e;
    // A finished letter in a shape of the learner's own: the model finds
    // parts missing or too many, the letters of other people do not.
    final latin = await _latinFor(glyph, script);
    final v = latin?.judge(
      [for (final s in strokes) [for (final p in s.points) P2(p.x, p.y)]],
      glyph,
    );
    return v != null && v.right && v.looksLike == null ? const CompletionEstimate(Completeness.complete) : e;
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
