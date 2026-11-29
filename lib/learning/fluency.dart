import 'dart:math' as math;

import 'assistance.dart';
import 'baseline.dart';
import 'item_state.dart';
import 'models.dart';

/// Speed as part of proficiency (practice-session spec, "Speed score",
/// "Proficiency display", "Fluency per tier"; research
/// docs/research/auto-evaluation.md §6). Speed never fails an attempt: these
/// scores are for display and for the speed-gated content unlocks only.

/// Tiers with their own speed weight.
enum FluencyTier {
  letters(0.25),
  words(0.35),
  sentences(0.5);

  const FluencyTier(this.speedWeight);

  /// w in P = A·(1−w) + A·S·w.
  final double speedWeight;
}

/// An attempt slower than this many times the expected time has no speed
/// score (the learner was distracted).
const double speedOutlierRatio = 6;

/// A pause inside an attempt longer than this voids its speed score.
const Duration speedOutlierPause = Duration(seconds: 10);

/// Window accuracy below this keeps speed from counting toward unlocks.
const double fluencyMinAccuracy = 0.85;

/// `S = clamp(1 − ln(T/T_exp)/ln 3, 0, 1)`: 1 at or under the expected
/// time, ≈ 0.63 at 1.5×, ≈ 0.37 at 2×, 0 at 3× or slower. Null when the
/// attempt is an outlier (T > 6·T_exp, or a pause over 10 s).
double? speedScore(Duration t, Duration expected, {Duration? longestPause}) {
  if (expected <= Duration.zero || t <= Duration.zero) return null;
  final r = t.inMicroseconds / expected.inMicroseconds;
  if (r > speedOutlierRatio) return null;
  if (longestPause != null && longestPause > speedOutlierPause) return null;
  return (1 - math.log(r) / math.log(3)).clamp(0.0, 1.0);
}

/// Accuracy A in 0..1 (0 when illegible): 0.6·shape + 0.2·proportion and
/// position + 0.2·stroke order, renormalised over the parts that exist.
double accuracyScore({
  required bool legible,
  required double shape,
  double? proportion,
  double? position,
  bool? orderCorrect,
}) {
  if (!legible) return 0;
  var sum = 0.6 * shape, w = 0.6;
  final place = [?proportion, ?position];
  if (place.isNotEmpty) {
    sum += 0.2 * place.reduce((a, b) => a + b) / place.length;
    w += 0.2;
  }
  if (orderCorrect != null) {
    sum += 0.2 * (orderCorrect ? 1 : 0);
    w += 0.2;
  }
  return (sum / w).clamp(0.0, 1.0);
}

/// `P = A·(1−w) + A·S·w`. Speed is multiplied by A, so it can never make up
/// for illegibility. Without a speed score P is A.
double proficiency(double accuracy, double? speed, FluencyTier tier) {
  if (speed == null) return accuracy;
  final w = tier.speedWeight;
  return accuracy * (1 - w) + accuracy * speed * w;
}

/// Accuracy of a stored engine record (no placement scores kept there).
double recordAccuracy(AttemptRecord r) =>
    accuracyScore(legible: r.legible, shape: r.shapeScore, orderCorrect: r.orderCorrect);

/// Rolling fluency of one script and tier.
class TierFluency {
  const TierFluency({
    required this.attempts,
    required this.correctUnitsPerMinute,
    required this.relative,
    required this.accuracy,
    required this.meanAccuracy,
    required this.medianSpeed,
    required this.proficiency,
  });

  /// Attempts in the window.
  final int attempts;

  /// CUPM = 60 × legible units / Σ T (s): the rate correct score.
  final double correctUnitsPerMinute;

  /// F = CUPM ÷ baseline letters per minute.
  final double relative;

  /// Legible share of the window.
  final double accuracy;

  /// Mean A over the window.
  final double meanAccuracy;

  /// Median S over attempts that have one (null: none).
  final double? medianSpeed;

  /// Mean P over the window.
  final double proficiency;

  /// Speed counts toward unlocks only while accuracy holds.
  bool get speedCounts => accuracy >= fluencyMinAccuracy;

  /// F when [speedCounts], else 0.
  double get creditedRelative => speedCounts ? relative : 0;
}

/// Fluency over the last [window] recall-level attempts in [records]
/// (oldest first or any order). [units]: units written per attempt
/// (letters, or characters for Han); 1 for single glyphs. Outliers (no
/// speed score) are left out of the time sum. Null when there are none.
TierFluency? tierFluency(
  Iterable<AttemptRecord> records,
  Baseline baseline, {
  FluencyTier tier = FluencyTier.letters,
  int window = 20,
  int Function(AttemptRecord r)? units,
}) {
  final recalls = [
    for (final r in records)
      if (r.level == Assistance.recall) r,
  ]..sort((a, b) => a.at.compareTo(b.at));
  if (recalls.isEmpty) return null;
  final last = recalls.length <= window ? recalls : recalls.sublist(recalls.length - window);
  var seconds = 0.0, correct = 0, legible = 0;
  final speeds = <double>[];
  var sumA = 0.0, sumP = 0.0;
  for (final r in last) {
    final s = speedScore(r.duration, r.expected);
    final a = recordAccuracy(r);
    sumA += a;
    sumP += proficiency(a, s, tier);
    if (r.legible) legible++;
    if (s == null) continue;
    speeds.add(s);
    seconds += r.duration.inMicroseconds / 1e6;
    if (r.legible) correct += units?.call(r) ?? 1;
  }
  final cupm = seconds <= 0 ? 0.0 : 60 * correct / seconds;
  speeds.sort();
  return TierFluency(
    attempts: last.length,
    correctUnitsPerMinute: cupm,
    relative: baseline.lettersPerMinute <= 0 ? 0 : cupm / baseline.lettersPerMinute,
    accuracy: legible / last.length,
    meanAccuracy: sumA / last.length,
    medianSpeed: speeds.isEmpty ? null : speeds[speeds.length ~/ 2],
    proficiency: sumP / last.length,
  );
}

/// [tierFluency] over the recall records of [stateKeys] in [states].
TierFluency? scriptFluency(
  Iterable<String> stateKeys,
  Map<String, ItemState> states,
  Baseline baseline, {
  FluencyTier tier = FluencyTier.letters,
  int window = 20,
}) => tierFluency([for (final k in stateKeys) ...?states[k]?.recent], baseline, tier: tier, window: window);
