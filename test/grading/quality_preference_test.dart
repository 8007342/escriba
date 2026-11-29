import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

/// A stroke sampled at 8 ms along a path with a smooth bell-shaped speed
/// profile (minimum-jerk), or with a jerky stop-and-go profile.
GradingStroke timedLine(P2 a, P2 b, {bool jerky = false, int n = 60, double? pressureSwing}) {
  final pts = <GPoint>[];
  for (var i = 0; i < n; i++) {
    final tau = i / (n - 1);
    var s = 10 * math.pow(tau, 3) - 15 * math.pow(tau, 4) + 6 * math.pow(tau, 5);
    if (jerky) s = (s + 0.08 * math.sin(tau * math.pi * 12)).clamp(0.0, 1.0);
    final p = a + (b - a) * s.toDouble();
    pts.add(
      GPoint(
        p.x,
        p.y,
        tMicros: i * 8000,
        pressure: pressureSwing == null ? null : 0.5 + pressureSwing * math.sin(tau * math.pi),
      ),
    );
  }
  return GradingStroke(pts);
}

void main() {
  group('stage-1 features (pure)', () {
    test('smooth strokes beat jerky ones on fluency and smoothness', () {
      final smooth = [timedLine(const P2(0, 0), const P2(100, 0))];
      final jerky = [timedLine(const P2(0, 0), const P2(100, 0), jerky: true)];
      expect(velocityPeaksPerStroke(smooth), 1);
      expect(velocityPeaksPerStroke(jerky)!, greaterThan(3));
      expect(meanLogDimensionlessJerk(smooth)!, greaterThan(meanLogDimensionlessJerk(jerky)!));
    });
    test('pressure variation only when pressure varies', () {
      expect(pressureVariation([timedLine(const P2(0, 0), const P2(1, 1))]), isNull);
      expect(pressureVariation([timedLine(const P2(0, 0), const P2(1, 1), pressureSwing: 0.3)])!, greaterThan(0.1));
    });
    test('style profiles round-trip and default per script', () {
      final p = StyleProfile.defaultFor('arab');
      final q = StyleProfile.fromJson(p.toJson());
      expect(q.id, p.id);
      expect(q.weights, p.weights);
      expect(StyleProfile.defaultFor('hani').expectedPeaksPerStroke, 2.5);
    });
  });

  group('stage-2 preference (pure)', () {
    final style = StyleProfile.defaultFor('latn');
    Map<String, double> scores(double smooth, double rnd) => {
      for (final f in QualityFeature.all) f: 0.6 + 0.2 * rnd,
      QualityFeature.smoothness: smooth,
      QualityFeature.fluency: smooth,
    };

    test('training on ratings moves scores in the rated direction', () {
      final m = PreferenceModel.fromStyle(style);
      final hi = scores(0.95, 0.5), lo = scores(0.2, 0.5);
      final before = m.probability(hi) - m.probability(lo);
      final rnd = math.Random(3);
      final ratings = <PreferenceRating>[
        for (var i = 0; i < 20; i++)
          PreferenceRating(scores(0.8 + 0.2 * rnd.nextDouble(), rnd.nextDouble()), liked: true),
        for (var i = 0; i < 20; i++) PreferenceRating(scores(0.3 * rnd.nextDouble(), rnd.nextDouble()), liked: false),
      ];
      m.train(ratings);
      final after = m.probability(hi) - m.probability(lo);
      expect(after, greaterThan(before));
      expect(m.probability(hi), greaterThan(0.5));
      expect(m.probability(lo), lessThan(0.5));
      expect(m.ratingCount, 40);
    });

    test('regularisation keeps weights near the prior with few ratings', () {
      final m = PreferenceModel.fromStyle(style, lambda: 50);
      m.train([PreferenceRating(scores(0.1, 0), liked: true)]);
      for (var i = 0; i < m.weights.length; i++) {
        expect((m.weights[i] - m.prior[i]).abs(), lessThan(0.1));
      }
    });

    test('serialises to JSON and back, with style votes', () {
      final m = PreferenceModel.fromStyle(style)
        ..voteStyle('cyrl-cursive')
        ..voteStyle('cyrl-cursive')
        ..voteStyle('cyrl-print');
      m.train([PreferenceRating(scores(0.9, 0.1), liked: true), PreferenceRating(scores(0.1, 0.1), liked: false)]);
      final again = PreferenceModel.fromJson(m.toJson());
      expect(again.weights, m.weights);
      expect(again.bias, m.bias);
      expect(again.preferredStyle, 'cyrl-cursive');
      expect(again.probability(scores(0.5, 0.5)), closeTo(m.probability(scores(0.5, 0.5)), 1e-12));
    });
  });

  testWidgets('half-height attempt: low proportion, suggests writing larger', (tester) async {
    await tester.runAsync(() async {
      await loadGradingFonts();
      final grader = HandwritingGrader();
      const style = TextStyle(fontFamily: latinCyrillicFamily);
      final zhe = await grader.renderer.render('Ж', style, latinFrame);
      final full = skeletonToCanvasStrokes(zhe, latinFrame, perturb: jitter(4));
      final half = skeletonToCanvasStrokes(
        zhe,
        latinFrame,
        perturb: jitter(4, scale: 0.5, amount: 0.2, shift: const P2(0, 8)),
      );
      final profile = StyleProfile.defaultFor('cyrl');
      final a = await grader.grade(strokes: full, frame: latinFrame, glyph: 'Ж', style: style, profile: profile);
      final b = await grader.grade(strokes: half, frame: latinFrame, glyph: 'Ж', style: style, profile: profile);
      expect(a.legible && b.legible, isTrue);
      expect(a.quality!.scores[QualityFeature.size]!, greaterThan(0.8));
      expect(b.quality!.scores[QualityFeature.size]!, lessThan(0.2));
      expect(b.scores.proportion, lessThan(0.4));
      expect(b.quality!.beauty, lessThan(a.quality!.beauty));
      expect(b.feedbackKeys, contains(FeedbackKeys.writeLarger));
      expect(b.feedbackKeys.length, lessThanOrEqualTo(2));
    });
  });

  testWidgets('preference never flips an illegible verdict', (tester) async {
    await tester.runAsync(() async {
      await loadGradingFonts();
      // A model trained to love everything (quick, loose attempts).
      final pref = PreferenceModel.fromStyle(StyleProfile.defaultFor('cyrl'), lambda: 0.01);
      pref.train([
        for (var i = 0; i < 30; i++) PreferenceRating({for (final f in QualityFeature.all) f: i / 30}, liked: true),
      ]);
      expect(pref.probability({for (final f in QualityFeature.all) f: 0.0}), greaterThan(0.9));
      final grader = HandwritingGrader(preference: pref);
      const style = TextStyle(fontFamily: latinCyrillicFamily);
      final rnd = math.Random(9);
      final scribble = canvasStrokes([
        [
          for (var k = 0; k < 60; k++) [40 + rnd.nextDouble() * 120, 40 + rnd.nextDouble() * 120],
        ],
      ]);
      final a = await grader.grade(strokes: scribble, frame: latinFrame, glyph: 'Ж', style: style);
      expect(a.legible, isFalse);
      expect(a.quality, isNull);
      expect(a.preference, isNull);
      expect(a.beauty, isNull);
      // A legible attempt does get the preference blended in.
      final zhe = await grader.renderer.render('Ж', style, latinFrame);
      final ok = await grader.grade(
        strokes: skeletonToCanvasStrokes(zhe, latinFrame, perturb: jitter(2)),
        frame: latinFrame,
        glyph: 'Ж',
        style: style,
      );
      expect(ok.legible, isTrue);
      expect(ok.preference, isNotNull);
      expect(ok.beauty, isNotNull);
      expect(ok.graderVersion, HandwritingGrader.version);
      expect(ok.toJson()['graderVersion'], kGraderVersion);
    });
  });

  testWidgets('façade: 十 vertical-first is legible with an order error; no refs → no order', (tester) async {
    await tester.runAsync(() async {
      // The Han reference mask is drawn from the MMAH medians (no CJK font in
      // tests); the façade's pipeline is exercised directly.
      final loader = RefGlyphLoader();
      final shi = (await loader.find('十', ['kanji', 'han']))!;
      expect(shi.source, contains('KanjiVG'));
      final han = (await loader.load('han', '十'))!;
      const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 200, 200), baselineY: 176, unit: 200);
      final grid = GridMapping(frame);
      List<P2> toGrid(List<P2> m) => [for (final p in m) grid.toGrid(p.x * 200, p.y * 200)];
      final refMask = ReferenceMask.fromMask(
        '十',
        'mmah',
        rasterizeStrokes([for (final s in han.strokes) toGrid(s.median)], penWidth: 4),
      );
      List<GradingStroke> write(List<int> order) => [
        for (final j in order)
          GradingStroke([
            for (final (k, p) in han.strokes[j].median.indexed) GPoint(p.x * 200 + 1, p.y * 200 - 1, tMicros: k * 9000),
          ]),
      ];
      const pipeline = GradingPipeline();
      final a = pipeline.run(
        strokes: write([1, 0]),
        frame: frame,
        target: refMask,
        reference: han,
        profile: StyleProfile.defaultFor('hani'),
      );
      expect(a.legible, isTrue);
      expect(a.order!.orderErrors.first, 0);
      expect(a.feedbackKeys.first, FeedbackKeys.strokeOrder);
      final b = pipeline.run(strokes: write([0, 1]), frame: frame, target: refMask, reference: han);
      expect(b.order!.orderErrors, isEmpty);
      final c = pipeline.run(strokes: write([0, 1]), frame: frame, target: refMask);
      expect(c.order, isNull, reason: 'order is not graded without reference strokes');
      expect(await loader.load('han', 'ب'), isNull);
    });
  });
}
