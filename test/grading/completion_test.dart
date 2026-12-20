import 'dart:convert';
import 'dart:io';

import 'package:escriba/grading/completion.dart';
import 'package:escriba/grading/config.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/input.dart';
import 'package:escriba/grading/ref_strokes.dart';
import 'package:escriba/grading/reference_mask.dart';
import 'package:escriba/grading/render/reference_renderer.dart';
import 'package:escriba/grading/stage0.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// A settable clock for the detector.
class FakeClock {
  DateTime now = DateTime(2026, 11, 29, 9);
  DateTime call() => now;
  void advance(Duration d) => now = now.add(d);
}

const complete = CompletionEstimate(Completeness.complete);
const plausible = CompletionEstimate(Completeness.plausible);
const incomplete = CompletionEstimate(Completeness.incomplete, missing: {MissingKeys.dots});

/// Advances [c] to the detector's next wake and ticks, until an action or
/// [limit] passes. Returns the action and the time it took.
(CheckAction?, Duration) runUntilAction(
  CompletionDetector d,
  FakeClock c, {
  Duration limit = const Duration(seconds: 30),
}) {
  final start = c.now;
  while (c.now.difference(start) < limit) {
    final w = d.nextWake;
    if (w == null) return (null, c.now.difference(start));
    c.advance(w);
    final a = d.tick();
    if (a != null) return (a, c.now.difference(start));
  }
  return (null, c.now.difference(start));
}

List<GradingStroke> refToCanvas(RefGlyph ref, GradingFrame f, List<int> order) {
  var t = 0;
  return [
    for (final j in order)
      GradingStroke([
        for (final p in ref.strokes[j].median)
          GPoint(f.box.left + p.x * f.box.width, f.box.top + p.y * f.box.height, tMicros: t += 8000),
      ]),
  ];
}

