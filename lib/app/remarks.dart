/// Small remarks about a script, in a few words: not about this attempt, true
/// every time, and never a correction (`r4-feedback` D9). The catalogue is
/// section 6 of `docs/research/feedback-after-grading.md`.
library;

import '../grading/teacher_note.dart' show NoteId, TeacherNote;

/// The ballpoint drawing at the head of a remark (`remark_icons.dart`).
enum RemarkIcon {
  threeDots, toothDot, loopBack, penLift, dotUnderLine, tailUnderLine, tail, ringTwoDots, arrowLeft, fadingDots, //
  corner, gap, ruler, washingLine, mask, hat, twoDots, feather, humps, tick, hook, wave, twoTicks, ring, topLine, //
  twoArrows, box, stack, square, bigSmall, puff, bulb, dot,
}

class Remark {
  const Remark(this.id, this.script, this.text, this.icon, this.source, {this.about = '', this.inWords = false, this.when, this.after = const {}});

  final String id;

  /// Key of the script's grading, or the track for the marks of one language.
  final String script;

  /// At most 72 characters.
  final String text;
  final RemarkIcon icon;

  /// Where it was checked. Empty: not checked yet, and never shown.
  final String source;

  /// The letters it is about (empty: any writing of the script).
  final String about;

  /// It says something only of a whole word.
  final bool inWords;
  final bool Function(String text)? when;

  /// The faults it helps with, when they come back.
  final Set<NoteId> after;

  bool get checked => source.isNotEmpty;

  bool _touches(String text) => about.isEmpty || _lettersOf(text).any(about.contains);

  /// Whether [text] is something this is about.
  bool meets(String text) => (!inWords || text.runes.length > 1) && _touches(text) && (when?.call(text) ?? true);

  /// Whether it helps with the fault [n] of [text].
  bool helps(TeacherNote n, String text) =>
      after.contains(n.id) && _touches(n.letter ?? text) && (n.id != NoteId.readsAs || about.isEmpty || about.contains(n.other ?? ' '));
}

/// The remark for a card that asks for [text], met for the first time, or
/// null. [seen]: ids already shown to this learner.
Remark? firstRemark({required String script, required String track, required String text, required Set<String> seen, String? hand, List<Remark> from = remarks}) {
  final of = _scriptsOf(script, track, hand);
  for (final r in from) {
    if (r.checked && of.contains(r.script) && !seen.contains(r.id) && r.meets(text)) return r;
  }
  return null;
}

/// The remark that helps with the fault [n], or null: the one that is about
/// the fewest letters. [last] was shown on the card before.
Remark? remarkFor(TeacherNote n, {required String script, required String track, required String text, String? last, String? hand, List<Remark> from = remarks}) {
  final of = _scriptsOf(script, track, hand);
  Remark? best;
  int size(Remark r) => r.about.isEmpty ? 99 : r.about.length;
  for (final r in from) {
    if (!r.checked || r.id == last || !of.contains(r.script) || !r.helps(n, text)) continue;
    if (best == null || size(r) < size(best)) best = r;
  }
  return best;
}

/// Japanese is written with characters and kana. What is said of the printed
/// letters is not true of a second hand, which has remarks of its own.
Set<String> _scriptsOf(String script, String track, String? hand) => {
  if (hand == null) script,
  if (hand == null || track != script) track,
  if (track == 'jpan') ...['kana', 'hani'],
  if (hand != null) '$script@joined',
};

Iterable<String> _lettersOf(String text) sync* {
  for (final r in text.runes) {
    yield String.fromCharCode(r);
    // The letters inside a Korean block.
    if (r >= 0xAC00 && r <= 0xD7A3) {
      final i = r - 0xAC00;
      yield _hangFirst[i ~/ 588];
      yield _hangVowel[i % 588 ~/ 28];
      if (i % 28 > 0) yield _hangLast[i % 28 - 1];
    }
  }
}

const _hangFirst = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ';
const _hangVowel = 'ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ';
const _hangLast = 'ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ';

const _dots = {NoteId.dotMissing, NoteId.dotExtra, NoteId.dotsMisplaced, NoteId.marksHigh, NoteId.marksLow};
const _reads = {NoteId.readsAs};
const _place = {NoteId.tooHigh, NoteId.tooLow};
const _order = {NoteId.strokeOrder, NoteId.strokeDirection};
const _count = {NoteId.strokeCount, NoteId.oneStrokeTooMany};

const _bridge = 'docs/research/arabic-stroke-order/cursive-bridge.md';
const _pairs = 'lib/app/letter_differences.dart';
const _wiki = 'https://en.wikipedia.org/wiki/';

