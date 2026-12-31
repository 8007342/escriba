import 'dart:convert';
import 'dart:io';

import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'variant_harness.dart';
import 'word_harness.dart';

const words = ['ים', 'כוח', 'משחק', 'ירח', 'לוח שנה', 'שנה חדשה', 'בית'];

void main() {
  testWidgets('render diagnosis', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final os = Platform.operatingSystem;
      final frame = harnessFrame();
      for (final (g, font) in const [('ח', 'NotoSansHebrew'), ('ם', 'NotoSansHebrew'), ('כ', 'NotoSansHebrew'), ('ש', 'NotoSansHebrew'), ('v', 'Kalam')]) {
        final r = await ReferenceMaskRenderer().render(g, TextStyle(fontFamily: font, height: 1.0), frame);
        final m = r.mask;
        File('diag/mask-$os-${g.runes.first.toRadixString(16)}.txt').writeAsStringSync(
          [for (var y = 0; y < m.height; y++) [for (var x = 0; x < m.width; x++) m.data[y * m.width + x] == 0 ? '.' : '#'].join()].join('\n'));
        // ignore: avoid_print
        print('MASK $os $g ink ${m.data.where((v) => v != 0).length} of ${m.width}x${m.height}');
      }
      // The distance of Stage0Verifier.indistinct, printed instead of compared.
      Bounds centres(Bounds b) => Bounds(b.minX + 0.5, b.minY + 0.5, b.maxX - 0.5, b.maxY - 0.5);
      for (final unit in [null, 50.0, 90.0, 130.0]) {
        final fr = unit == null ? frame : GradingFrame(box: GRect.fromLTWH(0, 0, unit * 1.4, unit * 1.4), baselineY: unit, unit: unit);
        Future<ReferenceMask> of(String g) => ReferenceMaskRenderer().render(g, const TextStyle(fontFamily: 'NotoSansHebrew', height: 1.0), fr);
        if (unit == 90.0) {
          for (final g in ['ח', 'ת', 'ם', 'ס', 'ו', 'י', 'ן', 'ז', 'ד', 'ה']) {
            final r = await of(g);
            File('diag/skeleton-$os-${g.runes.first.toRadixString(16)}.txt').writeAsStringSync([
              for (var y = 0; y < r.mask.height; y++)
                [for (var x = 0; x < r.mask.width; x++) r.skeleton.data[y * r.mask.width + x] != 0 ? '#' : r.mask.data[y * r.mask.width + x] != 0 ? '+' : '.'].join(),
            ].join('\n'));
          }
        }
        for (final (x, y) in const [('ח', 'ם'), ('ם', 'ח'), ('ם', 'ס'), ('ס', 'ם'), ('ח', 'ה'), ('ה', 'ח'), ('ח', 'ס'), ('ח', 'ת'), ('ת', 'ח'), ('ם', 'ה')]) {
          final p = await of(x), q = await of(y);
          final sa = traceSkeleton(p.skeleton);
          final fitted = fitBounds(sa, Bounds.of(sa.expand((s) => s))!, centres(q.skeletonBounds!));
          final m = rasterizeStrokes(fitted, penWidth: 1.5);
          final c = (directedChamfer(m, q.skeletonDt) + directedChamfer(q.skeleton, distanceTransform(m))) / 2;
          // ignore: avoid_print
          print('DIST $os unit=${unit ?? 'card'} $x~$y ${c.toStringAsFixed(3)} dots ${p.dots}/${q.dots}');
        }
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
            await b.grade(ink, w, w);
            final watch = Stopwatch()..start();
            final a = await b.grade(ink, w, w);
            watch.stop();
            // ignore: avoid_print
            print('TIME ${w.length} ${watch.elapsedMicroseconds}');
            // ignore: avoid_print
            print('GRADE on=$os ink=$from $w/$seed ${a.legible ? 'ok' : 'NO'} match=${a.scores.match.toStringAsFixed(3)} shape=${a.scores.shape.toStringAsFixed(3)} proportion=${a.scores.proportion.toStringAsFixed(3)} position=${a.scores.position.toStringAsFixed(3)} coverage=${a.scores.coverage.toStringAsFixed(3)} extraInk=${a.scores.extraInk.toStringAsFixed(3)} off=[${a.legible ? '' : WordGrader.debugOff}] letters=${a.letters} fb=${a.feedbackKeys}');
          }
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
