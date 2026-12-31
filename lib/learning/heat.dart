/// How well a round is going, from 0 to 1: never shown, never stored
/// (`nf-pace-and-hands` D6, which fills this file). Pure Dart.
library;

/// Stub: always cold. The planner owns the one instance
/// (`SessionPlanner.heat`); the first try of a card feeds it from
/// `PracticeController`'s `record()`.
class Heat {
  /// A round starts cold.
  void startRound() {}

  /// Hot enough for the warm edge. Whether it lights is `Rewards.fire`.
  bool get hot => false;

  /// The pause before the next card, shorter when the round runs hot.
  Duration pause(Duration usual) => usual;
}
