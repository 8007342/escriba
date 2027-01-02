/// Automatic check (design D11, docs/research/auto-evaluation.md §4):
/// a cheap completion estimate after every pen-up, and the per-card state
/// machine that turns estimates into "grade now" decisions.
///
/// Pure Dart: the detector owns no timers and reads time only through an
/// injected clock. The practice controller asks it when to wake next
/// ([CompletionDetector.nextWake]) and calls [CompletionDetector.tick].
library;

import 'dart:math' as math;

import 'config.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'ref_strokes.dart';
import 'reference_mask.dart';
import 'stage0.dart';
import 'stroke_order.dart';

// ---------------------------------------------------------------- estimate

/// How complete an attempt looks after a pen-up (never a verdict).
enum Completeness {
  /// Every expected piece is present and matches.
  complete,

  /// Matches, but more ink could legitimately follow.
  plausible,

  /// Known pieces are missing (strokes, dots, headline, coverage).
  incomplete,

  /// More strokes or dots than expected (the learner may be correcting).
  overfull,
}

/// What an incomplete estimate found missing (for the "unfinished?" hint).
abstract final class MissingKeys {
  static const strokes = 'strokes';
  static const dots = 'dots';
  static const headline = 'headline';
  static const coverage = 'coverage';
  static const extent = 'extent';
}

class CompletionEstimate {
  const CompletionEstimate(
    this.completeness, {
    this.missing = const {},
    this.expectedNextStroke,
    this.missedInARow = 0,
  });

  static const empty = CompletionEstimate(Completeness.incomplete, missing: {MissingKeys.strokes});

  final Completeness completeness;

  /// [MissingKeys] found missing.
  final Set<String> missing;

  /// Glyphs with reference strokes: the first reference stroke (canonical
  /// order) not yet covered by a matching learner stroke.
  final int? expectedNextStroke;

  /// Glyphs with reference strokes: how many of the latest learner strokes
  /// in a row match no reference stroke (drives the trace-level hint).
  final int missedInARow;

  @override
  String toString() => 'CompletionEstimate(${completeness.name}, missing: $missing)';
}

/// Evidence about a glyph without reference strokes, from stage 0.
class GlyphEvidence {
  const GlyphEvidence({
    required this.bodyStrokes,
    required this.attemptDots,
    required this.refDots,
    required this.refComponents,
    required this.match,
    required this.coverage,
    required this.extraInk,
    required this.thresholds,
    this.supersetConfusable = false,
    this.headline = false,
    this.headlineCoverage = 1,
    int? attemptMarks,
    int? refMarks,
  }) : attemptMarks = attemptMarks ?? attemptDots,
       refMarks = refMarks ?? refDots;

  /// The learner's dot strokes, one per stroke, and the reference's small
  /// components: an accent or a dakuten tick is one mark however many dots
  /// its shape reads as.
  final int attemptMarks;
  final int refMarks;

  /// Learner strokes that are not dots.
  final int bodyStrokes;
  final int attemptDots;
  final int refDots;

  /// Connected non-dot components of the reference (each needs a stroke).
  final int refComponents;
  final double match;
  final double coverage;
  final double extraInk;
  final Stage0Thresholds thresholds;

  /// A confusable has more dots or components than the target (ب → ت).
  final bool supersetConfusable;

  /// The reference has a Devanagari headline (shirorekha).
  final bool headline;

  /// How much of the reference headline the attempt's ink spans (0..1).
  final double headlineCoverage;
}

/// Evidence about a word (a sequence of glyphs) written on one line.
class WordEvidence {
  const WordEvidence({
    required this.extent,
    required this.attemptDots,
    required this.refDots,
    required this.match,
    required this.matchThreshold,
    this.headline = false,
    this.headlineCoverage = 1,
  });

  /// Ink span along the writing direction ÷ the reference word's span.
  final double extent;
  final int attemptDots;
  final int refDots;
  final double match;
  final double matchThreshold;
  final bool headline;
  final double headlineCoverage;
}

/// Pure completion estimators (handwriting-assessment spec, "Completion
/// estimate" and the per-script requirements).
class CompletionEstimator {
  const CompletionEstimator({this.config = const GradingConfig()});

  final GradingConfig config;

  /// Devanagari: a headline covered less than this is missing.
  static const headlineMin = 0.6;

  /// Words: complete at ≥ this share of the reference extent (tolerant of
  /// narrower personal handwriting once shape and dots match)…
  static const wordComplete = 0.65;

  /// …and incomplete below this (truly unfinished word).
  static const wordIncomplete = 0.55;

