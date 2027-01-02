// ignore_for_file: invalid_use_of_visible_for_testing_member
// Which theme, clue and lift hint each kind of card has (practice-card spec).
import 'package:escriba/app/view_models.dart';
import 'dart:io';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/card/card_ask.dart';
import 'package:escriba/notebook/pages/card/card_theme.dart';
import 'package:escriba/notebook/pages/card/look_alikes.dart';
import 'package:escriba/notebook/pages/card/word_art.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';

PromptCardView card({
  String glyph = 'ا',
  String name = 'أَلِف (alif)',
  String sound = 'ā',
  String meaning = '',
  String example = '',
  String exampleWord = '',
  String key = '',
  String recallHint = '',
  bool word = false,
  bool noSound = false,
  bool dictation = false,
  Assistance level = Assistance.recall,
}) => PromptCardView(
  known: const KnownGlyphView(glyph: 'a', scriptCode: 'Latn', names: ['a'], exampleWord: ''),
  target: TargetGlyphView(
    glyph: glyph,
    scriptCode: 'Arab',
    scriptName: 'Arabic',
    name: name,
    transliteration: sound,
    exampleWord: exampleWord,
    meaningKey: key,
    exampleTransliteration: example,
    exampleMeaning: meaning,
    recallHint: recallHint,
    direction: TextDirection.rtl,
  ),
  level: level,
  isWord: word,
  isDictation: dictation,
  hidesTransliteration: noSound,
);

