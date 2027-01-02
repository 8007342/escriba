import 'dart:math' as math;
import 'dart:typed_data';

import 'arabic_dots.dart';
import 'assessment.dart';
import 'config.dart';
import 'detail.dart';
import 'highlight.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'marks_apart.dart';
import 'reference_mask.dart';

/// Maps attempt grid points into a reference's shape frame: a scale per
/// axis about the attempt's centre, onto the reference's centre.
class AxisFit {
  const AxisFit(this.from, this.to, this.sx, this.sy);

  /// Fits [a] (attempt bounds) onto [b] (reference bounds, shape frame):
  /// one uniform scale by the larger side, then each axis stretched by
  /// [freedom] of the remaining ratio (clamped to 0.6–1.67, and not at all
  /// along a side under 15% of the larger one: a line has no width to fit).
  factory AxisFit.of(Bounds a, Bounds b, double freedom) {
    final la = math.max(a.width, a.height), lb = math.max(b.width, b.height);
    final k = la > 1e-9 ? lb / la : 1.0;
    double axis(double sa, double sb) {
      if (freedom <= 0 || la <= 1e-9 || sa < 0.15 * la || sb < 0.15 * lb) return k;
      final r = ((sb / sa) / k).clamp(0.6, 1.67);
      return k * math.pow(r, freedom);
    }

    return AxisFit(P2(a.centerX, a.centerY), P2(b.centerX, b.centerY), axis(a.width, b.width), axis(a.height, b.height));
  }

  final P2 from, to;
  final double sx, sy;

  P2 map(P2 p) => P2(to.x + (p.x - from.x) * sx, to.y + (p.y - from.y) * sy);
  P2 unmap(P2 q) => P2(from.x + (q.x - to.x) / sx, from.y + (q.y - to.y) / sy);
}

/// Shape comparison of one attempt against one reference (shape frame).
class ShapeComparison {
  const ShapeComparison({
    required this.shape,
    required this.coverage,
    required this.extraInk,
    required this.iou,
    required this.chamfer,
    required this.dotsMatch,
    required this.match,
    this.ref,
    this.frame,
    this.fit,
    this.attemptDt,
    this.shear = 0,
    this.shearY = 0,
  });

  static const none = ShapeComparison(
    shape: 0,
    coverage: 0,
    extraInk: 1,
    iou: 0,
    chamfer: double.infinity,
    dotsMatch: false,
    match: 0,
  );

  final double shape;
  final double coverage;
  final double extraInk;
  final double iou;
  final double chamfer;
  final bool dotsMatch;
  final double match;

  /// The reference compared against, its shape frame, the attempt's fit
  /// into that frame and the distance transform of the fitted attempt
  /// (what the error highlight is computed from).
  final ReferenceMask? ref;
  final ShapeFrame? frame;
  final AxisFit? fit;
  final Float64List? attemptDt;

  /// The shear tried before the fit (x += shear·(shearY − y), grid).
  final double shear;
  final double shearY;

  ShapeComparison _with({required Float64List attemptDt}) => ShapeComparison(
    shape: shape,
    coverage: coverage,
    extraInk: extraInk,
    iou: iou,
    chamfer: chamfer,
    dotsMatch: dotsMatch,
    match: match,
    ref: ref,
    frame: frame,
    fit: fit,
    attemptDt: attemptDt,
    shear: shear,
    shearY: shearY,
  );

  /// Attempt grid point → shape frame (shear, then [fit]).
  P2 toShape(P2 p) => fit!.map(P2(p.x + shear * (shearY - p.y), p.y));

  /// Shape frame → attempt grid point.
  P2 fromShape(P2 q) {
    final p = fit!.unmap(q);
    return P2(p.x - shear * (shearY - p.y), p.y);
  }
}

/// Stage-0 legibility verifier (design D4): compare the attempt with the
/// style-font reference rendered into the same lesson frame, then make sure
/// no confusable fits it better.
class Stage0Verifier {
  const Stage0Verifier([this.config = const GradingConfig()]);

