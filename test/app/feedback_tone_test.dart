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
  group('feedbackToneFor', () {
    test('stroke order, count and direction are mistakes even when legible', () {
      for (final k in [FeedbackKeys.strokeOrder, FeedbackKeys.strokeCount, FeedbackKeys.strokeDirection]) {
        expect(feedbackToneFor(k, legible: true), FeedbackTone.problem, reason: k);
        expect(feedbackToneFor(k, legible: false), FeedbackTone.problem, reason: k);
      }
      expect(feedbackToneFor(FeedbackKeys.scribble, legible: false), FeedbackTone.problem);
      expect(feedbackToneFor(FeedbackKeys.tooLittleInk, legible: false), FeedbackTone.problem);
    });

    test('shape faults are mistakes on an illegible attempt, maybes on a legible one', () {
      for (final k in [FeedbackKeys.shape, FeedbackKeys.missingParts, FeedbackKeys.confusable]) {
        expect(feedbackToneFor(k, legible: false), FeedbackTone.problem, reason: k);
        expect(feedbackToneFor(k, legible: true), FeedbackTone.maybe, reason: k);
      }
    });

    test('size, position and calligraphy notes are maybes', () {
      for (final k in [
        FeedbackKeys.baseline,
        FeedbackKeys.writeLarger,
        FeedbackKeys.aspect,
        FeedbackKeys.moveIntoBox,
        FeedbackKeys.slant,
        FeedbackKeys.fluency,
      ]) {
        expect(feedbackToneFor(k, legible: true), FeedbackTone.maybe, reason: k);
      }
    });
  });

  group('toneFeedback', () {
    test('an illegible attempt: red verdict and notes, no speed praise', () {
      final fb = toneFeedback(legible: false, keys: [FeedbackKeys.strokeOrder, FeedbackKeys.shape], paceRatio: 0.5);
      expect(fb.verdictTone, FeedbackTone.problem);
      expect(fb.verdictWord, 'not yet');
      expect(fb.hints.map((h) => h.tone), everyElement(FeedbackTone.problem));
      expect(fb.paceNote, isNull);
      expect(fb.paceTone, FeedbackTone.problem);
    });

    test('a legible attempt with things to improve: green verdict, amber notes', () {
      final fb = toneFeedback(legible: true, keys: [FeedbackKeys.slant], facts: facts(0.8), paceRatio: 1.0);
      expect(fb.verdictTone, FeedbackTone.good);
      expect(fb.verdictWord, 'good!');
      expect(fb.hints, [const FeedbackNote('keep it upright', FeedbackTone.maybe)]);
      expect(fb.paceTone, FeedbackTone.good);
    });

    test('one that passes gets a green note; good and woah leave the words to the praise, and woah is blue', () {
      final pass = toneFeedback(legible: true, keys: const [], facts: facts(0.6));
      expect(pass.verdictTone, FeedbackTone.good);
      expect(pass.hints, [const FeedbackNote('easy to read', FeedbackTone.good)]);

      final good = toneFeedback(legible: true, keys: const [], facts: facts(0.8));
      expect(good.verdictTone, FeedbackTone.good);
      expect(good.hints, isEmpty);

      final woah = toneFeedback(legible: true, keys: const [], facts: facts(0.95), paceRatio: 0.5);
      expect(woah.verdictTone, FeedbackTone.excellent);
      expect(woah.verdictWord, 'excellent!');
      expect(woah.hints, isEmpty);
      expect(woah.paceNote, 'nice and quick');
      expect(woah.paceTone, FeedbackTone.excellent);
    });

    test('slow but correct: the pace is a maybe, the verdict stays good', () {
      final fb = toneFeedback(legible: true, keys: const [], paceRatio: 3);
      expect(fb.verdictTone, FeedbackTone.good);
      expect(fb.paceNote, 'speed comes with practice');
      expect(fb.paceTone, FeedbackTone.maybe);
    });

    test('quick is praised only for a letter that is well formed', () {
      String? note(AttemptFacts f, [double ratio = 0.5]) => toneFeedback(legible: true, keys: const [], facts: f, paceRatio: ratio).paceNote;
      expect(note(facts(0.6)), 'nice and quick');
      expect(note(facts(0.6, match: .75)), isNull);
      expect(toneFeedback(legible: true, keys: const [], facts: facts(0.6, match: .75), paceRatio: 0.5).paceTone, FeedbackTone.good);
      // A shape of the learner's own is not measured against the model.
      expect(note(facts(0.6, match: 0, ownShape: true)), isNull);
      expect(note(facts(0.8, match: 0, ownShape: true)), 'nice and quick');
    });

    test('praise takes the place of the pace: that it was slow is a note', () {
      for (final beauty in [0.8, 0.95]) {
        final fb = toneFeedback(legible: true, keys: const [], facts: facts(beauty), paceRatio: 3);
        expect(fb.hints, [const FeedbackNote('speed comes with practice', FeedbackTone.maybe)]);
        expect(fb.paceNote, isNull, reason: 'said once');
      }
      final plain = toneFeedback(legible: true, keys: const [], facts: facts(0.6), paceRatio: 3);
      expect(plain.paceNote, 'speed comes with practice');
      expect(plain.hints, [const FeedbackNote('easy to read', FeedbackTone.good)]);
    });

    test('known, untidy: neither right nor wrong', () {
      final fb = toneFeedback(legible: false, untidy: true, keys: [FeedbackKeys.shape], paceRatio: 0.5);
      expect((fb.legible, fb.untidy, fb.verdictTone), (false, true, FeedbackTone.maybe));
      expect(fb.hints, [const FeedbackNote('I can read it. Now the shape', FeedbackTone.maybe)]);
      expect(fb.paceNote, isNull);
    });

    test('an auto-checked unfinished attempt leads with an amber "unfinished?", keeps two notes', () {
      final fb = toneFeedback(
        legible: true,
        keys: [FeedbackKeys.slant, FeedbackKeys.baseline],
        facts: facts(0.95, unfinished: true),
        unfinished: true,
      );
      expect(fb.verdictTone, FeedbackTone.good);
      expect(fb.hints, [
        const FeedbackNote(unfinishedHint, FeedbackTone.maybe),
        const FeedbackNote('keep it upright', FeedbackTone.maybe),
      ]);

      final clean = toneFeedback(legible: true, keys: const [], facts: facts(0.95, unfinished: true), unfinished: true);
      expect(clean.verdictTone, FeedbackTone.good, reason: 'an unfinished attempt is never excellent');
      expect(clean.hints, [const FeedbackNote(unfinishedHint, FeedbackTone.maybe)]);

      final bad = toneFeedback(legible: false, keys: [FeedbackKeys.strokeCount], unfinished: true);
      expect(bad.verdictTone, FeedbackTone.problem);
      expect(bad.hints.first, const FeedbackNote(unfinishedHint, FeedbackTone.maybe));
      expect(bad.hints.last.tone, FeedbackTone.problem);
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
