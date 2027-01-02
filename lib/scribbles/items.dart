import 'model.dart';

/// The learner's item a right answer to [s] counts for, by the app's own key:
/// `word.<track>.<text>` (or a character's, for one kanji). [exists]: the app teaches
/// this key. Null when the answer is nothing the app teaches as it stands
/// ("shoe" is not the taught word "shoes").
String? scribbleItemKey(ScribbleSentence s, String track, bool Function(String key) exists) {
  final item = s.item;
  if (item != null && exists(item)) return item;
  // Several words are not one.
  if (s.isLetter || s.task != ScribbleTask.word) return null;
  for (final text in {s.answer, s.answer.toLowerCase()}) {
    final key = 'word.$track.$text';
    if (exists(key)) return key;
  }
  // One kanji is taught as a character, not as a word.
  if (track == 'jpan' && s.answer.runes.length == 1) {
    final key = 'jpan-kanji.u${s.answer.runes.single.toRadixString(16)}';
    if (exists(key)) return key;
  }
  return null;
}
