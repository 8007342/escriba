/// Every sentence the teacher writes on a checked attempt, in one place and
/// with its parameters, so that they can be translated. Which one is written
/// is decided by `lib/grading/teacher_note.dart`.
///
/// Rules (`docs/research/handwriting-feedback.md`): say what is seen and what
/// to do, one thing, in plain words, and in at most [longestNote] characters,
/// which is two lines on a phone.
library;

import '../grading/teacher_note.dart';
import 'letter_differences.dart';

const longestNote = 72;

/// Shown when an attempt was judged before it looked finished.
const unfinishedHint = 'It looks unfinished. Write the rest of it.';

/// A letter that is known and was written so that it could be missed.
const untidyHint = 'I can read it. Compare the shape with the model.';

/// By [NoteId]. `.letter`: of a letter in a word, named; `.word`: of a word;
/// `.one`, `.none`: with that number. Parameters: `{asked}` the letter asked,
/// `{letter}` the letter of a word, `{other}` what it looks like, `{want}` and
/// `{have}` numbers, `{where}` one of [_where].
const noteTexts = <String, String>{
  'tapOnly': 'That is only a tap. Write the whole letter.',
  'tapOnly.word': 'That is only a tap. Write the whole word.',
  'unreadInk': 'The faint ink is outside the box. Write inside it.',
  'scribble': 'There are extra lines over it. Write it once, cleanly.',
  'readsAs': 'This reads as {other}, not {asked}.',
  'readsAs.letter': 'This {letter} reads as {other}.',
  // Added to the two above where no difference is known.
  'readsAs.compare': 'Compare it with the green model.',
  'dotMissing': 'This letter has {want} dots{where}. You wrote {have}.',
  'dotMissing.one': 'This letter has one dot{where}. Add it.',
  'dotMissing.none': 'This letter has {want} dots{where}. Add them.',
  'dotMissing.word': 'There are dots missing. Add them in the red ring.',
  'dotMissing.word.nowhere': 'This word needs {want} dots. You wrote {have}.',
  'dotExtra': 'This letter has {want} dots{where}. You wrote {have}.',
  'dotExtra.one': 'This letter has one dot{where}. You wrote {have}.',
  'dotExtra.none': 'This letter has no dots. Leave them out.',
  'dotExtra.word': 'There are too many dots. Leave out the ringed ones.',
  'dotExtra.word.nowhere': 'This word needs {want} dots. You wrote {have}.',
  'dotsMisplaced': 'The dots sit on the wrong letter. Move them into the ring.',
  'dotsCheck': 'Check the dots.',
  'strokeCount': 'Write it in {want} strokes. You used {have}.',
  'strokeCount.one': 'Write it in one stroke. You used {have}.',
  'strokeCount.letter': 'Write {letter} in {want} strokes. You used {have}.',
  'strokeCount.letter.one': 'Write {letter} in one stroke. You used {have}.',
  'oneStrokeTooMany': 'It has only {want} strokes. You wrote {have}.',
  'oneStrokeTooMany.one': 'It has only one stroke. You wrote {have}.',
  'oneStrokeTooMany.letter': '{letter} has only {want} strokes. You wrote {have}.',
  'oneStrokeTooMany.letter.one': '{letter} has only one stroke. You wrote {have}.',
  'headlineMissing': 'The top line is missing. Draw it over the whole letter.',
  'outOfPlace': 'The ringed part is out of place. Put it on the dashed line.',
  'outOfPlace.letter': 'A part of {letter} is out of place. Put it on the dashed line.',
  'missingPart': 'One part is not there yet. Add the dashed line.',
  'missingPart.letter': '{letter} is missing a part. Add the dashed line.',
  'extraPart': 'The ringed line does not belong here. Leave it out.',
  'extraPart.letter': 'The ringed line is not part of {letter}. Leave it out.',
  // Proven causes. `.above`, `.below`: where the dots belong; `.mark`: of other
  // scripts; `.word`: of an Arabic word.
  'marksHigh': 'The dots sit too high. Move them to the dashed ring.',
  'marksHigh.one': 'The dot sits too high. Move it to the dashed ring.',
  'marksHigh.below': 'The dots sit too high. Put them lower, clear of the letter.',
  'marksHigh.below.one': 'The dot sits too high. Put it lower, clear of the letter.',
  'marksHigh.above': 'The dots sit too high. Bring them down, closer to the letter.',
  'marksHigh.above.one': 'The dot sits too high. Bring it down, closer to the letter.',
  'marksHigh.mark': 'The small mark sits too high. Move it to the dashed ring.',
  'marksHigh.word': 'The ringed dots sit too high. Bring them down to the dashed ring.',
  'marksHigh.word.one': 'The ringed dot sits too high. Bring it down to the dashed ring.',
  'marksLow': 'The dots sit too low. Move them to the dashed ring.',
  'marksLow.one': 'The dot sits too low. Move it to the dashed ring.',
  'marksLow.below': 'The dots sit too low. Bring them up, closer to the letter.',
  'marksLow.below.one': 'The dot sits too low. Bring it up, closer to the letter.',
  'marksLow.above': 'The dots sit too low. Lift them clear of the letter.',
  'marksLow.above.one': 'The dot sits too low. Lift it clear of the letter.',
  'marksLow.mark': 'The small mark sits too low. Move it to the dashed ring.',
  'marksLow.word': 'The ringed dots sit too low. Lift them up to the dashed ring.',
  'marksLow.word.one': 'The ringed dot sits too low. Lift it up to the dashed ring.',
  'narrow': 'It is too narrow to read. Make it as wide as the model.',
  'narrow.letter': 'The {letter} is too narrow to read. Make it as wide as the model.',
  'wide': 'It is too wide to read. Make it as narrow as the model.',
  'wide.letter': 'The {letter} is too wide to read. Make it as narrow as the model.',
  'tooHigh.red': 'Up here it reads as {other}. Bring it down to the line.',
  'tooLow.red': 'Down here it reads as {other}. Lift it up to the line.',
  'strokeShort': 'The ringed stroke is too short. Carry it to its end.',
  'letterUnclear': 'The {letter} is not clear yet. Compare it with the green model.',
  // Big and small letters. `{word}` the word as it is spelt, `{in}` its
  // language.
  'case.card': 'That is the big {other}. This card asks for the small {asked}.',
  'case.sentence': 'A sentence starts with a big letter: {word}.',
  'case.country': '{word} is a country, so it starts with a big {letter}.',
  'case.name': '{word} is a name, so it starts with a big {letter}.',
  'case.day': 'In {in}, days start with a big letter: {word}.',
  'case.month': 'In {in}, months start with a big letter: {word}.',
  'case.language': 'In {in}, languages start with a big letter: {word}.',
  'case.pronoun': 'In {in}, the word I is always big.',
  'case.big': 'Here the {letter} is a big one: {word}.',
  'case.small': 'I can read it. Here {word} starts with a small {letter}.',
  'case.smallDay': 'In {in}, days start with a small letter: {word}.',
  'case.smallMonth': 'In {in}, months start with a small letter: {word}.',
  'case.smallLanguage': 'In {in}, languages start with a small letter: {word}.',
  'case.inside': 'Inside a word the {letter} is small: {word}.',
  'case.allBig': 'I can read your big letters. In small ones it is {word}.',
  'case.onlyFirst': 'I can read it. Only the first letter is big: {word}.',
  'letterMissing': 'The {letter} is missing. Write the word again with it.',
  'stretch': 'The underlined part is not right yet. Follow the green model.',
  'strokeDirection': 'This stroke runs backwards. Start at the dot.',
  'strokeDirection.letter': 'A stroke of {letter} runs backwards. Start at the dot.',
  'strokeOrder': 'The marked stroke should be number {want}.',
  'strokeOrder.letter': 'In {letter}, the marked stroke is number {want}.',
  'different': 'This is not right yet. Compare it with the green model.',
  'cannotTell': 'I cannot tell what is off. Write over the model once.',
  'traceOnce': 'Let us do this one together. Write over the model once.',
  'letGo': 'Enough of this one for now. It will come back.',
  // The same fault again, said another way.
  'again.dotMissing': 'Still short of dots. They go in the red ring.',
  'again.dotMissing.one': 'The dot is still missing. It goes in the red ring.',
  'again.dotExtra': 'Still too many dots. Leave out what is ringed.',
  'again.dotsMisplaced': 'The dots are still on the wrong letter. Move them into the ring.',
  'again.marksHigh': 'The dots are still too high. Follow the arrow.',
  'again.marksHigh.one': 'The dot is still too high. Follow the arrow.',
  'again.marksHigh.mark': 'The small mark is still too high. Follow the arrow.',
  'again.marksLow': 'The dots are still too low. Follow the arrow.',
  'again.marksLow.one': 'The dot is still too low. Follow the arrow.',
  'again.marksLow.mark': 'The small mark is still too low. Follow the arrow.',
  'again.readsAs': 'It still reads as {other}. Look at the green model.',
  'again.readsAs.letter': 'The {letter} still reads as {other}. Look at the green model.',
  'again.tooHigh': 'Still too high: it reads as {other}. Down to the line.',
  'again.tooLow': 'Still too low: it reads as {other}. Up to the line.',
  'again.missingPart': 'The dashed part is still missing. Add it.',
  'again.extraPart': 'The ringed line is still there. Leave it out.',
  'again.narrow': 'Still too narrow. Match the width of the green model.',
  'again.wide': 'Still too wide. Match the width of the green model.',
  'again.letterUnclear': 'The {letter} is still not clear. Write it like the green one.',
  'again.letterMissing': 'The {letter} is still missing. The green model shows its place.',
  'again.stretch': 'That part is still not right. Look where you leave the model.',
  'again.different': 'Still not right. Look where your ink leaves the green model.',
  // Checked before it looked finished, where what is missing is known.
  'unfinished.dots': 'It looks unfinished. Add the dots.',
  'unfinished.dots.one': 'It looks unfinished. Add the dot.',
  'unfinished.mark': 'It looks unfinished. The small mark is still to come.',
  'unfinished.strokes': 'It looks unfinished. A stroke is still to come.',
  'unfinished.headline': 'It looks unfinished. Add the line on top.',
  // Before a red sentence: what is right now, at most 30 characters.
  'lead': 'That part is right now.',
  'lead.letter': 'The {letter} is clear now.',
  'lead.dots': 'The dots are right now.',
  'lead.dots.one': 'The dot is right now.',
  'lead.mark': 'The small mark is right now.',
  'lead.missing': 'Every part is there now.',
  'lead.extra': 'No extra lines this time.',
  'lead.strokes': 'The number of strokes fits.',
  'lead.height': 'It sits on the line now.',
  'closeTo': 'It is close to {other}. Keep the two apart.',
  'larger': 'Write it larger. Fill the lines.',
  'larger.box': 'Write it larger. Fill the box.',
  'smaller': 'Write it smaller. Keep it between the lines.',
  'smaller.box': 'Write it smaller. Keep it inside the box.',
  'tooHigh': 'It is too high. Bring it down to the yellow line.',
  'tooLow': 'It is too low. Lift it up to the yellow line.',
  'centre': 'It is off to one side. Write it in the middle.',
  'wider': 'It is too narrow. Make it wider.',
  'narrower': 'It is too wide. Make it narrower.',
  'leansRight': 'It leans to the right. Stand it up a little.',
  'leansLeft': 'It leans to the left. Stand it up a little.',
  'headlineShort': 'The top line is too short. Draw it to the end.',
  'movement': 'The pen stopped. Write each stroke in one go.',
  // What was wrong last time, and is right now.
  'fixed': 'That fixed it.',
  'fixed.readsAs': 'Now it is clearly {asked}.',
  'fixed.letter': 'The {letter} is clear now.',
  'fixed.dots': 'The dots are right now.',
  'fixed.strokeCount': 'The number of strokes is right now.',
  'fixed.strokeOrder': 'The strokes come in the right order now.',
  'fixed.strokeDirection': 'Every stroke starts at the right end now.',
  'fixed.headline': 'The top line is whole now.',
  'fixed.mark': 'The small mark is in its place now.',
  'fixed.missing': 'Every part is there now.',
  'fixed.extra': 'No extra lines this time.',
  'fixed.place': 'Every part is in its place now.',
  'fixed.size': 'The size is right now.',
  'fixed.height': 'It sits on the line now.',
  'fixed.centre': 'It is in the middle now.',
  'fixed.width': 'The width is right now.',
  'fixed.lean': 'It stands straight now.',
  'fixed.movement': 'That was one smooth movement.',
};

