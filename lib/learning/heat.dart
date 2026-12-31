/// How well a round is going, from 0 to 1: never shown, never stored
/// (`nf-pace-and-hands` D6). Pure Dart.
library;

import 'dart:math' as math;

import 'mastery.dart' show median;

/// Rises while an adult writes quickly, cleanly and without help, and falls
/// with a miss. It shortens what lies between cards, never the time a card
/// may take. The planner owns the one instance (`SessionPlanner.heat`) and
/// feeds it the first try of every card.
class Heat {
  double _value = 0;
  bool _hot = false;
  final List<double> _ratios = [], _starts = [];

  double get value => _value;

  /// Quick enough to skip what is only there to rest.
  bool get warm => _value >= 0.45 - 1e-9;

  /// Hot enough for the warm edge, until it cools below a half. Whether it
  /// lights is `Rewards.fire`.
  bool get hot => _hot;

  /// A round starts cold. The learner's usual times are kept.
  void startRound() {
    _value = 0;
    _hot = false;
  }

  /// One first try. [ratio]: its time against the expected one. [helped]: the
  /// model faded in or more. [unaided]: from memory, without any help.
  void observe({
    required bool legible,
    required bool unaided,
    required bool helped,
    required double match,
    required double ratio,
    int? startMs,
  }) {
    // Too few answers to know what is usual.
    final usual = _ratios.length < 5 ? null : median(_ratios);
    final start = _starts.length < 5 ? null : median(_starts);
    final clean = legible && unaided && match >= 0.75;
    if (!legible) {
      _value *= 0.40;
    } else if (helped) {
      _value *= 0.70;
    } else if (clean && usual != null && ratio <= 0.70 * usual && start != null && startMs != null && startMs <= 0.5 * start) {
      _value += 0.15;
    } else if (clean && usual != null && ratio <= 0.85 * usual) {
      _value += 0.05;
    } else {
      _value *= 0.85;
    }
    _value = math.min(1, _value);
    _hot = _value >= (_hot ? 0.50 : 0.75) - 1e-9;
    if (!legible || ratio > 6) return;
    _keep(_ratios, ratio);
    if (startMs != null && startMs >= 0) _keep(_starts, startMs.toDouble());
  }

  void _keep(List<double> l, double v) {
    l.add(v);
    if (l.length > 20) l.removeAt(0);
  }

  /// The pause before the next card, shorter when the round runs warm.
  Duration pause(Duration usual) {
    const least = Duration(milliseconds: 220);
    if (!warm || usual <= least) return usual;
    final short = usual * 0.6;
    return short < least ? least : short;
  }
}