  final GradingConfig config;

  /// Assesses [strokes] (canvas coordinates in [frame]) against [target].
  ///
  /// [confusables] are references rendered in the same frame and style.
  /// [alternates] are other valid shapes of the target (the reference
  /// strokes, another hand): the best fitting one is graded. [competitors]
  /// are the script's other letters; they reject only an attempt that one
  /// of them fits clearly better. [script] selects per-script thresholds.
  /// [requireDots] overrides the thresholds' rule (off for glyphs with
  /// reference strokes: a Han dot is a stroke the stroke matcher checks).
  Assessment assess(
    List<GradingStroke> strokes,
    GradingFrame frame,
    ReferenceMask target,
    List<ReferenceMask> confusables, {
    String? script,
    List<ReferenceMask> alternates = const [],
    List<ReferenceMask> competitors = const [],
    bool? requireDots,
  }) {
    final t = config.stage0For(script);
    final mapping = GridMapping(frame);
    final grid = mapping.strokes(strokes).where((s) => s.isNotEmpty).toList();
    final inkLength = grid.fold<double>(0, (s, st) => s + pathLength(st));
    if (grid.isEmpty || inkLength < t.minInkLength || target.isEmpty) {
      return const Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [FeedbackKeys.tooLittleInk]);
    }

    final inkBounds = Bounds.of(grid.expand((s) => s))!;
    double placed(ReferenceMask r, double match) => match + t.placementWeight * _placementOf(grid, inkBounds, r);
    var cmpT = compare(grid, target, t);
    for (final alt in alternates) {
      if (alt.isEmpty) continue;
      final c = compare(grid, alt, t);
      if (c.match > cmpT.match) cmpT = c;
    }
    if (cmpT.ref case final r? when r.letter != null) cmpT = _wholeInk(grid, cmpT);
    final placement = _placement(grid, target);
    // Weighed against confusables with where the ink sits.
    final targetScore = placed(target, cmpT.match);

    // Confusables.
    final matches = <String, double>{};
    ReferenceMask? winner;
    var winnerMatch = -1.0, winnerScore = -1.0;
    for (final c in confusables) {
      if (c.isEmpty || c.glyph == target.glyph) continue;
      if (indistinct(target, c, t)) continue;
      final m = compare(grid, c, t).match;
      matches[c.glyph] = m;
      final sc = placed(c, m);
      if (sc > winnerScore) {
        winnerScore = sc;
        winnerMatch = m;
        winner = c;
      }
    }

    final dotsOk = !(requireDots ?? t.requireDots) || target.dots == 0 || cmpT.dotsMatch;
    final passes =
        cmpT.match >= t.matchThreshold && cmpT.coverage >= t.minCoverage && cmpT.extraInk <= t.maxExtraInk && dotsOk;
    final tb = target.skeletonBounds;
    final margin = tb != null && tb.width >= t.marginAspect * tb.height ? t.confusableMargin : 0.0;
    var beatsConfusables = winner == null || winnerScore <= targetScore + margin;
    // The script's other letters, only for an attempt that passes so far.
    if (passes && beatsConfusables) {
      for (final c in competitors) {
        if (c.isEmpty || c.glyph == target.glyph || matches.containsKey(c.glyph)) continue;
        if (indistinct(target, c, t)) continue;
        final m = compare(grid, c, t).match;
        final sc = placed(c, m);
        if (sc > targetScore + t.competitorLead && sc > winnerScore) {
          matches[c.glyph] = m;
          winnerScore = sc;
          winnerMatch = m;
          winner = c;
          beatsConfusables = false;
        }
      }
    }
    // A near miss: how well the other letters fit, for "known, untidy". The
    // verdict does not depend on it.
    if (!passes && beatsConfusables && cmpT.match >= t.matchThreshold - 0.10 && cmpT.match < t.matchThreshold) {
      for (final c in competitors) {
        if (c.isEmpty || c.glyph == target.glyph || matches.containsKey(c.glyph) || indistinct(target, c, t)) continue;
        matches[c.glyph] = compare(grid, c, t).match;
      }
    }
    final legible = passes && beatsConfusables;

