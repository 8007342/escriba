import 'dart:convert';
import 'dart:io';

import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'variant_harness.dart';
import 'word_harness.dart';

/// Not for main. The same ink graded on every system, to find why correct
/// Hebrew words are refused on iOS and macOS. Run it on Linux with:
///   flutter test test/grading/zz_render_diag_test.dart
/// It reads diag/ink-*.json, writes diag/ink-linux.json and prints scores.
const words = ['ים', 'כוח', 'משחק', 'ירח', 'לוח שנה', 'שנה חדשה', 'בית'];

void main() {
  testWidgets('render diagnosis', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final os = Platform.operatingSystem;
      final frame = harnessFrame();
      for (final (g, font) in const [('ח', 'NotoSansHebrew'), ('ם', 'NotoSansHebrew'), ('כ', 'NotoSansHebrew'), ('ש', 'NotoSansHebrew')]) {
        final r = await ReferenceMaskRenderer().render(g, TextStyle(fontFamily: font, height: 1.0), frame);
        final m = r.mask;
        File('diag/mask-$os-${g.runes.first.toRadixString(16)}.txt').writeAsStringSync(
          [for (var y = 0; y < m.height; y++) [for (var x = 0; x < m.width; x++) m.data[y * m.width + x] == 0 ? '.' : '#'].join()].join('\n'));
        // ignore: avoid_print
        print('MASK $os $g ink ${m.data.where((v) => v != 0).length} of ${m.width}x${m.height}');
      }
      final b = WordBench(await WordBench.loadCatalog(), 'hebr');
      final inks = <String, Object>{};
      for (final w in words) {
        for (var seed = 0; seed < 3; seed++) {
          inks['$w/$seed'] = [for (final s in await b.writeApart(w, seed)) [for (final p in s.points) [p.x, p.y, p.tMicros]]];
        }
      }
      File('diag/ink-$os.json').writeAsStringSync(jsonEncode(inks));
      for (final from in ['macos', 'linux', 'ios']) {
        final f = File('diag/ink-$from.json');
        if (!f.existsSync()) continue;
        final saved = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
        for (final w in words) {
          for (var seed = 0; seed < 3; seed++) {
            final ink = [for (final s in saved['$w/$seed'] as List) GradingStroke([for (final p in s as List) GPoint((p[0] as num).toDouble(), (p[1] as num).toDouble(), tMicros: p[2] as int)])];
            final a = await b.grade(ink, w, w);
            // ignore: avoid_print
            print('GRADE on=$os ink=$from $w/$seed ${a.legible ? 'ok' : 'NO'} match=${a.scores.match.toStringAsFixed(3)} shape=${a.scores.shape.toStringAsFixed(3)} proportion=${a.scores.proportion.toStringAsFixed(3)} position=${a.scores.position.toStringAsFixed(3)} coverage=${a.scores.coverage.toStringAsFixed(3)} extraInk=${a.scores.extraInk.toStringAsFixed(3)} letters=${a.letters} fb=${a.feedbackKeys}');
          }
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
