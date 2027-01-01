class PenWatch {
  /// Whether a press that begins here is writing.
  bool Function(double x, double y)? writing;

  /// What was seen since the last call.
  Map<String, Object?> take() => const {};
  void dispose() {}
}
