import 'dart:convert';
import 'dart:io';

import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'word_harness.dart';

/// Right words, written unevenly over the letters as iOS draws them. Every
/// one of these words was always refused there: a leaning ח passed for ת,
/// and ם for ס.
void main() {
  testWidgets('leaning Hebrew letters are not taken for their look-alikes', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final b = WordBench(await WordBench.loadCatalog(), 'hebr');
      final saved = jsonDecode(File('test/grading/data/hebrew_ios_ink.json').readAsStringSync()) as Map<String, dynamic>;
      final won = <String, int>{};
      for (final e in saved.entries) {
        final w = e.key.split('/').first;
        var t = 0;
        final ink = [
          for (final s in e.value as List)
            GradingStroke([for (final p in s as List) GPoint((p[0] as num).toDouble(), (p[1] as num).toDouble(), tMicros: t += 32000)]),
        ];
        won[w] = (won[w] ?? 0) + ((await b.grade(ink, w, w)).legible ? 1 : 0);
      }
      // ignore: avoid_print
      print('leaning Hebrew: $won of 3 each');
      expect(won.values, everyElement(greaterThan(0)));
      expect(won.values.reduce((a, b) => a + b), greaterThanOrEqualTo(12));
    });
  });
}
