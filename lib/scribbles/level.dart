/// What a scribble asks of the learner, and how hard: read from the same
/// estimate as the Mix (`r2-scribbles` D2). Nothing is counted here.
library;

import 'dart:math' as math;

import '../learning/learning.dart' show ScriptProficiency, wordDifficulty;
import 'model.dart';
import 'scribble_config.dart';

enum ScribbleTask { letter, word }

extension TaskOf on ScribbleSentence {
  ScribbleTask get task => isLetter ? ScribbleTask.letter : ScribbleTask.word;
}

/// How long [s]'s answer is to write.
int answerLength(ScribbleSentence s) => s.answer.runes.length;

class ScribbleLevel {
  ScribbleLevel(this.estimate, {double Function(ScribbleSentence s)? letterDifficulty}) : _letter = letterDifficulty ?? ((_) => 0);

  final ScriptProficiency estimate;
  final double Function(ScribbleSentence s) _letter;

  /// How hard the answer of [s] is, on the planner's scale.
  double difficultyOf(ScribbleSentence s) => s.isLetter ? _letter(s) : wordDifficulty(answerLength(s));

  /// The estimated chance that the learner writes the answer unaided.
  double chanceOf(ScribbleSentence s) => estimate.chance(difficultyOf(s), word: !s.isLetter);

  double _word(int letters) => estimate.chance(wordDifficulty(letters), word: true);

  /// The share of scribbles that ask for a single letter: most of them for a
  /// beginner, none once short words probably succeed.
  late final double letters =
      ScribbleConfig.mostLetters *
      ((ScribbleConfig.surely - _word(2)) / (ScribbleConfig.surely - ScribbleConfig.maybe)).clamp(0.0, 1.0);

  double shareOf(ScribbleTask t) => switch (t) {
    ScribbleTask.letter => letters,
    ScribbleTask.word => 1 - letters,
  };

  /// How hard a sentence to read suits (1 to 5).
  late final int reading = 1 +
      [estimate.chance(0), _word(2), _word(5), _word(8)].where((c) => c >= ScribbleConfig.surely).length;

  /// How badly [s] suits now (0: well).
  double misfit(ScribbleSentence s) {
    final above = s.level - reading;
    return (above > 0 ? 2.0 * above : -0.7 * above) + 12 * math.max(0, (chanceOf(s) - ScribbleConfig.aim).abs() - 0.1);
  }
}
