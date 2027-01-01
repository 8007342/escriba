/// How much ugly writing is read, and how much that is wrong (`r3-reading`
/// D3): letters and words of a script as Scribbles ask them.
///
///     flutter test --no-pub tool/reading/reads_test.dart --dart-define=TRACKS=latn-es,arab \
///       --dart-define=SEED=0 --dart-define=COUNT=20 --dart-define=OUT=build/reads.txt
///
/// Beside OUT it leaves `OUT.tsv`, every answer with what it was read by, and
/// `OUT.svg`, some of the ink. Latin letters are those of the held-out
/// writers, the others simulated hands. SEED 0 was for
/// choosing the limits, with half of the writers; any other seed takes the
/// other half.
library;

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/rivals.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/variant_harness.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';
import '../uji/print_words.dart';
import 'ugly.dart';

void main() {
  const tracks = String.fromEnvironment('TRACKS'), out = String.fromEnvironment('OUT', defaultValue: 'build/reads.txt');
  const seed0 = int.fromEnvironment('SEED'), count = int.fromEnvironment('COUNT', defaultValue: 20);
  testWidgets('what can be read', skip: tracks == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog);
      final all = handsOf(heldOut()).entries.toList(), half = all.length ~/ 2;
      final hands = seed0 == 0 ? all.take(half).toList() : all.skip(half).toList();
      final times = <String, List<int>>{}, pieces = <String, int>{}, over = <String, int>{};
      final text = StringBuffer(), rows = StringBuffer(), drawn = <(String, List<GradingStroke>)>[];
      for (final track in tracks.split(',')) {
        final b = WordBench(catalog, track), info = b.info, latin = info.gradingKey == 'latn', rtl = track == 'arab' || track == 'hebr';
        final items = [
          for (final i in catalog.itemsForScript(track))
            if (i.glyph.runes.length == 1 && const {'letter', 'kana', 'character', 'consonant', 'vowel', 'final', 'syllable', 'jamo', 'block', 'kanji'}.contains(i.kind)) i,
        ];
        final tally = <String, List<int>>{};
        Future<void> ask(String kind, String slip, double amount, String asked, GradingFrame f, List<GradingStroke> ink) async {
          final style = b.style.copyWith(fontSize: f.unit);
          Assessment a;
          // How long the thread is not given back, as the page would feel it.
          final beat = Stopwatch()..start();
          var held = 0;
          final pulse = Timer.periodic(const Duration(milliseconds: 1), (_) {
            held = math.max(held, beat.elapsedMilliseconds);
            beat.reset();
          });
          late Look look;
          if (kind == 'word') {
            a = await s.gradeWord(strokes: ink, frame: f, word: asked, style: style, styleKey: info.styles.first.id, script: info.gradingKey, track: track);
            await Future<void>.delayed(Duration.zero);
            held = 0;
            beat.reset();
            look = Look(limit: const Duration(milliseconds: int.fromEnvironment('LIMIT', defaultValue: 1000)));
            a = await s.readWord(a, look: look, strokes: ink, frame: f, word: asked, style: style, styleKey: info.styles.first.id, script: info.gradingKey, track: track);
          } else {
            final it = items.firstWhere((i) => i.glyph == asked);
            a = await s.grade(
              strokes: ink,
              frame: f,
              glyph: asked,
              style: style,
              confusables: confusablesOf(catalog, it, null),
              competitors: competitorsOf(catalog, track, it),
              styleKey: info.styles.first.id,
              profile: StyleProfile.forStyle(info.styles.first.id, info.gradingKey),
              reference: loadRef(asked, ScriptInfo.refSetsForGrading(track)),
            );
            await Future<void>.delayed(Duration.zero);
            held = 0;
            beat.reset();
            look = Look(limit: const Duration(milliseconds: int.fromEnvironment('LIMIT', defaultValue: 1000)));
            a = await s.read(
              a,
              look: look,
              strokes: ink,
              frame: f,
              glyph: asked,
              style: style,
              confusables: confusablesOf(catalog, it, null),
              competitors: competitorsOf(catalog, track, it),
              styleKey: info.styles.first.id,
              profile: StyleProfile.forStyle(info.styles.first.id, info.gradingKey),
              reference: loadRef(asked, ScriptInfo.refSetsForGrading(track)),
            );
          }
          final ms = look.spent.inMilliseconds;
          held = math.max(held, beat.elapsedMilliseconds);
          pulse.cancel();
          if (!a.legible) (times['$track $kind'] ??= []).add(ms);
          pieces['$track $kind'] = math.max(pieces['$track $kind'] ?? 0, held);
          if (a.measures.containsKey('read.over')) over['$track $kind'] = (over['$track $kind'] ?? 0) + 1;
          final n = tally['$kind\t$slip\t${slip == 'right' ? amount : 'all'}'] ??= [0, 0, 0];
          n[0]++;
          if (a.legible) n[1]++;
          if (a.readable) n[2]++;
          rows.writeln([track, kind, slip, amount, asked, a.legible ? 1 : 0, a.readable ? 1 : 0, 'ms=$ms', 'piece=$held', for (final e in a.measures.entries) if (e.key.startsWith('read')) '${e.key}=${e.value is double ? (e.value as double).toStringAsFixed(3) : e.value}'].join('\t'));
        }

        List<GradingStroke>? real(String w, GradingFrame f, int seed) {
          final MapEntry(key: id, value: hand) = hands[seed % hands.length];
          if (!w.runes.every((c) => hand.containsKey(String.fromCharCode(c)))) return null;
          final ink = printWord(w, id, hand, math.Random(seed))?.strokes;
          if (ink == null) return null;
          final k = .536 / 5.2 * f.unit, c = Bounds.of(ink.expand((l) => l))!.centerX;
          var t = 0;
          return [for (final l in ink) GradingStroke([for (final p in l) GPoint(f.box.centerX + (p.x - c) * k, f.baselineY + p.y * k, tMicros: t += 8000)])];
        }

        const amounts = [0.0, 0.6, 1.0, 1.4];
        for (var n = 0; n < count; n++) {
          final i = (seed0 * 7 + n * math.max<int>(1, items.length ~/ count)) % items.length, it = items[i], g = it.glyph;
          final f = b.frameOf(g), r = math.Random(seed0 * 1000 + n);
          final model = await b.renderer.render(g, b.style, f);
          if (model.isEmpty) continue;
          for (final (k, amount) in amounts.indexed) {
            final ref = loadRef(g, ScriptInfo.refSetsForGrading(track)), v = Variant('hand', natural(seed0 * 100 + n * 4 + k));
            final tidy = latin ? real(g, f, seed0 * 31 + n * 4 + k) : ref != null ? strokesFromRef(ref, f, v) : strokesFromMask(model, f, v);
            if (tidy == null || tidy.isEmpty) continue;
            final ink = ugly(tidy, f.unit * .8, amount, r, rtl: rtl);
            if (n < 5) drawn.add(('$track $g $amount', ink));
            await ask('letter', 'right', amount, g, f, ink);
            final alike = confusablesOf(catalog, it, null).where((o) => items.any((i) => i.glyph == o)).toList();
            if (alike.isNotEmpty) await ask('letter', 'alike', amount, alike[r.nextInt(alike.length)], f, ink);
            final o = items[r.nextInt(items.length)].glyph;
            if (o != g && o.toLowerCase() != g.toLowerCase()) await ask('letter', 'another', amount, o, f, ink);
            await ask('letter', 'unfinished', amount, g, f, cutShort(ink, .4));
            if (k == 0) await ask('letter', 'scrawl', amount, g, f, scrawl(ink, r));
          }
        }
        final words = [for (final w in b.words) if (w.runes.length > 1 && !w.contains(' ')) w];
        for (var n = 0; n < count; n++) {
          final w = words[(seed0 * 7 + n * math.max<int>(1, words.length ~/ count)) % words.length];
          final f = b.frameOf(w), r = math.Random(seed0 * 1000 + n + 500);
          for (final (k, amount) in amounts.indexed) {
            final tidy = latin ? real(w, f, seed0 * 31 + n * 4 + k) : await b.write(w, seed0 * 100 + n * 4 + k);
            if (tidy == null) continue;
            final ink = ugly(tidy, f.unit, amount, r, rtl: rtl);
            if (n < 5) drawn.add(('$track $w $amount', ink));
            await ask('word', 'right', amount, w, f, ink);
            final cs = [for (final c in w.runes) String.fromCharCode(c)];
            final letters = [for (final l in b.letters) if (l.runes.length == 1) l], at = r.nextInt(cs.length);
            final alike = LookalikeIndex(catalog).of(info.gradingKey, cs[at]);
            final wrong = {
              if (alike.isNotEmpty) 'alike': ([...cs]..[at] = alike[r.nextInt(alike.length)]).join(),
              'another': ([...cs]..[at] = letters[r.nextInt(letters.length)]).join(),
              'letter missing': ([...cs]..insert(r.nextInt(cs.length + 1), letters[r.nextInt(letters.length)])).join(),
              if (cs.length > 2) 'letter too many': ([...cs]..removeAt(at)).join(),
            };
            for (final MapEntry(key: slip, value: o) in wrong.entries) {
              if (o != w) await ask('word', slip, amount, o, f, ink);
            }
            await ask('word', 'unfinished', amount, w, f, cutShort(ink, .25));
            if (k == 0) await ask('word', 'scrawl', amount, w, f, scrawl(ink, r));
          }
        }
        for (final e in (tally.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))) {
          final [n, strict, read] = e.value;
          String pc(int k) => '${(100 * k / n).toStringAsFixed(0)}%'.padLeft(5);
          text.writeln('${track.padRight(8)} ${e.key.split('\t').map((c) => c.padRight(16)).join()} n=${'$n'.padRight(4)} strict ${pc(strict)}  read ${pc(read)}');
        }
      }
      for (final MapEntry(key: k, value: v) in times.entries) {
        v.sort();
        text.writeln('second look, $k: median ${v[v.length ~/ 2]} ms, 95% ${v[v.length * 95 ~/ 100]}, longest ${v.last}, longest piece ${pieces[k]}, given up ${over[k] ?? 0} of ${v.length}');
      }
      File(out).writeAsStringSync('$text');
      File('$out.tsv').writeAsStringSync('$rows');
      final svg = StringBuffer('<svg xmlns="http://www.w3.org/2000/svg" width="1400" height="${(drawn.length / 4).ceil() * 130}"><rect width="100%" height="100%" fill="white"/>');
      for (final (i, (name, ink)) in drawn.indexed) {
        final c = Bounds.of([for (final k in ink) for (final p in k.points) P2(p.x, p.y)])!, z = math.min(330 / c.width, 95 / math.max(1, c.height));
        svg.write('<g transform="translate(${i % 4 * 350 + 5},${i ~/ 4 * 130 + 20})"><text font-size="10">$name</text>');
        for (final k in ink) {
          svg.write('<polyline fill="none" stroke="black" stroke-width="1.6" points="${[for (final p in k.points) '${((p.x - c.minX) * z).toStringAsFixed(1)},${((p.y - c.minY) * z + 5).toStringAsFixed(1)}'].join(' ')}"/>');
        }
        svg.write('</g>');
      }
      File('$out.svg').writeAsStringSync('$svg</svg>');
    });
  }, timeout: const Timeout(Duration(minutes: 60)));
}
