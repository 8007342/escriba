import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/face.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../grading/word_harness.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

/// Scribbles in Korean: square syllables, with spaces between the words.
void main() {
  late ScribbleLibrary library;
  late List<ScribbleSentence> korean;
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    library = loadShippedLibrary();
    korean = loadShippedSentences('ko');
  });

  test('a line ends only between words', () {
    final wrong = <String>[];
    for (final page in ['ipad', 'portrait', 'phone']) {
      for (final (i, s) in korean.indexed) {
        final spaced = ' ${s.text} ${s.title ?? ''} '.replaceAll(RegExp(r'\{\}|[\n,/]'), ' ');
        for (final t in compose(s, library, testPage(page), i).texts) {
          final piece = t.text.trim().replaceAll(RegExp(r'[,]$'), '');
          if (!spaced.contains(' ${piece.replaceAll(',', ' ')} ')) wrong.add('$page ${s.id}: $piece');
        }
      }
    }
    expect(wrong, isEmpty, reason: '${wrong.length}: ${wrong.take(20).join('\n')}');
  });

  test('the box gives every syllable a good part of a square', () {
    for (final page in ['ipad', 'portrait', 'phone']) {
      for (final (i, s) in korean.indexed) {
        final spec = compose(s, library, testPage(page), i);
        final n = s.answer.replaceAll(' ', '').runes.length;
        if (n > 4 || spec.template == 'plain') continue;
        // Eight of 874 phone pages, on a slip or a small card, are narrower.
        final least = page == 'phone' ? (n > 3 ? 0.44 : 0.5) : (n > 3 ? 0.48 : 0.6);
        expect(spec.box.size.width / spec.box.size.height / n, greaterThan(least), reason: '$page ${s.id} ${spec.template}');
      }
    }
  });

  test('its face', () {
    final f = ScribbleFace.of('ko');
    expect((f.square, f.dense, f.rtl, f.joined), (true, false, false, false));
    expect(f.title, f.body, reason: 'the title font has no Hangul');
  });

  testWidgets('answers written well are right', (tester) async {
    await tester.runAsync(() async {
      final b = WordBench(await WordBench.loadCatalog(), 'hang');
      final answers = {for (final s in korean) if (!s.answer.contains(RegExp('[^가-힣]')) && s.answer.length <= 5) s.answer}.toList();
      final syllables = {for (final a in answers) ...a.split('')};
      // One jamo changed: another initial, vowel or final.
      Iterable<String> near(String c) => syllables.where((o) {
        final (x, y) = (c.codeUnitAt(0) - 0xAC00, o.codeUnitAt(0) - 0xAC00);
        final same = [x ~/ 588 == y ~/ 588, x % 588 ~/ 28 == y % 588 ~/ 28, x % 28 == y % 28];
        return same.where((e) => e).length == 2;
      });
      final rejected = <String>[], accepted = <String>[];
      var n = 0, m = 0;
      for (var i = 0; i < answers.length; i += 4) {
        final w = answers[i];
        for (var seed = 0; seed < 2; seed++) {
          n++;
          if (!(await b.grade(await b.write(w, seed), w, w)).legible) rejected.add(w);
        }
        final at = i % w.length;
        final ink = await b.write(w, 0);
        for (final o in near(w[at]).take(2)) {
          final other = w.replaceRange(at, at + 1, o);
          m++;
          if ((await b.grade(ink, w, other)).legible) accepted.add('$w for $other');
        }
      }
      // ignore: avoid_print
      print('Korean answers: right ${n - rejected.length}/$n, rejected $rejected; one jamo off accepted ${accepted.length}/$m $accepted');
      expect(rejected.length / n, lessThanOrEqualTo(0.05));
      // Known and not good: without strokes to compare, a syllable one jamo
      // off often passes (docs/research/scribbles/other-languages.md).
      expect(accepted.length / m, lessThanOrEqualTo(0.45));
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
