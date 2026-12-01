import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'assessment.dart';
import 'config.dart';
import 'geometry/geometry.dart';
import 'highlight.dart';
import 'input.dart';
import 'neural_recognizer.dart';
import 'render/reference_renderer.dart';
import 'stage0.dart';

/// Grades a written word against the font rendering of the whole word
/// (design D12) and, when [neural] is present, CTC sequence alignment along
/// the writing direction (handling connected Arabic ligatures, Devanagari
/// headlines, Russian cursive, and uneven spacing).
///
/// Failed words always populate [Assessment.highlight] highlighting ONLY the
/// problematic character span(s) in the learner's writing-slot coordinates.
class WordGrader {
  WordGrader({
    ReferenceMaskRenderer? renderer,
    this.config = const GradingConfig(),
    this.neural,
  }) : renderer = renderer ?? ReferenceMaskRenderer();

  final ReferenceMaskRenderer renderer;
  final GradingConfig config;
  final NeuralRecognizer? neural;

  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String word,
    required TextStyle style,
    String? styleKey,
    String? script,
    bool rtl = false,
  }) async {
    final verifier = Stage0Verifier(config);
    final whole = await renderer.render(word, style, frame, styleKey: styleKey);
    final overall = verifier.assess(strokes, frame, whole, const [], script: script);
    if (overall.feedbackKeys.contains(FeedbackKeys.tooLittleInk) || whole.isEmpty) return overall;

    // Run neural CTC alignment when available (handles connected cursive/ligatures).
    RecognitionResult? ctc;
    if (neural != null && script != null) {
      ctc = await neural!.recognizeWord(
        script: script,
        strokes: strokes,
        frame: frame,
        expectedWord: word,
        rtl: rtl,
      );
    }

    final m = GridMapping(frame);
    final ref = _xExtent(whole.mask);
    if (ref == null) return overall;
    final rx0 = m.originX + ref.$1 / m.scale, rx1 = m.originX + (ref.$2 + 1) / m.scale;
    final pts = [for (final s in strokes) ...s.points];
    if (pts.isEmpty) return overall;
    final ix0 = pts.map((p) => p.x).reduce(math.min), ix1 = pts.map((p) => p.x).reduce(math.max);
    final side = frame.box.height;

    final ctcStrongPass =
        ctc != null && ctc.spans.isNotEmpty && ctc.spans.every((sp) => sp.matched) && ctc.confidence >= 0.75;

    if (rx1 - rx0 <= side * 1.1 || ix1 - ix0 < 1) {
      if (!overall.legible && ctcStrongPass) {
        return Assessment(
          legible: true,
          scores: Stage0Scores(
            shape: ctc.confidence,
            proportion: overall.scores.proportion,
            position: overall.scores.position,
            coverage: overall.scores.coverage,
            extraInk: overall.scores.extraInk,
            iou: overall.scores.iou,
            match: ctc.confidence,
          ),
          feedbackKeys: const [],
          highlight: InkHighlight.none,
        );
      }
      if (!overall.legible) {
        return Assessment(
          legible: false,
          scores: overall.scores,
          feedbackKeys: overall.feedbackKeys,
          highlight: _highlightFromSpans(strokes, ctc?.spans ?? const [], fallbackX0: ix0, fallbackX1: ix1),
        );
      }
      return overall;
    }

    final k = (rx1 - rx0) / (ix1 - ix0);
    final stretched = [
      for (final s in strokes)
        GradingStroke([
          for (final p in s.points) GPoint(rx0 + (p.x - ix0) * k, p.y, tMicros: p.tMicros, pressure: p.pressure),
        ]),
    ];

    final step = side / 2;
    final from = rx0 - side * 0.25, to = rx1 + side * 0.25;
    final n = math.max(1, ((to - from - side) / step).ceil() + 1);
    final windows = <(Assessment, double, double)>[];
    for (var i = 0; i < n; i++) {
      final x = n == 1 ? from : from + (to - from - side) * i / (n - 1);
      final wf = GradingFrame(
        box: GRect.fromLTWH(x, frame.box.top, side, side),
        baselineY: frame.baselineY,
        unit: frame.unit,
      );
      final r = await renderer.render(word, style, wf, styleKey: styleKey, layoutBox: frame.box);
      if (_pixels(r.mask) < 12) continue;
      final clipped = _clip(stretched, x - side * 0.02, x + side * 1.02);
      final assessed = verifier.assess(clipped, wf, r, const [], script: script);
      // Map window x-range back to learner's unstretched ink coordinates.
      final origX0 = ix0 + (x - rx0) / k;
      final origX1 = ix0 + (x + side - rx0) / k;
      windows.add((assessed, origX0, origX1));
    }
    final failed = windows.where((w) => !w.$1.legible).toList();
    final legible = ctcStrongPass || (overall.legible && failed.isEmpty);
    final match = ctcStrongPass
        ? math.max(overall.scores.match, ctc.confidence)
        : (windows.isEmpty
            ? overall.scores.match
            : math.min(
                overall.scores.match,
                windows.map((w) => w.$1.scores.match).reduce((a, b) => a + b) / windows.length,
              ));
    final s = overall.scores;

    // Build per-character error highlight on failed words (prefer CTC character
    // spans; fall back to failed window x-ranges in learner ink coordinates).
    InkHighlight highlight = InkHighlight.none;
    if (!legible) {
      if (ctc != null && ctc.spans.any((sp) => !sp.matched)) {
        highlight = _highlightFromSpans(strokes, ctc.spans, fallbackX0: ix0, fallbackX1: ix1);
      } else if (failed.isNotEmpty) {
        final extra = <List<P2>>[];
        for (final fw in failed) {
          for (final clipped in _clip(strokes, fw.$2, fw.$3)) {
            if (clipped.points.length >= 2) {
              extra.add([for (final p in clipped.points) P2(p.x, p.y)]);
            }
          }
        }
        highlight = InkHighlight(extra: extra);
      }
    }

    return Assessment(
      legible: legible,
      scores: Stage0Scores(
        shape: s.shape,
        proportion: s.proportion,
        position: s.position,
        coverage: s.coverage,
        extraInk: s.extraInk,
        iou: s.iou,
        match: match,
      ),
      feedbackKeys: legible
          ? const []
          : [
              ...{...overall.feedbackKeys, if (failed.isNotEmpty) ...failed.first.$1.feedbackKeys},
            ].take(config.maxFeedback).toList(),
      highlight: highlight,
    );
  }

  /// Extracts learner ink strokes falling inside mismatched CTC character spans
  /// so only the problematic character region(s) are highlighted.
  static InkHighlight _highlightFromSpans(
    List<GradingStroke> strokes,
    List<CharAlignmentSpan> spans, {
    required double fallbackX0,
    required double fallbackX1,
  }) {
    final bad = spans.where((sp) => !sp.matched).toList();
    final extra = <List<P2>>[];
    if (bad.isNotEmpty) {
      for (final sp in bad) {
        for (final clipped in _clip(strokes, sp.xStart, sp.xEnd)) {
          if (clipped.points.length >= 2) {
            extra.add([for (final p in clipped.points) P2(p.x, p.y)]);
          }
        }
      }
    }
    if (extra.isEmpty) {
      for (final clipped in _clip(strokes, fallbackX0, fallbackX1)) {
        if (clipped.points.length >= 2) {
          extra.add([for (final p in clipped.points) P2(p.x, p.y)]);
        }
      }
    }
    return InkHighlight(extra: extra);
  }

  static (int, int)? _xExtent(Mask m) {
    int? lo, hi;
    for (var y = 0; y < m.height; y++) {
      for (var x = 0; x < m.width; x++) {
        if (m.data[y * m.width + x] != 0) {
          lo = lo == null ? x : math.min(lo, x);
          hi = hi == null ? x : math.max(hi, x);
        }
      }
    }
    return lo == null ? null : (lo, hi!);
  }

  static int _pixels(Mask m) => m.data.fold(0, (a, v) => a + (v != 0 ? 1 : 0));

  /// The parts of [strokes] with x in [x0, x1] (a stroke leaving and
  /// re-entering the window becomes two).
  static List<GradingStroke> _clip(List<GradingStroke> strokes, double x0, double x1) {
    final out = <GradingStroke>[];
    for (final s in strokes) {
      var run = <GPoint>[];
      for (final p in s.points) {
        if (p.x >= x0 && p.x <= x1) {
          run.add(p);
        } else if (run.isNotEmpty) {
          out.add(GradingStroke(run));
          run = [];
        }
      }
      if (run.isNotEmpty) out.add(GradingStroke(run));
    }
    return out;
  }
}
