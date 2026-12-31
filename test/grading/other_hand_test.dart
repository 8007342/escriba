import 'package:escriba/app/adapters.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'variant_harness.dart';
import 'word_harness.dart';

/// One script's two hands: every small letter written in one and judged in
/// the other.
void testHands(String script, {required String first, required String second, required String hand}) {
  testWidgets('$hand: read as its own hand, never as a wrong letter', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final grader = HandwritingGrader();
      final frame = harnessFrame();
      const fonts = TextStyle(height: 1.0);
      final a = fonts.copyWith(fontFamily: first), b = fonts.copyWith(fontFamily: second);
      final letters = [
        for (final l in learningItemsFor(catalog, script))
          if (catalog.item(l.id)!.glyph case final g when g.runes.length == 1 && g == g.toLowerCase()) g,
      ];
      Future<List<GradingStroke>> ink(String g, TextStyle s, int seed) async =>
          strokesFromMask(await grader.renderer.render(g, s, frame), frame, Variant('hand', natural(seed)));
      Future<Assessment> grade(List<GradingStroke> strokes, String g, TextStyle s, {bool other = true}) => grader.grade(
        strokes: strokes,
        frame: frame,
        glyph: g,
        style: s,
        styleKey: identical(s, b) ? hand : null,
        competitors: letters,
        profile: StyleProfile.defaultFor(script.startsWith('latn') ? 'latn' : script),
        otherHands: [if (other) OtherHand(hand, b)],
      );

      var own = 0, right = 0, seen = 0, asked = 0, excused = 0, wrong = 0;
      for (final (i, g) in letters.indexed) {
        if ((await grade(await ink(g, b, 1), g, b, other: false)).legible) own++;
        final x = await grade(await ink(g, b, 2), g, a);
        // A Latin letter the judge of people's own letters refuses is not
        // excused by the second hand, unless it is a copy of the model.
        if (x.legible) right++;
        if (!x.legible) {
          asked++;
          if (x.otherHand == hand) seen++;
        } else if (x.otherHand == hand) {
          // Right, and measured against the hand it was written in.
          asked++;
          seen++;
          expect(x.quality, isNotNull);
        }
        if (x.otherHand != null) {
          expect(x.legible, isTrue);
        }
        // Every wrong letter in turn, over all targets.
        for (var k = 1; k < letters.length; k += 3) {
          final o = letters[(i + k) % letters.length];
          wrong++;
          if ((await grade(await ink(o, a, 1), g, a)).otherHand != null && !(await grade(await ink(o, a, 1), g, a, other: false)).legible) excused++;
        }
      }
      // ignore: avoid_print
      print('$hand: own $own/${letters.length}, right on the other card $right, seen in the other hand $seen/$asked, wrong letters excused $excused/$wrong');
      expect(own / letters.length, greaterThanOrEqualTo(0.93));
      expect(right / letters.length, greaterThanOrEqualTo(0.9));
      // The judge of people's own letters takes some for neither hand, and
      // reads a few of the taught ones (US j, French ù) as another letter.
      expect(seen / asked, greaterThanOrEqualTo(script.startsWith('latn') ? 0.8 : 0.9));
      expect(excused / wrong, lessThanOrEqualTo(0.02));
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}

void main() {
  testHands('hebr', first: 'NotoSansHebrew', second: 'GveretLevin', hand: 'hebr-cursive');
  testHands('latn-en', first: 'NotoSans', second: 'PlaywriteUSModern', hand: 'latn-cursive');
  testHands('latn-es', first: 'NotoSans', second: 'PlaywriteES', hand: 'latn-cursive');
  testHands('latn-fr', first: 'NotoSans', second: 'PlaywriteFRModerne', hand: 'latn-cursive');
  testHands('cyrl', first: 'NotoSans', second: 'MarckScript', hand: 'cyrl-cursive');

  test('look-alikes follow the hand', () {
    expect(handGrading['cyrl-cursive']!.lookalikesOf('т'), contains('ш'));
    expect(handGrading['cyrl-cursive']!.joined, isTrue);
    expect(handGrading['hebr-cursive']!.joined, isFalse);
  });
}
