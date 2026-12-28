import 'dart:math' as math;

import 'assistance.dart';
import 'models.dart';

/// What a learner says about a script before placement (mastery-pacing
/// "Placement"): "never written it", "a little", "I can write it".
enum SelfReport {
  never('never'),
  little('little'),
  fluent('fluent');

  const SelfReport(this.jsonName);
  final String jsonName;

  static SelfReport? fromJson(Object? v) {
    for (final s in values) {
      if (s.jsonName == v) return s;
    }
    return null;
  }
}

/// Elo parameters (docs/research/placement-and-progression.md §3.1, §3.6).
abstract final class Elo {
  /// Prior θ for each self-report, and for a learner who gave none.
  static const priorNever = -2.5;
  static const priorLittle = -0.5;
  static const priorFluent = 2.0;
  static const priorAnonymous = -1.5;

  /// K(n) = 1 / (1 + βn), floored; a fixed, larger K during the probe.
  static const kAlpha = 1.0;
  static const kBeta = 0.05;
  static const kFloor = 0.15;
  static const kProbe = 1.2;

  /// Step of the word-tier offset δ.
  static const kTier = 0.3;

  /// Word attempts also credit the letters' θ, at this weight.

  /// θ penalty when two placed items of one group lapse.
  static const lapsePenalty = 0.7;

  static double prior(SelfReport? r) => switch (r) {
        SelfReport.never => priorNever,
        SelfReport.little => priorLittle,
        SelfReport.fluent => priorFluent,
        null => priorAnonymous,
      };

  static double sigmoid(double x) => 1 / (1 + math.exp(-x));

  static double k(int n) => math.max(kFloor, kAlpha / (1 + kBeta * n));
}

/// Score of one graded attempt in 0..1 (speed only ever helps):
/// illegible 0; legible 1.0 up to 1.2× the expected time, falling linearly
/// to 0.7 at 2.5×, never below 0.6.
double attemptScore({required bool legible, required double timeRatio}) {
  if (!legible) return 0;
  if (timeRatio <= 1.2) return 1.0;
  final s = 1.0 - 0.3 * (timeRatio - 1.2) / (2.5 - 1.2);
  return math.max(0.6, s);
}

/// How much an attempt at [level] says about unaided writing: recall (and
/// probes) 1.0, cover-write-compare 0.5, copy 0.25, trace 0.1, demo 0.
double evidenceWeight(Assistance level) => switch (level) {
      Assistance.recall || Assistance.free => 1.0,
      Assistance.coverWriteCompare => 0.5,
      Assistance.copy => 0.25,
      Assistance.trace => 0.1,
      Assistance.demo => 0,
    };

/// Difficulty priors b for a script's items, on one scale from the first
/// letter to the longest words: `b = −2 + 6·pos`, letters at pos 0–0.6 by
/// teaching rank, words 0.6–0.85 by length. Letters: +0.3 per stroke above
/// the script's median, −1.0 for Latin look-alikes, +0.5 for false friends.
Map<String, double> difficultyPriors(List<LearningItem> letters, List<LearningItem> words) {
  final out = <String, double>{};
  final sorted = [...letters]..sort((a, b) => a.order.compareTo(b.order));
  final strokes = [for (final i in sorted) i.strokeCount]..sort();
  final medianStrokes = strokes.isEmpty ? 0 : strokes[strokes.length ~/ 2];
  for (var r = 0; r < sorted.length; r++) {
    final i = sorted[r];
    final pos = sorted.length < 2 ? 0.0 : 0.6 * r / (sorted.length - 1);
    var b = -2 + 6 * pos;
    if (i.strokeCount > medianStrokes) b += 0.3 * (i.strokeCount - medianStrokes);
    b += switch (i.lookalike) {
      Lookalike.trueFriend => -1.0,
      Lookalike.falseFriend => 0.5,
      Lookalike.none => 0,
    };
    out.putIfAbsent(i.stateKey, () => b);
  }
  for (final w in words) {
    out[w.stateKey] = wordDifficulty(w.components.length);
  }
  return out;
}

/// Difficulty prior of a word of [letters] letters.
double wordDifficulty(int letters) => -2 + 6 * (0.6 + 0.25 * math.min(1.0, math.max(0, letters - 2) / 6));

/// A learner's proficiency in one script (mastery-pacing "Proficiency
/// estimate"): an Elo ability θ on the letters, an offset δ for the word
/// tier, and the placement bookkeeping. Stored next to the item states;
/// FSRS keeps deciding when each item is reviewed.
class ScriptProficiency {
  const ScriptProficiency({
    required this.script,
    required this.theta,
    this.attempts = 0,
    this.wordOffset = 0,
    this.selfReport,
    this.silent = false,
    this.placedAt,
    this.placedLevel,
    this.lapses = const {},
    this.dropped = const {},
    this.version = 1,
  });

