// The teacher's one sentence (`r2-feedback`): which fault is spoken of, what
// is marked, when it says that it does not know, and when it says that a fault
// is gone.
import 'package:escriba/app/note_texts.dart' show noteText;
import 'package:escriba/grading/grading_core.dart';
import 'package:flutter_test/flutter_test.dart';

/// A square letter of 100: two uprights and a bar.
const left = [P2(0, 0), P2(0, 50), P2(0, 100)];
const right = [P2(100, 0), P2(100, 50), P2(100, 100)];
const bar = [P2(0, 50), P2(50, 50), P2(100, 50)];
final box = Bounds.of([...left, ...right])!;

const well = Stage0Scores(shape: .9, proportion: .9, position: .9, coverage: .9, extraInk: 0, match: .9);
const badly = Stage0Scores(shape: .5, proportion: .5, position: .9, coverage: .6, extraInk: 0, match: .5);

Assessment letter({
  bool legible = false,
  Stage0Scores? scores,
  List<List<P2>> extra = const [],
  List<List<P2>> missing = const [],
  List<String> keys = const [FeedbackKeys.shape],
  String? reads,
  double readsBy = 0.95,
  StrokeOrderResult? order,
  double? lean,
  DotDetail? dots,
  String? judge,
}) => Assessment(
  legible: legible,
  scores: scores ?? (legible ? well : badly),
  feedbackKeys: legible ? const [] : keys,
  confusedWith: reads,
  confusableMatches: {?reads: readsBy},
  order: order,
  judge: judge,
  highlight: InkHighlight(extra: extra, missing: missing, model: const [left, right, bar]),
  detail: AssessmentDetail(home: box, footY: 100, inkLength: 300, modelLength: 300, lean: lean, dots: dots),
);

NoteContext at(List<List<P2>> ink, {String script = 'cyrl', String text = 'н', NoteMemory? memory, bool isWord = false, bool calligraphy = true}) =>
    NoteContext(text: text, script: script, ink: ink, memory: memory, itemKey: text, isWord: isWord, calligraphy: calligraphy);

const all = [left, right, bar];
List<List<P2>> warp(P2 Function(P2) f) => [for (final s in all) [for (final p in s) f(p)]];

