/// What a card asks for, how it looks, and its clue (`nf-practice-page` D3,
/// D2, D6). Derived from the card alone: the planner knows nothing of it.
library;

import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/theme.dart';
import '../recall_cue.dart';

enum CardTheme {
  letter('a letter', NotebookPalette.yellow),
  word('a word', NotebookPalette.lime),
  sound('by ear', NotebookPalette.blue),
  name('by name', NotebookPalette.pink),
  meaning('by meaning', NotebookPalette.orange),
  picture('by picture', NotebookPalette.purple),
  initial('first letter', NotebookPalette.yellow),
  reading('read it', NotebookPalette.blue);

  const CardTheme(this._title, this.color);

  final String _title;

  /// Of the title's underline and the spot's swash.
  final Color color;

  static CardTheme of(PromptCardView card) {
    final t = card.target;
    if (card.isReading) return reading;
    if (!card.hidesModel) return card.isWord ? word : letter;
    if (card.isDictation) return sound;
    final asksMeaning = card.isWord || card.hidesTransliteration;
    if (!card.isWord && t.recallHint.isNotEmpty) return initial;
    if (asksMeaning && t.exampleMeaning.isNotEmpty) return recallCue(t.exampleMeaning) == '?' ? meaning : picture;
    if (!card.isWord && spokenName(t).isNotEmpty) return name;
    return sound;
  }

  /// The title of [card]: a gap elsewhere than at the start is not a first
  /// letter.
  String titleOf(PromptCardView card) =>
      this == initial && !card.target.recallHint.startsWith('_') ? 'missing letter' : _title;
}

/// The letter's name in Latin letters ("alif"), never the letter itself:
/// empty when its name would show it.
String spokenName(TargetGlyphView t) {
  final roman = RegExp(r'\((.+)\)').firstMatch(t.name)?.group(1);
  final name = roman ?? t.name;
  return name.toLowerCase().contains(t.glyph.toLowerCase()) ? '' : name;
}

/// What the spot shows.
class SpotContent {
  const SpotContent(this.text, {this.native = false, this.note = false, this.size = 1.0});

  final String text;

  /// In the script and hand of the card.
  final bool native;

  /// After a drawn note: it is asked by its sound.
  final bool note;

  /// In rule spacings.
  final double size;

  static SpotContent of(PromptCardView card) {
    final t = card.target;
    return switch (CardTheme.of(card)) {
      CardTheme.letter || CardTheme.word || CardTheme.reading => SpotContent(t.glyph, native: true, size: 1.5),
      CardTheme.initial => SpotContent(t.recallHint, native: true, size: 1.5),
      CardTheme.name => SpotContent(spokenName(t)),
      CardTheme.meaning => SpotContent(t.exampleMeaning),
      CardTheme.picture => SpotContent(recallCue(t.exampleMeaning), size: 1.4),
      CardTheme.sound => SpotContent(
        card.isDictation || card.hidesTransliteration || t.transliteration.isEmpty ? '' : '“${t.transliteration}”',
        note: true,
      ),
    };
  }
}

/// The pencil line under the box: found by lifting the hand, never needed,
/// not counted as help.
class LiftHintContent {
  const LiftHintContent(this.text, {this.native = false});

  final String text;
  final bool native;

  static LiftHintContent? of(PromptCardView card) {
    final t = card.target;
    final meaning = t.exampleMeaning;
    final picture = recallCue(meaning);
    // A name in brackets is the same name.
    String join(Iterable<String> parts) =>
        {for (final p in parts) if (p.isNotEmpty) p.replaceAll(RegExp(r'^\(|\)$'), ''): p}.values.join(' · ');
    final (text, native) = switch (CardTheme.of(card)) {
      CardTheme.reading => ('', false),
      CardTheme.letter => (join([spokenName(t), t.transliteration]), false),
      CardTheme.word => ([meaning, if (picture != '?') picture].join(' '), false),
      // A sound alone may belong to several letters.
      CardTheme.sound => (t.recallHint.isEmpty ? meaning : [t.recallHint, if (meaning.isNotEmpty) '= $meaning'].join(' '), false),
      CardTheme.name => switch (t.exampleTransliteration) {
        '' => (meaning, false),
        final word => ('as in $word', false),
      },
      CardTheme.meaning || CardTheme.picture => switch (firstLetters(t.glyph)) {
        '' => (t.transliteration, false),
        final letters => (letters, true),
      },
      CardTheme.initial => (meaning, false),
    };
    return text.trim().isEmpty ? null : LiftHintContent(text, native: native);
  }
}

/// The first third of [word], then one "_" for each letter left ("WO___").
/// Empty for a single letter, which it would give away.
String firstLetters(String word) {
  final letters = word.characters.where((c) => c.trim().isNotEmpty).length;
  if (letters < 2) return '';
  var shown = (letters / 3).ceil();
  return [
    for (final c in word.characters)
      if (c.trim().isEmpty) c else if (shown-- > 0) c else '_',
  ].join();
}
