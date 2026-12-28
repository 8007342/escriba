import 'dart:math' as math;

import 'baseline.dart';
import 'models.dart';

/// What one look at a letter tells [HandReader]: numbers around 0, the same
/// for every script.
class LetterEvidence {
  const LetterEvidence({
    this.shown = 0,
    this.ease = 0,
    this.promptness = 0,
    this.family = 0,
    this.lookalike = 0,
    this.strokes = 0,
    this.recalled = 0,
    this.missed = 0,
    this.script = 0,
  });

  /// Legible attempts with the model in sight (0 to 4).
  final double shown;

  /// How quickly the last one was written, and how soon the pen came down,
  /// against this learner's own habit (-2 slow to 2 quick).
  final double ease, promptness;

  /// How the other letters of its shape family went (-1 to 1).
  final double family;

  /// 1: a letter the learner knows from their own script. -1: it looks like
  /// one and is another.
  final double lookalike;

  /// Strokes above two (0 to 4).
  final double strokes;

  /// Times written from memory lately, and times it did not come (0 to 3).
  final double recalled, missed;

  /// How letters of this script come from memory, against an even chance
  /// (-1 to 1).
  final double script;

  List<double> get vector => [1, shown, ease, promptness, family, lookalike, strokes, recalled, missed, script];
}

/// Learns, card by card and on this device only, how one learner writes: how
/// fast they usually are, how soon they start, and from these how likely a
/// letter comes from memory. Nobody is asked anything.
///
/// The chance is a logistic model of ten numbers. It starts with weights
/// that hold for most people and moves them after every letter written
/// without a model, by little once it has seen many (stochastic gradient,
/// pulled back towards the start so that one bad day does not stick). That
/// is a few multiplications per card: no neural engine is needed, and it
/// works in every browser.
class HandReader {
  HandReader();

  static const _start = <double>[-1.5, 0.50, 1.10, 0.95, 0.50, 0.90, -0.12, 0.90, -0.75, 0.90];
  static const _rate = 0.12, _pull = 0.01;

  /// Log seconds from the card to the pen, before anything is known.
  static final double _promptStart = math.log(1.0);

  List<double> _w = [..._start];
  int _seen = 0;

  // Usual log time ratio of a guided letter, and its count.
  double _tempo = 0;
  int _tempoSeen = 0;
  double _prompt = _promptStart;
  int _promptSeen = 0;

  // Log factor on the baseline, from letters the learner knows well.
  double _pace = 0;
  int _paceSeen = 0;

  final Map<String, ({double sum, double n})> _scripts = {};

  /// Letters written from memory, or tried, that it has learned from.
  int get seen => _seen;

  static double _clamp(double x, [double by = 2]) => x.clamp(-by, by).toDouble();

  /// How quick [timeRatio] is for this learner.
  double easeOf(double timeRatio) => _clamp((_tempo - math.log(timeRatio.clamp(0.1, 10))) / 0.35);

  /// How prompt a start after [latencyMs] is for this learner (0: unknown).
  double promptnessOf(int? latencyMs) =>
      latencyMs == null || latencyMs < 0 ? 0 : _clamp((_prompt - math.log(latencyMs.clamp(100, 20000) / 1000)) / 0.6);

  /// How letters of [script] come from memory (-1 to 1; 0: not known yet).
  double skillIn(String script) {
    final s = _scripts[script];
    return s == null ? 0 : _clamp(2 * (s.sum + 2) / (s.n + 4) - 1, 1);
  }

  /// The chance that a letter with this evidence comes from memory.
  double chance(LetterEvidence e) {
    final x = e.vector;
    var z = 0.0;
    for (var i = 0; i < x.length; i++) {
      z += _w[i] * x[i];
    }
    return (1 / (1 + math.exp(-z))).clamp(0.02, 0.98).toDouble();
  }

