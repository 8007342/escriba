/// What can be asked for, made from the sentences as they ship: a whole word
/// where one letter of it is missing (`r4-pace` D8), and several words and
/// small sentences (`r2-scribbles` D3): a gap that grows over its neighbours, and the
/// short related sentence asked for whole.
library;

import 'face.dart';
import 'hints.dart' show noteLanguage;
import 'misspell.dart' show isRude;
import 'model.dart';
import 'mulberry.dart';

/// Where whole sentences are asked for: the word grader reads them there
/// (`tool/scribbles/sentence_grading_test.dart`). Take a language out and it
/// stops at several words.
const Set<String> wholeSentencesIn = {'en', 'es', 'fr', 'he', 'ko'};

/// Added to the number of the sentence it is made from, for the bits of
/// `scribble.done`.
const int _wider = 4096, _whole = 8192;

/// [shipped], with what can be made from them; none asks for a letter. [understood]: the languages a small
/// sentence can be explained in.
List<ScribbleSentence> withSteps(List<ScribbleSentence> shipped, List<String> understood) {
  final whole = <String>{}, all = [for (final s in shipped) ?wordOf(s)];
  return [
    ...all,
    for (final s in all) ?wider(s),
    if (all.isNotEmpty && wholeSentencesIn.contains(all.first.lang))
      for (final s in all)
        if (wholeOf(s, understood) case final w?)
          if (whole.add(w.answer)) w,
  ];
}

/// [s] with the whole word missing where it asks for a letter of it. It stays
/// the same sentence, with its id and number: what was answered is answered.
/// Null where the word cannot be told (Japanese has few spaces) or is long.
ScribbleSentence? wordOf(ScribbleSentence s) {
  if (!s.isLetter) return s;
  final [before, after] = s.text.split('{}');
  var a = RegExp(r'[\p{L}\p{M}ー]*$', unicode: true).stringMatch(before)!;
  var b = RegExp(r'^[\p{L}\p{M}ー]*', unicode: true).stringMatch(after)!;
  if (s.lang == 'ja') {
    // The particle after it stays printed.
    final tail = RegExp(r'(?:には|では|から|まで|[のはがをにでともへ])$').firstMatch(b);
    if (tail != null && a.runes.length + 1 + tail.start >= 2) b = b.substring(0, tail.start);
  }
  final word = '$a${s.answer}$b';
  if (word.runes.length > (ScribbleFace.of(s.lang).square ? 5 : 12)) return null;
  return _made(
    s,
    ScribbleTask.word,
    number: s.number,
    id: s.id,
    text: '${before.substring(0, before.length - a.length)}{}${after.substring(b.length)}',
    answer: word,
    title: s.title,
    gloss: s.gloss,
    words: s.words,
    related: s.related,
    reading: s.reading,
  );
}

final _onlyLetters = RegExp(r'^[\p{L}\p{M}]+$', unicode: true);

/// [s] with the word before or after its gap to write too, or both (null: none
/// stands there alone).
ScribbleSentence? wider(ScribbleSentence s) {
  if (s.isLetter || !_onlyLetters.hasMatch(s.answer)) return null;
  final [before, after] = s.text.split('{}');
  // One space on the same line, and nothing but letters behind it.
  final left = RegExp(r'(?:^|[\s¿¡«"“「(])([^\s¿¡«"“「(]+) $').firstMatch(before)?.group(1);
  final right = RegExp(r'^ ([^\s]+?)(?=$|[\s.,!?:;…»"”」)،؟؛、。])').firstMatch(after)?.group(1);
  final l = left != null && _onlyLetters.hasMatch(left) ? left : null;
  final r = right != null && _onlyLetters.hasMatch(right) ? right : null;
  if (l == null && r == null) return null;
  final options = [
    if (l != null && r != null) (l, r),
    if (l != null) (l, ''),
    if (r != null) ('', r),
  ].where((o) {
    final long = o.$1.length + o.$2.length;
    final square = ScribbleFace.of(s.lang).square;
    return s.answer.length + long <= (square ? 7 : 15) && long >= (square ? 1 : 2);
  }).toList();
  if (options.isEmpty) return null;
  final (a, b) = options[hashText(s.id) % options.length];
  return _made(
    s,
    ScribbleTask.words,
    number: _wider + s.number,
    id: '${s.id}+',
    text: '${before.substring(0, before.length - (a.isEmpty ? 0 : a.length + 1))}{}${after.substring(b.isEmpty ? 0 : b.length + 1)}',
    answer: [if (a.isNotEmpty) a, s.answer, if (b.isNotEmpty) b].join(' '),
    title: s.title,
    gloss: s.gloss,
    words: s.words,
    related: s.related,
    reading: s.reading,
  );
}

/// The related sentence of [s], to be written whole. What it means stands
/// above it, or its words in another order for who understands nothing else.
ScribbleSentence? wholeOf(ScribbleSentence s, List<String> understood) {
  final from = s.related;
  if (from == null) return null;
  final m = RegExp(r'^([¿¡]*)(.+?)([.!?…]*)$').firstMatch(from.text.trim());
  final asked = m?.group(2);
  if (asked == null) return null;
  final words = asked.split(' ');
  if (words.length < 2 || words.length > 6 || !words.every(_onlyLetters.hasMatch) || isRude(s.lang, asked)) return null;
  final meaning = from.meanings[noteLanguage(s.lang, understood)] ?? '';
  final r = Mulberry32.stream(s.number, 'mixed');
  var mixed = words;
  for (var i = 0; i < 8 && mixed.join() == words.join(); i++) {
    mixed = r.shuffled(words);
  }
  if (meaning.isEmpty && mixed.join() == words.join()) return null;
  return _made(
    s,
    ScribbleTask.sentence,
    number: _whole + s.number,
    id: '${s.id}.',
    text: '${m!.group(1)}{}${m.group(3)}',
    answer: asked,
    title: meaning.isEmpty ? mixed.map((w) => w.toLowerCase()).join(' / ') : meaning,
    kind: 'saying',
  );
}

ScribbleSentence _made(
  ScribbleSentence s,
  ScribbleTask asks, {
  required int number,
  required String id,
  required String text,
  required String answer,
  String? title,
  String? kind,
  String? reading,
  Map<String, String> gloss = const {},
  List<Glossed> words = const [],
  Glossed? related,
}) => ScribbleSentence(
  lang: s.lang,
  number: number,
  id: id,
  text: text,
  answer: answer,
  asks: asks,
  kind: kind ?? s.kind,
  topics: s.topics,
  level: s.level,
  mood: s.mood,
  title: title,
  reading: reading,
  gloss: gloss,
  words: words,
  related: related,
  tags: s.tags,
  avoid: s.avoid,
);
