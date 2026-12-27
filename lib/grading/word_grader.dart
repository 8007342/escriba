import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'assessment.dart';
import 'completion.dart';
import 'config.dart';
import 'geometry/geometry.dart';
import 'highlight.dart';
import 'input.dart';
import 'neural_recognizer.dart';
import 'pipeline.dart';
import 'ref_strokes.dart';
import 'render/reference_renderer.dart';
import 'stage0.dart';
import 'style_profile.dart';
import 'word_cells.dart';
import 'word_shape.dart';

/// Finds a character's reference strokes for a grading script (null: none).
typedef CellReferenceFinder = Future<RefGlyph?> Function(String script, String glyph);

/// Finds the characters easily taken for another one of a grading script.
typedef LookalikeFinder = List<String> Function(String script, String glyph);

/// Scripts whose characters each fill a square cell (grading keys).
const cellScripts = {'hani', 'hans', 'hant', 'jpan', 'hang'};

/// Grades a written word (design D12).
///
/// * Square-cell scripts (Han, kana, Hangul): one character at a time with
///   the single-character pipeline, stroke order included (`word_cells.dart`).
/// * Every other script: the whole word at letter scale, aligned elastically
///   along the line, dots counted where they belong (`word_shape.dart`); a
///   confident [neural] reading can also pass it.
///
/// Failed words always populate [Assessment.highlight], and only where the
/// ink departs from the model, in the learner's writing-slot coordinates.
class WordGrader {
  WordGrader({
    ReferenceMaskRenderer? renderer,
    this.config = const GradingConfig(),
    this.neural,
    this.references,
    this.lookalikes,
  }) : renderer = renderer ?? ReferenceMaskRenderer();

  final ReferenceMaskRenderer renderer;
  final GradingConfig config;
  final NeuralRecognizer? neural;
  final CellReferenceFinder? references;

  /// The word is also weighed against itself with one letter replaced by a
  /// look-alike: the better fit wins.
  final LookalikeFinder? lookalikes;
  static const _maxLookalikes = 12;

  static bool isCellWord(String? script) => cellScripts.contains(script);

  static List<String> _characters(String word) => [
    for (final r in word.runes)
      if (r != 0x20) String.fromCharCode(r),
  ];