void main() {
  test('a wrong letter of a Korean syllable is named', () {
    TeacherNote? of(String text, String other, {Map<String, double> looks = const {}}) => chooseNote(
      Assessment(
        legible: false,
        scores: const Stage0Scores(shape: .8, proportion: .8, position: .9, coverage: .9, extraInk: 0, match: .8),
        feedbackKeys: const [FeedbackKeys.confusable],
        confusedWith: other,
        confusableMatches: looks,
      ),
      NoteContext(text: text, script: 'hang', ink: const [[P2(0, 0), P2(50, 50)]]),
    );
    final n = of('고', '구')!;
    expect((n.id, n.letter, n.other), (NoteId.readsAs, 'ㅗ', 'ㅜ'));
    expect(noteText(n), 'This ㅗ reads as ㅜ. The short line goes above.');
    expect(noteText(of('각', '가')!), 'This reads as 가, not 각. Compare it with the green model.', reason: 'a letter is missing');
    expect(of('고', '구', looks: {'구': .1})!.id, NoteId.different, reason: 'only a likeness of the whole');
  });

  test('a part that is missing is named, and dashed where it belongs', () {
    final n = chooseNote(letter(missing: const [bar]), at(const [left, right]))!;
    expect((n.id, n.tone), (NoteId.missingPart, NoteTone.red));
    expect(n.marks.single.form, MarkForm.ghost);
    expect(n.marks.single.points, bar);
  });

  test('of a letter by itself a line too many is not claimed, nor a part missing of a Latin one', () {
    const stray = [P2(0, 0), P2(100, 100)];
    final n = chooseNote(letter(extra: const [stray]), at(const [...all, stray]))!;
    expect(n.id, NoteId.different);
    expect(n.marks, isEmpty);
    expect(chooseNote(letter(missing: const [bar]), at(const [left, right], script: 'latn', text: 'h'))!.id, NoteId.different);
  });

  test('what it cannot name it does not guess: nothing is marked, only the model stands there', () {
    // Here and there a little is off.
    final n = chooseNote(letter(missing: const [bar], extra: const [left, right]), at(all))!;
    expect(n.id, NoteId.different);
    expect(n.marks, isEmpty);
  });

  test('a look-alike is named only when it is the surer reading', () {
    expect(chooseNote(letter(reads: 'и'), at(all))!.other, 'и');
    expect(chooseNote(letter(reads: 'и', readsBy: 0.6), at(all))!.id, NoteId.different);
  });

  test('a dot too few comes before the letter it makes: it says what to do', () {
    const dots = DotDetail(fault: DotFault.missing, want: 1, have: 0, above: true, places: [P2(50, -20)], radius: 10);
    final n = chooseNote(letter(reads: 'ح', dots: dots), at(all, script: 'arab', text: 'خ'))!;
    expect((n.id, n.want, n.have, n.above), (NoteId.dotMissing, 1, 0, true));
    expect(n.marks.single.points, dots.places);
  });

  test('characters are told the number of strokes and which one is wrong', () {
    StrokeOrderResult order({int strokes = 3, List<int> back = const [], ({int stroke, int number})? late}) =>
        StrokeOrderResult(expectedCount: 3, actualCount: strokes, countOk: strokes == 3, inversions: 0, matchedOrder: 3, orderErrors: [?late?.stroke], directionErrors: back, late: late, assignment: const [0, 1, 2], strokeMatches: const [null, null, null]);
    final many = chooseNote(letter(scores: well, order: order(strokes: 5)), at(all, script: 'hani', text: '工'))!;
    expect((many.id, many.want, many.have), (NoteId.strokeCount, 3, 5));
    // One that passed is asked to do better, in yellow.
    final back = chooseNote(letter(legible: true, order: order(back: const [1])), at(all, script: 'hani', text: '工'))!;
    expect((back.id, back.tone), (NoteId.strokeDirection, NoteTone.yellow));
    expect(back.marks.first.points, right);
    expect(back.marks.last.points.single, right.last, reason: 'the dot is where the stroke should start');
  });

  test('size, height and lean: one of them, and only when clearly off', () {
    TeacherNote? on(List<List<P2>> ink, {double? lean, bool calligraphy = true}) =>
        chooseNote(letter(legible: true, lean: lean), at(ink, calligraphy: calligraphy));
    expect(on(all), isNull);
    expect(on(warp((p) => P2(p.x * .9 + 5, p.y * .9 + 10))), isNull);
    expect(on(warp((p) => P2(p.x * .5 + 25, p.y * .5 + 50)))!.id, NoteId.larger);
    expect(on(warp((p) => P2(p.x * 1.6 - 30, p.y * 1.6 - 60)))!.id, NoteId.smaller);
    final low = on(warp((p) => p + const P2(0, 25)))!;
    expect((low.id, low.tone), (NoteId.tooLow, NoteTone.yellow));
    expect(low.marks.single.points.map((p) => p.y), everyElement(100), reason: 'the line it should sit on');
    // Only its foot is deep: a tail, not a letter that sits too low.
    expect(on(warp((p) => P2(p.x, p.y > 90 ? 130 : p.y))), isNull);
    expect(on(all, lean: .5)!.id, NoteId.leansRight);
    expect(on(all, lean: -.5)!.id, NoteId.leansLeft);
    expect(on(all, lean: .5, calligraphy: false), isNull);
  });

  test('a mild fault is spoken of the second time running', () {
    final memory = NoteMemory();
    final a = letter(legible: true, lean: NoteLimits.lean * .9);
    expect(chooseNote(a, at(all, memory: memory)), isNull);
    expect(chooseNote(a, at(all, memory: memory))!.id, NoteId.leansRight);
  });

  test('the fault of last time is gone: green, once', () {
    final memory = NoteMemory();
    chooseNote(letter(missing: const [bar]), at(const [left, right], memory: memory));
    final n = chooseNote(letter(legible: true), at(all, memory: memory))!;
    expect((n.id, n.tone, n.was), (NoteId.fixed, NoteTone.green, NoteId.missingPart));
    expect(n.marks, isNotEmpty, reason: 'the part that was missing');
    expect(n.marks.map((m) => m.form), everyElement(MarkForm.swash));
    expect(chooseNote(letter(legible: true), at(all, memory: memory)), isNull);
  });

  test('a fault that is only under its limit is not called fixed', () {
    final memory = NoteMemory();
    expect(chooseNote(letter(legible: true, lean: .5), at(all, memory: memory))!.id, NoteId.leansRight);
    expect(chooseNote(letter(legible: true, lean: .25), at(all, memory: memory)), isNull);
    // Another item knows nothing of it.
    expect(chooseNote(letter(legible: true), at(all, text: 'п', memory: memory)), isNull);
  });

  group('a word', () {
    LetterDetail one(String l, double x, Assessment a) => LetterDetail(l, [for (final s in all) [for (final p in s) p + P2(x, 0)]], a);
    TeacherNote on(List<Assessment> letters) => chooseNote(
      Assessment(
        legible: false,
        scores: badly,
        feedbackKeys: const [FeedbackKeys.shape],
        detail: AssessmentDetail(letters: [for (final (i, a) in letters.indexed) one('абвгде'[i], i * 150.0, a)]),
      ),
      NoteContext(text: 'абвгде', script: 'cyrl', ink: const [], isWord: true),
    )!;
    final ok = letter(legible: true);
    final clear = letter(scores: const Stage0Scores(shape: .3, proportion: .5, position: .9, coverage: .3, extraInk: .5, match: .3), keys: const [FeedbackKeys.shape]);

    test('two letters are off: both are marked, the sentence is about one', () {
      final n = on([ok, clear, ok, ok, letter(missing: const [bar]), ok]);
      expect((n.id, n.letter), (NoteId.missingPart, 'д'));
      final lines = n.marks.where((m) => m.form == MarkForm.underline).toList();
      expect(lines, hasLength(2));
      expect(lines.where((m) => m.main), hasLength(1));
    });

    test('a line too many in a letter of a word is ringed', () {
      final n = on([ok, letter(extra: const [bar]), ok, ok, ok, ok]);
      expect((n.id, n.letter), (NoteId.extraPart, 'б'));
      expect(n.marks.map((m) => m.form), contains(MarkForm.ring));
    });

    test('most of it is off: no letter is picked out', () {
      final n = on([clear, clear, clear, clear, ok, ok]);
      expect(n.id, NoteId.different);
    expect(n.marks, isEmpty);
    });
  });

  test('joined Arabic writing marks a stretch, not a letter', () {
    final a = Assessment(
      legible: false,
      scores: badly,
      feedbackKeys: const [FeedbackKeys.shape],
      detail: AssessmentDetail(stretches: [InkStretch(0, 40, const [[P2(0, 50), P2(40, 50)]], .3)], stretchCount: 5),
    );
    final n = chooseNote(a, at(const [[P2(0, 50), P2(200, 50)]], script: 'arab', text: 'كلمة', isWord: true))!;
    expect((n.id, n.letter, n.marks.single.form), (NoteId.stretch, null, MarkForm.underline));
  });

  test('writing that only the eye can compare gets no note', () {
    const eye = Assessment(legible: false, scores: badly, feedbackKeys: [], judge: Assessment.eye);
    expect(chooseNote(eye, at(all)), isNull);
  });
}