  /// A learner stroke whose extent is under this share of the grid is a dot.
  static const dotStrokeExtent = 0.12;

  // ---- stage-0 evidence (no reference strokes) ----------------------------

  /// Classifies [e] (spec: "Missing parts …" and "Matching shape …").
  static CompletionEstimate fromEvidence(GlyphEvidence e) {
    final t = e.thresholds;
    final missing = <String>{
      if (e.bodyStrokes < e.refComponents) MissingKeys.strokes,
      if (e.attemptDots < e.refDots && e.attemptMarks < e.refMarks) MissingKeys.dots,
      if (e.coverage < 0.5 * t.minCoverage) MissingKeys.coverage,
      if (e.headline && e.headlineCoverage < headlineMin) MissingKeys.headline,
    };
    // Missing dots are the key rule: ب before its dot is never complete.
    if (missing.isNotEmpty) return CompletionEstimate(Completeness.incomplete, missing: missing);
    if (e.attemptDots > e.refDots && e.attemptMarks > e.refMarks || e.extraInk > t.maxExtraInk) {
      return const CompletionEstimate(Completeness.overfull);
    }
    final passes = e.match >= t.matchThreshold && e.coverage >= t.minCoverage;
    if (passes) {
      return CompletionEstimate(e.supersetConfusable ? Completeness.plausible : Completeness.complete);
    }
    if (e.match >= 0.6 * t.matchThreshold) return const CompletionEstimate(Completeness.plausible);
    return const CompletionEstimate(Completeness.incomplete, missing: {MissingKeys.coverage});
  }

  /// Classifies a word (spec: "Completion of words").
  static CompletionEstimate fromWord(WordEvidence e) {
    final missing = <String>{
      if (e.extent < wordIncomplete) MissingKeys.extent,
      if (e.attemptDots < e.refDots) MissingKeys.dots,
      if (e.headline && e.headlineCoverage < headlineMin) MissingKeys.headline,
    };
    if (missing.isNotEmpty) return CompletionEstimate(Completeness.incomplete, missing: missing);
    if (e.extent >= wordComplete && e.match >= e.matchThreshold && e.attemptDots == e.refDots) {
      return const CompletionEstimate(Completeness.complete);
    }
    if (e.attemptDots > e.refDots) return const CompletionEstimate(Completeness.overfull);
    return const CompletionEstimate(Completeness.plausible);
  }

  /// Gathers stage-0 evidence for [strokes] against [target].
  GlyphEvidence evidence(
    List<GradingStroke> strokes,
    GradingFrame frame,
    ReferenceMask target,
    List<ReferenceMask> confusables, {
    String? script,
  }) {
    final t = config.stage0For(script);
    final grid = GridMapping(frame).strokes(strokes).where((s) => s.isNotEmpty).toList();
    final dotStrokes = <List<P2>>[], body = <List<P2>>[];
    final dotLimit = dotExtentFor(target), dotted = grid.isNotEmpty && target.letter != null;
    final at = dotted ? Stage0Verifier.dotStrokes(grid, target) : null;
    for (final (i, s) in grid.indexed) {
      ((at?.contains(i) ?? isDotStroke(s, maxExtent: dotLimit)) ? dotStrokes : body).add(s);
    }
    final cmp = grid.isEmpty || target.isEmpty ? null : const Stage0Verifier().compare(grid, target, t);
    // A mark larger than a dot, like the bow of कॉ, where the model has it.
    final marked = !dotted && grid.isNotEmpty && (cmp?.coverage ?? 0) >= 0.9 && (Stage0Verifier.marksFor(grid, target)?.own ?? false);
    final dots = dotted
        ? Stage0Verifier.dotsFor(grid, target).count
        : marked
        ? target.dots
        : _dotsOfStrokes(dotStrokes, target.strokeWidth);
    final headline = script == 'deva' ? headlineOf(target) : null;
    return GlyphEvidence(
      bodyStrokes: body.length,
      attemptDots: dots,
      refDots: target.dots,
      attemptMarks: dotted ? dots : (marked ? target.dotComponents.length : dotStrokes.length),
      refMarks: dotted ? target.dots : target.dotComponents.length,
      refComponents: target.bodyComponents,
      match: cmp?.match ?? 0,
      coverage: cmp?.coverage ?? 0,
      extraInk: cmp?.extraInk ?? 1,
      thresholds: t,
      supersetConfusable: confusables.any(
        (c) =>
            c.glyph != target.glyph && !c.isEmpty && (c.dots > target.dots || c.bodyComponents > target.bodyComponents),
      ),
      headline: headline != null,
      headlineCoverage: headline == null ? 1 : headlineCoverageOf(
              body,
              headline,
              referenceWidth: target.skeletonBounds!.width,
              depth: depthOf(headline, target.skeletonBounds!),
            ),
    );
  }