  /// A letter was asked without its model, and came or not.
  void learnRecall(String script, LetterEvidence e, {required bool came}) {
    final error = (came ? 1 : 0) - chance(e);
    final rate = _rate / math.sqrt(1 + _seen / 60);
    final x = e.vector;
    for (var i = 0; i < x.length; i++) {
      _w[i] += rate * (error * x[i] - _pull * (_w[i] - _start[i]));
    }
    _seen++;
    final s = _scripts[script] ?? (sum: 0.0, n: 0.0);
    // The last twenty or so count.
    _scripts[script] = (sum: s.sum * 0.95 + (came ? 1 : 0), n: s.n * 0.95 + 1);
  }

  /// A legible letter written over or beside its model.
  void learnTempo(double timeRatio, int? latencyMs) {
    _tempoSeen++;
    // The starting habit weighs as much as ten letters.
    _tempo += (math.log(timeRatio.clamp(0.1, 10)) - _tempo) / math.min(60, _tempoSeen + 10);
    learnPrompt(latencyMs);
  }

  void learnPrompt(int? latencyMs) {
    if (latencyMs == null || latencyMs < 0) return;
    _promptSeen++;
    _prompt += (math.log(latencyMs.clamp(100, 20000) / 1000) - _prompt) / math.min(60, _promptSeen + 10);
  }

  /// A letter known for a while was written legibly from memory in
  /// [unscaled] times what the plain baseline expects.
  void learnPace(double unscaled) {
    _paceSeen++;
    final x = math.log(unscaled.clamp(0.25, 5));
    _pace += (x - _pace) / math.min(80, _paceSeen + 6);
  }

  /// The learner's own pace: [base] moved to how they really write.
  Baseline paced(Baseline base) {
    if (_paceSeen == 0) return base;
    final f = math.exp(_pace);
    return Baseline(
      lettersPerMinute: base.lettersPerMinute / f,
      secondsPerStroke: base.secondsPerStroke * f,
      measuredAt: base.measuredAt,
    );
  }

  /// How long a hidden letter waits before its model fades in: about three
  /// times as long as this learner usually needs to start.
  Duration get patience =>
      Duration(milliseconds: (3000 * math.exp(_prompt)).round().clamp(2200, 7000));

  Map<String, Object?> toJson() => {
        'v': 1,
        'w': _w,
        'seen': _seen,
        'tempo': [_tempo, _tempoSeen],
        'prompt': [_prompt, _promptSeen],
        'pace': [_pace, _paceSeen],
        'scripts': {for (final e in _scripts.entries) e.key: [e.value.sum, e.value.n]},
      };

  /// Anything unreadable starts afresh: it is learned again soon.
  factory HandReader.fromJson(Object? json) {
    final out = HandReader();
    try {
      final j = (json as Map).cast<String, Object?>();
      final w = [for (final v in j['w'] as List) (v as num).toDouble()];
      if (j['v'] != 1 || w.length != _start.length || w.any((v) => !v.isFinite)) return out;
      (double, int) pair(String k) => (((j[k] as List)[0] as num).toDouble(), ((j[k] as List)[1] as num).toInt());
      final tempo = pair('tempo'), prompt = pair('prompt'), pace = pair('pace');
      final scripts = {
        for (final e in (j['scripts'] as Map).entries)
          '${e.key}': (sum: ((e.value as List)[0] as num).toDouble(), n: ((e.value as List)[1] as num).toDouble()),
      };
      out
        .._w = w
        .._seen = (j['seen'] as num).toInt()
        .._tempo = tempo.$1
        .._tempoSeen = tempo.$2
        .._prompt = prompt.$1
        .._promptSeen = prompt.$2
        .._pace = pace.$1
        .._paceSeen = pace.$2
        .._scripts.addAll(scripts);
      return out;
    } catch (_) {
      return HandReader();
    }
  }

  /// [item]'s own part of the evidence.
  static double lookalikeOf(LearningItem item) => switch (item.lookalike) {
        Lookalike.trueFriend => 1,
        Lookalike.falseFriend => -1,
        Lookalike.none => 0,
      };
}