  static bool _isRtl(String word) => word.runes.any((r) => r >= 0x0590 && r <= 0x08FF);

  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String word,
    required TextStyle style,
    String? styleKey,
    String? script,
    bool? rtl,
  }) => isCellWord(script)
      ? _gradeCells(strokes, frame, word, style, styleKey, script!)
      : _gradeLine(strokes, frame, word, style, styleKey, script, rtl ?? _isRtl(word));

  /// Completion estimate after a pen-up, from the same evidence as [grade].
  Future<CompletionEstimate> estimate({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String word,
    required TextStyle style,
    String? styleKey,
    String? script,
  }) async {
    if (strokes.every((s) => s.points.isEmpty)) return CompletionEstimate.empty;
    return isCellWord(script)
        ? _estimateCells(strokes, frame, word, style, styleKey, script!)
        : _estimateLine(strokes, frame, word, style, styleKey, script);
  }

  // ------------------------------------------------------------ cells

  Future<List<RefGlyph?>> _references(String script, List<String> chars) async =>
      [for (final c in chars) await references?.call(script, c)];

  Future<Assessment> _gradeCells(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String script,
  ) async {
    final chars = _characters(word);
    final frames = cellFrames(frame, chars.length);
    final refs = await _references(script, chars);
    final targets = [
      for (final (i, c) in chars.indexed) await renderer.render(c, style, frames[i], styleKey: styleKey),
    ];
    final others = [
      for (final (i, c) in chars.indexed)
        [
          for (final o in lookalikes?.call(script, c) ?? const <String>[])
            await renderer.render(o, style, frames[i], styleKey: styleKey),
        ],
    ];
    final pipeline = GradingPipeline(config: config);
    final profile = StyleProfile.defaultFor(script);
    List<Assessment>? best;
    List<List<int>>? split;
    double score(List<Assessment> l) => l.fold(0.0, (a, x) => a + x.scores.match + (x.legible ? 1 : 0));
    for (final s in cellSplits(strokes, frame, chars.length, counts: [for (final r in refs) r?.strokes.length])) {
      final graded = [
        for (final (i, _) in chars.indexed)
          _strict(pipeline.run(
            strokes: [for (final k in s[i]) strokes[k]],
            frame: frames[i],
            target: targets[i],
            confusables: others[i],
            profile: profile,
            reference: refs[i],
          )),
      ];
      if (best == null || score(graded) > score(best)) {
        best = graded;
        split = s;
      }
      if (graded.every((a) => a.legible)) break;
    }
    if (best == null || split == null) {
      return const Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [FeedbackKeys.tooLittleInk]);
    }
    final legible = best.every((a) => a.legible);
    // The faults of the failing characters, or the notes on all of them.
    final telling = legible ? best : best.where((a) => !a.legible).toList();
    double mean(double Function(Stage0Scores) f) => best!.fold(0.0, (a, x) => a + f(x.scores)) / best.length;
    return Assessment(
      legible: legible,
      scores: Stage0Scores(
        shape: mean((s) => s.shape),
        proportion: mean((s) => s.proportion),
        position: mean((s) => s.position),
        coverage: mean((s) => s.coverage),
        extraInk: mean((s) => s.extraInk),
        iou: mean((s) => s.iou),
        match: mean((s) => s.match),
      ),
      feedbackKeys: {
        for (final a in telling) ...a.feedbackKeys,
      }.where((k) => !_placement.contains(k)).take(config.maxFeedback).toList(),
      beauty: legible ? best.fold(0.0, (a, x) => a + (x.beauty ?? 0)) / best.length : null,
      highlight: InkHighlight(
        extra: [for (final a in telling) if (!legible) ...a.highlight.extra],
        missing: [for (final a in telling) if (!legible) ...a.highlight.missing],
        strokes: [
          for (final (i, a) in best.indexed)
            for (final k in a.highlight.strokes) split[i][k],
        ]..sort(),
      ),
    );
  }

  /// 三 is not a careless 二: in a character of up to three strokes, one
  /// stroke more makes another character, however well the rest fits.
  static Assessment _strict(Assessment a) {
    final o = a.order;
    if (!a.legible || o == null || o.expectedCount > 3 || o.actualCount <= o.expectedCount) return a;
    return Assessment(
      legible: false,
      scores: a.scores,
      feedbackKeys: const [FeedbackKeys.strokeCount, FeedbackKeys.extraInk],
      order: o,
      highlight: a.highlight,
    );
  }

  /// Where a character sits in its cell depends on the learner's spacing,
  /// which nobody asked them to match.
  static const _placement = {FeedbackKeys.moveIntoBox, FeedbackKeys.baseline};

  Future<CompletionEstimate> _estimateCells(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String script,
  ) async {
    final chars = _characters(word);
    final frames = cellFrames(frame, chars.length);
    final refs = await _references(script, chars);
    final estimator = CompletionEstimator(config: config);
    const incomplete = CompletionEstimate(Completeness.incomplete, missing: {MissingKeys.strokes});
    CompletionEstimate best = incomplete;
    for (final s in cellSplits(strokes, frame, chars.length, counts: [for (final r in refs) r?.strokes.length])) {
      if (s.any((c) => c.isEmpty)) continue;
      final parts = [
        for (final (i, c) in chars.indexed)
          estimator.glyph(
            strokes: [for (final k in s[i]) strokes[k]],
            frame: frames[i],
            target: refs[i] == null ? await renderer.render(c, style, frames[i], styleKey: styleKey) : null,
            reference: refs[i],
            script: script,
          ),
      ];
      if (parts.every((p) => p.completeness == Completeness.complete)) {
        return const CompletionEstimate(Completeness.complete);
      }
      if (parts.any((p) => p.completeness == Completeness.incomplete)) continue;
      best = CompletionEstimate(
        parts.any((p) => p.completeness == Completeness.overfull) ? Completeness.overfull : Completeness.plausible,
      );
    }
    return best;
  }

  // ------------------------------------------------------------ line

  Future<Assessment> _gradeLine(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    bool rtl,
  ) async {
    final t = config.stage0For(script);
    final ref = await renderer.renderWord(word, style, styleKey: styleKey);
    final length = strokes.fold(0.0, (a, s) => a + pathLength([for (final p in s.points) P2(p.x, p.y)]));
    final cmp = length * kGridSize / math.max(1e-6, frame.box.height) < t.minInkLength
        ? null
        : WordComparison.of(strokes, frame, ref, t);
    if (cmp == null) {
      return const Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [FeedbackKeys.tooLittleInk]);
    }
    var passes = cmp.passes(t);
    String? confusedWith;
    if (passes && script != null && lookalikes != null) {
      for (final other in _lookalikeWords(script, word)) {
        final c = WordComparison.of(strokes, frame, await renderer.renderWord(other, style, styleKey: styleKey), t);
        if (c != null && c.passes(t) && c.match > cmp.match + 0.02) {
          passes = false;
          confusedWith = other;
          break;
        }
      }
    }
    final proportion = gaussLog(cmp.sizeRatio, 0.3) * gaussLog(cmp.aspectRatio, 0.45);
    final position = math.exp(-math.pow(cmp.offset.x / 0.6, 2)) * math.exp(-math.pow(cmp.offset.y / 0.3, 2));
    Stage0Scores scores(double match) => Stage0Scores(
      shape: match,
      proportion: proportion,
      position: position,
      coverage: cmp.coverage,
      extraInk: cmp.extraInk,
      iou: 0,
      match: match,
    );
    if (passes) {
      return Assessment(
        legible: true,
        scores: scores(cmp.match),
        feedbackKeys: [
          if (cmp.sizeRatio < 0.7) FeedbackKeys.writeLarger,
          if (cmp.sizeRatio > 1.4) FeedbackKeys.writeSmaller,
        ],
      );
    }

    // A confident reading of the whole word passes it, but never over dots
    // that are missing: they are what tells the letters apart.
    RecognitionResult? ctc;
    if (neural != null && script != null && confusedWith == null) {
      ctc = await neural!.recognizeWord(script: script, strokes: strokes, frame: frame, expectedWord: word, rtl: rtl);
    }
    if (ctc != null && ctc.spans.isNotEmpty && ctc.spans.every((s) => s.matched) && ctc.confidence >= 0.75 &&
        cmp.dots == DotVerdict.ok) {
      return Assessment(legible: true, scores: scores(math.max(cmp.match, ctc.confidence)), feedbackKeys: const []);
    }

    final keys = <String>[
      if (confusedWith != null) FeedbackKeys.confusable,
      if (cmp.dots != DotVerdict.ok) FeedbackKeys.confusableDots,
      if (cmp.coverage < t.minCoverage || cmp.worstCoverage < t.wordWindowCoverage) FeedbackKeys.missingParts,
      if (cmp.extraInk > t.scribbleExtraInk && cmp.coverage >= t.minCoverage)
        FeedbackKeys.scribble
      else if (cmp.extraInk > t.maxExtraInk)
        FeedbackKeys.extraInk,
      if (cmp.match < t.matchThreshold || cmp.worst < t.wordWindowMatch) FeedbackKeys.shape,
    ];
    final off = cmp.departures(t);
    var highlight = InkHighlight(extra: off.extra, missing: off.missing);
    final bad = ctc?.spans.where((s) => !s.matched).toList() ?? const <CharAlignmentSpan>[];
    if (!highlight.hasErrors || ctc != null && bad.isNotEmpty && bad.length < ctc.spans.length) {
      final spans = _inSpans(strokes, bad);
      if (spans.isNotEmpty) highlight = InkHighlight(extra: spans);
    }
    return Assessment(
      legible: false,
      scores: scores(cmp.match),
      feedbackKeys: keys.take(config.maxFeedback).toList(),
      confusedWith: confusedWith,
      highlight: highlight,
    );
  }

  /// [word] with one letter replaced by a look-alike, at most
  /// [_maxLookalikes] of them.
  List<String> _lookalikeWords(String script, String word) {
    final chars = [for (final r in word.runes) String.fromCharCode(r)];
    final out = <String>{};
    for (var i = 0; i < chars.length; i++) {
      for (final o in lookalikes!(script, chars[i])) {
        if (o != chars[i]) out.add([...chars.take(i), o, ...chars.skip(i + 1)].join());
      }
    }
    return out.take(_maxLookalikes).toList();
  }

  Future<CompletionEstimate> _estimateLine(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
  ) async {
    final t = config.stage0For(script);
    final ref = await renderer.renderWord(word, style, styleKey: styleKey);
    final cmp = WordComparison.of(strokes, frame, ref, t);
    if (cmp == null) return CompletionEstimate.empty;
    // Devanagari: the headline is a stroke of its own, often the last.
    var headline = 1.0;
    if (script == 'deva') {
      final target = await renderer.render(word, style, frame, styleKey: styleKey);
      final h = CompletionEstimator.headlineOf(target);
      if (h != null) {
        headline = CompletionEstimator.headlineCoverageOf(
          GridMapping(frame).strokes(strokes),
          h,
          referenceWidth: target.skeletonBounds!.width,
        );
      }
    }
    final missing = <String>{
      if (cmp.extent < CompletionEstimator.wordIncomplete) MissingKeys.extent,
      if (cmp.dots == DotVerdict.missing) MissingKeys.dots,
      if (headline < CompletionEstimator.headlineMin) MissingKeys.headline,
    };
    if (missing.isNotEmpty) return CompletionEstimate(Completeness.incomplete, missing: missing);
    if (cmp.passes(t) && cmp.extent >= CompletionEstimator.wordComplete) {
      return const CompletionEstimate(Completeness.complete);
    }
    if (cmp.dots == DotVerdict.extra) return const CompletionEstimate(Completeness.overfull);
    return const CompletionEstimate(Completeness.plausible);
  }

  /// The learner's ink inside the character spans the recogniser misread.
  static List<List<P2>> _inSpans(List<GradingStroke> strokes, List<CharAlignmentSpan> spans) => [
    for (final sp in spans)
      for (final s in strokes)
        for (final run in _clip(s, sp.xStart, sp.xEnd))
          if (run.length >= 2) run,
  ];

  /// The parts of [s] with x in [x0, x1].
  static List<List<P2>> _clip(GradingStroke s, double x0, double x1) {
    final out = <List<P2>>[];
    var run = <P2>[];
    for (final p in s.points) {
      if (p.x >= x0 && p.x <= x1) {
        run.add(P2(p.x, p.y));
      } else if (run.isNotEmpty) {
        out.add(run);
        run = [];
      }
    }
    if (run.isNotEmpty) out.add(run);
    return out;
  }
}
