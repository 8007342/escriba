import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'assessment.dart';
import 'config.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'render/reference_renderer.dart';
import 'stage0.dart';

/// Grades a written word against the font rendering of the whole word
/// (design D12): stage 0 over the word's frame (size, placement, overall
/// shape), then stage 0 again in square windows that slide along the word
/// at half a window's step, so every letter is checked at about the
/// resolution of a single-glyph card. Before windowing, the ink is
/// stretched horizontally onto the reference's extent (handwriting is
/// rarely exactly as wide as the font). The word is legible when the whole
/// and every window with reference ink are legible.
///
/// No confusables and no stroke order are graded for words.
class WordGrader {
  WordGrader({ReferenceMaskRenderer? renderer, this.config = const GradingConfig()})
      : renderer = renderer ?? ReferenceMaskRenderer();

  final ReferenceMaskRenderer renderer;
  final GradingConfig config;

  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String word,
    required TextStyle style,
    String? styleKey,
    String? script,
  }) async {
    final verifier = Stage0Verifier(config);
    final whole = await renderer.render(word, style, frame, styleKey: styleKey);
    final overall = verifier.assess(strokes, frame, whole, const [], script: script);
    if (overall.feedbackKeys.contains(FeedbackKeys.tooLittleInk) || whole.isEmpty) return overall;

    final m = GridMapping(frame);
    final ref = _xExtent(whole.mask);
    if (ref == null) return overall;
    final rx0 = m.originX + ref.$1 / m.scale, rx1 = m.originX + (ref.$2 + 1) / m.scale;
    final pts = [for (final s in strokes) ...s.points];
    if (pts.isEmpty) return overall;
    final ix0 = pts.map((p) => p.x).reduce(math.min), ix1 = pts.map((p) => p.x).reduce(math.max);
    final side = frame.box.height;
    if (rx1 - rx0 <= side * 1.1 || ix1 - ix0 < 1) return overall;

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
    final windows = <Assessment>[];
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
      windows.add(verifier.assess(clipped, wf, r, const [], script: script));
    }
    final failed = windows.where((w) => !w.legible).toList();
    final legible = overall.legible && failed.isEmpty;
    final match = windows.isEmpty
        ? overall.scores.match
        : math.min(overall.scores.match, windows.map((w) => w.scores.match).reduce((a, b) => a + b) / windows.length);
    final s = overall.scores;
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
      feedbackKeys: [
        ...{...overall.feedbackKeys, if (failed.isNotEmpty) ...failed.first.feedbackKeys},
      ].take(config.maxFeedback).toList(),
    );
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