    final feedback = <String>[];
    String? confusedWith;
    if (!beatsConfusables && winner != null && winnerMatch >= t.matchThreshold * 0.8) {
      confusedWith = winner.glyph;
      feedback.add(FeedbackKeys.confusable);
      if (winner.dots != target.dots) feedback.add(FeedbackKeys.confusableDots);
    }
    if (!dotsOk && !feedback.contains(FeedbackKeys.confusableDots)) feedback.add(FeedbackKeys.confusableDots);
    if (!passes) {
      if (cmpT.extraInk > t.scribbleExtraInk && cmpT.coverage >= t.minCoverage) {
        feedback.add(FeedbackKeys.scribble);
      } else {
        if (cmpT.coverage < t.minCoverage) feedback.add(FeedbackKeys.missingParts);
        if (cmpT.extraInk > t.maxExtraInk) feedback.add(FeedbackKeys.extraInk);
        if (cmpT.match < t.matchThreshold) feedback.add(FeedbackKeys.shape);
      }
    }
    if (legible) feedback.addAll(placement.feedback);

    return Assessment(
      legible: legible,
      scores: Stage0Scores(
        shape: cmpT.shape,
        proportion: placement.proportion,
        position: placement.position,
        coverage: cmpT.coverage,
        extraInk: cmpT.extraInk,
        iou: iouOf(grid, cmpT),
        match: cmpT.match,
      ),
      feedbackKeys: feedback.take(config.maxFeedback).toList(),
      confusedWith: confusedWith,
      confusableMatches: matches,
      highlight: InkHighlight.of(strokes, frame, cmpT, t, fontModel: identical(cmpT.ref, target)),
      measures: {'size': placement.size, 'drop': placement.drop},
      detail: _detail(strokes, frame, target, cmpT,
        byPlace: passes && !beatsConfusables && winnerMatch <= cmpT.match + margin ? winner?.glyph : null,
        dotsOk: dotsOk && !((requireDots ?? t.requireDots) && target.dots == 0 && (winner?.dots ?? 0) > 0),
      ),
    );
  }

  AssessmentDetail _detail(
    List<GradingStroke> strokes,
    GradingFrame frame,
    ReferenceMask target,
    ShapeComparison c, {
    required bool dotsOk,
    String? byPlace,
  }) {
    final ref = c.ref, sf = c.frame;
    if (ref == null || sf == null || c.fit == null) return AssessmentDetail.none;
    final m = GridMapping(frame);
    P2 canvas(P2 grid) => P2(grid.x / m.scale + m.originX, grid.y / m.scale + m.originY);
    P2 place(P2 onModel) => canvas(c.fromShape(sf.toShape(onModel)));
    final ink = [for (final s in strokes) [for (final p in s.points) P2(p.x, p.y)]];
    Bounds? home(Bounds? r) => r == null ? null : Bounds.of([canvas(P2(r.minX, r.minY)), canvas(P2(r.maxX, r.maxY))]);
    return AssessmentDetail(
      inkLength: totalLength(ink),
      modelLength: totalLength([for (final l in ref.centrelines) [for (final p in l) place(p)]]),
      footY: frame.baselineY,
      home: home(target.skeletonBounds),
      letterHome: home(target.letter?.skeletonBounds ?? target.apart?.body),
      byPlace: byPlace,
      dots: dotsOk ? null : _dotDetail(ink, m.strokes(strokes), target, m.scale, place),
      marks: _marksOf(m.strokes(strokes).where((s) => s.isNotEmpty).toList(), target, ref, canvas),
    );
  }

  /// Where the marks of an attempt are and where they belong on its letter.
  static List<MarkPlace> _marksOf(List<List<P2>> grid, ReferenceMask target, ReferenceMask best, P2 Function(P2) canvas) {
    MarkPlace place(P2 at, P2 home, double em, Set<int> strokes) => MarkPlace(canvas(at), canvas(home), (at - home) * (1 / em), strokes: strokes);
    if (target.letter != null) {
      final d = dotsFor(grid, target);
      if (d.strokes.isEmpty) return const [];
      final b = Bounds.of([for (final s in d.strokes) ...s])!;
      return [place(P2(b.centerX, b.centerY), d.home, d.em, dotStrokes(grid, target))];
    }
    final m = marksFor(grid, target.apart == null ? best : target);
    return [if (m != null) place(m.at, m.home, m.em, m.strokes)];
  }

  /// What is wrong with the dots of an attempt whose number is not right
  /// (null: it cannot be told).
  static DotDetail? _dotDetail(List<List<P2>> ink, List<List<P2>> grid, ReferenceMask target, double scale, P2 Function(P2) place) {
    final all = Bounds.of(ink.expand((s) => s)), r = target.skeletonBounds;
    if (all == null || r == null) return null;
    final size = math.max(r.width, r.height) / scale;
    final sc = aScale(all, Bounds(0, 0, r.width / scale, r.height / scale));
    // A letter without dots has no mark to measure by.
    final longest = target.dotComponents.isEmpty ? 0.2 * size : target.markExtent * sc / scale;
    final own = target.letter == null ? null : dotsFor(grid, target);
    final small = own != null
        ? [for (final i in dotStrokes(grid, target)) ink[i]]
        : [
            for (final s in ink)
              if (Bounds.of(s) case final b? when math.max(b.width, b.height) < longest) s,
          ];
    final have = own?.count ?? dotsOfStrokes(small, target.strokeWidth * sc / scale, maxExtent: longest);
    if (have == target.dots) return null;
    final wanted = [for (final d in target.dotComponents) (place(centroid(d.points) * target.detailScale), d.count)];
    final diff = compareDots(wanted, [for (final s in small) centroid(s)], 0.3 * size);
    final body = centroid(target.skeletonPoints).y;
    final ups = {for (final d in target.dotComponents) centroid(d.points).y * target.detailScale < body};
    return DotDetail(
      fault: have < target.dots ? DotFault.missing : DotFault.extra,
      want: target.dots,
      have: have,
      above: ups.length == 1 ? ups.single : null,
      places: have < target.dots ? diff.missing : diff.extra,
      radius: 0.14 * size,
    );
  }

  /// Shape-frame comparison: the attempt's centreline is fitted (by
  /// [AxisFit], centred) onto the reference skeleton's bounds in the
  /// reference's [ShapeFrame], so size, placement and a little of the
  /// aspect do not affect the shape score. The attempt is also tried
  /// sheared by each of the thresholds' slants; the best fit is kept.
  ShapeComparison compare(List<List<P2>> grid, ReferenceMask ref, Stage0Thresholds t) {
    if (ref.letter case final letter?) return _compareDotted(grid, ref, letter, t);
    final c = _compareWhole(grid, ref, t);
    if (ref.apart == null || c.dotsMatch && c.match >= 0.95) return c;
    final m = marksFor(grid, ref);
    if (m == null || !m.own) return c;
    // A mark a little off its place moves the whole outline: see what the
    // letter is with its marks, as they were written, where they belong.
    final d = m.home - m.at;
    final home = _compareWhole([
      for (final (i, s) in grid.indexed) m.strokes.contains(i) ? [for (final p in s) p + d] : s,
    ], ref, t);
    return home.match > c.match ? home : c;
  }

  static final Expando<Map<ReferenceMask, MarksWritten?>> _markCache = Expando();

  /// The marks of an attempt at [ref], where the script has them apart.
  static MarksWritten? marksFor(List<List<P2>> grid, ReferenceMask ref) =>
      (_markCache[grid] ??= {}).putIfAbsent(ref, () => ref.apart == null ? null : marksWritten(grid, ref.apart!, ref.markEm, ref.strokeWidth));

  ShapeComparison _compareWhole(List<List<P2>> grid, ReferenceMask ref, Stage0Thresholds t) {
    var best = _compare(grid, ref, t);
    if (t.slants.isEmpty) return best;
    final b = Bounds.of(grid.expand((s) => s));
    if (b == null) return best;
    for (final k in t.slants) {
      if (k == 0) continue;
      final sheared = [
        for (final s in grid) [for (final p in s) P2(p.x + k * (b.centerY - p.y), p.y)],
      ];
      final c = _compare(sheared, ref, t, shear: k, shearY: b.centerY, written: grid);
      if (c.match > best.match) best = c;
    }
    return best;
  }

  static final Expando<Map<ReferenceMask, Set<int>>> _dotSplits = Expando();

  /// Which strokes of an attempt are the dots of [ref], once per attempt.
  static Set<int> dotStrokes(List<List<P2>> grid, ReferenceMask ref) =>
      (_dotSplits[grid] ??= {}).putIfAbsent(ref, () => withoutPieces(grid, dotStrokesOf(grid, ref.letter!.skeletonBounds!, ref.em!), ref.dots, ref.em!));

  /// The dots of the attempt [grid] for [ref]: the strokes, their letter size,
  /// how many there are, and whether all are where they belong.
  static ({List<List<P2>> strokes, double em, P2 home, int count, bool placed}) dotsFor(List<List<P2>> grid, ReferenceMask ref) {
    final at = dotStrokes(grid, ref), model = ref.letter!.skeletonBounds!;
    final strokes = [for (final i in at) grid[i]];
    final body = Bounds.of([for (final (i, s) in grid.indexed) if (!at.contains(i)) ...s])!;
    final k = aScale(body, _centres(model)).clamp(0.5, 2.0), em = ref.em! * k;
    final home = P2(body.centerX + (ref.dotCentre.x - model.centerX) * k, body.centerY + (ref.dotCentre.y - model.centerY) * k);
    final up = ref.dotCentre.y - model.centerY, above = kArabicDots[ref.glyph]!.$2;
    return (
      strokes: strokes,
      em: em,
      home: home,
      // A round ة is far larger than the font's, its dots are not.
      count: countOfDots(strokes, ref.dots, ref.glyph == 'ة' ? math.min(em, ref.em!) : em),
      placed: strokes.every((s) {
        final c = centroid(s), side = c.y - body.centerY;
        // On the other side of the letter it is another letter. The dot of ج
        // has no side.
        final wrong = up.abs() > 0.15 * ref.em! && side * up < 0 && side.abs() > 0.08 * em ||
            (above ? c.y > body.maxY : c.y < body.minY);
        return !wrong && c.distanceTo(home) <= DotSizes.reach * em;
      }),
    );
  }

  /// A dotted Arabic letter: the letters are compared without their dots, and
  /// the dots by their number and place (`r4-marks` D2).
  ShapeComparison _compareDotted(List<List<P2>> grid, ReferenceMask ref, ReferenceMask letter, Stage0Thresholds t) {
    final at = dotStrokes(grid, ref);
    final c = compare([for (final (i, s) in grid.indexed) if (!at.contains(i)) s], letter, t);
    final sf = c.frame, fit = c.fit;
    if (sf == null || fit == null) return c;
    final dots = dotsFor(grid, ref), right = dots.placed && dots.count == ref.dots;
    // The same fit, in the frame of the whole letter.
    final whole = ref.shapeFrame(t.shapeSize), k = whole.k / sf.k;
    if (right && c.match < t.matchThreshold + 0.1) {
      // A small letter is hard to compare by itself: with its dots where the
      // model has them, all of it says more.
      final w = _compareWhole(grid, ref, t);
      if (w.dotsMatch && w.match > c.match) return w;
    }
    return ShapeComparison(
      shape: c.shape,
      coverage: c.coverage,
      extraInk: c.extraInk,
      iou: 0,
      chamfer: c.chamfer,
      dotsMatch: right,
      match: (0.5 * c.shape + 0.3 * c.coverage + 0.2 * (1 - c.extraInk)) * (right ? 1 : t.dotMismatchFactor),
      ref: ref,
      frame: whole,
      fit: AxisFit(fit.from, whole.toShape(sf.toGrid(fit.to)), fit.sx * k, fit.sy * k),
      shear: c.shear,
      shearY: c.shearY,
    );
  }

  /// [c] with the distances of all the ink, for the marks on it.
  ShapeComparison _wholeInk(List<List<P2>> grid, ShapeComparison c) => c.fit == null
      ? c
      : c._with(attemptDt: distanceTransform(rasterizeStrokes([for (final s in grid) [for (final p in s) c.toShape(p)]], penWidth: 1.5)));

  double _placementOf(List<List<P2>> grid, Bounds ink, ReferenceMask r) {
    final letter = r.letter;
    if (letter == null) return placementSimilarity(ink, r);
    final at = dotStrokes(grid, r);
    return placementSimilarity(Bounds.of([for (final (i, s) in grid.indexed) if (!at.contains(i)) ...s])!, letter);
  }

  /// Attempt size over reference size (larger sides).
  static double aScale(Bounds a, Bounds r) {
    final la = math.max(a.width, a.height), lr = math.max(r.width, r.height);
    return lr <= 0 ? 1 : (la / lr).clamp(0.25, 4.0);
  }

  static final Expando<Map<double, int>> _dotCache = Expando();

  /// Raster dot count of the attempt with a pen of half the reference's
  /// stroke width, cached on the attempt's point lists.
  static int _rasterDots(List<List<P2>> grid, double strokeWidth) {
    final pen = (math.max(1.0, strokeWidth * 0.5) * 4).round() / 4;
    final cache = _dotCache[grid] ??= {};
    return cache.putIfAbsent(pen, () => countStrokeDots(grid, pen));
  }

  /// Ink overlap (IoU of the dilated masks) of the attempt as fitted in
  /// [c], at the reference's own size (reported, not used in the match).
  double iouOf(List<List<P2>> grid, ShapeComparison c) {
    final ref = c.ref, sf = c.frame;
    if (ref == null || sf == null || c.fit == null) return 0;
    final inGrid = [
      for (final s in grid) [for (final p in s) sf.toGrid(c.toShape(p))],
    ];
    final inked = rasterizeStrokes(inGrid, penWidth: math.max(1.5, ref.strokeWidth));
    return iou(dilate(inked, 1), dilate(ref.mask, 1, dt: ref.maskDt));
  }

  ShapeComparison _compare(
    List<List<P2>> grid,
    ReferenceMask ref,
    Stage0Thresholds t, {
    double shear = 0,
    double shearY = 0,
    List<List<P2>>? written,
  }) {
    final aBounds = Bounds.of(grid.expand((s) => s));
    final rBounds = ref.skeletonBounds;
    if (aBounds == null || rBounds == null) return ShapeComparison.none;
    final sf = ref.shapeFrame(t.shapeSize);
    // Skeleton bounds are cell bounds; centreline bounds use pixel centres.
    final rc = _centres(rBounds);
    final lo = sf.toShape(P2(rc.minX, rc.minY)), hi = sf.toShape(P2(rc.maxX, rc.maxY));
    final box = (t.fitToLines ? sf.bounds : null) ?? Bounds(lo.x, lo.y, hi.x, hi.y);
    final fit = AxisFit.of(aBounds, box, t.aspectFreedom);
    final fitted = [
      for (final s in grid) [for (final p in s) fit.map(p)],
    ];
    final centre = rasterizeStrokes(fitted, penWidth: 1.5);
    final dtA = distanceTransform(centre);
    final dAR = directedChamfer(centre, sf.dt);
    final dRA = directedChamfer(sf.skeleton, dtA);
    final chamfer = (dAR + dRA) / 2;
    final shape = (1 - chamfer / t.chamferScale).clamp(0.0, 1.0);
    final coverage = fractionWithin(sf.skeleton, dtA, t.tolerance);
    final extra = 1 - fractionWithin(centre, sf.dt, t.tolerance);
    // Dots by raster, or by the learner's taps and short dashes (a dot
    // written touching the body merges with it in the raster). Counted on
    // the attempt as written (once per attempt and pen width).
    final w = written ?? grid;
    final sc = aScale(aBounds, rBounds);
    // A reference's small marks are counted as dots by their shape, which
    // reads an accent or a dakuten tick as several: one learner mark per
    // reference mark matches too.
    // (A letter compared without its dots has them checked by themselves.)
    final dotsMatch = ref.glyph.isEmpty || _rasterDots(w, ref.strokeWidth) == ref.dots ||
        ref.dots > 0 &&
            (dotsOfStrokes(w, ref.strokeWidth * sc, maxExtent: ref.markExtent * sc) == ref.dots ||
                marksOfStrokes(w, maxExtent: ref.markExtent * sc) == ref.dotComponents.length);
    var match = 0.5 * shape + 0.3 * coverage + 0.2 * (1 - extra);
    if (!dotsMatch) match *= t.dotMismatchFactor;
    return ShapeComparison(
      shape: shape,
      coverage: coverage,
      extraInk: extra,
      iou: 0,
      chamfer: chamfer,
      dotsMatch: dotsMatch,
      match: match,
      ref: ref,
      frame: sf,
      fit: fit,
      attemptDt: dtA,
      shear: shear,
      shearY: shearY,
    );
  }

  /// How well the ink's top and bottom in the box agree with [ref]'s
  /// (1: the same; scale-tolerant: in units of the reference's size).
  static double placementSimilarity(Bounds ink, ReferenceMask ref) {
    final r = ref.skeletonBounds;
    if (r == null) return 0;
    final size = math.max(8.0, math.max(r.width, r.height));
    final d = ((ink.minY - r.minY).abs() + (ink.maxY - r.maxY).abs()) / size;
    return math.exp(-math.pow(d / 0.5, 2));
  }

  /// [a] and [b] have the same shape (skeleton chamfer under the
  /// thresholds' `indistinctChamfer`, same dots): no shape grader can tell
  /// them apart, so neither rejects the other (Cyrillic а and Latin a).
  bool indistinct(ReferenceMask a, ReferenceMask b, Stage0Thresholds t) {
    final key = '${a.glyph}|${b.glyph}|${a.styleKey}';
    return _indistinctCache.putIfAbsent(key, () {
      final sa = traceSkeleton(a.skeleton);
      if (sa.isEmpty || b.skeleton.isEmpty) return false;
      final fitted = fitBounds(sa, Bounds.of(sa.expand((s) => s))!, _centres(b.skeletonBounds!));
      final m = rasterizeStrokes(fitted, penWidth: 1.5);
      final c = (directedChamfer(m, b.skeletonDt) + directedChamfer(b.skeleton, distanceTransform(m))) / 2;
      return c < t.indistinctChamfer && a.dots == b.dots;
    });
  }

  static final Map<String, bool> _indistinctCache = {};

  static Bounds _centres(Bounds b) => Bounds(b.minX + 0.5, b.minY + 0.5, b.maxX - 0.5, b.maxY - 0.5);

  _Placement _placement(List<List<P2>> grid, ReferenceMask ref) {
    final a = Bounds.of(grid.expand((s) => s))!;
    final r = _centres(ref.skeletonBounds!);
    final sw = math.max(1.0, ref.strokeWidth);
    final sizeA = math.max(a.width, a.height) + sw, sizeR = math.max(r.width, r.height) + sw;
    final sizeRatio = sizeA / sizeR;
    final aspA = (a.height + sw) / (a.width + sw), aspR = (r.height + sw) / (r.width + sw);
    final sizeScore = gaussLog(sizeRatio, 0.3);
    final aspectScore = gaussLog(aspA / aspR, 0.45);
    final proportion = sizeScore * aspectScore;
    final dc = math.sqrt(math.pow(a.centerX - r.centerX, 2) + math.pow(a.centerY - r.centerY, 2)) / sizeR;
    final dBase = (a.maxY - r.maxY) / sizeR;
    final position = math.exp(-math.pow(dc / 0.3, 2)) * math.exp(-math.pow(dBase / 0.3, 2));
    final fb = <String>[];
    if (sizeRatio < 0.75) fb.add(FeedbackKeys.writeLarger);
    if (sizeRatio > 1.33) fb.add(FeedbackKeys.writeSmaller);
    if (aspectScore < 0.5) fb.add(FeedbackKeys.aspect);
    if (dBase.abs() > 0.15) {
      fb.add(FeedbackKeys.baseline);
    } else if (dc > 0.25) {
      fb.add(FeedbackKeys.moveIntoBox);
    }
    return _Placement(proportion, position, fb, sizeRatio, dBase);
  }
}

