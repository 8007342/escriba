/// What a card asks for, how it looks, and its clue (`r2-card-kinds` D2 to
/// D4). Derived from the card alone: the planner knows nothing of it.
library;

import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';

/// The kinds of question. Each has its own icon (`kind_icons.dart`), marker
/// and wording (`card_ask.dart`). The markers keep clear of the yellow, green
/// and red of the feedback; icon, form and words tell the kinds apart
/// without colour.
enum CardTheme {
  /// The model is in sight.
  copy('copy it', Color(0xFF9FD8F5)),

  /// A sound, spelled in Latin letters.
  sound('by its sound', Color(0xFFD9B8FF)),

  /// Said aloud, nothing written.
  hear('by ear', Color(0xFF8DE0D0)),

  /// What the letter is called.
  name('by its name', Color(0xFFFFA8C8)),

  /// A word of a language the learner understands.
  meaning('by its meaning', Color(0xFFFFBE85)),

  /// A word with a gap.
  missing('missing letter', Color(0xFFDDBF98)),

  /// Shown in the script's other hand.
  reading('read it', Color(0xFFC6CDD9));

  const CardTheme(this._title, this.color);

  final String _title;

  /// The marker: the title's underline and the spot's swash.
  final Color color;

  static CardTheme of(PromptCardView card) {
    final t = card.target;
    if (card.isReading) return reading;
    // The strip shows what to write in each of its cells.
    if (!card.hidesModel || card.fluencyStrip != null) return copy;
    if (card.isDictation) return hear;
    if (card.isWord) {
      if (t.exampleMeaning.isNotEmpty) return meaning;
      if (t.transliteration.isNotEmpty) return sound;
      // Nothing to say or to translate: its first letters.
      return firstLetters(t.glyph).isEmpty ? hear : missing;
    }
    if (t.recallHint.isNotEmpty) return missing;
    if (card.hidesTransliteration && t.exampleMeaning.isNotEmpty) {
      // The meaning is that of the example, not of the letter.
      if (t.exampleWord.isEmpty || t.exampleWord == t.glyph) return meaning;
      if (t.exampleWord.contains(t.glyph)) return missing;
    }
    if (spokenName(t).isNotEmpty && !_nameIsSound(t)) return name;
    return t.transliteration.isEmpty ? hear : sound;
  }

  String titleOf(PromptCardView card) => switch (this) {
    copy when card.fluencyStrip != null => 'write it fluently',
    // As the sentence below says it.
    copy => '${card.level == Assistance.demo || card.level == Assistance.trace ? 'trace' : 'copy'} a ${card.isWord ? 'word' : 'letter'}',
    missing when card.isWord => 'missing letters',
    _ => _title,
  };
}

final _latinOnly = RegExp(r'^[\u0000-\u036F\u1E00-\u1EFF\u2010-\u203A]*$');
final _described = RegExp(r'^\((.+)\)$');

/// The letter's name in Latin letters ("alif"), never the letter itself:
/// empty when its name would show it.
String spokenName(TargetGlyphView t) {
  final whole = t.name.trim();
  // "(doubles next consonant)": no name, but what the sign does.
  if (_described.hasMatch(whole)) return signUse(t);
  final open = whole.indexOf('(');
  // "دال (dāl)" is called dāl; "ta (retroflex)" is not called retroflex.
  final roman = open > 0 && !_latinOnly.hasMatch(whole.substring(0, open)) ? RegExp(r'\((.+)\)').firstMatch(whole)?.group(1) : null;
  final name = roman ?? whole;
  return name.toLowerCase().contains(t.glyph.toLowerCase()) ? '' : name;
}

/// What a sign without a sound does ("doubles next consonant"), or empty.
String signUse(TargetGlyphView t) => switch (_described.firstMatch(t.name.trim())?.group(1)) {
  null => '',
  'none' => 'no vowel',
  'modifier' => 'a sound from another language',
  final use => use,
};

/// The name is only how it sounds ("a", "ka"), as in kana. The names of
/// Hebrew vowel signs and of Chinese strokes are not sounds.
bool _nameIsSound(TargetGlyphView t) {
  if (t.scriptCode == 'Hebr' || isStroke(t.glyph) || signUse(t).isNotEmpty) return false;
  final name = spokenName(t);
  return name == t.transliteration || t.transliteration.split('/').any((s) => s.trim() == name);
}

/// One of the strokes that Han characters are made of (㇀).
bool isStroke(String glyph) => glyph.runes.length == 1 && glyph.runes.first >= 0x31C0 && glyph.runes.first <= 0x31EF;

/// What the spot shows.
class SpotContent {
  const SpotContent(this.text, {this.native = false, this.size = 1.0});

  /// Empty: it is only heard.
  final String text;

  /// In the script and hand of the card.
  final bool native;

  /// In rule spacings.
  final double size;

  static SpotContent of(PromptCardView card) {
    final t = card.target;
    return switch (CardTheme.of(card)) {
      CardTheme.copy || CardTheme.reading => SpotContent(t.glyph, native: true, size: 1.5),
      CardTheme.missing => SpotContent(gapOf(card), native: true, size: 1.4),
      CardTheme.name => SpotContent(spokenName(t)),
      CardTheme.meaning => SpotContent(t.exampleMeaning),
      CardTheme.sound => SpotContent('“${t.transliteration}”'),
      CardTheme.hear => const SpotContent(''),
    };
  }
}

/// The word with a gap on a [CardTheme.missing] card.
String gapOf(PromptCardView card) {
  final t = card.target;
  if (card.isWord) return firstLetters(t.glyph);
  return t.recallHint.isNotEmpty ? t.recallHint : t.exampleWord.replaceAll(t.glyph, '_');
}

/// The pencil line where the hand rests: found by lifting it, never needed,
/// not counted as help.
class LiftHintContent {
  const LiftHintContent(this.text, {this.native = false});

  final String text;
  final bool native;

  static LiftHintContent? of(PromptCardView card) {
    final t = card.target;
    final meaning = t.exampleMeaning;
    // A name in brackets is the same name.
    String join(Iterable<String> parts) =>
        {for (final p in parts) if (p.isNotEmpty) p.replaceAll(RegExp(r'^\(|\)$'), ''): p}.values.join(' · ');
    final (text, native) = switch (CardTheme.of(card)) {
      CardTheme.reading => ('', false),
      CardTheme.copy => (card.isWord ? meaning : join([spokenName(t), t.transliteration]), false),
      // A sound alone may belong to several letters.
      CardTheme.hear => (t.recallHint.isEmpty ? meaning : [t.recallHint, if (meaning.isNotEmpty) '= $meaning'].join(' '), false),
      CardTheme.sound || CardTheme.name => switch (t.exampleTransliteration) {
        '' => (meaning, false),
        final word => ('as in $word', false),
      },
      CardTheme.meaning => switch (firstLetters(t.glyph)) {
        '' => (t.transliteration, false),
        final letters => (letters, true),
      },
      // The meaning is in the question.
      CardTheme.missing => (card.isWord ? '' : t.transliteration, false),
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