  /// Teaching groups a placement presumed known, until two of their letters
  /// were missed: the others are taught the ordinary way.
  final Set<int> dropped;

  /// A fresh record from the learner's self-report ([report] null: they
  /// gave none, so placement is silent: probe-first cards decide).
  factory ScriptProficiency.fromReport(String script, SelfReport? report) => ScriptProficiency(
        script: script,
        theta: Elo.prior(report),
        selfReport: report,
        silent: report == null,
      );

  final String script;
  final double theta;

  /// Graded attempts folded in (drives K).
  final int attempts;

  /// δ of the word tier: θ + δ is the ability on words.
  final double wordOffset;
  final SelfReport? selfReport;

  /// No self-report: two legible probe-first recalls start a probe.
  final bool silent;

  /// When the placement probe finished (null: not placed).
  final DateTime? placedAt;

  /// Last probe position passed (−1: none; teaching groups first, then the
  /// word positions).
  final int? placedLevel;

  /// Lapses of placed items per teaching group (first reviews).
  final Map<String, int> lapses;
  final int version;

  /// The probe still has to run: the learner said "a little" or "I can
  /// write it" and no probe finished yet.
  bool get needsProbe =>
      placedAt == null && (selfReport == SelfReport.little || selfReport == SelfReport.fluent);

  /// Estimated chance of a legible, unaided attempt at an item of
  /// difficulty [b] (word tier when [word]).
  double chance(double b, {bool word = false}) => Elo.sigmoid(theta + (word ? wordOffset : 0) - b);

  /// Folds one attempt of [score] on an item of difficulty [b] in, with
  /// evidence [weight]. Probe attempts use the fixed probe K. A word
  /// attempt moves δ and credits θ at half weight.
  ScriptProficiency update({
    required double b,
    required double score,
    required double weight,
    bool word = false,
    bool probe = false,
  }) {
    if (weight <= 0) return this;
    final p = chance(b, word: word);
    // A word says nothing about letters not learned yet: it is spelled with
    // known ones.
    if (word) {
      return copyWith(
        wordOffset: wordOffset + weight * Elo.kTier * (score - p),
        attempts: attempts + 1,
      );
    }
    final k = probe ? Elo.kProbe : Elo.k(attempts);
    return copyWith(theta: theta + weight * k * (score - p), attempts: attempts + 1);
  }

  ScriptProficiency copyWith({
    double? theta,
    int? attempts,
    double? wordOffset,
    SelfReport? selfReport,
    bool? silent,
    DateTime? placedAt,
    int? placedLevel,
    Map<String, int>? lapses,
    Set<int>? dropped,
  }) =>
      ScriptProficiency(
        dropped: dropped ?? this.dropped,
        script: script,
        theta: theta ?? this.theta,
        attempts: attempts ?? this.attempts,
        wordOffset: wordOffset ?? this.wordOffset,
        selfReport: selfReport ?? this.selfReport,
        silent: silent ?? this.silent,
        placedAt: placedAt ?? this.placedAt,
        placedLevel: placedLevel ?? this.placedLevel,
        lapses: lapses ?? this.lapses,
        version: version,
      );

  Map<String, dynamic> toJson() => {
        'v': version,
        'script': script,
        'theta': theta,
        'n': attempts,
        'wordOffset': wordOffset,
        if (selfReport != null) 'selfReport': selfReport!.jsonName,
        if (silent) 'silent': true,
        if (placedAt != null) 'placedAt': placedAt!.toIso8601String(),
        if (placedLevel != null) 'placedLevel': placedLevel,
        if (lapses.isNotEmpty) 'lapses': lapses,
        if (dropped.isNotEmpty) 'dropped': dropped.toList()..sort(),
      };

  factory ScriptProficiency.fromJson(Map<String, dynamic> j) => ScriptProficiency(
        script: j['script'] as String,
        theta: (j['theta'] as num).toDouble(),
        attempts: (j['n'] as num?)?.toInt() ?? 0,
        wordOffset: (j['wordOffset'] as num?)?.toDouble() ?? 0,
        selfReport: SelfReport.fromJson(j['selfReport']),
        silent: j['silent'] as bool? ?? false,
        placedAt: j['placedAt'] == null ? null : DateTime.parse(j['placedAt'] as String),
        placedLevel: (j['placedLevel'] as num?)?.toInt(),
        lapses: {
          for (final e in ((j['lapses'] as Map?) ?? const {}).entries) e.key as String: (e.value as num).toInt(),
        },
        dropped: {for (final g in (j['dropped'] as List?) ?? const []) (g as num).toInt()},
        version: (j['v'] as num?)?.toInt() ?? 1,
      );

  @override
  String toString() =>
      'ScriptProficiency($script θ=${theta.toStringAsFixed(2)} δw=${wordOffset.toStringAsFixed(2)} n=$attempts'
      '${placedLevel == null ? '' : ' placed=$placedLevel'})';
}
