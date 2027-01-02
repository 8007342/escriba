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

  test('a sentence is kept once and asks for any of its words', () {
    const row =
        '[5,"en.x.1","Dogs bark, cats {}. Dogs too.","meow",0,null,"fact",["animals"],1,"calm","Pets",null,["Los perros ladran"],[["cat","gato"]],["Hi.","Hola."],["dog","cat"],["cat"],'
        '[[12288,"b","bark",0,"animals.bark",2,["dog"]],[12289,"c","Dogs",1,null,1,[]],[12290,"d","gone",0,null,1,[]]]]';
    final all = parseSentences('{"schema":1,"lang":"en","glosses":["es"],"sentences":[$row]}');
    expect([for (final s in all) (s.id, s.number, s.sentence, s.gap)], [('en.x.1', 5, 5, 'a'), ('en.x.1b', 12288, 5, 'b'), ('en.x.1c', 12289, 5, 'c')]);
    expect({for (final s in all) s.full}, hasLength(1));
    expect([all[1].text, all[1].item, all[1].level, all[1].tags, all[1].avoid], ['Dogs {}, cats meow. Dogs too.', 'animals.bark', 2, ['cat'], {'dog'}]);
    expect(all[2].text, 'Dogs bark, cats meow. {} too.');
    final h = parseHelp(
      '{"schema":1,"lang":"en","in":"es","help":[[5,1,[["Dogs","perros"],["meow","maullar",3],["bark","ladrar"]],null,[["b",2,[2]],["c","perros",[0]]]]]}',
      all,
    );
    List<String> before(int i) => [for (final k in h[all[i].number]!.before(all[i])) k.text];
    expect([before(0), before(1), before(2)], [['Dogs', 'bark'], ['Dogs', 'meow'], ['meow', 'bark']]);
    expect([for (final s in all) h[s.number]!.keys.singleWhere((k) => k.isAnswer).meaning], ['maullar', 'ladrar', 'perros']);
  });

  test('a transliteration stands over each word, but for the one asked for', () {
    ScribbleSentence s(String lang, String text, String answer, {String? reading, String? translit, String? title, String? over}) => ScribbleSentence(
      lang: lang, number: 1, id: 'x', text: text, answer: answer, reading: reading, translit: translit, title: title, titleTranslit: over, //
    );
    List<(String, String)> over(ScribbleSentence s, {bool answered = false}) => [
      for (final w in transliterationOf(s, answered: answered)) ((w.inTitle ? s.title! : s.full).substring(w.start, w.end), w.text),
    ];
    final ar = s('ar', 'خبز، {}!', 'جبن', reading: 'khubz, jubn!');
    expect(over(ar), [('خبز', 'khubz')]);
    expect(over(ar, answered: true), [('خبز', 'khubz'), ('جبن', 'jubn')]);
    expect(over(s('ar', 'و{} هنا', 'قلم', reading: 'wa-qalam hunā')), [('هنا', 'hunā')]);
    expect(over(s('ja', 'ごはんを {}。', '食べる', reading: 'ごはんを たべる。', translit: 'gohan_o taberu.', title: '朝', over: 'asa')), [('朝', 'asa'), ('ごはんを', 'gohan o')]);
    expect(over(s('ja', '{}を', '水', reading: 'みずを')), isEmpty);
    expect(over(s('ar', 'a {}', 'b', reading: 'a')), isEmpty);
    for (final lang in scribbleLangs) {
      for (final s in loadShippedSentences(lang)) {
        final t = transliterationOf(s, answered: true);
        if (const {'ar', 'he', 'ko'}.contains(lang)) expect(t, isNotEmpty, reason: s.id);
      }
    }
  });

  test('a learner downloads one small file of help', () {
    for (final f in Directory('assets/scribbles').listSync().whereType<File>().where((f) => RegExp(r'/\w+\.\w+\.json$').hasMatch(f.path))) {
      expect(gzip.encode(f.readAsBytesSync()).length, lessThan(60e3), reason: f.path);
    }
  });
}
