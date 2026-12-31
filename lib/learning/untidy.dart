/// "Known, untidy": an answer from memory that the grader cannot call
/// legible, though nothing suggests another letter (`nf-pace-and-hands` D4).
library;

import '../grading/assessment.dart';
import 'pacing_config.dart';

/// Whether [a], the answer to a letter asked from memory, is neither right
/// nor forgotten. [met]: the letter was written from memory before.
///
/// `Assessment.confusableMatches` holds the look-alikes and, for a near miss,
/// the other letters of the script: none may fit better than the one asked.
bool knownUntidy(Assessment a, {required bool met, PacingConfig config = const PacingConfig()}) {
  final s = a.scores;
  return met &&
      !a.legible &&
      a.confusedWith == null &&
      s.match >= config.untidyLow &&
      s.match < 0.70 &&
      s.coverage >= config.untidyCoverage &&
      !a.feedbackKeys.contains(FeedbackKeys.confusableDots) &&
      a.confusableMatches.values.every((m) => m <= s.match);
}