void main() {
  test('Devanagari headlines join stems and span split strokes at the written scale', () {
    double coverage(List<List<P2>> strokes) => CompletionEstimator.headlineCoverageOf(
      strokes,
      (y: 10.0, x0: 10.0, x1: 50.0),
      referenceWidth: 40,
    );
    const stem = [P2(30, 10), P2(30, 35), P2(10, 35)];
    const part = [P2(10, 10), P2(19, 11)];
    expect(coverage([stem]), 0);
    expect(coverage([stem, part, part]), lessThan(CompletionEstimator.headlineMin));
    expect(coverage([stem, part, const [P2(21, 10), P2(30, 10)]]), closeTo(0.9, 0.01));
    expect(coverage([const [P2(10, 10), ...stem]]), 1);
  });

  test('a narrow Devanagari hand fits the same structure, a lone headline fails', () {
    const verifier = Stage0Verifier();
    const config = GradingConfig();
    final t = config.stage0For('deva');
    const model = [
      [P2(12, 10), P2(52, 10), P2(52, 50)],
      [P2(16, 10), P2(16, 30), P2(52, 30)],
    ];
    final ref = ReferenceMask.fromMask('म', 'test', rasterizeStrokes(model, penWidth: 3));
    final narrow = [
      for (final line in model) [for (final p in line) P2(p.x * 0.65, p.y)],
    ];
    final score = verifier.compare(narrow, ref, t).match;
    expect(score, greaterThan(verifier.compare(narrow, ref, config.stage0).match));
    expect(score, greaterThan(t.matchThreshold));
    expect(verifier.compare(const [[P2(12, 10), P2(52, 10)]], ref, t).match, lessThan(t.matchThreshold));
  });

  group('CompletionDetector', () {
    late FakeClock clock;
    late CompletionDetector d;
    setUp(() {
      clock = FakeClock();
      d = CompletionDetector(clock: clock.call, gap: const Duration(milliseconds: 600));
    });

    test('a complete estimate commits after the short wait (0.8·ĝ)', () {
      d.penDown();
      clock.advance(const Duration(milliseconds: 400));
      d.penUp(complete);
      expect(d.phase, CheckPhase.pending);
      final (a, took) = runUntilAction(d, clock);
      expect(a, isA<CommitAction>());
      expect((a as CommitAction).reason, CommitReason.complete);
      expect(took, const Duration(milliseconds: 480));
      expect(a.grace, const Duration(milliseconds: 1000));
    });

    test('idle timeout grades an incomplete attempt, flagged unfinished', () {
      d.penDown();
      d.penUp(incomplete);
      final (a, took) = runUntilAction(d, clock);
      final c = a as CommitAction;
      expect(c.reason, CommitReason.stall);
      expect(c.unfinished, isTrue);
      expect(took, const Duration(seconds: 3)); // clamp(5·600, 3000, 8000)
    });

    test('pen-down cancels the pending check; the gap is measured', () {
      d.penDown();
      d.penUp(plausible);
      clock.advance(const Duration(milliseconds: 700));
      expect(d.penDown(), isNull);
      expect(d.phase, CheckPhase.writing);
      expect(d.nextWake, isNull);
      expect(d.takeGaps(), [const Duration(milliseconds: 700)]);
    });

    test('undo restarts the wait at no less than 1200 ms', () {
      d.penDown();
      d.penUp(complete);
      clock.advance(const Duration(milliseconds: 300));
      d.undo(complete);
      final (a, took) = runUntilAction(d, clock);
      expect(a, isA<CommitAction>());
      expect(took, const Duration(milliseconds: 1200));
      expect(d.undos, 1);
    });

    test('undo of the last stroke returns to empty', () {
      d.penDown();
      d.penUp(complete);
      d.undo(null);
      expect(d.phase, CheckPhase.empty);
      expect(d.nextWake, isNull);
    });

    test('gap after an undo is not measured', () {
      d.penDown();
      d.penUp(plausible);
      d.undo(plausible);
      clock.advance(const Duration(milliseconds: 500));
      d.penDown();
      expect(d.takeGaps(), isEmpty);
    });

    test('a hovering pen holds the check; it resumes when hover stops', () {
      d.penDown();
      d.penUp(complete); // due in 480 ms
      for (var i = 0; i < 30; i++) {
        clock.advance(const Duration(milliseconds: 100));
        d.hover();
        expect(d.tick(), isNull, reason: 'held at ${i * 100} ms');
      }
      expect(d.held, isTrue);
      // Hover stops: hold release (250 ms) + remaining (≥ the complete wait).
      final (a, took) = runUntilAction(d, clock);
      expect(a, isA<CommitAction>());
      expect(took, const Duration(milliseconds: 250 + 480));
    });

    test('pen-down in another slot commits at once', () {
      d.penDown();
      d.penUp(incomplete);
      final a = d.otherSlot();
      expect(a?.reason, CommitReason.slotChange);
      expect(d.phase, CheckPhase.committed);
    });

    test('check now commits from writing or pending, without a grace window', () {
      d.penDown();
      final a = d.checkNow();
      expect(a?.reason, CommitReason.manual);
      expect(a?.grace, isNull);
      expect(d.checkNow(), isNull, reason: 'already committed');
    });

    test('pen-down within the grace window reopens; undo after it, a retry', () {
      d.penDown();
      d.penUp(complete);
      runUntilAction(d, clock);
      expect(d.phase, CheckPhase.committed);
      clock.advance(const Duration(milliseconds: 500));
      expect(d.penDown(), isA<ReopenAction>());
      expect(d.reopens, 1);
      d.penUp(complete);
      final (c, _) = runUntilAction(d, clock);
      expect(c, isA<CommitAction>());
      final (r, took) = runUntilAction(d, clock);
      expect(r, isA<RecordAction>());
      expect(took, const Duration(milliseconds: 1000));
      expect(d.phase, CheckPhase.recorded);
      expect(d.penDown(), isNull, reason: 'more ink leaves the recorded verdict standing');
      expect(d.phase, CheckPhase.recorded);
      expect(d.undo(plausible), isA<RetryAction>());
      expect(d.retry, isTrue);
      expect(d.phase, CheckPhase.pending);
    });

    test('undo during the grace window reopens', () {
      d.penDown();
      d.penUp(complete);
      runUntilAction(d, clock);
      expect(d.undo(plausible), isA<ReopenAction>());
      expect(d.phase, CheckPhase.pending);
    });

    test('pace and word tier scale the waits', () {
      final q = CompletionDetector(clock: clock.call, gap: const Duration(milliseconds: 1000), pace: CheckPace.quick);
      q.penDown();
      q.penUp(plausible);
      expect(q.wait, const Duration(milliseconds: 1400)); // 2000 × 0.7
      final w = CompletionDetector(
        clock: clock.call,
        gap: const Duration(milliseconds: 1000),
        pace: CheckPace.patient,
        tier: CompletionTier.word,
      );
      w.penDown();
      w.penUp(complete);
      expect(w.wait, const Duration(milliseconds: 1500)); // 800 × 1.5 × 1.25
    });

    test('with auto-check off only the tick commits', () {
      d.auto = false;
      d.penDown();
      d.penUp(complete);
      expect(d.nextWake, isNull);
      expect(d.phase, CheckPhase.writing);
      expect(d.checkNow(), isA<CommitAction>());
    });
  });

  group('GapEstimator', () {
    test('cold start, then the clamped p90 of the last 40 gaps', () {
      expect(GapEstimator.coldStartFor(GapGroup.memory), const Duration(milliseconds: 600));
      expect(GapEstimator.coldStartFor(GapGroup.model, child: true), const Duration(milliseconds: 1350));
      final g = GapEstimator(coldStart: const Duration(milliseconds: 600));
      expect(g.estimate, const Duration(milliseconds: 600));
      for (var i = 1; i <= 50; i++) {
        g.add(Duration(milliseconds: i * 20));
      }
      expect(g.gaps, hasLength(40));
      // gaps 220..1000 ms; p90 index 35 → 920 ms.
      expect(g.estimate, const Duration(milliseconds: 920));
      g.add(const Duration(seconds: 20));
      expect(g.gaps.last, const Duration(seconds: 8));
      final slow = GapEstimator(coldStart: Duration.zero, gaps: List.filled(40, const Duration(seconds: 5)));
      expect(slow.estimate, const Duration(milliseconds: 2500));
    });
  });

  group('estimates from evidence', () {
    const t = Stage0Thresholds();
    GlyphEvidence ev({
      int body = 1,
      int dots = 1,
      int refDots = 1,
      double match = 0.9,
      bool superset = false,
      bool headline = false,
      double headlineCoverage = 1,
    }) => GlyphEvidence(
      bodyStrokes: body,
      attemptDots: dots,
      refDots: refDots,
      refComponents: 1,
      match: match,
      coverage: 0.9,
      extraInk: 0.05,
      thresholds: t,
      supersetConfusable: superset,
      headline: headline,
      headlineCoverage: headlineCoverage,
    );

    test('missing dots are incomplete however good the shape', () {
      final e = CompletionEstimator.fromEvidence(ev(dots: 0, match: 0.99));
      expect(e.completeness, Completeness.incomplete);
      expect(e.missing, contains(MissingKeys.dots));
    });

    test('a superset confusable makes a match plausible, not complete', () {
      expect(CompletionEstimator.fromEvidence(ev()).completeness, Completeness.complete);
      expect(CompletionEstimator.fromEvidence(ev(superset: true)).completeness, Completeness.plausible);
    });

    test('extra dots are overfull', () {
      expect(CompletionEstimator.fromEvidence(ev(dots: 3)).completeness, Completeness.overfull);
    });

    test('a Devanagari headline written last keeps the glyph incomplete', () {
      final e = CompletionEstimator.fromEvidence(ev(dots: 0, refDots: 0, headline: true, headlineCoverage: 0.2));
      expect(e.completeness, Completeness.incomplete);
      expect(e.missing, contains(MissingKeys.headline));
    });

    test('words: half a word is incomplete, the whole word complete', () {
      WordEvidence w(double extent) =>
          WordEvidence(extent: extent, attemptDots: 0, refDots: 0, match: 0.8, matchThreshold: 0.7);
      expect(CompletionEstimator.fromWord(w(0.5)).completeness, Completeness.incomplete);
      expect(CompletionEstimator.fromWord(w(0.60)).completeness, Completeness.plausible);
      expect(CompletionEstimator.fromWord(w(0.72)).completeness, Completeness.complete);
    });
  });

  group('stroke-matched completion', () {
    final ref = RefGlyph.fromJson(
      jsonDecode(File('assets/refs/kanji/5ddd.json').readAsStringSync()) as Map<String, dynamic>,
    );
    const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 176, unit: 160);

    test('川 (3 strokes) completes on the third matched stroke', () {
      expect(ref.strokes, hasLength(3));
      final all = refToCanvas(ref, frame, [0, 1, 2]);
      final e1 = CompletionEstimator.fromStrokes(all.sublist(0, 1), frame, ref);
      final e2 = CompletionEstimator.fromStrokes(all.sublist(0, 2), frame, ref);
      final e3 = CompletionEstimator.fromStrokes(all, frame, ref);
      expect(e1.completeness, Completeness.incomplete);
      expect(e1.expectedNextStroke, 1);
      expect(e2.completeness, Completeness.incomplete);
      expect(e2.expectedNextStroke, 2);
      expect(e3.completeness, Completeness.complete);
    });

    test('order does not matter for completion', () {
      final rev = refToCanvas(ref, frame, [2, 1, 0]);
      expect(CompletionEstimator.fromStrokes(rev, frame, ref).completeness, Completeness.complete);
    });

    test('a fourth stroke is overfull; a stray stroke counts as a miss', () {
      final all = refToCanvas(ref, frame, [0, 1, 2]);
      final extra = GradingStroke([const GPoint(20, 100), const GPoint(180, 100)]);
      expect(CompletionEstimator.fromStrokes([...all, extra], frame, ref).completeness, Completeness.overfull);
      final miss = CompletionEstimator.fromStrokes([extra], frame, ref);
      expect(miss.completeness, Completeness.incomplete);
    });
  });

  group('stage-0 completion (fonts)', () {
    final renderer = ReferenceMaskRenderer();
    const estimator = CompletionEstimator();

    testWidgets('ب without its dot never completes; with it, plausible (ت is a superset)', (tester) async {
      await tester.runAsync(() async {
        await loadGradingFonts();
        Future<ReferenceMask> ar(String g) =>
            renderer.render(g, const TextStyle(fontFamily: arabicFamily), arabicFrame);
        final ba = await ar('ب'), ta = await ar('ت'), tha = await ar('ث'), nun = await ar('ن');
        expect(ba.dots, 1);
        expect(ba.bodyComponents, 1);
        final strokes = skeletonToCanvasStrokes(ba, arabicFrame, perturb: jitter(7));
        final grid = GridMapping(arabicFrame).strokes(strokes);
        final body = [
          for (var i = 0; i < strokes.length; i++)
            if (!CompletionEstimator.isDotStroke(grid[i])) strokes[i],
        ];
        expect(body.length, lessThan(strokes.length));
        // However closely the body matches, and however long the learner
        // waits, the estimate never says complete without the dot.
        for (var seed = 0; seed < 4; seed++) {
          final b = skeletonToCanvasStrokes(ba, arabicFrame, perturb: jitter(seed));
          final g = GridMapping(arabicFrame).strokes(b);
          final noDot = [
            for (var i = 0; i < b.length; i++)
              if (!CompletionEstimator.isDotStroke(g[i])) b[i],
          ];
          final e = estimator.glyph(
            strokes: noDot,
            frame: arabicFrame,
            target: ba,
            confusables: [ta, tha, nun],
            script: 'arab',
          );
          expect(e.completeness, Completeness.incomplete, reason: 'seed $seed');
          expect(e.missing, contains(MissingKeys.dots));
        }
        final full = estimator.glyph(
          strokes: strokes,
          frame: arabicFrame,
          target: ba,
          confusables: [ta, tha, nun],
          script: 'arab',
        );
        expect(full.completeness, Completeness.plausible);
        // ث has no superset among its confusables: complete.
        final thaFull = estimator.glyph(
          strokes: skeletonToCanvasStrokes(tha, arabicFrame, perturb: jitter(3)),
          frame: arabicFrame,
          target: tha,
          confusables: [ba, ta],
          script: 'arab',
        );
        expect(thaFull.completeness, Completeness.complete);
      });
    });

    testWidgets('i without its dot is incomplete; Ж is complete', (tester) async {
      await tester.runAsync(() async {
        await loadGradingFonts();
        Future<ReferenceMask> la(String g) =>
            renderer.render(g, const TextStyle(fontFamily: latinCyrillicFamily), latinFrame);
        final i = await la('i'), zhe = await la('Ж');
        expect(i.dots, 1);
        final strokes = skeletonToCanvasStrokes(i, latinFrame, perturb: jitter(2));
        final g = GridMapping(latinFrame).strokes(strokes);
        final stem = [
          for (var k = 0; k < strokes.length; k++)
            if (!CompletionEstimator.isDotStroke(g[k])) strokes[k],
        ];
        expect(stem, isNotEmpty);
        final e = estimator.glyph(strokes: stem, frame: latinFrame, target: i, script: 'latn');
        expect(e.completeness, Completeness.incomplete);
        expect(
          estimator.glyph(strokes: strokes, frame: latinFrame, target: i, script: 'latn').completeness,
          Completeness.complete,
        );
        final z = estimator.glyph(
          strokes: skeletonToCanvasStrokes(zhe, latinFrame, perturb: jitter(1)),
          frame: latinFrame,
          target: zhe,
          script: 'cyrl',
        );
        expect(z.completeness, Completeness.complete);
        expect(const Stage0Verifier().config, isA<GradingConfig>());
      });
    });
  });
}
