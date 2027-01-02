/// Letters whose marks sit a little off their place, and the letters they must
/// not be taken for (`r4-marks`): every script whose marks stand apart.
///
///     flutter test --no-pub tool/reading/mark_place_test.dart --dart-define=OUT=build/place.txt
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/rivals.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart' show benchServices;
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/trace_hands.dart';
import '../../test/grading/variant_harness.dart' show loadRef;
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';

/// Letters told apart by their marks alone.
final _sisters = [
  for (final f in const [
    'a à â á ä', 'e é è ê ë', 'i í î ï ì l', 'o ó ô ö ò', 'u ú ù û ü', 'n ñ', 'y ÿ', 'и й', 'е ё', 'α ά', 'ε έ', 'η ή', 'ι ί', 'ο ό', 'υ ύ', 'ω ώ',
    'は ば ぱ', 'ひ び ぴ', 'ふ ぶ ぷ', 'へ べ ぺ', 'ほ ぼ ぽ', 'か が', 'き ぎ', 'く ぐ', 'け げ', 'こ ご', 'さ ざ', 'し じ', 'す ず', 'た だ', 'て で', 'と ど',
    'ハ バ パ', 'ヒ ビ ピ', 'フ ブ プ', 'ヘ ベ ペ', 'ホ ボ ポ', 'カ ガ', 'ク グ', 'タ ダ',
    'ש שׁ שׂ', 'אַ אָ אֵ אֶ אִ אֹ אֻ אְ אֲ אֱ אֳ א', 'ו וּ', 'क कं कँ कः क़ कॉ', 'ड ङ ड़', 'ढ ढ़', 'ज ज़', 'फ फ़', 'ख ख़', 'ग ग़',
  ])
    f.split(' '),
];

bool _in(Bounds? b, P2 p) => b != null && p.x > b.minX - 1 && p.x < b.maxX + 1 && p.y > b.minY - 1 && p.y < b.maxY + 1;

