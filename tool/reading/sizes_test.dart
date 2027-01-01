/// What size and place cost (`r3-reading` D2, D3): letters and words of every
/// script, scaled and shifted in their box, graded as the app grades them.
///
///     flutter test --no-pub tool/reading/sizes_test.dart \
///       --dart-define=TRACKS=latn-es,arab --dart-define=CASES=size --dart-define=OUT=build/sizes.txt
///
/// Latin letters are those of the 20 held-out writers; the others are
/// simulated hands.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/rivals.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_file.dart';
import 'package:escriba/bench/bench_reader.dart';
import 'package:escriba/app/adapters.dart' show gradingFrame;
import 'package:escriba/grading/grading.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/notebook/pages/common.dart' show FitLine;
import 'package:escriba/notebook/pages/card/card_layout.dart' show arabicReach, slotFrame;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/variant_harness.dart' hide Variant;
import '../../test/grading/variant_harness.dart' as h show Variant;
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';
import '../uji/print_words.dart';

/// Scale about the line, then a move right and down in box heights.
typedef Case = ({String name, double size, double dx, double dy});

const cases = <String, List<Case>>{
  'size': [
    (name: '100%', size: 1, dx: 0, dy: 0),
    (name: '30%', size: .3, dx: 0, dy: 0),
    (name: '40%', size: .4, dx: 0, dy: 0),
    (name: '50%', size: .5, dx: 0, dy: 0),
    (name: '60%', size: .6, dx: 0, dy: 0),
    (name: '80%', size: .8, dx: 0, dy: 0),
    (name: '130%', size: 1.3, dx: 0, dy: 0),
    (name: 'high', size: 1, dx: 0, dy: -.15),
    (name: 'low', size: 1, dx: 0, dy: .15),
    (name: '50% high', size: .5, dx: 0, dy: -.3),
    (name: '50% low', size: .5, dx: 0, dy: .2),
  ],
  'place': [
    (name: 'in box', size: 1, dx: 0, dy: 0),
    (name: 'left', size: 1, dx: -.45, dy: 0),
    (name: 'right', size: 1, dx: .45, dy: 0),
    (name: 'above', size: 1, dx: 0, dy: -.4),
    (name: 'below', size: 1, dx: 0, dy: .4),
    (name: 'small left', size: .5, dx: -.7, dy: 0),
  ],
};

