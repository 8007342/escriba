import 'models.dart';

/// One probe position: a teaching group (or a word band), with the items
/// that may stand for it, most typical first. A second item re-tests a
/// borderline pass or the probe's first failure.
class ProbePosition {
  const ProbePosition(this.items, {this.word = false});
  final List<LearningItem> items;
  final bool word;
}

/// The placement probe of one script (mastery-pacing "Placement"): a
/// galloping search over the script's positions (teaching groups in order,
/// then word bands), then a binary search between the last pass and the
/// first failure.
///
/// ```
/// lo = −1 (passed), hi = none (failed)
/// pass at g: lo = g; g = hi == none ? min(2g + 1, last) : ⌈(lo + hi) / 2⌉
/// fail at g: hi = g; g = ⌊(lo + hi) / 2⌋
/// a borderline pass (legible but slow), or the first failure, is
/// re-tested once with a second item of the same position; the re-test
/// decides (legible passes).
/// stop: hi − lo ≤ 1, lo = last, or the card limit.
/// ```
///
/// [level] is the last position passed (−1: none).
class PlacementProbe {
  PlacementProbe({
    required this.script,
    required this.positions,
    required int start,
    required this.maxCards,
    this.passScore = 0.7,
    this.borderlineScore = 0.6,
    int lo = -1,
  })  : _lo = lo,
        _g = positions.isEmpty ? 0 : start.clamp(lo + 1, positions.length - 1).toInt() {
    if (positions.isEmpty || _lo >= positions.length - 1) _done = true;
  }

  final String script;
  final List<ProbePosition> positions;
  final int maxCards;
  final double passScore;
  final double borderlineScore;

  int _lo;
  int? _hi;
  int _g;
  int _cards = 0;
  bool _retest = false;
  bool _failedOnce = false;
  bool _done = false;
  final Map<int, double> _scores = {};

  /// Last position passed (−1: none).
  int get level => _lo;
  int get cards => _cards;
  bool get isDone => _done;

  /// The position being probed now.
  int get position => _g;

  /// Probe score of the last passed position (1.0 when none was probed).
  double get levelScore => _scores[_lo] ?? 1.0;

  /// Score recorded for [position], if it was probed and passed.
  double? scoreAt(int position) => _scores[position];

  /// The item to probe next, or null when done.
  LearningItem? get nextItem {
    if (_done) return null;
    final items = positions[_g].items;
    if (items.isEmpty) return null;
    return items[_retest && items.length > 1 ? 1 : 0];
  }

  /// Records the score of the card for [nextItem].
  void record(double score, {bool skipped = false}) {
    if (_done) return;
    _cards++;
    final pass = score >= passScore;
    final borderline = !pass && score >= borderlineScore;
    // "I don't know" is an answer, not a slip: nothing to test again.
    final canRetest = !_retest && !skipped && positions[_g].items.length > 1;
    if (canRetest && (borderline || (!pass && !_failedOnce))) {
      if (!borderline) _failedOnce = true;
      _retest = true;
      if (_cards >= maxCards) _done = true;
      return;
    }
    // A re-test (or a position with one item) passes when legible, even
    // slow: the learner has written the position's items unaided.
    final passed = pass || borderline;
    _retest = false;
    final last = positions.length - 1;
    if (passed) {
      _lo = _g;
      _scores[_g] = score;
      if (_lo >= last) {
        _done = true;
      } else {
        _g = _hi == null ? (2 * _g + 1).clamp(_lo + 1, last) : ((_lo + _hi! + 1) ~/ 2);
      }
    } else {
      _failedOnce = true;
      _hi = _g;
      _g = (_lo + _hi!) ~/ 2;
    }
    if (_hi != null && _hi! - _lo <= 1) _done = true;
    if (_cards >= maxCards) _done = true;
    if (!_done && (_g <= _lo || (_hi != null && _g >= _hi!))) _done = true;
  }
}