bool _twoTeeth(String t) => 'بتثني'.split('').fold(0, (n, c) => n + c.allMatches(t.substring(0, t.length - 1)).length) >= 2;
bool _endsInTail(String t) => 'سشصضلنىيجحخعغقم'.contains(t[t.length - 1]);
bool _pointed(String t) => t.runes.any((r) => r >= 0x05B0 && r <= 0x05C2);
bool _endsInSigma(String t) => t.endsWith('ς');
bool _accented(String t) => t.contains(RegExp('[άέήίόύώΐΰ]'));
bool _asks(String t) => t.endsWith(';') || t.endsWith('\u037E');
bool _han(String t) => t.runes.any((r) => r >= 0x4E00 && r <= 0x9FFF && r != 0x4E00 && r != 0x4E59);
bool _hump(String t) => 'ишлм'.split('').fold(0, (n, c) => n + c.allMatches(t).length) >= 2;
bool _consonant(String t) => t.runes.any((r) => r >= 0x0915 && r <= 0x0939);

/// In the order in which they are first told.
const remarks = <Remark>[
  // Arabic
  Remark('arab.rtl', 'arab', 'Arabic runs from right to left. So does your pen.', RemarkIcon.arrowLeft, '${_wiki}Arabic_alphabet'),
  Remark('arab.taMarbuta', 'arab', 'ة is ه with the two dots of ت. It only ends a word.', RemarkIcon.ringTwoDots, '${_wiki}T%C4%81%CA%BE_marb%C5%AB%E1%B9%ADa', about: 'ة', after: _dots),
  Remark('arab.dots', 'arab', 'The dots are the letter: ب ت ث differ only in them.', RemarkIcon.threeDots, '${_wiki}Arabic_alphabet', about: 'بتثنيجخذزشضظغفق', after: _dots),
  Remark('arab.dotUnder', 'arab', 'The dot of ب hangs under the line, clear of the body.', RemarkIcon.dotUnderLine, 'docs/research/feedback-after-grading.md 2.1', about: 'بي', after: {NoteId.marksHigh}),
  Remark('arab.bodyFirst', 'arab', 'Write the whole word first. Then go back and dot it.', RemarkIcon.loopBack, _bridge, about: 'بتثنيجخذزشضظغفق', inWords: true),
  Remark('arab.lift', 'arab', 'ا د ذ ر ز و never hold on to the next letter.', RemarkIcon.penLift, '${_wiki}Arabic_alphabet', about: 'ادذرزو', inWords: true),
  Remark('arab.tooth', 'arab', 'Inside a word ب ت ث ن ي are one small tooth. The dots say which.', RemarkIcon.toothDot, _bridge, about: 'بتثني', inWords: true, when: _twoTeeth, after: {NoteId.dotsMisplaced}),
  Remark('arab.tail', 'arab', 'Only the last letter of a word keeps its tail.', RemarkIcon.tail, _bridge, inWords: true, when: _endsInTail),
  Remark('arab.dip', 'arab', 'ر ز و dip under the line. د ذ stay on it.', RemarkIcon.tailUnderLine, '', about: 'رزودذ', after: _place),

  // Hebrew
  Remark('hebr.rtl', 'hebr', 'Hebrew runs from right to left, one letter at a time.', RemarkIcon.arrowLeft, '', inWords: true),
  Remark('hebr.hang', 'hebr', 'Hebrew letters hang from the top line, like washing.', RemarkIcon.washingLine, ''),
  Remark('hebr.corner', 'hebr', 'ד has a corner, ר is round. The corner is the difference.', RemarkIcon.corner, _pairs, about: 'דר', after: _reads),
  Remark('hebr.gap', 'hebr', 'ה has a gap at the top left. Close it and it reads as ח.', RemarkIcon.gap, _pairs, about: 'הח', after: _reads),
  Remark('hebr.length', 'hebr', 'Length tells them apart: י short, ו to the line, ן below it.', RemarkIcon.ruler, _pairs, about: 'יון', after: {..._reads, ..._place}),
  Remark('hebr.finals', 'hebr', 'Five letters change at the end of a word: ך ם ן ף ץ.', RemarkIcon.tail, '${_wiki}Hebrew_alphabet', about: 'ךםןףץ'),
  Remark('hebr.noPoints', 'hebr', 'Grown-ups leave the vowel points out. You may too.', RemarkIcon.fadingDots, '${_wiki}Hebrew_alphabet', inWords: true, when: _pointed),
  Remark('hebr.below', 'hebr', 'Only ק ך ן ף ץ go below the line. Only ל rises above.', RemarkIcon.tailUnderLine, '', about: 'קךןףץל', after: _place),

  // Cyrillic
  Remark('cyrl.friends', 'cyrl', 'Old faces, new sounds: в is v, н is n, р is r, с is s.', RemarkIcon.mask, '', about: 'внрс'),
  Remark('cyrl.hat', 'cyrl', 'The small hat makes й. Without it, it is и.', RemarkIcon.hat, _pairs, about: 'йи', after: {..._reads, NoteId.marksHigh, NoteId.marksLow}),
  Remark('cyrl.yo', 'cyrl', 'ё keeps its two dots here, though print often drops them.', RemarkIcon.twoDots, '', about: 'ё'),
  Remark('cyrl.tail', 'cyrl', 'One small tail turns ш into щ.', RemarkIcon.tail, _pairs, about: 'шщ', after: _reads),
  Remark('cyrl.soft', 'cyrl', 'ь has no sound of its own. It softens the letter before it.', RemarkIcon.feather, '', about: 'ь'),
  // Of the joined hand only, which the caller asks for by name.
  Remark('cyrl.m', 'cyrl@joined', 'In handwriting т is written like a Latin m.', RemarkIcon.mask, '${_wiki}Russian_cursive', about: 'т'),
  Remark('cyrl.humps', 'cyrl@joined', 'и ш л м look alike in handwriting. Count the humps.', RemarkIcon.humps, '${_wiki}Russian_cursive', inWords: true, when: _hump, after: {NoteId.letterUnclear, NoteId.stretch}),

  // Greek
  Remark('grek.friends', 'grek', 'Old faces, new sounds: ρ is r, ν is n, η is i.', RemarkIcon.mask, '', about: 'ρνη'),
  Remark('grek.nu', 'grek', 'ν has a pointed foot. With a round one it reads as υ.', RemarkIcon.corner, '', about: 'νυ', after: _reads),
  Remark('grek.sigma', 'grek', 'σ becomes ς at the end of a word.', RemarkIcon.tail, '${_wiki}Greek_orthography', when: _endsInSigma),
  Remark('grek.accent', 'grek', 'A word of two syllables or more carries one accent mark.', RemarkIcon.tick, '${_wiki}Greek_orthography', inWords: true, when: _accented),
  Remark('grek.question', 'grek', 'The Greek question mark looks like a semicolon.', RemarkIcon.hook, '${_wiki}Greek_orthography', when: _asks),

  // Latin, and the marks of each language
  Remark('latn.heights', 'latn', 'Letters come in three kinds: small a, tall d, tailed g.', RemarkIcon.ruler, '', after: _place),
  Remark('latn.dotLast', 'latn', 'i and j get their dot last, when the word is written.', RemarkIcon.dot, '', about: 'ij', inWords: true),
  Remark('es.ene', 'latn-es', 'The wave makes ñ a letter of its own, after n.', RemarkIcon.wave, '', about: 'ñ'),
  Remark('es.accent', 'latn-es', 'The accent shows the stressed syllable: papá is not papa.', RemarkIcon.tick, '', about: 'áéíóú'),
  Remark('es.open', 'latn-es', 'Spanish opens a question too: ¿ comes first, upside down.', RemarkIcon.hook, '', about: '¿¡'),
  Remark('fr.accents', 'latn-fr', 'é and è are two sounds. The lean of the accent says which.', RemarkIcon.twoTicks, '', about: 'éè'),
  Remark('fr.cedilla', 'latn-fr', 'The small hook keeps c soft before a, o and u: ça.', RemarkIcon.hook, '', about: 'ç'),
  Remark('de.umlaut', 'latn-de', 'Two dots change the sound: schon is not schön.', RemarkIcon.twoDots, '', about: 'äöü'),
  Remark('de.eszett', 'latn-de', 'ß is a sharp s. It never starts a word.', RemarkIcon.ring, '', about: 'ß'),

  // Devanagari
  Remark('deva.line', 'deva', 'The line on top runs along every letter of a word.', RemarkIcon.topLine, '${_wiki}Devanagari', after: {NoteId.headlineMissing}),
  Remark('deva.a', 'deva', 'Each consonant carries a short a unless a sign changes it.', RemarkIcon.ring, '${_wiki}Inherent_vowel', when: _consonant),
  Remark('deva.hang', 'deva', 'The letters hang from the top line, not on a line below.', RemarkIcon.washingLine, '', inWords: true),
  Remark('deva.gap', 'deva', 'A gap in the top line makes another letter: घ ध, म भ.', RemarkIcon.gap, _pairs, about: 'धभघम', after: _reads),
  Remark('deva.before', 'deva', 'The sign ि is written before its letter and spoken after it.', RemarkIcon.loopBack, '', about: 'ि'),
  Remark('deva.dot', 'deva', 'The dot on top is a soft n or m, through the nose.', RemarkIcon.dot, '', about: 'ं'),

  // Chinese characters
  Remark('hani.square', 'hani', 'Every character fills the same square, few strokes or many.', RemarkIcon.square, ''),
  Remark('hani.order', 'hani', 'Top before bottom, left before right.', RemarkIcon.twoArrows, '${_wiki}Stroke_order', when: _han, after: _order),
  Remark('hani.door', 'hani', 'Fill the box first. Then close the door at the bottom.', RemarkIcon.box, '${_wiki}Stroke_order', about: '日国目田回四困因园图', after: _order),
  Remark('hani.count', 'hani', 'One stroke more is another character: 二 two, 三 three.', RemarkIcon.stack, 'lib/grading/word_grader.dart', about: '二三', after: _count),
  Remark('hani.length', 'hani', 'Which line is longer decides: 土 earth, 士 scholar.', RemarkIcon.ruler, _pairs, about: '土士', after: _reads),
  Remark('hani.dot', 'hani', 'One dot changes it: 大 big, 太 too much, 犬 dog.', RemarkIcon.dot, _pairs, about: '大太犬', after: {..._reads, ..._count}),

  // Kana
  Remark('kana.ticks', 'kana', 'Two small ticks make the sound voiced: か ka, が ga.', RemarkIcon.twoTicks, '${_wiki}Dakuten_and_handakuten', about: 'がぎぐげござじずぜぞだぢづでどばびぶべぼガギグゲゴザジズゼゾダヂヅデドバビブベボ', after: {NoteId.marksHigh, NoteId.marksLow, NoteId.dotMissing}),
  Remark('kana.ring', 'kana', 'A small ring turns は ha into ぱ pa.', RemarkIcon.ring, '${_wiki}Dakuten_and_handakuten', about: 'ぱぴぷぺぽパピプペポ', after: {NoteId.marksHigh, NoteId.marksLow, NoteId.dotMissing}),
  Remark('kana.small', 'kana', 'Small っ is not つ. It doubles the sound that follows.', RemarkIcon.bigSmall, '${_wiki}Sokuon', about: 'っッ'),
  Remark('kana.shiTsu', 'kana', 'シ: dashes one below the other. ツ: side by side.', RemarkIcon.stack, _pairs, about: 'シツ', after: _reads),
  Remark('kana.soN', 'kana', 'ソ comes down from the top. ン rises from the bottom.', RemarkIcon.twoArrows, '', about: 'ソン', after: _reads),
  Remark('kana.endings', 'jpan', 'Stop, hook or sweep: how a stroke ends is style, not spelling.', RemarkIcon.tail, '', when: _han),

  // Hangul
  Remark('hang.king', 'hang', 'Hangul was made on purpose in the 1440s, to be easy to learn.', RemarkIcon.bulb, '${_wiki}Hangul'),
  Remark('hang.block', 'hang', 'Letters stack into one square for each syllable.', RemarkIcon.square, '${_wiki}Hangul', when: _block),
  Remark('hang.ieung', 'hang', 'ㅇ is silent at the start of a block and ng at the bottom.', RemarkIcon.ring, '${_wiki}Hangul', about: 'ㅇ'),
  Remark('hang.side', 'hang', 'The side of the short line is the vowel: ㅏ a, ㅓ eo.', RemarkIcon.ruler, _pairs, about: 'ㅏㅓ', after: _reads),
  Remark('hang.puff', 'hang', 'One line more adds a puff of air: ㄱ g, ㅋ k.', RemarkIcon.puff, '${_wiki}Hangul', about: 'ㄱㅋㅌㅊㅍ', after: {..._reads, NoteId.missingPart}),
  Remark('hang.double', 'hang', 'Doubled letters are said tense: ㄲ ㄸ ㅃ ㅆ ㅉ.', RemarkIcon.stack, '${_wiki}Hangul', about: 'ㄲㄸㅃㅆㅉ'),
];

bool _block(String t) => t.runes.any((r) => r >= 0xAC00 && r <= 0xD7A3);