  /// A short stroke (tap or tiny dash) counts as a dot.
  static bool isDotStroke(List<P2> grid, {double maxExtent = kGridSize * dotStrokeExtent}) {
    final b = Bounds.of(grid);
    if (b == null) return false;
    return math.max(b.width, b.height) < maxExtent;
  }

  /// Longest extent (grid pixels) of a learner stroke counted as a dot for
  /// [ref]. A reference with dots (ب, ё, i) takes dashes up to
  /// [dotStrokeExtent] of the grid; one without (g, т, अ) only taps: a
  /// short tick, a crossbar or the ear of a g is part of the body, and
  /// counting it as a dot made a finished letter look overfull and wait.
  static double dotExtentFor(ReferenceMask ref) => ref.dots > 0 ? kGridSize * dotStrokeExtent : tapExtent;

  /// A tap: under this extent (grid pixels) a stroke is a dot for any reference.
  static const tapExtent = 2.5;

  /// Dots in the learner's dot strokes: one per tap, two or three for a
  /// dash standing for a dot pair or triple (by its length in dot sizes).
  static int _dotsOfStrokes(List<List<P2>> dotStrokes, double dotSize) {
    var n = 0;
    final d = math.max(2.0, dotSize);
    for (final s in dotStrokes) {
      final l = pathLength(s);
      n += l <= d * 1.2 ? 1 : (l <= d * 3 ? 2 : 3);
    }
    return n;
  }

  /// The reference's Devanagari headline: the longest horizontal skeleton
  /// run in the top third of the glyph, when it spans at least half its
  /// width. Returns its (y, x0, x1) in grid pixels, or null.
  static ({double y, double x0, double x1})? headlineOf(ReferenceMask ref) {
    final b = ref.skeletonBounds;
    if (b == null || b.width < 4) return null;
    final sk = ref.skeleton;
    var best = 0, bestY = 0, bestX0 = 0;
    final yTo = (b.minY + (b.height) / 3).ceil();
    for (var y = b.minY.floor(); y <= yTo && y < sk.height; y++) {
      // Merge runs over 1-pixel breaks (skeleton steps).
      var run = 0, start = 0, gap = 0;
      for (var x = 0; x < sk.width; x++) {
        final on = sk.data[y * sk.width + x] != 0 || (y + 1 < sk.height && sk.data[(y + 1) * sk.width + x] != 0);
        if (on) {
          if (run == 0) start = x;
          run += 1 + gap;
          gap = 0;
          if (run > best) {
            best = run;
            bestY = y;
            bestX0 = start;
          }
        } else if (run > 0 && gap < 1) {
          gap++;
        } else {
          run = 0;
          gap = 0;
        }
      }
    }
    if (best < b.width * 0.5) return null;
    return (y: bestY + 0.5, x0: bestX0.toDouble(), x1: (bestX0 + best).toDouble());
  }

  /// How far down the letter its headline runs, as a share of its height: signs
  /// stand over it (ई, दो).
  static double depthOf(({double y, double x0, double x1}) headline, Bounds model) =>
      ((headline.y - model.minY) / math.max(1, model.height)).clamp(0.0, 0.5);

  /// Union of near-horizontal spans in the top quarter, from [depth] on. Include split and
  /// stem-joined headlines, counting retraced spans only once.
  static double headlineCoverageOf(
    List<List<P2>> body,
    ({double y, double x0, double x1}) headline, {
    double? referenceWidth,
    double depth = 0,
  }) {
    final all = Bounds.of(body.expand((s) => s));
    if (all == null || all.width <= 0) return 0;
    final scale = referenceWidth == null || referenceWidth <= 0 ? 1.0 : all.width / referenceWidth;
    final want = (headline.x1 - headline.x0) * scale;
    if (want <= 0) return 0;
    final top = all.minY + math.max(3.0, all.height * (0.25 + depth));
    final spans = <(double, double)>[];
    for (final s in body) {
      for (var i = 1; i < s.length; i++) {
        final a = s[i - 1], b = s[i];
        if (a.y > top || b.y > top || (a.y - b.y).abs() > (a.x - b.x).abs() * 0.5) continue;
        spans.add((math.min(a.x, b.x), math.max(a.x, b.x)));
      }
    }
    spans.sort((a, b) => a.$1.compareTo(b.$1));
    var end = all.minX, covered = 0.0;
    for (final (left, right) in spans) {
      covered += math.max(0.0, right - math.max(left, end));
      end = math.max(end, right);
    }
    return (covered / want).clamp(0.0, 1.0);
  }

