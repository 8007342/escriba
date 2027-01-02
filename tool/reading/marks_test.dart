/// How well Arabic dots are read, by letter, place and way of writing them
/// (`r4-marks`): the cards' verdict, and with the second look of Scribbles.
///
///     flutter test --no-pub tool/reading/marks_test.dart --dart-define=OUT=build/marks.txt \
///       --dart-define=SEEDS=3 --dart-define=PART=letters,words,wrong
///
/// Beside OUT it leaves OUT.tsv, every answer.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/rivals.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart' show benchServices;
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/mark_hands.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';

void main() {
  const out = String.fromEnvironment('OUT'), seeds = int.fromEnvironment('SEEDS', defaultValue: 3), from = int.fromEnvironment('FROM');
  const part = String.fromEnvironment('PART', defaultValue: 'letters,words,wrong');
  testWidgets('Arabic dots', skip: out == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog), b = WordBench(catalog, 'arab');
      final items = {for (final i in catalog.itemsForScript('arab')) i.glyph: i};
      final id = b.info.styles.first.id, profile = StyleProfile.forStyle(id, 'arab');
      final tally = <String, List<int>>{}, rows = StringBuffer();
      Future<void> ask(List<String> keys, String note, String asked, GradingFrame f, List<GradingStroke> ink) async {
        final style = b.style.copyWith(fontSize: f.unit);
        Assessment a;
        CompletionEstimate e;
        final look = Look(limit: const Duration(seconds: 30));
        if (items[asked] case final it?) {
          final alike = confusablesOf(catalog, it, null), others = competitorsOf(catalog, 'arab', it);
          a = await s.grade(strokes: ink, frame: f, glyph: asked, style: style, confusables: alike, competitors: others, styleKey: id, profile: profile);
          e = await s.estimate(strokes: ink, frame: f, glyph: asked, style: style, confusables: alike, styleKey: id, script: 'arab');
          if (!a.legible) a = await s.read(a, look: look, strokes: ink, frame: f, glyph: asked, style: style, confusables: alike, competitors: others, styleKey: id, profile: profile);
        } else {
          a = await s.gradeWord(strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: 'arab', track: 'arab');
          e = await s.estimateWord(strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: 'arab', track: 'arab');
          if (!a.legible) a = await s.readWord(a, look: look, strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: 'arab', track: 'arab');
        }
        for (final k in keys) {
          final n = tally[k] ??= [0, 0, 0, 0];
          n[0]++;
          if (a.legible) n[1]++;
          if ((a.legible || a.readable)) n[2]++;
          if (e.completeness == Completeness.incomplete) n[3]++;
        }
        final d = a.detail.dots;
        rows.writeln([keys.first, note, asked, a.legible ? 1 : 0, (a.legible || a.readable) ? 1 : 0, e.completeness.name, e.missing.join('+'), a.scores.match.toStringAsFixed(2), a.feedbackKeys.join(','), a.confusedWith ?? '', d == null ? '' : '${d.fault.name} ${d.have}/${d.want}'].join('\t'));
      }

      final words = [for (final w in b.words) if (w.runes.length > 1 && !w.contains(' ') && !items.containsKey(w)) if (ArabicInk.of(w) case final i? when i.groups.isNotEmpty) i];
      final letters = [for (final g in items.keys) if (ArabicInk.of(g) case final i? when i.groups.isNotEmpty) i];
      for (final i in words) {
        final r = await b.renderer.renderWord(i.text, b.style);
        rows.writeln(['model', i.text, r.dotsPlaced ? 'placed' : 'UNPLACED', r.dots.map((d) => '${d.count}${d.above ? 'a' : 'b'}').join(' ')].join('\t'));
      }
      String form(String w, int i) => 'اأإآدذرزوؤىةء'.contains(i == 0 ? 'ا' : w[i - 1]) ? 'after a gap' : 'joined';
      for (var seed = from; seed < from + seeds; seed++) {
        for (final hand in DotHand.values) {
          if (part.contains('letters')) {
            for (final i in letters) {
              final f = b.frameOf(i.text);
              await ask(['letter ${i.text}', 'letters by hand ${hand.name}', 'letters'], hand.name, i.text, f, i.write(f, seed, hand));
              if (i.text == 'ة') await ask(['letter ة as ö', 'letter ة as ö ${hand.name}'], hand.name, 'ة', f, i.write(f, seed, hand, body: [ring()], groups: [(dots: const [P2(0.06, -0.48), P2(-0.06, -0.48)], above: true)]));
            }
          }
          if (part.contains('words')) {
            for (final (k, i) in words.indexed) {
              // Every word with few dots, and every hand, over the seeds.
              if (words.length > 90 && (k + hand.index) % 3 != seed % 3) continue;
              final f = b.frameOf(i.text), t = i.text;
              await ask([
                'word of ${i.groups.length > 3 ? '4 or more' : i.groups.length} dotted',
                'words by hand ${hand.name}',
                if (t.length <= 4) 'short words',
                for (var c = 0; c < t.length; c++) if ('تيقة'.contains(t[c])) 'word with ${t[c]} ${c == t.length - 1 ? 'last, ' : c == 0 ? 'first, ' : 'inside, '}${form(t, c)}',
                'words',
              ], hand.name, t, f, i.write(f, seed, hand));
              if (t.endsWith('ة') && form(t, t.length - 1) == 'after a gap' && !t.contains(RegExp('[طظكل]'))) {
                await ask(['word with a round ة'], hand.name, t, f, i.write(f, seed, hand, body: [...i.body.take(i.body.length - 1), ring(i.body.last)]));
              }
            }
          }
          if (part.contains('wrong') && hand != DotHand.shortDash) {
            for (final family in dotFamilies) {
              for (final w in family.split('')) {
                for (final asked in family.split('')) {
                  final i = ArabicInk.of(w);
                  if (w == asked || i == null || !items.containsKey(asked)) continue;
                  await ask(['WRONG asked $asked, written $w', 'WRONG letter for its sister'], hand.name, asked, b.frameOf(asked), i.write(b.frameOf(asked), seed, hand));
                }
              }
            }
          }
          if (part.contains('wrong') && const {DotHand.touch, DotHand.tap, DotHand.ticks, DotHand.blobs, DotHand.large}.contains(hand)) {
            for (final (k, i) in [...letters, ...words].indexed) {
              final single = k < letters.length;
              if (!single && (k + hand.index) % 5 != seed % 5) continue;
              final f = b.frameOf(i.text), r = math.Random(seed * 1000 + k), at = r.nextInt(i.groups.length), g = i.groups[at];
              final c = centroid(g.dots);
              List<DotGroup> as(int n, {bool flip = false}) => [
                for (final (j, o) in i.groups.indexed)
                  if (j != at) o
                  else if (n > 0) (dots: [for (var q = 0; q < n; q++) P2(c.x, flip ? (g.above ? 0.2 : -0.5) : c.y)], above: flip ? !g.above : g.above),
              ];
              final n = g.dots.length, kind = single ? 'letter' : 'word';
              for (final m in {0, 1, 2, 3}..remove(n)) {
                await ask(['WRONG $kind $n written $m', 'WRONG $kind'], hand.name, i.text, f, i.write(f, seed, hand, groups: as(m)));
              }
              if (!'جخةقف'.contains([for (final x in i.text.split('')) if (kArabicDots.containsKey(x)) x][at])) {
                await ask(['WRONG $kind other side', 'WRONG $kind'], hand.name, i.text, f, i.write(f, seed, hand, groups: as(n, flip: true)));
              }
            }
          }
        }
      }
      final text = StringBuffer('${words.length} words, ${letters.length} letters\n${'what'.padRight(44)}    n  card  scribbles  held as unfinished\n');
      for (final MapEntry(:key, value: [n, strict, read, held]) in tally.entries.toList()..sort((a, b) => a.key.compareTo(b.key))) {
        String pc(int k) => '${(100 * k / n).toStringAsFixed(0)}%'.padLeft(6);
        text.writeln('${key.padRight(44)} ${'$n'.padLeft(4)}${pc(strict)}${pc(read)}${pc(held)}');
      }
      File(out).writeAsStringSync('$text');
      File('$out.tsv').writeAsStringSync('$rows');
      s.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 60)));
}