/// What is missing in writing that was checked before it looked finished
/// ([missing]: keys of `MissingKeys`, [dots]: how many the letter has, null: a
/// word, or not known).
String unfinishedText(Set<String> missing, {int? dots, bool arabic = true}) {
  if (missing.contains('dots')) return noteTexts[!arabic ? 'unfinished.mark' : dots == 1 ? 'unfinished.dots.one' : 'unfinished.dots']!;
  if (missing.contains('headline')) return noteTexts['unfinished.headline']!;
  if (missing.contains('strokes')) return noteTexts['unfinished.strokes']!;
  return unfinishedHint;
}

/// At most this long, so that the red sentence after it keeps its room.
const longestLead = 30;

/// The green words before a red sentence: [n], the fault that is gone.
String leadText(TeacherNote n) {
  final key = n.letter != null
      ? 'lead.letter'
      : switch (n.was) {
          NoteId.dotMissing || NoteId.dotExtra || NoteId.dotsMisplaced => n.want == 1 && !n.word ? 'lead.dots.one' : 'lead.dots',
          NoteId.marksHigh || NoteId.marksLow => n.want == null ? 'lead.mark' : n.want == 1 ? 'lead.dots.one' : 'lead.dots',
          NoteId.missingPart => 'lead.missing',
          NoteId.extraPart || NoteId.scribble => 'lead.extra',
          NoteId.strokeCount || NoteId.oneStrokeTooMany => 'lead.strokes',
          NoteId.tooHigh || NoteId.tooLow => 'lead.height',
          _ => 'lead',
        };
  return noteTexts[key]!.replaceAll('{letter}', _own(n.letter ?? ''));
}

