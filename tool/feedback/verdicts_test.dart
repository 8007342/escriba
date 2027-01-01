// Every verdict of the harnesses, one a line, to compare the grader before and
// after a change that must not touch the verdict:
//   flutter test --no-pub tool/feedback/verdicts_test.dart --dart-define=OUT=/path/before.txt
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/variant_harness.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';

void main() {
  const out = String.fromEnvironment('OUT');
  final lines = <String>[];
  void say(String what, Assessment a) => lines.add('$what ${a.legible} ${a.scores.match.toStringAsFixed(6)} '
      '${a.judge ?? '-'} ${a.confusedWith ?? '-'} ${a.feedbackKeys.join(',')} ${a.letters ?? '-'} ${a.beauty?.toStringAsFixed(6)}');

  testWidgets('letters and words', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      const all = {
        ...harnessScripts,
        'el': (kinds: <String>['letter'], altFonts: <String>[]),
        'te': (kinds: <String>[], altFonts: <String>[]),
        'mk': (kinds: <String>[], altFonts: <String>[]),
        'hang': (kinds: <String>[], altFonts: <String>[]),
        'hant': (kinds: <String>['character'], altFonts: <String>[]),
      };
      final known = {for (final MapEntry(:key, :value) in all.entries) if (catalog.itemsForScript(key).isNotEmpty) key: value};
      final rates = await runHarness(catalog, perScript: 14, scripts: known);
      for (final r in rates.values) {
        for (final t in r.trials) {
          lines.add('${t.script} ${t.glyph} ${t.kind}/${t.variant} ${t.legible} ${t.match.toStringAsFixed(6)}');
        }
      }
      for (final script in ['arab', 'hebr', 'cyrl', 'deva', 'jpan', 'hans', 'hang', 'latn-es', 'latn-fr']) {
        final b = WordBench(catalog, script);
        final apart = apartScript(script);
        final step = math.max(1, b.words.length ~/ 14);
        for (var i = 0; i < b.words.length; i += step) {
          final w = b.words[i];
          for (var seed = 0; seed < 2; seed++) {
            final ink = apart ? await b.writeApart(w, seed) : await b.write(w, seed);
            say('$script $w right $seed', await b.grade(ink, w, w));
            final r = math.Random(i + seed);
            final cs = [for (final c in w.runes) String.fromCharCode(c)];
            cs[r.nextInt(cs.length)] = b.letters[r.nextInt(b.letters.length)];
            say('$script $w for ${cs.join()}', await b.grade(ink, w, cs.join()));
          }
        }
      }
      // The saved ink of an iPad.
      final b = WordBench(catalog, 'hebr');
      final saved = jsonDecode(File('test/grading/data/hebrew_ios_ink.json').readAsStringSync()) as Map<String, dynamic>;
      final grader = WordGrader(renderer: ReferenceMaskRenderer(), lookalikes: LookalikeIndex(catalog).of);
      for (final e in saved.entries) {
        final w = e.key.split('/').first;
        var t = 0;
        final ink = [
          for (final s in e.value as List)
            GradingStroke([for (final p in s as List) GPoint((p[0] as num).toDouble(), (p[1] as num).toDouble(), tMicros: t += 32000)]),
        ];
        say('saved ${e.key}', await grader.grade(strokes: ink, frame: b.frameOf(w), word: w, style: b.style, script: 'hebr', track: 'hebr'));
      }
    });
  }, timeout: const Timeout(Duration(minutes: 25)));

  testWidgets('letters of real people', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final plain = 'abcdefghijklmnopqrstuvwxyz'.split('');
      final frame = harnessFrame();
      final renderer = ReferenceMaskRenderer(maxEntries: 500);
      final masks = {for (final l in plain) l: await renderer.render(l, const TextStyle(fontFamily: 'NotoSans'), frame)};
      final judge = realJudge();
      for (final s in heldOut().where((s) => plain.contains(s.char))) {
        final at = plain.indexOf(s.char);
        for (final asked in {s.char, plain[(at + 7) % 26], plain[(at + 1) % 26]}) {
          say('uji ${s.writer}/${s.session} ${s.char} for $asked', const GradingPipeline().run(
            strokes: inFrame(s, frame),
            frame: frame,
            target: masks[asked]!,
            competitors: [for (final l in plain) if (l != asked) masks[l]!],
            profile: StyleProfile.defaultFor('latn'),
            latin: judge,
          ));
        }
      }
    });
  }, timeout: const Timeout(Duration(minutes: 25)));

  tearDownAll(() {
    // ignore: avoid_print
    print('${lines.length} verdicts');
    if (out.isNotEmpty) File(out).writeAsStringSync('${lines.join('\n')}\n');
  });
}

bool apartScript(String s) => s == 'hebr' || s == 'cyrl' || s.startsWith('latn');
