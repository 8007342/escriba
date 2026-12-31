import 'dart:convert';
import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'word_harness.dart';

/// Right words, written unevenly over the letters as iOS draws them. Some of
/// them were always refused: a leaning ח passed for ת, and ם for ס. Systems
/// draw the same font a little thinner or thicker, which must not matter.
void main() {
  testWidgets('leaning Hebrew letters are not taken for their look-alikes', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final b = WordBench(catalog, 'hebr');
      final saved = jsonDecode(File('test/grading/data/hebrew_ios_ink.json').readAsStringSync()) as Map<String, dynamic>;
      for (final thickness in [40, 100, 150, 200]) {
        final grader = WordGrader(
          renderer: ReferenceMaskRenderer(alphaThreshold: thickness),
          lookalikes: LookalikeIndex(catalog).of,
        );
        final won = <String, int>{};
        for (final e in saved.entries) {
          final w = e.key.split('/').first;
          var t = 0;
          final ink = [
            for (final s in e.value as List)
              GradingStroke([
                for (final p in s as List) GPoint((p[0] as num).toDouble(), (p[1] as num).toDouble(), tMicros: t += 32000),
              ]),
          ];
          final a = await grader.grade(strokes: ink, frame: b.frameOf(w), word: w, style: b.style, script: 'hebr', track: 'hebr');
          won[w] = (won[w] ?? 0) + (a.legible ? 1 : 0);
        }
        // ignore: avoid_print
        print('leaning Hebrew, alpha $thickness: $won of 3 each');
        expect(won.values, everyElement(greaterThan(1)));
        expect(won.values.reduce((a, b) => a + b), greaterThanOrEqualTo(13));
      }
    });
  });
}
