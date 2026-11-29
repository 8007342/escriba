import 'dart:math' as math;

import 'package:escriba/grading/assessment.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/input.dart';
import 'package:escriba/grading/reference_mask.dart';
import 'package:escriba/grading/render/reference_renderer.dart';
import 'package:escriba/grading/stage0.dart';
import 'package:escriba/grading/word_grader.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

const verifier = Stage0Verifier();

void report(String label, Assessment a) {
  // ignore: avoid_print
  print('$label: legible=${a.legible} ${a.scores.toJson().map((k, v) => MapEntry(k, v.toStringAsFixed(3)))} '
      'conf=${a.confusableMatches.map((k, v) => MapEntry(k, v.toStringAsFixed(3)))} '
      'confusedWith=${a.confusedWith} fb=${a.feedbackKeys}');
}

void main() {
  final renderer = ReferenceMaskRenderer();
  Future<ReferenceMask> ar(String g) => renderer.render(g, const TextStyle(fontFamily: arabicFamily), arabicFrame);
  Future<ReferenceMask> cy(String g) =>
      renderer.render(g, const TextStyle(fontFamily: latinCyrillicFamily), latinFrame);

  testWidgets('adversarial set', (tester) async {
    await tester.runAsync(() async {
      await loadGradingFonts();
      final zhe = await cy('Ж');
      final ba = await ar('ب'), ta = await ar('ت'), tha = await ar('ث'), nun = await ar('ن'), ya = await ar('ي');
      final i = await cy('И'), n = await cy('N');
      // ignore: avoid_print
      print('dots: ب ${ba.dots} ت ${ta.dots} ث ${tha.dots} ن ${nun.dots} ي ${ya.dots}');

      // 1. Correct synthetic samples drawn from the skeleton pass.
      for (var seed = 0; seed < 3; seed++) {
        final a = verifier.assess(skeletonToCanvasStrokes(zhe, latinFrame, perturb: jitter(seed)), latinFrame, zhe, [],
            script: 'cyrl');
        report('Ж correct #$seed', a);
        expect(a.legible, isTrue);
        expect(a.graderVersion, kGraderVersion);
      }
      final baOk = verifier.assess(skeletonToCanvasStrokes(ba, arabicFrame, perturb: jitter(7)), arabicFrame, ba,
          [ta, tha, nun, ya], script: 'arab');
      report('ب correct', baOk);
      expect(baOk.legible, isTrue);

      final taOk = verifier.assess(skeletonToCanvasStrokes(ta, arabicFrame, perturb: jitter(3)), arabicFrame, ta,
          [ba, tha, nun, ya], script: 'arab');
      report('ت correct', taOk);
      expect(taOk.legible, isTrue);

      final sw = Stopwatch()..start();
      for (var k = 0; k < 10; k++) {
        verifier.assess(skeletonToCanvasStrokes(ta, arabicFrame, perturb: jitter(k)), arabicFrame, ta, [ba, tha, nun, ya]);
      }
      // ignore: avoid_print
      print('stage-0 with 4 confusables: ${(sw.elapsedMicroseconds / 10000).toStringAsFixed(1)} ms per attempt (JIT, incl. sample synthesis)');

      // 2. A tap.
      final tap = verifier.assess(canvasStrokes([
        [
          [100, 100],
          [100.5, 100.2],
        ],
      ]), latinFrame, zhe, []);
      report('tap', tap);
      expect(tap.legible, isFalse);
      expect(tap.feedbackKeys, contains(FeedbackKeys.tooLittleInk));

      // 3. A scribble over the box.
      final rnd = math.Random(42);
      final scribble = canvasStrokes([
        [for (var k = 0; k < 60; k++) [40 + rnd.nextDouble() * 120, 40 + rnd.nextDouble() * 120]],
      ]);
      final sc = verifier.assess(scribble, latinFrame, zhe, []);
      report('scribble', sc);
      expect(sc.legible, isFalse);

      // 4. Confusable: target ت, learner writes ث.
      final wrongDots = verifier.assess(skeletonToCanvasStrokes(tha, arabicFrame, perturb: jitter(5)), arabicFrame, ta,
          [ba, tha, nun, ya], script: 'arab');
      report('ت target, ث written', wrongDots);
      expect(wrongDots.legible, isFalse);
      expect(wrongDots.confusedWith, 'ث');
      expect(wrongDots.feedbackKeys, contains(FeedbackKeys.confusableDots));

      // 5. Cyrillic false friend: target И, learner writes Latin N.
      final iOk = verifier.assess(skeletonToCanvasStrokes(i, latinFrame, perturb: jitter(1)), latinFrame, i, [n],
          script: 'cyrl');
      report('И correct', iOk);
      expect(iOk.legible, isTrue);
      final ff = verifier.assess(skeletonToCanvasStrokes(n, latinFrame, perturb: jitter(2)), latinFrame, i, [n],
          script: 'cyrl');
      report('И target, N written', ff);
      expect(ff.legible, isFalse);
      expect(ff.confusedWith, 'N');

      // 6. Half-size but neat: legible, low proportion, "write larger".
      final half = verifier.assess(
        skeletonToCanvasStrokes(zhe, latinFrame, perturb: jitter(9, scale: 0.5, amount: 0.2, shift: const P2(0, 8))),
        latinFrame,
        zhe,
        [],
      );
      report('Ж half size', half);
      expect(half.legible, isTrue);
      expect(half.scores.proportion, lessThan(0.4));
      expect(half.feedbackKeys, contains(FeedbackKeys.writeLarger));

      // 7. A different letter entirely (Ж target, И written) fails.
      final other = verifier.assess(skeletonToCanvasStrokes(i, latinFrame), latinFrame, zhe, []);
      report('Ж target, И written', other);
      expect(other.legible, isFalse);
    });
  });

  testWidgets('words are graded as one shape in a wide frame (design D12)', (tester) async {
    await tester.runAsync(() async {
      await loadGradingFonts();
      // The word slot's frame: as wide as the word needs, one em high.
      const frame = GradingFrame(box: GRect.fromLTWH(0, 0, 420, 160), baselineY: 120, unit: 112);
      Future<ReferenceMask> word(String w) =>
          renderer.render(w, const TextStyle(fontFamily: latinCyrillicFamily), frame);
      final words = WordGrader(renderer: renderer);
      const style = TextStyle(fontFamily: latinCyrillicFamily);
      Future<Assessment> grade(List<GradingStroke> s, String target) =>
          words.grade(strokes: s, frame: frame, word: target, style: style, script: 'cyrl');
      final mama = await word('мама');
      for (var seed = 0; seed < 3; seed++) {
        final a = await grade(skeletonToCanvasStrokes(mama, frame, perturb: jitter(seed, amount: 0.3)), 'мама');
        report('мама correct #$seed', a);
        expect(a.legible, isTrue);
      }
      // Written a little narrower than the font: stretched onto it.
      final narrow = await grade(
          skeletonToCanvasStrokes(mama, frame, perturb: jitter(4, scale: 0.9, amount: 0.3)), 'мама');
      report('мама narrower', narrow);
      expect(narrow.legible, isTrue);
      for (final other in ['ЖИЖИ', 'мина', 'нама', 'мам']) {
        final o = await word(other);
        final wrong = await grade(skeletonToCanvasStrokes(o, frame), 'мама');
        report('мама target, $other written', wrong);
        expect(wrong.legible, isFalse, reason: other);
      }
      final rnd = math.Random(7);
      final scribble = await grade(
          canvasStrokes([
            [for (var k = 0; k < 80; k++) [20 + rnd.nextDouble() * 380, 50 + rnd.nextDouble() * 80]],
          ]),
          'мама');
      expect(scribble.legible, isFalse);
    });
  });

  test('empty input is illegible', () {
    final ref = ReferenceMask.fromMask('x', 'k', rasterizeStrokes([
      [const P2(10, 10), const P2(50, 50)],
    ], penWidth: 4));
    expect(verifier.assess(const <GradingStroke>[], latinFrame, ref, []).legible, isFalse);
  });
}
