/// What every further accepted word costs (`r4-open-answers` D5): the time
/// until the verdict, and how often a wrong word is taken for one of them.
///
///     flutter test --no-pub tool/scribbles/also/candidates_test.dart --dart-define=TRACKS=latn-en,arab \
///       --dart-define=COUNT=40 --dart-define=OUT=build/candidates.txt
///
/// Each answer is written once, tidy or careless, and asked of a seeded word
/// and eight more of about its length, as the page would: first the plain
/// verdict, then whether it can be read at all. Latin letters are those of
/// writers no limit was made from, the others simulated hands.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/scribbles/answer_judge.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../test/grading/real_ink.dart';
import '../../../test/grading/word_harness.dart';
import '../../../test/helpers.dart';
import '../../reading/ugly.dart';
import '../../uji/print_words.dart';

const most = 8, steps = [0, 1, 2, 3, 5, 8];

void main() {
  const tracks = String.fromEnvironment('TRACKS'), out = String.fromEnvironment('OUT', defaultValue: 'build/candidates.txt');
  const count = int.fromEnvironment('COUNT', defaultValue: 40);
  testWidgets('what every further word costs', skip: tracks == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog);
      final all = handsOf(heldOut()).entries.toList(), hands = all.skip(all.length ~/ 2).toList();
      final text = StringBuffer();
      for (final track in tracks.split(',')) {
        final b = WordBench(catalog, track), info = b.info, latin = info.gradingKey == 'latn', rtl = track == 'arab' || track == 'hebr';
        final words = {for (final w in b.words) if (w.runes.length > 1 && !w.contains(' ')) w.toLowerCase()}.toList();
        final letters = [for (final l in b.letters) if (l.runes.length == 1) l];
        // By kind of answer: for each step, [taken plainly, taken at all];
        // and the milliseconds of the plain verdicts and of all.
        final taken = <String, List<List<int>>>{}, n = <String, int>{};
        final plainly = [for (final _ in steps) <int>[]], wholly = [for (final _ in steps) <int>[]];
        final r = math.Random(11);

        /// Whether [ink] passes for each of [asked], and how long that took.
        Future<List<(bool, bool, int, int)>> ask(List<GradingStroke> ink, GradingFrame f, List<String> asked) async => [
          for (final w in asked)
            await () async {
              final style = b.style.copyWith(fontSize: f.unit), id = info.styles.first.id, t = Stopwatch()..start();
              final a = await s.gradeWord(strokes: ink, frame: f, word: w, style: style, styleKey: id, script: info.gradingKey, track: track);
              final first = t.elapsedMicroseconds;
              final c = a.legible
                  ? a
                  : await s.readWord(a, look: Look(limit: const Duration(seconds: 1)), strokes: ink, frame: f, word: w, style: style, styleKey: id, script: info.gradingKey, track: track);
              return (a.legible, c.readable, first, t.elapsedMicroseconds);
            }(),
        ];
        Future<List<GradingStroke>?> write(String w, GradingFrame f, int i, double amount) async {
          List<GradingStroke>? tidy;
          if (latin) {
            final h = hands[i % hands.length];
            final p = printWord(w, h.key, h.value, math.Random(i));
            if (p == null) return null;
            final box = Bounds.of(p.strokes.expand((l) => l))!, k = 0.536 / 5.2 * f.unit;
            var t = 0;
            tidy = [for (final l in p.strokes) GradingStroke([for (final q in l) GPoint(f.box.centerX + (q.x - box.centerX) * k, f.baselineY + q.y * k, tMicros: t += 8000)])];
          } else {
            tidy = await b.write(w, i);
          }
          return ugly(tidy, f.unit, amount, r, rtl: rtl);
        }

        for (var i = 0; i < count; i++) {
          for (final amount in const [0.0, 1.0]) {
            final w = words[(i * 37 + 5) % words.length], len = w.runes.length;
            // As the lists are built: about as long, and told apart.
            final near = [for (final o in words) if ((o.runes.length - len).abs() <= 1 + len * 0.25 && AnswerJudge.apart(o, w) >= 2) o]..shuffle(r);
            if (near.length < most + 1) continue;
            final asked = near.take(most + 1).toList(), f = b.frameOf(w);
            String slip(String of) {
              final cs = [for (final c in of.runes) String.fromCharCode(c)], at = r.nextInt(cs.length);
              final alike = LookalikeIndex(catalog).of(info.gradingKey, cs[at]);
              return ([...cs]..[at] = alike.isNotEmpty ? alike[r.nextInt(alike.length)] : letters[r.nextInt(letters.length)]).join();
            }

            final answers = {
              'another word': (w, asked),
              'one letter off an alternate': (slip(asked[1]), asked),
              'the last alternate itself': (w, [...asked.take(most), w]),
            };
            for (final MapEntry(key: kind, value: (written, list)) in answers.entries) {
              if (list.contains(written) && !kind.startsWith('the')) continue;
              final ink = await write(written, f, i * 2 + amount.round(), amount);
              if (ink == null) continue;
              final got = await ask(ink, f, list);
              final key = '$kind, ${amount == 0 ? 'tidy' : 'careless'}';
              n[key] = (n[key] ?? 0) + 1;
              final row = taken[key] ??= [for (final _ in steps) [0, 0]];
              for (final (j, k) in steps.indexed) {
                final part = got.take(k + 1);
                if (part.any((g) => g.$1)) row[j][0]++;
                if (part.any((g) => g.$2)) row[j][1]++;
                if (kind == 'another word') {
                  plainly[j].add(part.fold(0, (a, g) => a + g.$3) ~/ 1000);
                  wholly[j].add(part.fold(0, (a, g) => a + g.$4) ~/ 1000);
                }
              }
            }
          }
        }
        text.writeln('$track   further words:${steps.map((k) => '$k'.padLeft(12)).join()}');
        for (final MapEntry(key: k, value: v) in taken.entries) {
          String pc(int x) => (100 * x / n[k]!).toStringAsFixed(1);
          text.writeln('${'$k (${n[k]})'.padRight(42)}${v.map((x) => '${pc(x[0])}/${pc(x[1])}'.padLeft(12)).join()}');
        }
        String ms(List<int> l, double q) => '${(l..sort())[(l.length * q).floor().clamp(0, l.length - 1)]}';
        for (final (name, l) in [('ms, plain verdicts, median/95%', plainly), ('ms, all may be read, median/95%', wholly)]) {
          text.writeln('${name.padRight(42)}${l.map((x) => '${ms(x, .5)}/${ms(x, .95)}'.padLeft(12)).join()}');
        }
      }
      File(out).writeAsStringSync('$text');
      // ignore: avoid_print
      print(text);
    });
  }, timeout: const Timeout(Duration(minutes: 60)));
}
