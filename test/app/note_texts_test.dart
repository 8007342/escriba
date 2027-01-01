// The sentences fit two lines on a phone, and are plain.
import 'package:escriba/app/letter_differences.dart';
import 'package:escriba/app/note_texts.dart';
import 'package:escriba/grading/teacher_note.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final marks = [const NoteMark(MarkForm.ghost, [])];

  test('every note has a sentence, filled in and short enough', () {
    for (final id in NoteId.values) {
      for (final word in [false, true]) {
        for (final letter in [null, if (word) 'щ']) {
          for (final want in [0, 1, 12]) {
            for (final was in [null, if (id == NoteId.fixed) ...NoteId.values]) {
              for (final m in [marks, const <NoteMark>[]]) {
                final text = noteText(
                  TeacherNote(id, NoteTone.red, asked: 'щ', letter: letter, other: 'ш', want: want, have: 14, above: true, was: was, word: word, marks: m),
                  cells: word,
                );
                expect(text, isNot(contains('{')), reason: '$id');
                expect(text.length, lessThanOrEqualTo(longestNote), reason: text);
                expect(text, isNot(contains('—')));
                expect(text.endsWith('.'), isTrue, reason: text);
              }
            }
          }
        }
      }
    }
  });

  test('the reason why a letter reads as another fits beside it', () {
    for (final p in letterPairs) {
      final [asked, other] = [for (final r in p.runes) String.fromCharCode(r)];
      for (final letter in [null, asked]) {
        final text = noteText(TeacherNote(NoteId.readsAs, NoteTone.red, asked: asked, letter: letter, other: other));
        expect(text, contains(letterDifference(asked, other)!.split('{it}').last));
        expect(text.replaceAll(RegExp('[\u2068\u2069]'), '').length, lessThanOrEqualTo(longestNote), reason: text);
      }
      expect(letterPairs, contains('$other$asked'), reason: 'told in both directions');
    }
    // In joined writing the letters have other shapes: no reason is given.
    expect(noteText(const TeacherNote(NoteId.readsAs, NoteTone.red, asked: 'ш', other: 'щ'), print: false), endsWith(noteTexts['readsAs.compare']!));
  });
}