  /// Gathers word evidence for [strokes] against the rendered [word].
  WordEvidence wordEvidence(List<GradingStroke> strokes, GradingFrame frame, ReferenceMask word, {String? script}) {
    final t = config.stage0For(script);
    final grid = GridMapping(frame).strokes(strokes).where((s) => s.isNotEmpty).toList();
    final ink = Bounds.of(grid.expand((s) => s));
    final ref = word.skeletonBounds;
    final extent = ink == null || ref == null || ref.width <= 0 ? 0.0 : (ink.width + 1) / (ref.width + 1);
    final dotStrokes = grid.where((s) => isDotStroke(s, maxExtent: dotExtentFor(word))).toList();
    final cmp = grid.isEmpty || word.isEmpty ? null : const Stage0Verifier().compare(grid, word, t);
    final headline = script == 'deva' ? headlineOf(word) : null;
    return WordEvidence(
      extent: extent,
      attemptDots: _dotsOfStrokes(dotStrokes, word.strokeWidth),
      refDots: word.dots,
      match: cmp?.match ?? 0,
      matchThreshold: t.matchThreshold,
      headline: headline != null,
      headlineCoverage: headline == null
          ? 1
          : headlineCoverageOf(
              grid.where((s) => !isDotStroke(s, maxExtent: dotExtentFor(word))).toList(),
              headline,
              referenceWidth: ref!.width,
              depth: depthOf(headline, ref),
            ),
    );
  }

  /// Estimate for a glyph: stroke matching when [reference] strokes exist,
  /// else stage-0 evidence against [target].
  CompletionEstimate glyph({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    ReferenceMask? target,
    List<ReferenceMask> confusables = const [],
    RefGlyph? reference,
    String? script,
  }) {
    if (strokes.every((s) => s.points.isEmpty)) return CompletionEstimate.empty;
    if (reference != null && reference.strokes.isNotEmpty) {
      return fromStrokes(strokes, frame, reference, t: config.strokeOrder);
    }
    if (target == null) return const CompletionEstimate(Completeness.plausible);
    return fromEvidence(evidence(strokes, frame, target, confusables, script: script));
  }

  /// Estimate for a word card: the target is a glyph sequence rendered as
  /// one reference ([word]).
  CompletionEstimate word({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required ReferenceMask word,
    String? script,
  }) {
    if (strokes.every((s) => s.points.isEmpty)) return CompletionEstimate.empty;
    return fromWord(wordEvidence(strokes, frame, word, script: script));
  }

  // ---- reference strokes (Han, kana, kanji) -------------------------------

  /// Stroke-matched completion (spec: "Completion of glyphs with reference
  /// strokes"): hanzi-writer's "all strokes matched" event, tolerant of
  /// order. Learner strokes are assigned to reference strokes in the lesson
  /// box, then refitted onto the bounds of the reference strokes they were
  /// assigned to (so a partial glyph is not stretched over the whole box).
  static CompletionEstimate fromStrokes(
    List<GradingStroke> strokes,
    GradingFrame frame,
    RefGlyph ref, {
    StrokeOrderThresholds t = const StrokeOrderThresholds(),
  }) {
    final b = frame.box;
    final side = math.max(b.width, b.height);
    // Taps are ignored, as in hanzi-writer.
    final learner = <List<P2>>[
      for (final st in strokes)
        if (st.points.length >= 2)
          [for (final p in st.points) P2((p.x - b.centerX) / side + 0.5, (p.y - b.centerY) / side + 0.5)],
    ].where((s) => pathLength(s) > 0.01).toList();
    final n = ref.strokes.length, m = learner.length;
    if (m == 0) {
      return CompletionEstimate(Completeness.incomplete, missing: const {MissingKeys.strokes}, expectedNextStroke: 0);
    }
    if (m > n) return const CompletionEstimate(Completeness.overfull);

    var assignment = _assign(learner, ref, t);
    final assigned = [
      for (final j in assignment)
        if (j >= 0) ref.strokes[j],
    ];
    final to = Bounds.of(assigned.expand((s) => s.median));
    final from = Bounds.of(learner.expand((s) => s));
    final fitted = to == null || from == null ? learner : fitBounds(learner, from, to);
    assignment = _assign(fitted, ref, t);

    final matched = <bool>[
      for (var i = 0; i < m; i++)
        assignment[i] >= 0 && strokeMatches(fitted[i], ref.strokes[assignment[i]].median, t).isMatch,
    ];
    final covered = <int>{
      for (var i = 0; i < m; i++)
        if (matched[i]) assignment[i],
    };
    // Unassigned mergeable strokes covered by a learner stroke that joins them.
    for (var j = 0; j < n; j++) {
      if (covered.contains(j) || assignment.contains(j) || !ref.strokes[j].mayMerge) continue;
      if (_nearInk(ref.strokes[j].median, fitted, t.avgDist * t.leniency)) covered.add(j);
    }
    var missedInARow = 0;
    for (var i = m - 1; i >= 0 && !matched[i]; i--) {
      missedInARow++;
    }
    int? next;
    for (final j in ref.allOrders.first) {
      if (!covered.contains(j)) {
        next = j;
        break;
      }
    }
    final mergeable = ref.strokes.where((s) => s.mayMerge).length;
    if (covered.length == n) {
      return CompletionEstimate(Completeness.complete, missedInARow: missedInARow);
    }
    final unassigned = [
      for (var j = 0; j < n; j++)
        if (!assignment.contains(j) && !covered.contains(j)) j,
    ];
    if (m < n - mergeable || unassigned.isNotEmpty) {
      return CompletionEstimate(
        Completeness.incomplete,
        missing: const {MissingKeys.strokes},
        expectedNextStroke: next,
        missedInARow: missedInARow,
      );
    }
    return CompletionEstimate(Completeness.plausible, expectedNextStroke: next, missedInARow: missedInARow);
  }

