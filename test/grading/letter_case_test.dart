import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadScriptFonts;
import 'word_harness.dart';

void main() {
  test('the other case of a letter, where it has one', () {
    for (final (a, b) in [('a', 'A'), ('É', 'é'), ('ж', 'Ж'), ('Σ', 'σ')]) {
      expect(turnedCase(a), b);
    }
    for (final none in ['ß', 'ب', 'あ', '5', "'", 'ab', '']) {
      expect(turnedCase(none), isNull, reason: none);
    }
  });

  test('a bar by itself is no big i', () {
    expect(turnedAlone('i'), isNull);
    expect(turnedAlone('r'), 'R');
  });

  test('two shapes, or one in two sizes', () {
    for (final l in ['a', 'É', 'g', 'R', 'ñ', 'а', 'Б', 'η', 'ώ']) {
      expect(twoShapes(l), isTrue, reason: l);
    }
    for (final l in ['c', 'O', 'ç', 'ó', 'x', 'к', 'Й', 'я', 'ο', '-', 'ب']) {
      expect(twoShapes(l), isFalse, reason: l);
    }
  });

  test('how else a word may be written, and what can be seen of it', () {
    expect(inOtherCases('uncle'), unorderedEquals(['Uncle', 'UNCLE']));
    expect(inOtherCases('Uncle'), unorderedEquals(['uncle', 'UNCLE']));
    expect(inOtherCases('بيت'), isEmpty);
    expect(otherCases('Hungary', 'hungary'), [0]);
    expect(otherCases('Cuba', 'cuba'), isEmpty, reason: 'only a smaller C');
    expect(otherCases('New Era', 'new era'), [0, 3], reason: 'spaces are not counted');
    expect(otherCases('cat', 'catt'), isEmpty);
  });

  group('a readable word passes whatever its case, and a wrong one in no case', () {
    for (final (track, cases) in const [
      ('latn-en', [('hungry', 'Hungry', 'hundred'), ('Hungary', 'hungary', 'Germany'), ('bread', 'BREAD', 'GREAT')]),
      ('cyrl', [('бумага', 'Бумага', 'бумажка'), ('Анна', 'анна', 'Инна'), ('еда', 'Еда', 'беда')]),
    ]) {
      testWidgets(track, (tester) async {
        await tester.runAsync(() async {
          await loadScriptFonts();
          final b = WordBench(await testCatalog(), track);
          var said = 0;
          for (final (asked, other, wrong) in cases) {
            Future<Assessment> judged(String written) async => b.grade(await b.writeApart(written, 3), written, asked);
            final right = await judged(asked), turned = await judged(other);
            expect(right.legible, isTrue, reason: asked);
            expect(right.otherCase, isEmpty, reason: asked);
            expect(turned.legible, isTrue, reason: '$asked as $other');
            // Said where it is sure, and then of the letters it is true of.
            expect(otherCases(asked, other), containsAll(turned.otherCase), reason: '$asked as $other');
            if (turned.otherCase.isNotEmpty) expect(turned.highlight.model, isNotEmpty, reason: 'how it is spelt');
            said += turned.otherCase.isEmpty ? 0 : 1;
            expect((await judged(wrong)).legible, isFalse, reason: '$asked as $wrong');
          }
          // Joined up, a word that passes as it stands is not looked at again.
          expect(said, greaterThan(0));
        });
      });
    }
  });
}
