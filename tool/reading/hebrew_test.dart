/// How much right Hebrew is read and how much with one wrong letter
/// (`r4-hebrew`): words as on their cards and in Scribbles, and single letters.
///
///     flutter test --no-pub tool/reading/hebrew_test.dart --dart-define=OUT=build/hebrew.txt \
///       --dart-define=WORDS=150 --dart-define=SEED=0
///
/// Two hands: the app's own strokes with a hand's unevenness, and one that
/// writes its own letters (`hebrew_hands.dart`). Beside OUT it leaves OUT.tsv,
/// every answer.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/rivals.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart' show benchServices;
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/hebrew_hands.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';
import 'ugly.dart';

void main() {
  const out = String.fromEnvironment('OUT'), count = int.fromEnvironment('WORDS', defaultValue: 150), seed = int.fromEnvironment('SEED');
  testWidgets('Hebrew', skip: out == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog), b = WordBench(catalog, 'hebr');
      final items = {for (final i in catalog.itemsForScript('hebr')) i.glyph: i}, id = b.info.styles.first.id, profile = StyleProfile.forStyle(id, 'hebr');
      final tally = <String, List<int>>{}, rows = StringBuffer(), times = <int>[], looks = <int>[];

      Future<void> ask(String kind, String hand, double amount, String slip, String asked, String written, int i) async {
        final f = b.frameOf(asked), r = math.Random(i * 31 + amount.round());
        final List<GradingStroke> tidy;
        if (hand == 'app') {
          tidy = await b.write(written, i);
        } else {
          tidy = hebrewWord(written, f, i, wild: amount == 0 ? 0.35 : 0.6);
        }
        final ink = ugly(tidy, f.unit, amount, r, rtl: true);
        final style = b.style.copyWith(fontSize: f.unit), look = Look(limit: const Duration(seconds: 30)), watch = Stopwatch()..start();
        Assessment a;
        CompletionEstimate e;
        if (kind == 'word') {
          a = await s.gradeWord(strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: 'hebr', track: 'hebr');
          times.add(watch.elapsedMilliseconds);
          e = await s.estimateWord(strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: 'hebr', track: 'hebr');
          if (!a.legible) a = await s.readWord(a, look: look, strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: 'hebr', track: 'hebr');
        } else {
          final it = items[asked]!, alike = confusablesOf(catalog, it, null), others = competitorsOf(catalog, 'hebr', it);
          a = await s.grade(strokes: ink, frame: f, glyph: asked, style: style, confusables: alike, competitors: others, styleKey: id, profile: profile);
          e = await s.estimate(strokes: ink, frame: f, glyph: asked, style: style, confusables: alike, styleKey: id, script: 'hebr');
          if (!a.legible) a = await s.read(a, look: look, strokes: ink, frame: f, glyph: asked, style: style, confusables: alike, competitors: others, styleKey: id, profile: profile);
        }
        // The app asks the other hand too.
        final cursive = b.info.secondHand!.styleFor('hebr');
        final there = !a.legible && kind == 'word' && (await s.gradeWord(strokes: ink, frame: f, word: asked, style: style.copyWith(fontFamily: cursive.fontFamily), styleKey: cursive.id, script: 'hebr', track: 'hebr')).legible;
        if (kind == 'word' && !a.legible) looks.add(look.spent.inMilliseconds);
        final plain = a.legible, read = plain || a.readable, neat = amount == 0 ? 'tidy' : 'careless';
        for (final k in ['$kind ${slip == '' ? 'right' : 'SLIP'} $hand $neat', if (slip != '') ' $slip $neat']) {
          final n = tally[k] ??= [0, 0, 0, 0, 0];
          n[0]++;
          if (plain) n[1]++;
          if (read) n[2]++;
          if (there) n[4]++;
          if (e.completeness == Completeness.incomplete) n[3]++;
        }
        rows.writeln([kind, hand, neat, slip, asked, written, plain ? 1 : 0, read ? 1 : 0, e.completeness.name, a.scores.match.toStringAsFixed(3), a.confusedWith ?? '', a.feedbackKeys.join(','), a.measures, if (const bool.fromEnvironment('INK')) [for (final l in ink) [for (final p in l.points) '${p.x.toStringAsFixed(1)},${p.y.toStringAsFixed(1)}'].join(' ')].join('/')].join('\t'));
      }

      Future<void> both(String kind, String asked, int i) async {
        final r = math.Random(i * 7 + 3), slips = hebrewSlips(asked);
        for (final amount in const [0.0, 1.0]) {
          for (final hand in const ['app', 'own']) {
            await ask(kind, hand, amount, '', asked, asked, i);
            if (slips.isEmpty) continue;
            final (written, pair) = slips[r.nextInt(slips.length)];
            await ask(kind, hand, amount, pair, asked, written, i);
          }
        }
      }

      final words = [...b.words]..shuffle(math.Random(seed + 1));
      for (final (i, w) in words.where((w) => w.runes.every((c) => c >= 0x5D0 && c <= 0x5EA) && w.runes.length > 1).take(count).indexed) {
        await both('word', w, i + seed * 1000);
      }
      for (final (i, g) in items.keys.where((g) => g.runes.length == 1 && g.runes.single >= 0x5D0 && g.runes.single <= 0x5EA).indexed) {
        for (var k = 0; k < (count / 15).ceil(); k++) {
          await both('letter', g, i * 10 + k + seed * 1000);
        }
      }
      String at(List<int> l, double q) => l.isEmpty ? '-' : '${(l..sort())[((l.length - 1) * q).round()]}';
      final text = StringBuffer('${'what'.padRight(34)}     n  card  scribbles  held as unfinished  only in cursive\n');
      for (final k in tally.keys.toList()..sort()) {
        final n = tally[k]!;
        String p(int i) => '${(100 * n[i] / n[0]).toStringAsFixed(1)}%'.padLeft(7);
        text.writeln('${k.padRight(34)} ${'${n[0]}'.padLeft(5)} ${p(1)} ${p(2)} ${p(3)} ${p(4)}');
      }
      text.writeln('ms for a word: card half ${at(times, .5)}, 95% ${at(times, .95)}; second look half ${at(looks, .5)}, 95% ${at(looks, .95)}');
      File(out).writeAsStringSync('$text');
      File('$out.tsv').writeAsStringSync('$rows');
    });
  }, timeout: const Timeout(Duration(minutes: 90)));
}