void main() {
  const tracks = String.fromEnvironment('TRACKS'), out = String.fromEnvironment('OUT');
  const set = String.fromEnvironment('CASES', defaultValue: 'size'), count = int.fromEnvironment('COUNT', defaultValue: 14);
  testWidgets('what size and place cost', skip: tracks == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      installScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog();
      final s = await benchServices(catalog);
      final hands = handsOf(heldOut()).entries.toList();
      final text = StringBuffer();
      for (final track in tracks.split(',')) {
        final b = WordBench(catalog, track), info = b.info, latin = info.gradingKey == 'latn';
        final rtl = track == 'arab' || track == 'hebr';
        LessonFrame frameOf(String w) => slotFrame(
          const Size(640, 200),
          square: info.cjk,
          reach: arabicReach(w),
          chars: w.runes.length,
          ems: w.runes.length < 2 ? null : FitLine.widthOf(w, b.style.copyWith(fontSize: 100), rtl ? TextDirection.rtl : TextDirection.ltr) / 100,
          maxSide: 141.7,
        );
        List<GradingStroke>? real(String w, LessonFrame f, int seed) {
          final MapEntry(key: id, value: hand) = hands[seed % hands.length];
          if (!w.runes.every((c) => hand.containsKey(String.fromCharCode(c)))) return null;
          final ink = printWord(w, id, hand, math.Random(seed))?.strokes;
          if (ink == null) return null;
          final k = .536 / 5.2 * f.unit, c = Bounds.of(ink.expand((l) => l))!.centerX;
          var t = 0;
          return [for (final l in ink) GradingStroke([for (final p in l) GPoint(f.centerX + (p.x - c) * k, f.baselineY + p.y * k, tMicros: t += 8000)])];
        }

        final tally = <String, Map<String, List<int>>>{};
        void count_(String kind, String name, String verdict) {
          final v = (tally[kind] ??= {})[name] ??= [0, 0, 0];
          v[const ['right', 'unsure', 'wrong'].indexOf(verdict)]++;
        }

        Future<void> all(String kind, String written, LessonFrame f, List<GradingStroke> ink, List<String> others) async {
          final c = Bounds.of([for (final k in ink) for (final p in k.points) P2(p.x, p.y)])!.centerX;
          for (final x in cases[set]!) {
            final r = BenchRecord(
              asked: written,
              track: track,
              at: DateTime.utc(2027),
              frame: f,
              surface: (640, 200),
              strokes: [
                for (final k in ink)
                  InkStroke(InkPointerKind.pen, samples: [
                    for (final p in k.points)
                      InkSample(
                        x: c + (p.x - c) * x.size + x.dx * f.height,
                        y: f.baselineY + (p.y - f.baselineY) * x.size + x.dy * f.height,
                        tMicros: p.tMicros,
                      ),
                  ]),
              ],
            );
            count_(kind, x.name, answerOf((await readBench(s, r)).a));
            for (final o in others) {
              count_('$kind, wrong', x.name, answerOf((await readBench(s, r, as: o)).a));
            }
          }
        }

        final items = [
          for (final i in catalog.itemsForScript(track))
            if (i.glyph.runes.length == 1 && const {'letter', 'kana', 'character', 'consonant', 'vowel', 'final', 'syllable', 'jamo', 'block', 'kanji'}.contains(i.kind)) i,
        ];
        final step = math.max(1, items.length ~/ count);
        for (var i = 0, n = 0; i < items.length && n < count; i += step) {
          final it = items[i], g = it.glyph, f = frameOf(g), gf = gradingFrame(f);
          final ref = loadRef(g, ScriptInfo.refSetsForGrading(track));
          final model = await b.renderer.render(g, b.style, gf);
          if (model.isEmpty) continue;
          for (var seed = 0; seed < 2; seed++) {
            final v = h.Variant('hand', natural(seed * 7 + i));
            final ink = latin ? real(g, f, seed * 7 + i) : ref != null ? strokesFromRef(ref, gf, v) : strokesFromMask(model, gf, v);
            if (ink == null || ink.isEmpty) continue;
            final r = math.Random(i + seed);
            final alike = confusablesOf(catalog, it, null);
            await all('letters', g, f, ink, [...alike.take(2), for (var q = 0; q < 2; q++) items[r.nextInt(items.length)].glyph].where((o) => o != g).toList());
          }
          n++;
        }
        final words = b.words, every = math.max(1, words.length ~/ count);
        for (var i = 0, n = 0; i < words.length && n < count; i += every) {
          final w = words[i];
          if (w.runes.length < 2 || w.contains(' ')) continue;
          n++;
          for (var seed = 0; seed < 2; seed++) {
            final f = frameOf(w);
            final ink = latin ? real(w, f, seed * 7 + i) : await b.write(w, seed);
            if (ink == null) continue;
            final r = math.Random(i + seed), cs = [for (final c in w.runes) String.fromCharCode(c)], others = <String>[];
            for (var q = 0; q < 2; q++) {
              final l = [...cs], at = r.nextInt(cs.length);
              q == 0 && cs.length > 2 ? l.removeAt(at) : l[at] = b.letters[r.nextInt(b.letters.length)];
              if (l.join() != w) others.add(l.join());
            }
            await all('words', w, f, ink, others);
          }
        }
        for (final MapEntry(key: kind, value: by) in tally.entries) {
          text.writeln('${track.padRight(8)} ${kind.padRight(14)} n=${by.values.first.reduce((a, b) => a + b).toString().padRight(4)} '
              '${[for (final e in by.entries) '${e.key} ${(100 * e.value[0] / e.value.reduce((a, b) => a + b)).round()}${kind.endsWith('wrong') ? '' : '/${(100 * e.value[1] / e.value.reduce((a, b) => a + b)).round()}'}'].join('  ')}');
        }
      }
      out == '' ? debugPrint('$text') : File(out).writeAsStringSync('$text');
    });
  }, timeout: const Timeout(Duration(minutes: 40)));
}
