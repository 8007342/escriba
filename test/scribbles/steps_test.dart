import 'package:escriba/app/script_info.dart' show ScriptFontFamilies;
import 'package:escriba/learning/learning.dart';
import 'package:escriba/notebook/pages/common.dart' show FitLine;
import 'package:escriba/notebook/pages/scribble_page.dart' show boxFrame;
import 'package:escriba/scribbles/answer_judge.dart';
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/deck.dart';
import 'package:escriba/scribbles/level.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

final _now = DateTime(2026, 12, 31);

ScribbleSentence _s(String text, String answer, {String lang = 'es', bool letter = false, Glossed? related}) =>
    ScribbleSentence(lang: lang, number: 1, id: '$lang.x.1', text: text, answer: answer, isLetter: letter, related: related);

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });

  test('a gap grows over a neighbour word, and never over a mark', () {
    final w = wider(_s('El {} ladra.', 'perro'))!;
    expect(w.full, 'El perro ladra.');
    expect(w.answer.split(' ').length, greaterThan(1));
    expect(w.task, ScribbleTask.words);
    expect(wider(_s('Sí, {}!', 'claro')), isNull);
    expect(wider(_s('b{}sos', 'e', letter: true)), isNull);
  });

  test('where a letter is missing, its whole word is asked for', () {
    final w = wordOf(_s('Ordena tus b{}sos, ya.', 'e', letter: true))!;
    expect((w.text, w.answer, w.isLetter, w.id, w.number, w.item), ('Ordena tus {}, ya.', 'besos', false, 'es.x.1', 1, null));
    expect(wordOf(_s('هذا بي{}ك', 'ت', lang: 'ar', letter: true))!.answer, 'بيتك');
    expect(wordOf(_s('おば{}ちゃんの たんじょうび', 'あ', lang: 'ja', letter: true)), isNull, reason: 'six are too long');
    expect(wordOf(_s('の{}を まく。', 'り', lang: 'ja', letter: true))!.full, 'のりを まく。');
    expect(wordOf(_s('の{}を まく。', 'り', lang: 'ja', letter: true))!.answer, 'のり');
    for (final lang in scribbleLangs) {
      final shipped = loadShippedSentences(lang), all = withSteps(shipped, const ['en']);
      expect(all.where((s) => s.isLetter), isEmpty);
      final words = {for (final s in all) if (s.task == ScribbleTask.word) s.id: s};
      for (final s in shipped) {
        if (words[s.id] case final w?) expect(w.full, s.full);
      }
      // ignore: avoid_print
      print('$lang: ${shipped.length - words.length} of ${shipped.length} wait for their word');
      expect(words.length, greaterThan(shipped.length * 0.85), reason: lang);
    }
  });

  test('a small sentence keeps its marks outside of the box', () {
    final s = _s('El {} ladra.', 'perro', related: const Glossed('¿Dónde está?', {'en': 'Where is it?'}));
    final w = wholeOf(s, ['en'])!;
    expect((w.text, w.answer, w.title), ('¿{}?', 'Dónde está', 'Where is it?'));
    // Nothing to explain it in: its words in another order.
    final own = wholeOf(_s('The {} barks.', 'dog', lang: 'en', related: const Glossed('He is big.', {'es': 'Es grande.'})), ['en'])!;
    expect(own.title!.split(' / ').toSet(), {'he', 'is', 'big'});
    expect(own.title, isNot('he / is / big'));
    expect(wholeOf(_s('a {} b', 'c', related: const Glossed('Son 3, creo.', {'en': 'x'})), ['en']), isNull);
  });

  test('what the shipped sentences give, and it can be laid out', () {
    final library = loadShippedLibrary();
    for (final lang in scribbleLangs) {
      final all = withSteps(loadShippedSentences(lang), const ['en']);
      final of = {for (final t in ScribbleTask.values) t: all.where((s) => s.task == t).toList()};
      // ignore: avoid_print
      print('$lang: ${of.entries.map((e) => '${e.key.name} ${e.value.length}').join(', ')}');
      expect(all.map((s) => s.number).toSet(), hasLength(all.length));
      expect(of[ScribbleTask.words]!.length, greaterThan(20), reason: lang);
      expect(of[ScribbleTask.sentence]!.isNotEmpty, wholeSentencesIn.contains(lang));
      for (final s in [...of[ScribbleTask.words]!, ...of[ScribbleTask.sentence]!]) {
        expect(s.answer.trim(), s.answer);
        for (final name in ['portrait', 'ipad', 'phone']) {
          final page = testPage(name), spec = compose(s, library, page, s.number);
          final paper = page.size;
          expect(spec.box.bounds.right, lessThanOrEqualTo(paper.width), reason: s.id);
          expect(spec.texts.every((t) => !spec.box.grow(-2).hits(t.place.grow(-1, -t.place.size.height * 0.14))), isTrue, reason: '${s.id} $name');
          if (s.isWhole) expect(spec.texts.any((t) => t.title), isTrue, reason: s.id);
          // An English meaning runs from the left on a Hebrew page too.
          for (final t in spec.texts.where((t) => t.title && s.isWhole)) {
            expect(t.rtl, RegExp(r'[\u0590-\u08FF]').hasMatch(s.title!), reason: s.id);
          }
        }
      }
    }
  });

  test('a whole Korean sentence is written small enough for its box', () {
    const box = Rect.fromLTWH(0, 0, 340, 110), text = '부모는 늘 걱정이 많아요';
    final f = boxFrame(box, text: text, single: false, square: true, font: ScriptFontFamilies.gowunDodum, direction: TextDirection.ltr);
    final wide = FitLine.widthOf(text, TextStyle(fontFamily: ScriptFontFamilies.gowunDodum, fontSize: f.unit), TextDirection.ltr);
    expect(wide, lessThanOrEqualTo(box.width));
    expect(f.unit, greaterThan(24));
    // One syllable keeps the size it has on a card.
    expect(boxFrame(const Rect.fromLTWH(0, 0, 110, 110), text: '머', single: true, square: true, font: ScriptFontFamilies.gowunDodum, direction: TextDirection.ltr).unit, closeTo(88, 0.1));
  });

  group('from', () {
    final es = withSteps(loadShippedSentences('es'), const ['en']), ar = withSteps(loadShippedSentences('ar'), const ['en']);
    Set<ScribbleTask> asked(String lang, List<ScribbleSentence> l, ScribbleTask from, {double able = -2.5, bool Function(ScribbleSentence)? fits, bool read = false}) {
      final d = ScribbleDeck(
        languages: {lang: l},
        ticked: const {},
        newSeed: 4,
        fits: fits,
        level: (_) => ScribbleLevel(ScriptProficiency(script: 'x', theta: able), from: from, sentences: read),
      );
      return {for (var i = 0; i < 60; i++) d.next(_now)!.task};
    }

    test('nothing below the step chosen; the level decides above it', () {
      expect(asked('es', es, ScribbleTask.word), {ScribbleTask.word});
      expect(asked('es', es, ScribbleTask.words), {ScribbleTask.words});
      expect(asked('es', es, ScribbleTask.sentence), {ScribbleTask.sentence});
      expect(asked('es', es, ScribbleTask.word, able: 5), {ScribbleTask.word, ScribbleTask.words});
      expect(asked('es', es, ScribbleTask.word, able: 5, read: true), {ScribbleTask.word, ScribbleTask.words, ScribbleTask.sentence});
    });

    test('where a step has nothing, the nearest one, and never an empty page', () {
      expect(asked('ar', ar, ScribbleTask.sentence), {ScribbleTask.words});
      expect(asked('es', es, ScribbleTask.sentence, fits: (s) => !s.isWhole), {ScribbleTask.words});
      final single = [for (final s in es) if (s.task == ScribbleTask.word) s];
      expect(asked('es', single, ScribbleTask.words), {ScribbleTask.word});
      // Two sentences do not come over and over.
      final two = [...es.where((s) => s.isWhole).take(2), ...es.where((s) => s.task == ScribbleTask.words).take(20)];
      expect(asked('es', two, ScribbleTask.sentence), {ScribbleTask.sentence, ScribbleTask.words});
      expect(asked('es', [es.first], ScribbleTask.sentence), isNotEmpty);
    });
  });

  test('other words: about as long as the ink, and not nearly the answer', () {
    final s = _s('El {} ladra.', 'perro');
    final l = AnswerJudge.others(s, ['perro', 'pero', 'perra', 'gato', 'silla', 'electricidad', 'sí', 'buenos días'], 4.6);
    expect(l.toSet(), {'gato', 'silla'});
    expect(AnswerJudge.completes(s, 'gato'), isFalse);
    expect(AnswerJudge.others(_s('b{}sos', 'e', letter: true), ['gato'], 4), isEmpty);
  });
}