const _where = {true: ' above', false: ' below'};

/// The languages with a rule of their own for big letters.
const _languages = {'en': 'English', 'es': 'Spanish', 'fr': 'French'};

/// The sentence of [n]. [print]: the letters are the script's print, so that
/// what is known of their shapes can be said.
String noteText(TeacherNote n, {bool print = true, bool cells = false}) {
  String fill(String key) => noteTexts[key]!
      .replaceAll('{asked}', _own(n.asked ?? ''))
      .replaceAll('{letter}', _own(n.letter ?? n.asked ?? ''))
      .replaceAll('{other}', _own(n.other ?? ''))
      .replaceAll('{want}', '${n.want}')
      .replaceAll('{have}', '${n.have}')
      .replaceAll('{where}', _where[n.above] ?? '');
  final id = n.id.name, named = n.letter != null;
  final one = n.want == 1;
  if (n.again) {
    final marked = n.id == NoteId.marksHigh || n.id == NoteId.marksLow;
    for (final key in [
      if (named) 'again.$id.letter',
      if (marked && n.want == null) 'again.$id.mark',
      // Only where a place for it is ringed.
      if (one && (marked || n.id == NoteId.dotMissing && n.marks.isNotEmpty && !n.word)) 'again.$id.one',
      if (n.id != NoteId.dotMissing && n.id != NoteId.dotExtra || n.marks.isNotEmpty) 'again.$id',
    ]) {
      if (noteTexts.containsKey(key)) return fill(key);
    }
  }
  switch (n.id) {
    case NoteId.marksHigh || NoteId.marksLow:
      final side = switch (n.above) { true => '.above', false => '.below', null => '' };
      return fill('$id${n.want == null ? '.mark' : '${n.word ? '.word' : side}${one ? '.one' : ''}'}');
    case NoteId.tooHigh || NoteId.tooLow when n.tone == NoteTone.red && n.other != null:
      return fill('$id.red');
    case NoteId.readsAs:
      final said = fill(named ? 'readsAs.letter' : 'readsAs');
      final how = print ? letterDifference(n.letter ?? n.asked ?? '', n.other ?? '') : null;
      return '$said ${how == null ? noteTexts['readsAs.compare']! : how.replaceAll('{it}', _own(n.letter ?? n.asked ?? ''))}';
    case NoteId.dotMissing || NoteId.dotExtra:
      if (n.word) return fill(n.marks.isEmpty ? '$id.word.nowhere' : '$id.word');
      if (n.want == 0) return fill('dotExtra.none');
      if (n.want == 1) return fill('$id.one');
      return fill(n.id == NoteId.dotMissing && n.have == 0 ? '$id.none' : id);
    case NoteId.strokeCount || NoteId.oneStrokeTooMany:
      return fill('$id${named ? '.letter' : ''}${n.want == 1 ? '.one' : ''}');
    case NoteId.letterCase:
      final w = n.spelt;
      if (w == null) return fill('case.card');
      return fill('case.${w.why.name}').replaceAll('{word}', w.word).replaceAll('{in}', _languages[w.lang] ?? 'this language');
    case NoteId.larger || NoteId.smaller:
      return fill(cells ? '$id.box' : id);
    case NoteId.fixed:
      if (n.letter != null) return fill('fixed.letter');
      return fill(switch (n.was) {
        NoteId.readsAs when n.asked != null && !n.word => 'fixed.readsAs',
        NoteId.dotMissing || NoteId.dotExtra || NoteId.dotsMisplaced || NoteId.dotsCheck => 'fixed.dots',
        NoteId.marksHigh || NoteId.marksLow => n.want == null ? 'fixed.mark' : 'fixed.dots',
        NoteId.narrow || NoteId.wide => 'fixed.width',
        NoteId.strokeCount || NoteId.oneStrokeTooMany => 'fixed.strokeCount',
        NoteId.strokeOrder => 'fixed.strokeOrder',
        NoteId.strokeDirection => 'fixed.strokeDirection',
        NoteId.headlineMissing || NoteId.headlineShort => 'fixed.headline',
        NoteId.missingPart || NoteId.strokeShort => 'fixed.missing',
        NoteId.extraPart || NoteId.scribble => 'fixed.extra',
        NoteId.outOfPlace => 'fixed.place',
        NoteId.larger || NoteId.smaller => 'fixed.size',
        NoteId.tooHigh || NoteId.tooLow => 'fixed.height',
        NoteId.centre => 'fixed.centre',
        NoteId.wider || NoteId.narrower => 'fixed.width',
        NoteId.leansRight || NoteId.leansLeft => 'fixed.lean',
        NoteId.movement => 'fixed.movement',
        _ => 'fixed',
      });
    default:
      for (final key in [if (named) '$id.letter', if (n.word) '$id.word', id]) {
        if (noteTexts.containsKey(key)) return fill(key);
      }
      return noteTexts['different']!;
  }
}

final _rtl = RegExp(r'[\u0590-\u08FF]');

/// A letter of a right-to-left script keeps its place in the sentence.
String _own(String s) => _rtl.hasMatch(s) ? '\u2068$s\u2069' : s;
