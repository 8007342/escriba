// Scribbles start at words for who has just met a new alphabet: which words
// come, and with how much help (`r4-pace` D10).
import 'package:escriba/app/adapters.dart';
import 'package:escriba/learning/learning.dart';
import 'package:escriba/scribbles/deck.dart';
import 'package:escriba/scribbles/level.dart';
import 'package:escriba/scribbles/met.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import 'scribble_helpers.dart';

void main() {
  late Map<String, LetterKeys> keys;
  setUpAll(() async {
    final cat = await testCatalog();
    keys = {for (final t in ['hang', 'arab', 'hebr', 'jpan']) t: letterKeys(cat, t, learningItemsFor(cat, t))};
  });

  MetWords met(String track, String letters, [List<String> written = const []]) {
    final has = {for (final r in letters.runes) keys[track]!.keyOf[String.fromCharCode(r)]};
    return MetWords(keys[track]!, hangul: track == 'hang', has: has.contains, written: written);
  }

  test('the letters of a word that were never met', () {
    expect(met('arab', 'بيت').call('بيت'), (written: false, unmet: 0));
    expect(met('arab', 'بي').call('بيت').unmet, 1);
    expect(met('hang', 'ㄴㅏㅁㅜ').call('나무'), (written: false, unmet: 0));
    expect(met('hang', 'ㄴㅏ').call('나무').unmet, 2);
    // A word written is a word met; two of them teach their letters.
    expect(met('hang', '', ['나무']).call('나무'), (written: true, unmet: 0));
    expect(met('hang', '', ['나무']).call('나').unmet, 2);
    expect(met('hang', '', ['나무', '나무나']).call('나').unmet, 0);
  });

  for (final (lang, track, few) in [('ko', 'hang', 'ㄴㅏㅁㅜㅇㅣㅂㄱㅗ'), ('ar', 'arab', 'ابتيمنلر'), ('he', 'hebr', 'אבלמשתיה'), ('ja', 'jpan', 'いぬねこのかあうし')]) {
    test('$lang: the first scribbles of a beginner', () {
      final sentences = withSteps(loadShippedSentences(lang), const ['en']);
      List<(ScribbleSentence, bool, int)> first(MetWords m, {int read = 0, double theta = -2}) {
        ScribbleLevel level(int n) => ScribbleLevel(ScriptProficiency(script: track, theta: theta), met: (s) => m(s.answer), words: n);
        var n = read;
        final d = ScribbleDeck(languages: {lang: sentences}, ticked: const {}, level: (_) => level(n), newSeed: 5);
        return [for (; n < read + 12; n++) if (d.next(DateTime(2027))! case final s) (s, level(n).needsModel(s), m(s.answer).unmet)];
      }

      final none = first(met(track, '')), some = first(met(track, few));
      // ignore: avoid_print
      print('$lang, no letters met: ${[for (final x in none) x.$1.answer].join(' ')}\n$lang, met $few: ${[for (final x in some) x.$1.answer].join(' ')}');
      // A whole word from the very first on: short, with its model.
      expect(none.every((x) => x.$1.task == ScribbleTask.word && x.$2), isTrue);
      expect(none.take(6).every((x) => answerLength(x.$1) <= 4), isTrue);
      // Letters met come back in the words.
      int strange(List<(ScribbleSentence, bool, int)> l) => l.fold(0, (n, x) => n + x.$3);
      expect(strange(some), lessThan(strange(none) * 0.6));
      // Words written on the cards come before others, and from memory: such
      // as a beginner's cards have, not the polite verbs of a late sentence.
      final known = sentences.where((s) => s.task == ScribbleTask.word && s.level <= 2 && answerLength(s) >= 3).take(6).map((s) => s.answer).toList();
      final own = first(met(track, '', known)).take(4);
      final mine = own.where((x) => known.contains(x.$1.answer));
      expect(mine.length, greaterThanOrEqualTo(2), reason: '$known: ${[for (final x in own) x.$1.answer]}');
      expect(mine.every((x) => !x.$2), isTrue);
      // Who writes short words by heart is asked without a model, where the
      // letters were met.
      for (final x in first(met(track, few), theta: 3.5)) {
        expect(x.$2, x.$3 > 0);
      }
    });
  }
}
