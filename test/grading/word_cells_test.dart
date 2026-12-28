import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'word_harness.dart';

/// Words of square-cell scripts: graded character by character.
void main() {
  testWords('hans', accept: 0.98, wrong: 0.08);
  testWords('hant', accept: 0.98, wrong: 0.08);
  testWords('jpan', accept: 0.95, wrong: 0.08);
  testWords('hang', accept: 0.95, wrong: 0.10);

  testWidgets('二十: written cell by cell, crowded, spread out, or unfinished', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final b = WordBench(await WordBench.loadCatalog(), 'hans');
      const w = '二十';
      final ink = await b.write(w, 1);
      expect(ink, hasLength(4));
      expect((await b.grade(ink, w, w)).legible, isTrue);
      expect((await b.estimate(ink, w)).completeness, Completeness.complete);
      // The second character moved half a cell nearer or farther.
      for (final d in [-0.25, 0.5]) {
        final moved = [
          ...ink.take(2),
          for (final s in ink.skip(2))
            GradingStroke([for (final p in s.points) GPoint(p.x + d * b.frameOf(w).unit, p.y, tMicros: p.tMicros)]),
        ];
        expect((await b.grade(moved, w, w)).legible, isTrue, reason: 'moved $d em');
        expect((await b.estimate(moved, w)).completeness, Completeness.complete, reason: 'moved $d em');
      }
      expect((await b.estimate(ink.take(3).toList(), w)).completeness, Completeness.incomplete);
      final half = await b.grade(ink.take(2).toList(), w, w);
      expect(half.legible, isFalse);
      // The verdict of each character on its own.
      expect((await b.grade(ink, w, w)).letters, [true, true]);
      final one = [...ink.take(2), ...(await b.write('二人', 1)).skip(2)];
      final mixed = await b.grade(one, w, w);
      expect((mixed.legible, mixed.letters?.first, mixed.letters?.last), (false, true, false));
      for (final other in ['十二', '三十', '二人']) {
        final a = await b.grade(await b.write(other, 1), w, w);
        expect(a.legible, isFalse, reason: '$other ${a.scores.toJson()}');
      }
      // Stroke order is noted without failing the word.
      final swapped = [ink[1], ink[0], ink[2], ink[3]];
      final o = await b.grade(swapped, w, w);
      expect(o.legible, isTrue);
      expect(o.feedbackKeys, contains(FeedbackKeys.strokeOrder));
    });
  });
}