void main() {
  const out = String.fromEnvironment('OUT'), tracks = String.fromEnvironment('TRACKS', defaultValue: 'arab,hebr,cyrl,latn,grek,deva,jpan');
  const seeds = int.fromEnvironment('SEEDS', defaultValue: 4);
  testWidgets('marks off their place', skip: out == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog);
      final text = StringBuffer(), rows = StringBuffer();
      for (final track in tracks.split(',')) {
        final b = WordBench(catalog, track), id = b.info.styles.first.id, profile = StyleProfile.forStyle(id, b.info.gradingKey);
        final items = {for (final i in catalog.itemsForScript(track)) i.glyph: i};
        // Each letter as strokes, and which of them are its marks.
        Future<(List<GradingStroke>, Set<int>)> write(String glyph, GradingFrame f, int seed) async {
          final ref = loadRef(glyph, ScriptInfo.refSetsForGrading(track));
          final model = ref == null
              ? await b.renderer.render(glyph, b.style.copyWith(fontSize: f.unit), f)
              : ReferenceMask.fromStrokes(glyph, [for (final s in ref.strokes) s.median], f, cellSpace: ref.isCellSpace);
          final m = GridMapping(f);
          var ink = ref == null
              ? (await Guide.of(glyph, b.style)).trace(f, seed)
              : [
                  for (final s in ref.strokes)
                    GradingStroke([
                      for (final (i, p) in resample(s.median, 24).indexed)
                        ref.isCellSpace
                            ? GPoint(f.box.left + p.x * f.box.width, f.box.top + p.y * f.box.height, tMicros: i * 8000)
                            : GPoint(f.box.centerX + (p.x - 0.5) * f.unit, f.baselineY + (p.y - 0.88) * f.unit, tMicros: i * 8000),
                    ]),
                ];
          // A hand leans a little and is narrower or wider than the model.
          final r = math.Random(seed * 7 + glyph.hashCode % 1000), lean = (r.nextDouble() - 0.5) * 0.16, wide = 0.92 + 0.16 * r.nextDouble();
          final marks = <int>{
            for (final (i, s) in ink.indexed)
              if (Bounds.of([for (final p in s.points) P2(p.x, p.y)]) case final bb? when math.max(bb.width, bb.height) < 0.34 * f.unit)
                if ((model.apart?.last ?? 0) > 0
                    ? i >= ink.length - model.apart!.last
                    : _in(model.apart?.marks, m.toGrid(bb.centerX, bb.centerY)) || model.dotComponents.any((d) => (centroid(d.points) * model.detailScale).distanceTo(m.toGrid(bb.centerX, bb.centerY)) < 0.11 * f.unit * m.scale)) i,
          };
          ink = [
            for (final s in ink)
              GradingStroke([
                for (final p in s.points)
                  GPoint(f.box.centerX + (p.x - f.box.centerX) * wide + lean * (f.baselineY - p.y), p.y, tMicros: p.tMicros),
              ]),
          ];
          return (ink, marks.length == ink.length ? <int>{} : marks);
        }

        List<GradingStroke> off(List<GradingStroke> ink, Set<int> marks, GradingFrame f, double dx, double dy) => [
          for (final (i, s) in ink.indexed)
            marks.contains(i) ? GradingStroke([for (final p in s.points) GPoint(p.x + dx * f.unit, p.y + dy * f.unit, tMicros: p.tMicros)]) : s,
        ];
        Future<Assessment> grade(List<GradingStroke> ink, GradingFrame f, String asked) => s.grade(
          strokes: ink, frame: f, glyph: asked, style: b.style.copyWith(fontSize: f.unit),
          confusables: confusablesOf(catalog, items[asked]!, null), competitors: competitorsOf(catalog, track, items[asked]!),
          styleKey: id, profile: profile, reference: loadRef(asked, ScriptInfo.refSetsForGrading(track)));

        final tally = <String, List<int>>{}, letters = <String>{};
        void count(String k, bool pass) {
          final n = tally[k] ??= [0, 0];
          n[0]++;
          if (pass) n[1]++;
        }

        const moves = [(0.0, 0.0), (0.0, -0.1), (0.0, 0.1), (0.0, -0.15), (0.0, 0.15), (0.0, -0.2), (0.0, 0.2), (0.0, -0.3), (0.0, 0.3), (-0.1, 0.0), (0.1, 0.0), (-0.2, 0.0), (0.2, 0.0)];
        for (final glyph in items.keys) {
          if (track == 'jpan' ? lastMarks(glyph) == 0 : glyph.runes.length > 3) continue;
          for (var seed = 0; seed < seeds; seed++) {
            final f = b.frameOf(glyph);
            final (ink, marks) = await write(glyph, f, seed);
            if (marks.isEmpty) break;
            letters.add(glyph);
            for (final (dx, dy) in moves) {
              final a = await grade(off(ink, marks, f, dx, dy), f, glyph);
              final d = math.max(dx.abs(), dy.abs());
              count('${dx != 0 ? 'side' : 'up or down'} ${d.toStringAsFixed(2)}', a.legible);
              if (!a.legible) rows.writeln([track, glyph, seed, dx, dy, a.scores.match.toStringAsFixed(2), a.feedbackKeys.join(','), a.confusedWith ?? ''].join('\t'));
            }
            // Another letter written, its marks off as well.
            for (final other in {...confusablesOf(catalog, items[glyph]!, null), ..._sisters.where((f) => f.contains(glyph)).expand((f) => f)}..remove(glyph)) {
              if (!items.containsKey(other) || seed > 0) continue;
              final g = b.frameOf(glyph);
              final (i2, m2) = await write(other, g, seed);
              for (final (dx, dy) in moves) {
                if (m2.isEmpty && (dx != 0 || dy != 0)) continue;
                final a = await grade(off(i2, m2, g, dx, dy), g, glyph);
                count(dx == 0 && dy == 0 ? 'WRONG letter, in place' : 'WRONG letter, off', a.legible);
                if (a.legible) rows.writeln([track, 'WRONG', glyph, other, seed, dx, dy, a.scores.match.toStringAsFixed(2)].join('\t'));
              }
            }
          }
        }
        text.writeln('$track ${letters.length}: ${letters.join(' ')}');
        tally.forEach((k, v) => text.writeln('  ${k.padRight(24)} n=${'${v[0]}'.padLeft(5)}  passes ${(100 * v[1] / v[0]).toStringAsFixed(0)}%'));
      }
      File(out).writeAsStringSync('$text');
      File('$out.tsv').writeAsStringSync('$rows');
      s.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 60)));
}
