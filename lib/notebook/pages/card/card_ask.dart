/// The question of a card in words, one short sentence (`r2-card-kinds` D3).
/// It names the script and says what the clue is: a sound, a name, a meaning.
library;

import '../../../app/case_reason.dart';
import '../../../app/view_models.dart';
import '../../../grading/letter_case.dart';
import 'card_theme.dart';
import 'look_alikes.dart';

/// The words of the question that name its kind: under marker.
String askMarkOf(PromptCardView card) => switch (CardTheme.of(card)) {
  CardTheme.copy when card.fluencyStrip != null => 'in one easy go',
  CardTheme.copy => switch (card.level) {
    Assistance.demo || Assistance.trace => 'Trace',
    Assistance.coverWriteCompare => 'Look at',
    _ => 'Copy',
  },
  CardTheme.sound => 'sounds like',
  CardTheme.hear => 'Listen',
  CardTheme.name => signUse(card.target).isEmpty ? 'called' : 'for',
  CardTheme.meaning => card.isWord ? 'word for' : 'means',
  CardTheme.missing => card.isWord ? 'whole' : 'missing',
  CardTheme.reading => 'Read',
};

String askOf(PromptCardView card) {
  final t = card.target;
  final script = t.askName.isEmpty ? t.scriptName.replaceFirst(RegExp(r' \(.*\)$'), '') : t.askName;
  final what = '$script ${_nounOf(card)}';
  final base = card.isWord ? null : signBase(t.glyph);
  // The case cannot be known from a meaning or a sound.
  final said = card.isWord ? caseCue(t.glyph) : null, cue = said == null ? '' : ', $said';
  // "కా" is asked on its base, or nobody could know that the base is wanted.
  final write = base == null ? 'Write the $what' : 'Write $base with the $script sign';
  switch (CardTheme.of(card)) {
    case CardTheme.copy when card.fluencyStrip != null:
      return 'Write this $what in one easy go.';
    case CardTheme.copy:
      final twin = card.isWord ? null : falseTwinOf(t.glyph);
      final note = twin == null ? '' : ' It is not a Latin $twin.';
      return switch (card.level) {
        Assistance.demo || Assistance.trace => 'Trace this $what.$note',
        Assistance.coverWriteCompare => 'Look at this $what, then write it from memory.$note',
        _ => 'Copy this $what.$note',
      };
    case CardTheme.reading:
      return 'Read this, then write it in ${card.hand?.name ?? 'your own hand'}.';
    case CardTheme.hear:
      return 'Listen, then write the $what you hear$cue.';
    case CardTheme.name:
      return signUse(t).isEmpty ? '$write called:' : '$write for:';
    case CardTheme.meaning:
      return card.isWord ? '$write for${cue.isEmpty ? '' : ' this$cue'}:' : '$write that means:';
    case CardTheme.missing:
      final means = t.exampleMeaning.isEmpty ? '' : ' The word means “${t.exampleMeaning}”.';
      return 'Write the ${card.isWord ? 'whole word$cue' : 'missing $what'}.$means';
    case CardTheme.sound:
      if (card.isWord) return '$write that sounds like${cue.isEmpty ? '' : ' this$cue'}:';
      if (_which[t.glyph] case final which?) return '$write that sounds like this, $which:';
      final word = t.exampleTransliteration;
      if (word.isEmpty) return '$write that sounds like:';
      return _plain(word).contains(_plain(t.transliteration)) || t.exampleMeaning.isEmpty
          ? '$write that sounds like this, as in “$word”:'
          // 木 is ki, but its example is mokuyōbi.
          : '$write that sounds like this, used in the word for “${t.exampleMeaning}”:';
  }
}

/// Letters that share their sound with another and whose example does not
/// tell them apart.
const _which = {
  'σ': 'at the start or inside a word',
  'ς': 'at the end of a word',
  'ぢ': 'made from chi',
  'ヂ': 'made from chi',
  'づ': 'made from tsu',
  'ヅ': 'made from tsu',
  'を': 'after the object of a sentence',
  'ヲ': 'after the object of a sentence',
};

String _nounOf(PromptCardView card) {
  final t = card.target;
  if (card.isWord) return 'word';
  if (isStroke(t.glyph)) return 'stroke';
  if (t.scriptCode case 'Hans' || 'Hant') return 'character';
  if (t.scriptName.startsWith('Kanji')) return 'character';
  final r = t.glyph.runes;
  if (r.length == 1 && r.first >= 0xAC00 && r.first <= 0xD7A3) return 'syllable';
  if (r.length > 2 && r.any((c) => c == 0x94D || c == 0xC4D)) return 'joined letter';
  // The model is not in sight: which of the two forms is wanted.
  return card.hidesModel && turnedCase(t.glyph) != null && !isBig(t.glyph) ? 'small letter' : 'letter';
}

/// The letter under a vowel sign or dot that is taught on it ("క" of "కా"),
/// or null. A dot that makes another letter (क़) is not such a sign.
String? signBase(String glyph) {
  final r = glyph.runes.toList();
  if (r.length != 2) return null;
  final c = r.last;
  final sign =
      c >= 0x5B0 && c <= 0x5C7 || // Hebrew
      c >= 0x900 && c <= 0x903 || c >= 0x93E && c <= 0x94F || // Devanagari
      c >= 0xC00 && c <= 0xC03 || c >= 0xC3E && c <= 0xC56; // Telugu
  return sign ? String.fromCharCode(r.first) : null;
}

/// Without accents, for finding a sound inside a word.
String _plain(String s) {
  const from = 'āáàǎâīíìǐūúùǔüēéèěōóòǒýḥṣṭḍẓṃṇśṛḷ';
  const to = 'aaaaaiiiiuuuuueeeeooooyhstdzmnsrl';
  return s.toLowerCase().split('').map((c) {
    final i = from.indexOf(c);
    return i < 0 ? c : to[i];
  }).join();
}
