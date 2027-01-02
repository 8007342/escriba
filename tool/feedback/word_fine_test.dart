// How finely words are written by the harness's hands (`r4-feedback` D12):
//   flutter test --no-pub tool/feedback/word_fine_test.dart
// For each script the middle, the best tenth and the best of match, form and
// weakest quality of right words, and how many would be good or a woah.
// ignore_for_file: avoid_print
import 'dart:math' as math;

import 'package:escriba/app/hint_sequence.dart' show HintStep;
import 'package:escriba/app/rewards.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/learning/learning.dart' show MasteryState;
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import '../../test/grading/word_harness.dart' show WordBench;
import 'hands.dart';

void main() {
  testWidgets('fine words', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      for (final script in ['arab', 'hebr', 'cyrl', 'grek', 'deva', 'hang', 'hans', 'latn-es']) {
        final bench = WordBench(catalog, script), joined = script == 'arab' || script == 'deva';
        final style = StyleProfile.defaultFor(ScriptInfo.of(script).gradingKey);
        final m = <double>[], b = <double>[], w = <double>[];
        final each = <String, List<double>>{};
        final levels = [0, 0];
        var all = 0, none = 0;
        for (var n = 0; n < 60; n++) {
          final r = math.Random(8191 + n), word = bench.words[r.nextInt(bench.words.length)];
          final chars = [for (final c in word.runes) String.fromCharCode(c)];
          if (chars.length < 2 || chars.length > 9) continue;
          final ink = strokesOf(pointsOf(await letters(bench, chars, 700 + n, joined)));
          final a = await bench.grade(ink, word, word);
          if (!a.legible) continue;
          all++;
          final q = wordQuality(a, ink, style, letters: chars.length);
          if (q == null) {
            none++;
            continue;
          }
          final f = [for (final k in const ['size', 'aspect', 'baseline']) ?q.scores[k]];
          final low = f.reduce(math.min), mean = f.reduce((x, y) => x + y) / f.length;
          for (final (i, level) in const [RewardLevel.good, RewardLevel.woah].indexed) {
            if (levelOf(AttemptFacts(assessment: a, script: script, itemKey: '', text: word, isWord: true, square: false, strokes: ink.length, firstTry: true, reached: HintStep.blank, recall: true, state: MasteryState.learning, wordQuality: q)) == level) levels[i]++;
          }
          q.scores.forEach((k, v) => (each[k] ??= []).add(v));
          m.add(a.scores.match > 0 ? a.scores.match : a.scores.shape);
          b.add(mean);
          w.add(low);
        }
        String at(List<double> l) {
          if (l.isEmpty) return '-';
          l.sort();
          return [0.1, 0.5, 0.9, 1.0].map((p) => l[((l.length - 1) * p).round()].toStringAsFixed(2)).join(' ');
        }
        print('${script.padRight(8)} $all right, $none not measured; match ${at(m)}; mean of the form ${at(b)}; weakest ${at(w)}; good ${levels[0]}, woah ${levels[1]}');
        print('         ${[for (final e in each.entries) '${e.key} ${at(e.value)}'].join('; ')}');
      }
    });
  }, timeout: const Timeout(Duration(minutes: 9)));
}
