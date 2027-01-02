// A Hebrew letter with another vowel point than the one asked (`r4-hangul` D5).
import 'dart:math' as math;

import 'package:escriba/app/rivals.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart' show benchServices;
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'trace_hands.dart';
import 'word_harness.dart';

const _alef = ['אַ', 'אָ', 'אֵ', 'אֶ', 'אִ', 'אֹ', 'אֻ', 'אְ', 'אֲ', 'אֱ', 'אֳ'], _shin = ['שׁ', 'שׂ'];

void main() {
  testWidgets('every point is told from the others, a little off its place too', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog), b = WordBench(catalog, 'hebr'), id = b.info.styles.first.id;
      final items = {for (final i in catalog.itemsForScript('hebr')) i.glyph: i};
      Future<List<GradingStroke>> write(String glyph, GradingFrame f, int seed) async => (await Guide.of(glyph, b.style)).trace(f, seed);
      Future<bool> right(String asked, List<GradingStroke> ink, GradingFrame f) async => (await s.grade(
        strokes: ink, frame: f, glyph: asked, style: b.style.copyWith(fontSize: f.unit),
        confusables: confusablesOf(catalog, items[asked]!, null), competitors: competitorsOf(catalog, 'hebr', items[asked]!),
        styleKey: id, profile: StyleProfile.forStyle(id, 'hebr'))).legible;
      // The small strokes moved together.
      List<GradingStroke> off(List<GradingStroke> ink, GradingFrame f, double dx, double dy) {
        double size(GradingStroke s) {
          final c = Bounds.of([for (final p in s.points) P2(p.x, p.y)])!;
          return math.max(c.width, c.height);
        }

        final most = ink.map(size).reduce(math.max);
        return [
          for (final s in ink)
            size(s) < .5 * most ? GradingStroke([for (final p in s.points) GPoint(p.x + dx * f.unit, p.y + dy * f.unit, tMicros: p.tMicros)]) : s,
        ];
      }

      final lost = <String>[], let = <String>[];
      var wrong = 0;
      for (final family in const [_alef, _shin]) {
        for (final asked in family) {
          final f = b.frameOf(asked);
          for (var seed = 0; seed < 2; seed++) {
            if (!await right(asked, await write(asked, f, seed), f)) lost.add(asked);
          }
          for (final written in family) {
            if (written == asked) continue;
            final ink = await write(written, f, 0);
            for (final (dx, dy) in const [(0.0, 0.0), (0.05, 0.0), (0.0, 0.08)]) {
              wrong++;
              if (await right(asked, off(ink, f, dx, dy), f)) let.add('$written for $asked at $dx, $dy');
            }
          }
        }
      }
      // ignore: avoid_print
      print('Hebrew points: right refused $lost; wrong passed ${let.length}/$wrong $let');
      expect(lost, isEmpty);
      expect(let.length / wrong, lessThan(0.03));
    });
  }, timeout: const Timeout(Duration(minutes: 6)));
}
