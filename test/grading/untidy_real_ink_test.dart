import 'package:escriba/grading/grading.dart';
import 'package:escriba/learning/learning.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'real_ink.dart';
import 'variant_harness.dart';

/// Real people's Latin letters with both hands on offer: "known, untidy" is
/// for the few right letters the judge refuses, never for a wrong one, and
/// the second hand lets no more wrong letters through than the judge does
/// (`nf-pace-and-hands` D4 and D7).
void main() {
  testWidgets('held-out writers, print asked, cursive on offer', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final plain = 'abcdefghijklmnopqrstuvwxyz'.split('');
      final frame = harnessFrame();
      final grader = HandwritingGrader();
      const noto = TextStyle(fontFamily: 'NotoSans');
      const cursive = OtherHand('latn-cursive', TextStyle(fontFamily: 'PlaywriteUSModern'));
      var right = 0, refused = 0, untidy = 0, inCursive = 0, own = 0, wrong = 0, taken = 0, takenAlone = 0, called = 0;
      final which = <String, int>{};
      for (final s in heldOut().where((s) => plain.contains(s.char))) {
        final ink = inFrame(s, frame);
        Future<Assessment> grade(String asked, {bool both = true}) => grader.grade(
          strokes: ink,
          frame: frame,
          glyph: asked,
          style: noto,
          styleKey: 'latn-print',
          competitors: [for (final l in plain) if (l != asked) l],
          profile: StyleProfile.defaultFor('latn'),
          otherHands: [if (both) cursive],
        );
        final a = await grade(s.char);
        right++;
        if (!a.legible) refused++;
        if (a.otherHand != null) inCursive++;
        if (a.ownShape) own++;
        if (knownUntidy(a, met: true)) {
          untidy++;
          which.update(s.char, (n) => n + 1, ifAbsent: () => 1);
        }
        final at = plain.indexOf(s.char);
        for (final k in const [1, 5, 11, 18]) {
          final asked = plain[(at + k) % 26];
          final w = await grade(asked);
          wrong++;
          if (w.legible) taken++;
          if (w.legible && (await grade(asked, both: false)).legible) takenAlone++;
          if (knownUntidy(w, met: true)) called++;
        }
      }
      String pc(int n, int of) => '$n of $of (${(100 * n / of).toStringAsFixed(1)}%)';
      // ignore: avoid_print
      print('right letters: refused ${pc(refused, right)}, untidy ${pc(untidy, right)} $which, '
          'in cursive ${pc(inCursive, right)}, own shape ${pc(own, right)}\n'
          'wrong letters: accepted ${pc(taken, wrong)}, $takenAlone of them without cursive too, untidy ${pc(called, wrong)}');
      expect(untidy / right, lessThanOrEqualTo(0.05));
      expect(called / wrong, lessThan(0.01));
      expect(taken - takenAlone, lessThanOrEqualTo(wrong * 0.002));
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
