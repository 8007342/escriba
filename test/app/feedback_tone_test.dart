import 'package:escriba/app/note_texts.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/rewards.dart';
import 'package:escriba/app/view_models.dart' hide MasteryState;
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/learning/learning.dart' show MasteryState;
import 'package:escriba/notebook_ui/theme.dart';
import 'package:flutter_test/flutter_test.dart';

/// An attempt whose every quality scored [beauty].
AttemptFacts facts(double beauty, {bool unfinished = false, double match = .9, bool ownShape = false}) => AttemptFacts(
  assessment: Assessment(
    legible: true,
    scores: Stage0Scores(shape: match, proportion: .9, position: .9, coverage: .9, extraInk: 0, match: match),
    ownShape: ownShape,
    feedbackKeys: const [],
    quality: QualityResult(
      features: const {},
      scores: {for (final k in ['size', 'aspect', 'baseline', 'fluency']) k: beauty},
      beauty: beauty,
      feedbackKeys: const [],
    ),
  ),
  script: 'cyrl',
  itemKey: 'x',
  text: 'б',
  isWord: false,
  square: false,
  strokes: 3,
  firstTry: true,
  reached: HintStep.blank,
  recall: true,
  state: MasteryState.learning,
  unfinished: unfinished,
);

void main() {
  TeacherVerdict teacher(Assessment a, {AttemptFacts? facts, bool untidy = false, bool unfinished = false}) => TeacherVerdict.of(
    a,
    context: const NoteContext(text: 'б', script: 'cyrl', ink: [[P2(0, 0), P2(0, 100)]]),
    facts: facts,
    untidy: untidy,
    unfinished: unfinished,
  );
  const wrong = Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [FeedbackKeys.shape]);
  const tap = Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [FeedbackKeys.tooLittleInk]);
  Assessment leans(AttemptFacts f) => f.assessment.copyWith(
    detail: const AssessmentDetail(home: Bounds(0, 0, 0, 100), footY: 100, lean: .6),
  );

  group('toneFeedback', () {
    test('an illegible attempt: red verdict and one red note, no speed praise', () {
      final fb = toneFeedback(legible: false, teacher: teacher(wrong), paceRatio: 0.5);
      expect(fb.verdictTone, FeedbackTone.problem);
      expect(fb.verdictWord, 'not yet');
      expect(fb.hints.single.tone, FeedbackTone.problem);
      expect(fb.paceNote, isNull);
      expect(fb.paceTone, FeedbackTone.problem);
    });

    test('a legible attempt with something to improve: green verdict, one yellow note', () {
      final f = facts(0.8);
      final fb = toneFeedback(legible: true, teacher: teacher(leans(f), facts: f), facts: f, paceRatio: 3);
      expect(fb.verdictTone, FeedbackTone.good);
      expect(fb.verdictWord, 'good!');
      expect(fb.hints, [FeedbackNote(noteTexts['leansRight']!, FeedbackTone.maybe)], reason: 'that it was slow has to wait');
    });

    test('one that passes gets a green note; good and woah leave the words to the praise, and woah is blue', () {
      final pass = toneFeedback(legible: true, facts: facts(0.6));
      expect(pass.verdictTone, FeedbackTone.good);
      expect(pass.hints, [const FeedbackNote('easy to read', FeedbackTone.good)]);

      final good = toneFeedback(legible: true, facts: facts(0.8));
      expect(good.verdictTone, FeedbackTone.good);
      expect(good.hints, isEmpty);

      final f = facts(0.95);
      final woah = toneFeedback(legible: true, teacher: teacher(leans(f), facts: f), facts: f, paceRatio: 0.5);
      expect(woah.verdictTone, FeedbackTone.excellent);
      expect(woah.verdictWord, 'excellent!');
      expect(woah.hints, isEmpty, reason: 'nothing to improve is said of a woah');
      expect(woah.paceNote, 'nice and quick');
      expect(woah.paceTone, FeedbackTone.excellent);
    });

    test('slow but correct: the pace is a maybe, the verdict stays good', () {
      final fb = toneFeedback(legible: true, paceRatio: 3);
      expect(fb.verdictTone, FeedbackTone.good);
      expect(fb.paceNote, 'speed comes with practice');
      expect(fb.paceTone, FeedbackTone.maybe);
    });

    test('quick is praised only for a letter that is well formed', () {
      String? note(AttemptFacts f, [double ratio = 0.5]) => toneFeedback(legible: true, facts: f, paceRatio: ratio).paceNote;
      expect(note(facts(0.6)), 'nice and quick');
      expect(note(facts(0.6, match: .75)), isNull);
      expect(toneFeedback(legible: true, facts: facts(0.6, match: .75), paceRatio: 0.5).paceTone, FeedbackTone.good);
      // A shape of the learner's own is not measured against the model.
      expect(note(facts(0.6, match: 0, ownShape: true)), isNull);
      expect(note(facts(0.8, match: 0, ownShape: true)), 'nice and quick');
    });

    test('praise takes the place of the pace: that it was slow is a note', () {
      for (final beauty in [0.8, 0.95]) {
        final fb = toneFeedback(legible: true, facts: facts(beauty), paceRatio: 3);
        expect(fb.hints, [const FeedbackNote('speed comes with practice', FeedbackTone.maybe)]);
        expect(fb.paceNote, isNull, reason: 'said once');
      }
      final plain = toneFeedback(legible: true, facts: facts(0.6), paceRatio: 3);
      expect(plain.paceNote, 'speed comes with practice');
      expect(plain.hints, [const FeedbackNote('easy to read', FeedbackTone.good)]);
    });

    test('known, untidy: neither right nor wrong, and nothing is said in red', () {
      for (final a in [wrong, tap]) {
        final fb = toneFeedback(legible: false, untidy: true, teacher: teacher(a, untidy: true), paceRatio: 0.5);
        expect((fb.legible, fb.untidy, fb.verdictTone), (false, true, FeedbackTone.maybe));
        expect(fb.hints.single.tone, FeedbackTone.maybe);
        expect(fb.paceNote, isNull);
      }
    });

    test('an attempt that stopped too early is told so, or what is missing where that is known', () {
      final f = facts(0.95, unfinished: true);
      final fb = toneFeedback(legible: true, teacher: teacher(leans(f), facts: f, unfinished: true), facts: f);
      expect(fb.verdictTone, FeedbackTone.good, reason: 'an unfinished attempt is never excellent');
      expect(fb.hints, [const FeedbackNote(unfinishedHint, FeedbackTone.maybe)]);

      final bad = toneFeedback(legible: false, teacher: teacher(wrong, unfinished: true));
      expect(bad.verdictTone, FeedbackTone.problem);
      expect(bad.hints, [const FeedbackNote(unfinishedHint, FeedbackTone.maybe)]);
      expect(teacher(tap, unfinished: true).hint!.text, noteTexts['tapOnly']);
    });
  });

  test('each tone has its own pen; the amber maybe sits on a yellow highlighter', () {
    final colors = {for (final t in FeedbackTone.values) FeedbackInk.of(t)};
    expect(colors, hasLength(4));
    expect(FeedbackInk.of(FeedbackTone.problem), NotebookPalette.redPen);
    expect(FeedbackInk.highlightOf(FeedbackTone.maybe), isNotNull);
    expect(FeedbackInk.highlightOf(FeedbackTone.good), isNull);
    // Amber ink stays legible on white paper (WCAG contrast ≥ 4.5).
    final l = FeedbackInk.amber.computeLuminance();
    expect((1.0 + 0.05) / (l + 0.05), greaterThanOrEqualTo(4.5));
  });
}
