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
  testWidgets('variant harness: correct variants pass, wrong letters fail', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await Catalog.load((f) => File('assets/content/$f').readAsString());
      final log = StringBuffer();
      final rates = await runHarness(catalog, log: log.writeln);
      final table = harnessTable(rates);
      Directory('build').createSync(recursive: true);
      File('build/variant_harness.log').writeAsStringSync('$table\n$log');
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