  static List<int> _assign(List<List<P2>> learner, RefGlyph ref, StrokeOrderThresholds t) {
    final refPts = [for (final s in ref.strokes) resample(s.median, t.resamplePoints)];
    final cost = [
      for (final l in learner)
        () {
          final pts = resample(l, t.resamplePoints);
          final rev = pts.reversed.toList();
          return [for (final r in refPts) math.min(dtw(pts, r, band: t.dtwBand), dtw(rev, r, band: t.dtwBand))];
        }(),
    ];
    return hungarian(cost);
  }

  static bool _nearInk(List<P2> median, List<List<P2>> ink, double maxAvg) {
    if (median.isEmpty) return false;
    var sum = 0.0;
    for (final p in median) {
      var best = double.infinity;
      for (final s in ink) {
        for (final q in s) {
          best = math.min(best, p.distanceTo(q));
        }
      }
      sum += best;
    }
    return sum / median.length <= maxAvg;
  }
}

// ---------------------------------------------------------------- gaps

/// Assistance groups with separate gap estimates: looking at a model
/// (demo/trace/copy) or writing from memory (cover/recall).
enum GapGroup { model, memory }

/// The learner's inter-stroke gap ĝ (spec: "Inter-stroke gap estimate"):
/// the 90th percentile of the last [window] in-attempt gaps, clamped.
class GapEstimator {
  GapEstimator({required this.coldStart, List<Duration> gaps = const []}) : _gaps = [...gaps];

  /// Cold-start ĝ for adults (children × 1.5).
  static Duration coldStartFor(GapGroup g, {bool child = false}) =>
      Duration(milliseconds: ((g == GapGroup.memory ? 600 : 900) * (child ? 1.5 : 1)).round());

  static const window = 40;
  static const minGap = Duration(milliseconds: 50);
  static const maxGap = Duration(seconds: 8);
  static const minEstimate = Duration(milliseconds: 250);
  static const maxEstimate = Duration(milliseconds: 2500);

  final Duration coldStart;
  final List<Duration> _gaps;

  List<Duration> get gaps => List.unmodifiable(_gaps);

  void add(Duration g) {
    final c = Duration(microseconds: g.inMicroseconds.clamp(minGap.inMicroseconds, maxGap.inMicroseconds));
    _gaps.add(c);
    if (_gaps.length > window) _gaps.removeRange(0, _gaps.length - window);
  }

  /// ĝ: the p90 of the recorded gaps, or [coldStart] before any.
  Duration get estimate {
    if (_gaps.isEmpty) return coldStart;
    final sorted = [for (final g in _gaps) g.inMicroseconds]..sort();
    final idx = ((sorted.length - 1) * 0.9).round();
    return Duration(microseconds: sorted[idx].clamp(minEstimate.inMicroseconds, maxEstimate.inMicroseconds));
  }
}

// ---------------------------------------------------------------- detector

/// Card tiers: words wait longer between pen-ups; fluency strips commit crisply.
enum CompletionTier { glyph, word, sentence, strip }

