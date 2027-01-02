import 'package:escriba/app/case_reason.dart';
import 'package:escriba/app/note_texts.dart';
import 'package:escriba/grading/teacher_note.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('why a letter is big or small', () {
    for (final (text, at, lang, atStart, word, why) in const [
      ('Hungary', 0, 'en', false, 'Hungary', CaseReason.country),
      ('Hungary', 0, 'en', true, 'Hungary', CaseReason.country),
      ('Uncle', 0, 'en', true, 'Uncle', CaseReason.sentence),
      ('Budapest', 0, 'en', false, 'Budapest', CaseReason.name),
      ('Sunday', 0, 'en', false, 'Sunday', CaseReason.day),
      ('March', 0, 'en', false, 'March', CaseReason.month),
      ('French', 0, 'en', false, 'French', CaseReason.language),
      ('so can I', 5, 'en', false, 'I', CaseReason.pronoun),
      ('domingo', 0, 'es', false, 'domingo', CaseReason.smallDay),
      ('mars', 0, 'fr', false, 'mars', CaseReason.smallMonth),
      ('inglés', 0, 'es', false, 'inglés', CaseReason.smallLanguage),
      ('uncle', 0, 'en', false, 'uncle', CaseReason.small),
      ('uncle', 2, 'en', false, 'uncle', CaseReason.inside),
      ('New York', 3, 'en', true, 'York', CaseReason.name),
    ]) {
      final s = speltWord(text, at, lang: lang, atStart: atStart);
      expect((s.word, s.why), (word, why), reason: '$text $at $lang');
      expect(s.letter, text.replaceAll(' ', '')[at]);
    }
  });

  test('where a sentence starts', () {
    for (final t in ['', 'I am here. ', 'Really? “', '¿', '- ', 'Ciao!\n']) {
      expect(startsSentence(t), isTrue, reason: '"$t"');
    }
    for (final t in ['I am ', 'here, ', 'well-', 'my friend: ']) {
      expect(startsSentence(t), isFalse, reason: '"$t"');
    }
  });

  test('what is said beforehand', () {
    expect(caseCue('uncle'), isNull);
    expect(caseCue('بيت'), isNull);
    expect(caseCue(''), isNull);
    expect(caseCue('Italy'), 'with a big first letter');
    expect(caseCue('New York'), 'with a big N and Y');
    expect(caseCue('so can I'), 'with a big I');
    expect(caseCue('K', letter: true), 'a big letter');
    expect(caseCue('k', letter: true), isNull);
  });

  test('every reason has a sentence that fits and ends', () {
    for (final why in CaseReason.values) {
      for (final lang in ['en', 'es', 'fr', 'ro']) {
        final t = noteText(TeacherNote(NoteId.letterCase, NoteTone.yellow, asked: 'Netherlands', letter: 'N', word: true, spelt: SpeltWord('Netherlands', 0, why, lang)));
        expect(t, isNot(contains('{')), reason: why.name);
        expect(t.replaceAll(RegExp('[\u2068\u2069]'), '').length, lessThanOrEqualTo(longestNote), reason: t);
        expect(t, endsWith('.'));
      }
    }
    expect(
      noteText(const TeacherNote(NoteId.letterCase, NoteTone.yellow, asked: 'Hungary', letter: 'H', word: true, spelt: SpeltWord('Hungary', 0, CaseReason.country, 'en'))).replaceAll(RegExp('[\u2068\u2069]'), ''),
      'Hungary is a country, so it starts with a big H.',
    );
  });
}