/// exp(-(ln r)² / (2σ²)): 1 at r = 1, symmetric in log space.
double gaussLog(double r, double sigma) {
  if (r <= 0 || !r.isFinite) return 0;
  final l = math.log(r);
  return math.exp(-l * l / (2 * sigma * sigma));
}

class _Placement {
  const _Placement(this.proportion, this.position, this.feedback, this.size, this.drop);
  final double proportion;
  final double position;
  final List<String> feedback;

  /// Written size over the model's, and how far the ink's foot is under the
  /// model's, in sizes of the model.
  final double size, drop;
}

/// Converts a reference skeleton into grading strokes in canvas coordinates
/// (inverse of [GridMapping]); used for synthetic samples and demos.
List<GradingStroke> skeletonToCanvasStrokes(ReferenceMask ref, GradingFrame frame, {P2 Function(P2 p)? perturb}) {
  final m = GridMapping(frame);
  final out = <GradingStroke>[];
  var t = 0;
  final k = ref.detailScale;
  // Dots become taps (one per dot, spread along the component), the rest is
  // traced from the skeleton with the dot components removed.
  final body = ref.detailSkeleton.copy();
  final taps = <List<P2>>[];
  for (final d in ref.dotComponents) {
    for (final i in d.pixels) {
      body.data[i] = 0;
    }
    final pts = d.points;
    final c = centroid(pts);
    final angle = principalAxisAngle(pts) ?? 0;
    final dir = P2(math.cos(angle), math.sin(angle));
    var lo = 0.0, hi = 0.0;
    for (final p in pts) {
      final t = (p - c).dot(dir);
      lo = math.min(lo, t);
      hi = math.max(hi, t);
    }
    for (var j = 0; j < d.count; j++) {
      final q = c + dir * (lo + (hi - lo) * (j + 0.5) / d.count);
      taps.add([q, q + const P2(0.3, 0.3)]);
    }
  }
  for (final s in [...traceSkeleton(body).where((s) => s.length > 2), ...taps]) {
    final pts = <GPoint>[];
    for (final p0 in s) {
      final p = p0 * k;
      final q = perturb == null ? p : perturb(p);
      pts.add(GPoint(m.originX + q.x / m.scale, m.originY + q.y / m.scale, tMicros: t));
      t += 8000;
    }
    out.add(GradingStroke(pts));
  }
  return out;
}