/// The Settings pace ("quick / normal / patient").
enum CheckPace {
  quick(0.7),
  normal(1.0),
  patient(1.5);

  const CheckPace(this.factor);
  final double factor;

  static CheckPace? byName(String? n) => CheckPace.values.where((p) => p.name == n).firstOrNull;
}

/// Why an attempt was committed (logged with the attempt).
enum CommitReason { complete, idle, stall, manual, slotChange }

/// Wait lengths (spec: "Check waits", "Grace window to reopen").
class CompletionTiming {
  const CompletionTiming({
    this.afterUndo = const Duration(milliseconds: 1200),
    this.hoverHold = const Duration(milliseconds: 250),
  });

  /// Minimum wait after an undo.
  final Duration afterUndo;

  /// A hover sample holds the check this long.
  final Duration hoverHold;

  static Duration _clampMs(double ms, int lo, int hi) => Duration(milliseconds: ms.clamp(lo, hi).round());

  Duration complete(Duration g) => _clampMs(0.8 * g.inMilliseconds, 300, 900);
  Duration idle(Duration g) => _clampMs(2.0 * g.inMilliseconds, 900, 2500);
  Duration stall(Duration g) => _clampMs(5.0 * g.inMilliseconds, 3000, 8000);
  Duration grace(Duration g) => _clampMs(1.5 * g.inMilliseconds, 1000, 2000);

  Duration forClass(Completeness c, Duration g) => switch (c) {
    Completeness.complete => complete(g),
    Completeness.plausible || Completeness.overfull => idle(g),
    Completeness.incomplete => stall(g),
  };

  static double tierFactor(CompletionTier t) => switch (t) {
    CompletionTier.glyph => 1.0,
    CompletionTier.word => 1.25,
    CompletionTier.sentence => 1.5,
    CompletionTier.strip => 0.85,
  };
}

/// Phases of one card's attempt (research §4.2).
enum CheckPhase { empty, writing, pending, committed, recorded }

/// What the controller must do after a detector call.
sealed class CheckAction {
  const CheckAction();
}

/// Grade the attempt now. [grace] null: record at once (check tick).
class CommitAction extends CheckAction {
  const CommitAction(this.reason, this.estimate, {required this.wait, this.grace});
  final CommitReason reason;
  final CompletionEstimate estimate;

  /// The wait that elapsed (zero for manual and slot-change commits).
  final Duration wait;
  final Duration? grace;

  /// The estimate was still incomplete: add the "unfinished?" hint.
  bool get unfinished => estimate.completeness == Completeness.incomplete;
}

/// The grace window ended: store the shown verdict.
class RecordAction extends CheckAction {
  const RecordAction();
}

/// Pen-down or undo within the grace window: hide the verdict, record
/// nothing, keep writing.
class ReopenAction extends CheckAction {
  const ReopenAction();
}

/// Undo or erase after the attempt was recorded: a retry.
class RetryAction extends CheckAction {
  const RetryAction();
}

/// The per-card completion detector (spec: "Automatic check").
///
/// Feed it the slot's pen events; it decides when to commit. Everything is
/// timed with [clock]; it never starts timers itself: after each call, wake
/// it at [nextWake] with [tick].
class CompletionDetector {
  CompletionDetector({
    required this.clock,
    Duration? gap,
    this.pace = CheckPace.normal,
    this.tier = CompletionTier.glyph,
    this.auto = true,
    this.timing = const CompletionTiming(),
  }) : gap = gap ?? const Duration(milliseconds: 600);

  final DateTime Function() clock;

  /// ĝ, the learner's inter-stroke gap (update as gaps are measured).
  Duration gap;
  CheckPace pace;
  CompletionTier tier;

  /// Rolling velocity multiplier from single-stroke and overall writing speed
  /// (clamped to 0.55–1.35 so fast single-stroke writers speed up smoothly).
  double velocityFactor = 1.0;

  /// False: only [checkNow] commits (Settings "check automatically" off).
  bool auto;
  final CompletionTiming timing;

  CheckPhase _phase = CheckPhase.empty;
  CompletionEstimate _estimate = CompletionEstimate.empty;
  DateTime? _deadline;
  DateTime? _pendingSince;
  Duration _wait = Duration.zero;
  DateTime? _graceUntil;
  DateTime? _lastUp;
  bool _afterUndo = false;
  DateTime? _lastHover;
  Duration? _heldRemaining;
  bool _awaitsHelp = false;
  bool _retry = false;

  /// Measured in-attempt gaps since the last [takeGaps].
  final List<Duration> _newGaps = [];

