/// What a scribble asks of the learner, and how hard: read from the same
/// estimate as the Mix (`r2-scribbles` D2). Nothing is counted here.
library;

import 'dart:math' as math;

import '../learning/learning.dart' show ScriptProficiency, wordDifficulty;
import 'face.dart';
import 'model.dart';
import 'scribble_config.dart';

/// How long [s]'s answer is to write.
int answerLength(ScribbleSentence s) => s.answer.runes.length;

class ScribbleLevel {
  /// [from]: the least the learner wants to be asked. [sentences]: this
  /// learner's writing was read well enough for whole ones. [singles]: the
  /// points for single characters passed, [words]: how many words were read
  /// (`r3-scribble-flow` D7).
  ScribbleLevel(
    this.estimate, {
    double Function(ScribbleSentence s)? letterDifficulty,
    this.from = ScribbleTask.letter,
    this.sentences = false,
    this.singles = 0,
    this.words = 0,
  }) : _letter = letterDifficulty ?? ((_) => 0);

  final int singles, words;

  final ScribbleTask from;
  final bool sentences;

  final ScriptProficiency estimate;
  final double Function(ScribbleSentence s) _letter;

  /// How hard the answer of [s] is, on the planner's scale.
  double difficultyOf(ScribbleSentence s) => switch (s.task) {
    ScribbleTask.letter => _letter(s),
    ScribbleTask.word => wordDifficulty(answerLength(s)),
    ScribbleTask.words => wordDifficulty(answerLength(s) - 1) + ScribbleConfig.anotherWord * s.answer.split(' ').length,
    ScribbleTask.sentence => wordDifficulty(8) + ScribbleConfig.anotherWord * s.answer.split(' ').length,
  };

  /// The estimated chance that the learner writes the answer unaided.
  double chanceOf(ScribbleSentence s) => estimate.chance(difficultyOf(s), word: !s.isLetter);

  double _word(int letters) => estimate.chance(wordDifficulty(letters), word: true);

  /// 0 while the chance of [c] is small, 1 once it probably succeeds.
  double _rising(double c) =>
      ((c - ScribbleConfig.maybe) / (ScribbleConfig.surely - ScribbleConfig.maybe)).clamp(0.0, 1.0);

  /// The estimate alone would still ask for single letters.
  late final bool _beginner = _rising(_word(2)) < 1;

  /// Words come all the same: a few characters were passed.
  late final bool _soon = singles >= ScribbleConfig.singlesPassed || words >= ScribbleConfig.wordsRead;

  /// [s] is asked ahead of the estimate.
  bool isAhead(ScribbleSentence s) => _beginner && !s.isLetter;

  /// How long a word may be that is asked ahead.
  int _longest(ScribbleSentence s) =>
      ScribbleConfig.firstWord - (ScribbleFace.of(s.lang).square ? 1 : 0) + words ~/ ScribbleConfig.longerAfter;

  /// How often each is asked: single letters mostly for a beginner, and none
  /// once two or three were passed or short words probably succeed; then in
  /// the same way several words come in, and whole sentences.
  late final Map<ScribbleTask, double> _shares = () {
    final letters = _soon ? 0.0 : ScribbleConfig.mostLetters * (1 - _rising(_word(2)));
    final several = ScribbleConfig.mostSeveral * _rising(_word(6));
    final whole = sentences ? ScribbleConfig.mostSentences * _rising(_word(8)) : 0.0;
    final all = {
      ScribbleTask.letter: letters,
      ScribbleTask.word: (1 - letters) * (1 - several) * (1 - whole),
      ScribbleTask.words: (1 - letters) * several * (1 - whole),
      ScribbleTask.sentence: (1 - letters) * whole,
    }..removeWhere((t, _) => t.index < from.index);
    // Asked for more than the level gives: that then.
    return all.values.any((v) => v > 0) ? all : {from: 1.0};
  }();

  double shareOf(ScribbleTask t) => _shares[t] ?? 0;

  /// How hard a sentence to read suits (1 to 5).
  late final int reading = 1 +
      [estimate.chance(0), _word(2), _word(5), _word(8)].where((c) => c >= ScribbleConfig.surely).length;

  /// How badly [s] suits now (0: well).
  double misfit(ScribbleSentence s) {
    final above = s.level - reading;
    if (isAhead(s)) {
      return 2.0 * math.max(0, above) + ScribbleConfig.tooLong * math.max(0, answerLength(s) - _longest(s));
    }
    return (above > 0 ? 2.0 * above : -0.7 * above) + 12 * math.max(0, (chanceOf(s) - ScribbleConfig.aim).abs() - 0.1);
  }
}
