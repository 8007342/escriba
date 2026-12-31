import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'word_harness.dart';

/// Words of joined and alphabetic scripts: graded as one line.
void main() {
  testWords('arab', accept: 0.95, wrong: 0.15);
  // Look-alike letters (ו/ז/י, и/н/п, matras) sit close together here.
  // Near the limit over the whole list (95.8%): 24 words say too little.
  testWords('hebr', accept: 0.95, wrong: 0.35, sample: 120);
  testWords('cyrl', accept: 0.95, wrong: 0.50);

  testWidgets('Arabic: dots follow the spelling, and are asked for', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final b = WordBench(await WordBench.loadCatalog(), 'arab');
      for (final w in b.words) {
        final ref = await b.renderer.renderWord(w, b.style);
        final want = [for (final r in w.runes) ?kArabicDots[String.fromCharCode(r)]?.$1].fold(0, (a, n) => a + n);
        expect(ref.dotCount, want, reason: w);
      }
      for (final w in ['شمس', 'كتاب', 'قلب']) {
        final bare = await b.grade(await b.write(w, 1, dots: false), w, w);
        expect(bare.legible, isFalse, reason: '$w without dots');
        expect(bare.feedbackKeys, contains(FeedbackKeys.confusableDots));
        final e = await b.estimate(await b.write(w, 1, dots: false), w);
        expect(e.completeness, Completeness.incomplete, reason: w);
        expect(e.missing, contains(MissingKeys.dots));
      }
      // The same letters, the dots on the other side (بيت / تين shapes).
      final a = await b.grade(await b.write('بنت', 1), 'بنت', 'نبت');
      expect(a.legible, isFalse);
    });
  });
}
