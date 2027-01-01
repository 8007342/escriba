/// What Scribbles make of a verdict (`r3-scribble-flow` D8): whatever can be
/// read is right, however ugly.
library;

import 'package:flutter/scheduler.dart';

import '../app/view_models.dart' show AttemptFeedbackView, FeedbackNote, FeedbackTone;
import '../grading/grading_core.dart';
import 'mulberry.dart';

extension Reading on Assessment {
  /// Complete and the right word (judged by the grader, `r3-reading`).
  bool get reads => readable;

  /// Readable, and no more than that.
  bool get ugly => reads && !legible;

  /// The same verdict as a pass: what the score, the record and the rewards
  /// see. The marks are taken from the verdict itself.
  Assessment get passed => !ugly
      ? this
      : Assessment(
          graderVersion: graderVersion,
          legible: true,
          scores: scores,
          feedbackKeys: const [],
          otherHand: otherHand,
          confusableMatches: confusableMatches,
          order: order,
          highlight: highlight,
          letters: letters,
          letterQualities: letterQualities,
          reading: reading,
          judge: byEye ? null : judge,
          ownShape: ownShape,
        );
}

/// Said while the grader takes its second look.
const lookingCloser = 'hm, let me look closer ...';

/// Until what was just changed is on the screen: the second look takes up to a
/// second or two of the one thread there is, and nothing can be drawn then.
Future<void> untilDrawn() async {
  final b = SchedulerBinding.instance;
  if (!b.framesEnabled) return;
  await b.endOfFrame;
  // The browser shows a frame only once its callback has returned.
  await Future<void>.delayed(const Duration(milliseconds: 8));
}

/// What is said of writing that can just be read.
const uglyLines = [
  'hmm, I can read it, but it is quite ugly',
  'I can read it! a doctor would be proud',
  'right word, wild handwriting',
  'it says what it should. beautiful? not yet',
  'readable! did you write it on a bus?',
  'yes! though the letters had a party',
  'I got it. it took me a second look',
  'correct, and quite a bit windswept',
  'well, a hen might have helped, but I can read it',
  'that is the word. it just got out of bed',
];

AttemptFeedbackView uglyFeedback(int seed) => AttemptFeedbackView(
  legible: true,
  hints: [FeedbackNote(Mulberry32.stream(seed, 'ugly').pick(uglyLines), FeedbackTone.maybe)],
);