void main() {
  setUpAll(testCatalog);

  for (final (what, c, kind, title, spot, lift) in <(String, PromptCardView, CardTheme, String, String, String?)>[
    ('a letter to copy', card(level: Assistance.copy), CardTheme.copy, 'copy a letter', 'ا', 'alif · ā'),
    ('a letter to trace', card(level: Assistance.trace), CardTheme.copy, 'trace a letter', 'ا', 'alif · ā'),
    ('a word to copy', card(glyph: 'بيت', word: true, meaning: 'house', level: Assistance.copy), CardTheme.copy, 'copy a word', 'بيت', 'house'),
    ('dictation', card(glyph: 'بيت', word: true, dictation: true, meaning: 'house'), CardTheme.hear, 'by ear', '', 'house'),
    ('a letter by its name', card(example: 'ab'), CardTheme.name, 'by its name', 'alif', 'as in ab'),
    ('a letter whose name shows it', card(glyph: 'a', name: 'a'), CardTheme.sound, 'by its sound', '“ā”', null),
    ('a letter named after its sound', card(glyph: 'お', name: 'o', sound: 'o', example: 'ocha'), CardTheme.sound, 'by its sound', '“o”', 'as in ocha'),
    ('a note in brackets is no name', card(glyph: 'ट', name: 'ta (retroflex)', sound: 'ta (retroflex)'), CardTheme.sound, 'by its sound', '“ta (retroflex)”', null),
    ('a sign without a sound', card(glyph: 'っ', name: '(doubles next consonant)', sound: '(doubles next consonant)'), CardTheme.name, 'by its name', 'doubles next consonant', null),
    ('a word by its meaning', card(glyph: 'بيت', word: true, meaning: 'house'), CardTheme.meaning, 'by its meaning', 'house', 'ب__'),
    ('one sign by its meaning', card(glyph: '也', noSound: true, meaning: 'perhaps', sound: 'yě'), CardTheme.meaning, 'by its meaning', 'perhaps', 'yě'),
    ('a letter by the word it is in', card(glyph: 'к', noSound: true, exampleWord: 'кот', meaning: 'cat', sound: 'k'), CardTheme.missing, 'missing letter', '_от', 'k'),
    ('a gap', card(recallHint: '_at', meaning: 'an animal', sound: ''), CardTheme.missing, 'missing letter', '_at', null),
    ('a word with nothing to say about it', card(glyph: 'going', word: true, sound: ''), CardTheme.missing, 'missing letters', 'go___', null),
  ]) {
    test(what, () {
      final theme = CardTheme.of(c);
      expect(theme, kind);
      expect(theme.titleOf(c), title);
      expect(SpotContent.of(c).text, spot);
      expect(LiftHintContent.of(c)?.text, lift);
      if (c.hidesModel) {
        expect(SpotContent.of(c).text, isNot(c.target.glyph));
        expect(LiftHintContent.of(c)?.text, isNot(contains(c.target.glyph)));
      }
    });
  }

  test('a look-alike is named while in sight, and only then', () {
    expect(askOf(card(glyph: 'р', name: 'эр (er)', level: Assistance.copy)), contains('not a Latin p'));
    expect(askOf(card(glyph: 'р', name: 'эр (er)')), isNot(contains('Latin')));
    expect(falseTwinOf('а'), isNull, reason: 'it looks and sounds the same');
  });

  test('a big letter that is wanted is announced, and no other', () {
    expect(askOf(card(glyph: 'Sunday', word: true, meaning: 'domingo')), contains('with a big first letter'));
    expect(askOf(card(glyph: 'Sunday', word: true, dictation: true, meaning: 'domingo')), contains('with a big first letter'));
    expect(askOf(card(glyph: 'so can I', word: true, meaning: 'yo también')), contains('with a big I'));
    expect(askOf(card(glyph: 'uncle', word: true, meaning: 'tío')), isNot(contains('big')));
    expect(askOf(card(glyph: 'Sunday', word: true, meaning: 'domingo', level: Assistance.copy)), isNot(contains('big')), reason: 'it is in sight');
    expect(askOf(card(glyph: 'a', name: 'a')), contains('small letter'));
    expect(askOf(card()), isNot(contains('small')), reason: 'an alphabet of one case');
  });

  test('a drawing gives nothing away', () {
    String? art(PromptCardView c) => wordArtFor(c);
    expect(art(card(glyph: 'кот', word: true, meaning: 'cat', key: 'cat')), isNotNull);
    expect(art(card(glyph: 'кот', word: true, meaning: 'chat', key: 'cat (tomcat)', level: Assistance.copy)), isNotNull);
    expect(art(card(glyph: 'кот', word: true, meaning: 'cat', key: 'cat', dictation: true)), isNull);
    expect(art(card(glyph: 'к', example: 'kot', meaning: 'cat', key: 'cat')), isNull);
    expect(art(card(glyph: 'к', example: 'kot', meaning: 'cat', key: 'cat', level: Assistance.copy)), isNull);
  });

  testWidgets('every question of the catalog can be answered', (tester) async {
    final drawings = File('assets/scribbles/art.json').readAsStringSync();
    for (final track in (await testCatalog()).tracks) {
      final s = await testServices(profile: calibratedProfile(targets: [track.id]).copyWith(knownLanguages: const ['es']));
      if (s.targets.isEmpty) continue;
      final p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController;
      final asked = <String, String>{};
      for (final (id, word) in [for (final i in s.itemsFor(track.id)) (i.id, false), for (final w in s.wordsFor(track.id)) (w.item.id, true)]) {
        for (final facet in [learning.CardFacet.form, learning.CardFacet.meaningToWrite, learning.CardFacet.dictation]) {
          p.present(learning.Card(itemId: id, script: track.id, assistance: Assistance.recall, isNew: false, isReview: false, isWord: word, facet: facet));
          final c = p.card!, t = c.target;
          final spot = SpotContent.of(c).text, ask = askOf(c), where = '${track.id} ${t.glyph} ${facet.name}: $ask $spot';
          expect(ask, isNot(contains('  ')), reason: where);
          expect(ask.toLowerCase(), contains(askMarkOf(c).toLowerCase()), reason: where);
          expect(spot.isEmpty, CardTheme.of(c) == CardTheme.hear, reason: where);
          // A Latin word may be the same in both languages ("piano").
          if (!track.isLatin) expect(spot, isNot(contains(t.glyph)), reason: where);
          if (wordArtFor(c) case final art?) expect(drawings, contains('"id":"$art"'), reason: where);
          // One question, one letter.
          if (!word && spot.isNotEmpty) {
            expect(asked.putIfAbsent('$ask $spot', () => t.glyph), t.glyph, reason: where);
          }
        }
      }
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    }
  });

  test('a third of the letters are given, never all', () {
    expect(firstLetters('WORLD'), 'WO___');
    expect(firstLetters('мама'), 'ма__');
    expect(firstLetters('ab'), 'a_');
    expect(firstLetters('é'), '');
  });
}
