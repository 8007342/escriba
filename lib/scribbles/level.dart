/// What a scribble asks of the learner, and how hard: read from the same
/// estimate as the Mix (`r2-scribbles` D2). Nothing is counted here.
library;

import 'dart:math' as math;

import '../learning/learning.dart' show Nearness, ScriptProficiency, wordDifficulty;
import 'face.dart';
import 'model.dart';
import 'scribble_config.dart';

/// How long [s]'s answer is to write.
int answerLength(ScribbleSentence s) => s.answer.runes.length;

/// What the learner has met of an answer: whether the word was [written], on a
/// card or here, and how many of its letters never were ([unmet]; a Chinese
/// character counts as several, as there is more to write).
typedef WordMet = ({bool written, int unmet});

class ScribbleLevel {
  /// [from]: the least the learner wants to be asked. [sentences]: this
  /// learner's writing was read well enough for whole ones. [words]: how many
  /// words were read (`r3-scribble-flow` D7). [near]: how near the language is
  /// to those the learner understands. [met]: what the learner has met of an
  /// answer (null: nothing is known of it).
  ScribbleLevel(
    this.estimate, {
    this.from = ScribbleTask.word,
    this.sentences = false,
    this.words = 0,
    this.near = Nearness.none,
    this.met,
  });

  final int words;
  final Nearness near;
  final WordMet Function(ScribbleSentence s)? met;

  final ScribbleTask from;
  final bool sentences;

  final ScriptProficiency estimate;

  /// How hard the answer of [s] is, on the planner's scale.
  double difficultyOf(ScribbleSentence s) => switch (s.task) {
    ScribbleTask.word => wordDifficulty(answerLength(s)),
    ScribbleTask.words => wordDifficulty(answerLength(s) - 1) + ScribbleConfig.anotherWord * s.answer.split(' ').length,
    ScribbleTask.sentence => wordDifficulty(8) + ScribbleConfig.anotherWord * s.answer.split(' ').length,
  };

  /// The estimated chance that the learner writes the answer unaided.
  double chanceOf(ScribbleSentence s) => estimate.chance(difficultyOf(s), word: true);

  double _word(int letters) => estimate.chance(wordDifficulty(letters), word: true);

  /// 0 while the chance of [c] is small, 1 once it probably succeeds.
  double _rising(double c) =>
      ((c - ScribbleConfig.maybe) / (ScribbleConfig.surely - ScribbleConfig.maybe)).clamp(0.0, 1.0);

  /// Even short words would probably not succeed unaided.
  late final bool _beginner = _rising(_word(2)) < 1;

  WordMet? _metOf(ScribbleSentence s) => near.writes ? null : met?.call(s);

  /// The page begins with the answer in grey in its box: it has letters the
  /// learner never met, or is a new word for who has just begun. So a whole
  /// word is possible from the first scribble on.
  bool needsModel(ScribbleSentence s) {
    final m = _metOf(s);
    return m != null && (m.unmet > 0 || !m.written && _beginner && words < ScribbleConfig.modelFor);
  }

  /// [s] is asked ahead of the estimate.
  bool isAhead(ScribbleSentence s) => _beginner || needsModel(s);

  /// How long a word may be that is asked ahead.
  int _longest(ScribbleSentence s) =>
      (near.writes
          ? ScribbleConfig.writerWord + (ScribbleConfig.nearWord * near.language).round()
          : ScribbleConfig.firstWord - (ScribbleFace.of(s.lang).square ? 1 : 0)) +
      words ~/ ScribbleConfig.longerAfter;

  /// How often each is asked: one word for everybody at first; several words
  /// come in as they probably succeed, and then whole sentences. Who writes
  /// these letters already gets some of both after a few words read.
  late final Map<ScribbleTask, double> _shares = () {
    double share(int letters, int after) =>
        math.max(_rising(_word(letters)), near.writes && words >= after ? ScribbleConfig.early : 0);
    final several = ScribbleConfig.mostSeveral * share(6, ScribbleConfig.severalAfter);
    final whole = sentences ? ScribbleConfig.mostSentences * share(8, ScribbleConfig.sentencesAfter) : 0.0;
    final all = {
      ScribbleTask.word: (1 - several) * (1 - whole),
      ScribbleTask.words: several * (1 - whole),
      ScribbleTask.sentence: whole,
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
    final m = _metOf(s);
    // Who writes the alphabet meets the words of the cards again here.
    final strange = m == null ? (near.writes && (met?.call(s).written ?? false) ? -ScribbleConfig.fromCards : 0.0) : m.unmet * ScribbleConfig.unmetLetter + (m.written || !_beginner ? 0 : ScribbleConfig.unmetWord);
    if (isAhead(s)) {
      // A word written on the cards is no longer too long.
      final over = m != null && m.written ? 0 : math.max(0, answerLength(s) - _longest(s) - (m?.unmet == 0 ? ScribbleConfig.metLonger : 0));
      // Who has the model before them need not be able to read the sentence.
      return (_beginner ? 0.5 : 2.0) * math.max(0, above) + ScribbleConfig.tooLong * over + strange;
    }
    return strange + (above > 0 ? 2.0 * above : -0.7 * above) + 12 * math.max(0, (chanceOf(s) - ScribbleConfig.aim).abs() - 0.1);
  }
}
