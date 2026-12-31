// Which theme, clue and lift hint each kind of card has (practice-card spec).
import 'package:escriba/app/view_models.dart';
import 'package:escriba/notebook/pages/card/card_theme.dart';
import 'package:escriba/notebook_ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

PromptCardView card({
  String glyph = 'ا',
  String name = 'أَلِف (alif)',
  String sound = 'ā',
  String meaning = '',
  String example = '',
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
    exampleWord: '',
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
  for (final (what, c, title, color, spot, lift) in <(String, PromptCardView, String, Color, String, String?)>[
    ('a letter to copy', card(level: Assistance.copy), 'a letter', NotebookPalette.yellow, 'ا', 'alif · ā'),
    ('a word to copy', card(glyph: 'بيت', word: true, meaning: 'house', level: Assistance.copy), 'a word', NotebookPalette.lime, 'بيت', 'house 🏠'),
    ('dictation', card(glyph: 'بيت', word: true, dictation: true, meaning: 'house'), 'by ear', NotebookPalette.blue, '', 'house'),
    ('a letter by its name', card(example: 'ab'), 'by name', NotebookPalette.pink, 'alif', 'as in ab'),
    ('a letter whose name shows it', card(glyph: 'a', name: 'a'), 'by ear', NotebookPalette.blue, '“ā”', null),
    ('a word by its picture', card(glyph: 'بيت', word: true, meaning: 'house'), 'by picture', NotebookPalette.purple, '🏠', 'ب__'),
    ('a word by its meaning', card(glyph: 'بيت', word: true, meaning: 'perhaps'), 'by meaning', NotebookPalette.orange, 'perhaps', 'ب__'),
    ('one sign by its meaning', card(glyph: '也', noSound: true, meaning: 'perhaps', sound: 'yě'), 'by meaning', NotebookPalette.orange, 'perhaps', 'yě'),
    ('a first letter', card(recallHint: '_at', meaning: 'an animal'), 'first letter', NotebookPalette.yellow, '_at', 'an animal'),
    ('another letter of a word', card(recallHint: 'c_t', meaning: 'an animal'), 'missing letter', NotebookPalette.yellow, 'c_t', 'an animal'),
  ]) {
    test(what, () {
      final theme = CardTheme.of(c);
      expect(theme.titleOf(c), title);
      expect(theme.color, color);
      expect(SpotContent.of(c).text, spot);
      expect(LiftHintContent.of(c)?.text, lift);
      if (c.hidesModel) {
        expect(SpotContent.of(c).text, isNot(c.target.glyph));
        expect(LiftHintContent.of(c)?.text, isNot(contains(c.target.glyph)));
      }
    });
  }

  test('a third of the letters are given, never all', () {
    expect(firstLetters('WORLD'), 'WO___');
    expect(firstLetters('мама'), 'ма__');
    expect(firstLetters('ab'), 'a_');
    expect(firstLetters('é'), '');
  });
}
