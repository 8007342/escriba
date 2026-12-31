// The letter missing in the middle of an Arabic word is written in its joined
// shape there. The word grader reads it with joiners around it.
import 'package:flutter_test/flutter_test.dart';

import '../grading/word_harness.dart';
import '../helpers.dart' show loadScriptFonts;

void main() {
  testWidgets('a joined letter is told from others', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final b = WordBench(await WordBench.loadCatalog(), 'arab');
      const letters = ['ج', 'ع', 'م', 'ه', 'ك', 'ل', 'س', 'ص', 'ط', 'ف', 'ق', 'ت', 'ب', 'ي', 'ن', 'ش', 'خ', 'غ'];
      String joined(String l) => '\u200D$l\u200D';
      var right = 0, wrong = 0, tries = 0;
      final lost = <String>{}, taken = <String>{};
      for (final (i, l) in letters.indexed) {
        for (var seed = 1; seed <= 3; seed++) {
          tries++;
          final own = await b.grade(await b.write(joined(l), seed), joined(l), joined(l));
          own.legible ? right++ : lost.add('$l ${own.feedbackKeys}');
          final o = letters[(i + 2 * seed + 1) % letters.length];
          final other = await b.grade(await b.write(joined(o), seed), joined(o), joined(l));
          if (other.legible) {
            wrong++;
            taken.add('$o for $l');
          }
        }
      }
      // This hand lifts the pen at every junction, so a jeem falls into pieces as
      // short as dots, and fails; people write it in one or two strokes.
      expect(right / tries, greaterThanOrEqualTo(0.85), reason: '$lost');
      expect(wrong / tries, lessThanOrEqualTo(0.1), reason: '$taken');
    });
  });
}
