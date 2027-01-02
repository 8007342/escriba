import 'dart:io';

import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scribble_helpers.dart';

void main() {
  test('help belongs to the words it stands over, and tells no answer early', () {
    for (final lang in scribbleLangs) {
      final all = loadShippedSentences(lang), byNumber = {for (final s in all) s.number: s};
      final wide = {for (final s in all) s.number: ?wider(s)};
      for (final l in helpLanguages.where((l) => l != lang)) {
        final help = parseHelp(readScribbles('$lang.$l.json'), all);
        expect(help, hasLength(all.length), reason: '$lang.$l');
        for (final MapEntry(key: number, value: h) in help.entries) {
          final s = byNumber[number]!, gap = s.text.indexOf('{}');
          for (final k in h.keys) {
            expect((k.inTitle ? s.title! : s.full).substring(k.start, k.end), k.text, reason: s.id);
            expect(k.meaning, isNotEmpty);
            if (k.isAnswer) expect(k.onlyAfter && k.start <= gap && k.end >= gap + s.answer.length, isTrue, reason: s.id);
          }
          for (final page in [s, ?wide[number]]) {
            final from = page.text.indexOf('{}');
            for (final k in h.before(page)) {
              expect(k.inTitle || k.end <= from || k.start >= from + page.answer.length, isTrue, reason: page.id);
            }
          }
        }
      }
    }
  });

  test('the language of the help', () {
    expect(helpLanguage('ar', ['ja', 'es', 'en']), 'es');
    expect(helpLanguage('es', ['es', 'fr']), 'fr');
    expect(helpLanguage('en', ['en']), 'en');
    expect(helpLanguage('fr', ['zh-Hans']), 'en');
  });

  test('a row reads as it was written', () {
    const s = ScribbleSentence(lang: 'en', number: 7, id: 'en.x.7', text: 'Hi, Hungry. I am {}. Hi!', answer: 'Dad', title: 'Hi', gloss: {'es': 'Soy papá'});
    String file(String row) => '{"schema":1,"lang":"en","in":"es","help":[$row]}';
    final h = parseHelp(file('[7,1,[["Hi","hola",0,1],["Dad","papá",3],["Hi","hola",4],["gone","ido"]],["pun","Por qué",[["hungry","con hambre"]]]]'), [s])[7]!;
    expect([for (final k in h.keys) (k.text, k.start, k.inTitle)], [('Hi', 22, false), ('Dad', 17, false), ('Hi', 0, true)]);
    expect([for (final k in h.before(s)) k.text], ['Hi', 'Hi']);
    expect(h.translation, 'Soy papá');
    expect(h.note!.sort, NoteSort.pun);
    expect(h.note!.words.single, (text: 'hungry', reading: null, meaning: 'con hambre'));
    expect(parseHelp(file('[7,0,[]]'), [s])[7]!.translation, isNull);
    expect(parseHelp(file('[7,"Yo soy papá",[]]'), [s])[7]!.translation, 'Yo soy papá');
    expect(parseHelp(file('[8,0,[]]'), [s]), isEmpty);
  });

  test('a learner downloads one small file of help', () {
    for (final f in Directory('assets/scribbles').listSync().whereType<File>().where((f) => RegExp(r'/\w+\.\w+\.json$').hasMatch(f.path))) {
      expect(gzip.encode(f.readAsBytesSync()).length, lessThan(60e3), reason: f.path);
    }
  });
}
