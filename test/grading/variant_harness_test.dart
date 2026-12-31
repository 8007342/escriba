import 'dart:io';

import 'package:escriba/content/content.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'variant_harness.dart';

/// False-reject and false-accept rates on the variant harness
/// (handwriting-assessment spec, "False rejects of natural variation").
/// Every rejected correct variant and accepted wrong attempt is listed in
/// `build/variant_harness.log`.
void main() {
  // Two halves, so they can run side by side (--name "half 1"/"half 2").
  for (final (half, scripts) in const [
    {'latn', 'cyrl', 'hebr', 'deva'},
    {'arab', 'jpan', 'hans'},
  ].indexed) {
    testWidgets('variant harness half ${half + 1}: correct variants pass, wrong letters fail', (tester) async {
      await tester.runAsync(() async {
        await loadUiFonts();
        await loadScriptFonts();
        final catalog = await Catalog.load((f) => File('assets/content/$f').readAsString());
        final log = StringBuffer();
        final rates = await runHarness(catalog, log: log.writeln, only: scripts);
        final table = harnessTable(rates);
        Directory('build').createSync(recursive: true);
        File('build/variant_harness_${half + 1}.log').writeAsStringSync('$table\n$log');
        // ignore: avoid_print
        print(table);
        final all = ScriptRates('all');
        for (final r in rates.values) {
          all.trials.addAll(r.trials);
        }
        // Targets of the handwriting-assessment spec (and regression guards).
        expect(all.falseReject, lessThanOrEqualTo(0.02), reason: 'false rejects overall');
        for (final r in rates.values) {
          expect(r.falseReject, lessThanOrEqualTo(0.05), reason: 'false rejects in ${r.script}');
          expect(r.count('correct'), greaterThan(100), reason: '${r.script} has letters to grade');
        }
        expect(all.falseAccept('other'), lessThanOrEqualTo(0.02), reason: 'other letters accepted');
        expect(all.falseAccept('confusable'), lessThanOrEqualTo(0.10), reason: 'confusables accepted');
        expect(all.falseAccept('missing dot'), 0, reason: 'letters without their dots accepted');
        expect(all.falseAccept('extra dot'), lessThanOrEqualTo(0.05), reason: 'letters with an extra dot accepted');
        expect(all.delayed, lessThanOrEqualTo(0.2), reason: 'correct letters estimated not complete');
      });
    }, timeout: const Timeout(Duration(minutes: 10)));
  }

  // The samples above skip letters; this once hid that غ was never accepted.
  for (final demoInk in [false, true]) {
    testWidgets('every Arabic letter can be written${demoInk ? ' by following its demo' : ''}', (tester) async {
      await tester.runAsync(() async {
        await loadUiFonts();
        await loadScriptFonts();
        final catalog = await Catalog.load((f) => File('assets/content/$f').readAsString());
        final rates = (await runHarness(catalog, only: {'arab'}, perScript: 99, demoInk: demoInk))['arab']!;
        final plain = rates.trials.where((t) => t.kind == 'correct' && t.variant == 'as model').toList();
        expect(plain.length, greaterThanOrEqualTo(demoInk ? 24 : 28));
        expect([for (final t in plain) if (!t.legible) t.glyph], isEmpty);
        expect(rates.falseReject, lessThanOrEqualTo(0.03));
      });
    });
  }

  // Straight i and l were once taken for missing glyphs and never tested.
  testWidgets('every Latin letter is tested', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await Catalog.load((f) => File('assets/content/$f').readAsString());
      final rates = (await runHarness(catalog, only: {'latn'}, perScript: 99, competitors: false))['latn']!;
      expect({for (final t in rates.trials) t.glyph}, containsAll('abcdefghijklmnopqrstuvwxyz'.split('')));
    });
  });

  // Writing size (notepad-shell spec, "Physical writing size"): a stylus on
  // a laptop now writes in a ≈30 mm (113 logical px) cell instead of one
  // filling the page. Grading normalises the frame (Stage 0 rasterises to a
  // 64×64 grid), so the verdicts must not change with the cell's size.
  testWidgets('variant harness at the desktop writing size (113 px cell) gives the same verdicts', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await Catalog.load((f) => File('assets/content/$f').readAsString());
      final big = await runHarness(catalog, perScript: 4, competitors: false, side: 200);
      final small = await runHarness(catalog, perScript: 4, competitors: false, side: 113.4);
      for (final script in big.keys) {
        final a = big[script]!.trials, b = small[script]!.trials;
        expect(b.length, a.length, reason: script);
        var differ = 0;
        for (var i = 0; i < a.length; i++) {
          if (a[i].legible != b[i].legible) differ++;
        }
        expect(differ, 0, reason: 'verdicts that change with the cell size in $script');
      }
      final all = ScriptRates('all');
      for (final r in small.values) {
        all.trials.addAll(r.trials);
      }
      expect(all.falseReject, lessThanOrEqualTo(0.02), reason: 'false rejects overall at 113 px');
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