  int undos = 0;
  int reopens = 0;
  bool hoverSeen = false;

  CheckPhase get phase => _phase;
  CompletionEstimate get estimate => _estimate;

  /// The current attempt is a retry (after a recorded first attempt).
  bool get retry => _retry;

  /// When the pending check fires (null: none pending).
  DateTime? get deadline => _deadline;
  DateTime? get pendingSince => _pendingSince;

  /// The wait chosen at the last pen-up (for the tick's arc and the log).
  Duration get wait => _wait;

  /// The pending check is held by a hovering pen.
  bool get held => _heldRemaining != null;

  Duration _scaled(Duration d) {
    final v = velocityFactor.clamp(0.55, 1.35);
    return Duration(microseconds: (d.inMicroseconds * pace.factor * CompletionTiming.tierFactor(tier) * v).round());
  }

  /// Duration until the controller should call [tick] (null: no wake).
  Duration? get nextWake {
    final now = clock();
    DateTime? at;
    if (_phase == CheckPhase.pending) {
      at = held ? _lastHover!.add(timing.hoverHold) : _deadline;
    } else if (_phase == CheckPhase.committed) {
      at = _graceUntil;
    }
    if (at == null) return null;
    final d = at.difference(now);
    return d.isNegative ? Duration.zero : d;
  }

  /// Gaps measured since the last call (feed them to a [GapEstimator]).
  List<Duration> takeGaps() {
    final g = List.of(_newGaps);
    _newGaps.clear();
    return g;
  }

  /// A new card: back to empty.
  void reset() {
    _phase = CheckPhase.empty;
    _estimate = CompletionEstimate.empty;
    _deadline = _pendingSince = _graceUntil = _lastUp = _lastHover = null;
    _heldRemaining = null;
    _awaitsHelp = false;
    _wait = Duration.zero;
    _afterUndo = false;
    _retry = false;
    undos = reopens = 0;
    hoverSeen = false;
  }

  /// Pen-down in this slot.
  CheckAction? penDown() {
    final now = clock();
    switch (_phase) {
      case CheckPhase.committed:
        _phase = CheckPhase.writing;
        _graceUntil = null;
        reopens++;
        return const ReopenAction();
      case CheckPhase.recorded:
        // More ink after the verdict is recorded leaves it standing; an
        // undo or erase starts a retry.
        return null;
      case CheckPhase.pending || CheckPhase.writing:
        if (_lastUp != null && !_afterUndo) _newGaps.add(now.difference(_lastUp!));
      case CheckPhase.empty:
        break;
    }
    _afterUndo = false;
    _cancelPending();
    _phase = CheckPhase.writing;
    return null;
  }

  /// Pen-up in this slot, with the estimate of the ink so far. [at]: when
  /// the pen lifted (the estimate may arrive a little later).
  void penUp(CompletionEstimate e, {DateTime? at}) {
    if (_phase == CheckPhase.committed || _phase == CheckPhase.recorded) return;
    _lastUp = at ?? clock();
    _estimate = e;
    _schedule(timing.forClass(e.completeness, gap), at: _lastUp);
  }

  /// Undo (or a partial erase). [e]: the estimate of the remaining ink,
  /// null when no ink is left.
  CheckAction? undo(CompletionEstimate? e) {
    undos++;
    if (_phase == CheckPhase.committed) {
      // Same as a reopen: hide the verdict, record nothing.
      _graceUntil = null;
      reopens++;
      _afterUndo = true;
      _phase = CheckPhase.writing;
      _rescheduleAfterUndo(e);
      return const ReopenAction();
    }
    if (_phase == CheckPhase.recorded) {
      _retry = true;
      _afterUndo = true;
      _phase = CheckPhase.writing;
      _rescheduleAfterUndo(e);
      return const RetryAction();
    }
    _afterUndo = true;
    _rescheduleAfterUndo(e);
    return null;
  }

  void _rescheduleAfterUndo(CompletionEstimate? e) {
    _cancelPending();
    if (e == null) {
      _phase = CheckPhase.empty;
      _estimate = CompletionEstimate.empty;
      return;
    }
    _estimate = e;
    _schedule(timing.forClass(e.completeness, gap), minScaled: timing.afterUndo);
  }

  /// Erase-all: back to empty (the controller restarts the attempt clock).
  CheckAction? clear() {
    final wasRecorded = _phase == CheckPhase.recorded;
    final wasCommitted = _phase == CheckPhase.committed;
    _cancelPending();
    _phase = CheckPhase.empty;
    _estimate = CompletionEstimate.empty;
    _lastUp = null;
    _afterUndo = false;
    if (wasCommitted) {
      reopens++;
      _graceUntil = null;
      return const ReopenAction();
    }
    if (wasRecorded) {
      _retry = true;
      return const RetryAction();
    }
    return null;
  }

