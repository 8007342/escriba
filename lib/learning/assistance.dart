/// Assistance levels of the practice ladder (practice-session spec,
/// "Assistance ladder"). The single canonical enum: ink (`lib/ink/model.dart`)
/// re-exports it and the notebook UI aliases it as `AssistanceLevel`.
enum Assistance {
  /// Animated stroke order where data exists.
  demo,

  /// Writing over a faint model.
  trace,

  /// Writing with the model visible beside the slot.
  copy,

  /// Model hidden while writing, revealed for comparison.
  coverWriteCompare,

  /// Writing from the name or sound only.
  recall,

  /// Free writing (dictation, free-writing tier). Not part of the glyph
  /// ladder; ignored by the mastery state machine and by FSRS.
  free;

  /// Stable JSON name.
  String toJson() => name;

  static Assistance fromJson(String value) =>
      Assistance.values.firstWhere((a) => a.name == value,
          orElse: () => throw ArgumentError('Unknown assistance: $value'));
}
