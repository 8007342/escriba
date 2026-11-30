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
    });
  }, timeout: const Timeout(Duration(minutes: 10)));
}
