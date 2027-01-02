/// How often a word with one letter changed into a look-alike passes, in each
/// script (`r4-hebrew` D6), beside how often the right word does.
///
///     flutter test --no-pub tool/reading/one_letter_test.dart --dart-define=TRACKS=cyrl,grek \
///       --dart-define=OUT=build/one_letter.txt --dart-define=WORDS=100
///
/// Simulated ink, traced from the font. Latin tracks are measured with real
/// letters elsewhere (`tool/uji`).
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart' show benchServices;
import 'package:escriba/grading/grading.dart';
import 'package:escriba/grading/word_letters.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart';
import 'ugly.dart';

/// The content lists no look-alikes for printed Cyrillic.
const _cyrillic = ['пл', 'пн', 'ин', 'шщ', 'шц', 'ьы', 'ьб', 'зэ', 'ос', 'гт', 'цщ', 'ую'];

void main() {
  const out = String.fromEnvironment('OUT'), tracks = String.fromEnvironment('TRACKS'), count = int.fromEnvironment('WORDS', defaultValue: 100);
  testWidgets('one letter off', skip: out == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog), alike = LookalikeIndex(catalog);
      final text = StringBuffer('${'what'.padRight(28)}     n    card  scribbles\n');
      for (final track in tracks.split(',')) {
        final b = WordBench(catalog, track), key = b.info.gradingKey, hand = b.info.styles.first.id, tally = <String, List<int>>{};
        final words = [...b.words]..shuffle(math.Random(1));
        for (final (i, w) in words.where((w) => w.runes.length > 1 && !w.contains(' ')).take(count).indexed) {
          final letters = lettersOf(w), r = math.Random(i * 7 + 3);
          final slips = [
            for (final (at, c) in letters.indexed)
              for (final o in key == 'cyrl' ? [for (final p in _cyrillic) if (p.contains(c)) p.replaceFirst(c, '')] : alike.of(key, c)) (([...letters]..[at] = o).join(), '$c>$o'),
          ];
          for (final amount in const [0.0, 1.0]) {
            for (final (written, slip) in [(w, ''), if (slips.isNotEmpty) slips[r.nextInt(slips.length)]]) {
              final f = b.frameOf(w), style = b.style.copyWith(fontSize: f.unit);
              final ink = ugly(await b.write(written, i), f.unit, amount, math.Random(i * 31 + amount.round()), rtl: track == 'arab' || track == 'hebr');
              if (ink.isEmpty) continue;
              final a = await s.gradeWord(strokes: ink, frame: f, word: w, style: style, styleKey: hand, script: key, track: track);
              final read = a.legible || (await s.readWord(a, look: Look(limit: const Duration(seconds: 30)), strokes: ink, frame: f, word: w, style: style, styleKey: hand, script: key, track: track)).readable;
              final neat = amount == 0 ? 'tidy' : 'careless';
              for (final k in ['$track ${slip == '' ? 'right' : 'SLIP'} $neat', if (slip != '') ' $track $slip $neat']) {
                final n = tally[k] ??= [0, 0, 0];
                n[0]++;
                if (a.legible) n[1]++;
                if (read) n[2]++;
              }
            }
          }
        }
        for (final k in tally.keys.toList()..sort()) {
          final n = tally[k]!;
          text.writeln('${k.padRight(28)} ${'${n[0]}'.padLeft(5)} ${(100 * n[1] / n[0]).toStringAsFixed(1).padLeft(6)}% ${(100 * n[2] / n[0]).toStringAsFixed(1).padLeft(6)}%');
        }
        File(out).writeAsStringSync('$text');
      }
    });
  }, timeout: const Timeout(Duration(minutes: 90)));
}