  /// The learner pauses in unfinished writing and help is on its way: the
  /// check does not run out before [helpShown].
  void awaitHelp() {
    if (_phase != CheckPhase.pending || _estimate.completeness != Completeness.incomplete) return;
    _deadline = null;
    _heldRemaining = null;
    _awaitsHelp = true;
  }

  /// The awaited help is there: its wait starts again, so that there is time
  /// to see it and write on.
  void helpShown() {
    if (!_awaitsHelp || _phase != CheckPhase.pending) return;
    _awaitsHelp = false;
    _pendingSince = clock();
    _deadline = _pendingSince!.add(_wait);
  }

  /// A pen hover sample over the slot: holds a pending check.
  void hover() {
    hoverSeen = true;
    final now = clock();
    _lastHover = now;
    if (_phase == CheckPhase.pending && _heldRemaining == null && _deadline != null) {
      final left = _deadline!.difference(now);
      _heldRemaining = left.isNegative ? Duration.zero : left;
    }
  }

  /// Pen-down in another slot of the card: commit this one at once.
  CommitAction? otherSlot() {
    if (_phase != CheckPhase.writing && _phase != CheckPhase.pending) return null;
    if (!auto) return null;
    return _commit(CommitReason.slotChange, Duration.zero, grace: true);
  }

  /// The check tick: commit now from any state with ink.
  CommitAction? checkNow() {
    if (_phase != CheckPhase.writing && _phase != CheckPhase.pending) return null;
    final waited = _pendingSince == null ? Duration.zero : clock().difference(_pendingSince!);
    return _commit(CommitReason.manual, waited, grace: false);
  }

  /// The controller recorded the attempt (grace over, next card, manual).
  void markRecorded() {
    if (_phase == CheckPhase.committed) _phase = CheckPhase.recorded;
    _graceUntil = null;
  }

  /// The commit gave no verdict: the ink stays open, without another check by
  /// itself before the pen has written more.
  void waitOn() {
    if (_phase != CheckPhase.committed) return;
    _phase = CheckPhase.writing;
    _graceUntil = null;
  }

  /// Call at [nextWake]: may commit or end the grace window.
  CheckAction? tick() {
    final now = clock();
    if (_phase == CheckPhase.committed) {
      if (_graceUntil != null && !now.isBefore(_graceUntil!)) {
        markRecorded();
        return const RecordAction();
      }
      return null;
    }
    if (_phase != CheckPhase.pending || _deadline == null) return null;
    if (_heldRemaining != null) {
      final release = _lastHover!.add(timing.hoverHold);
      if (now.isBefore(release)) return null;
      // Hover stopped: resume with what was left, never less than the
      // complete wait.
      final minLeft = _scaled(timing.complete(gap));
      final left = _heldRemaining! < minLeft ? minLeft : _heldRemaining!;
      _deadline = release.add(left);
      _heldRemaining = null;
      if (now.isBefore(_deadline!)) return null;
    }
    if (now.isBefore(_deadline!)) return null;
    final reason = switch (_estimate.completeness) {
      Completeness.complete => CommitReason.complete,
      Completeness.plausible || Completeness.overfull => CommitReason.idle,
      Completeness.incomplete => CommitReason.stall,
    };
    return _commit(reason, _wait, grace: true);
  }

  CommitAction _commit(CommitReason reason, Duration waited, {required bool grace}) {
    final now = clock();
    _cancelPending();
    _phase = CheckPhase.committed;
    final g = grace ? timing.grace(gap) : null;
    _graceUntil = g == null ? null : now.add(g);
    return CommitAction(reason, _estimate, wait: waited, grace: g);
  }

  void _schedule(Duration unscaled, {Duration? minScaled, DateTime? at}) {
    final now = clock();
    final origin = at ?? now;
    var w = _scaled(unscaled);
    if (minScaled != null && w < minScaled) w = minScaled;
    _wait = w;
    _heldRemaining = null;
    _awaitsHelp = false;
    if (!auto) {
      _phase = CheckPhase.writing;
      _deadline = _pendingSince = null;
      return;
    }
    _phase = CheckPhase.pending;
    _pendingSince = origin;
    _deadline = origin.add(w);
  }

  void _cancelPending() {
    _deadline = null;
    _pendingSince = null;
    _heldRemaining = null;
    _awaitsHelp = false;
  }
}
