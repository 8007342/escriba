/// Every guide of the app traced with care, and what the page makes of it: the
/// automatic estimate and the check (`r4-marks`).
///
///     flutter test --no-pub tool/reading/trace_test.dart --dart-define=TRACKS=arab --dart-define=OUT=build/trace.txt
library;

import 'dart:io';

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

void main() {
  const out = String.fromEnvironment('OUT'), tracks = String.fromEnvironment('TRACKS', defaultValue: 'arab');
  const seeds = int.fromEnvironment('SEEDS', defaultValue: 2), step = int.fromEnvironment('STEP', defaultValue: 1);
  testWidgets('the guide traced', skip: out == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog);
      final text = StringBuffer(), rows = StringBuffer();
      for (final track in tracks.split(',')) {
        final b = WordBench(catalog, track), id = b.info.styles.first.id, key = b.info.gradingKey, profile = StyleProfile.forStyle(id, key);
        final items = {for (final i in catalog.itemsForScript(track)) i.glyph: i};
        final tally = <String, List<int>>{};
        for (final (n, asked) in {...items.keys, ...b.words}.indexed) {
          if (n % step != 0) continue;
          final f = b.frameOf(asked), guide = await Guide.of(asked, b.style), style = b.style.copyWith(fontSize: f.unit);
          for (var seed = 0; seed < seeds; seed++) {
            final ink = guide.trace(f, seed);
            if (ink.isEmpty) continue;
            final it = items[asked];
            Assessment a;
            CompletionEstimate e;
            if (it != null) {
              final alike = confusablesOf(catalog, it, null), ref = loadRef(asked, ScriptInfo.refSetsForGrading(track));
              // A font's outline does not say where the strokes are.
              if (ref != null) continue;
              a = await s.grade(strokes: ink, frame: f, glyph: asked, style: style, confusables: alike, competitors: competitorsOf(catalog, track, it), styleKey: id, profile: profile);
              e = await s.estimate(strokes: ink, frame: f, glyph: asked, style: style, confusables: alike, styleKey: id, script: key);
            } else {
              if (WordGrader.isCellWord(key)) continue;
              a = await s.gradeWord(strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: key, track: track);
              e = await s.estimateWord(strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: key, track: track);
            }
            final k = tally[it != null ? 'letters' : 'words'] ??= [0, 0, 0, 0];
            k[0]++;
            if (a.legible) k[1]++;
            if (e.completeness == Completeness.complete) k[2]++;
            if (e.completeness == Completeness.incomplete) k[3]++;
            if (!a.legible || e.completeness != Completeness.complete) {
              rows.writeln([track, asked, '${guide.dots.length} dots', a.legible ? 'right' : 'REFUSED', e.completeness.name, e.missing.join('+'), a.scores.match.toStringAsFixed(2), a.feedbackKeys.join(','), a.confusedWith ?? ''].join('\t'));
            }
          }
        }
        tally.forEach((k, v) => text.writeln('${track.padRight(8)} ${k.padRight(8)} n=${v[0]} right ${v[1]}, complete ${v[2]}, held as unfinished ${v[3]}'));
      }
      File(out).writeAsStringSync('$text');
      File('$out.tsv').writeAsStringSync('$rows');
      s.dispose();
    });
  }, timeout: const Timeout(Duration(minutes: 60)));
}
