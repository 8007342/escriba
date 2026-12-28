/// What the learner wants to practise now: a mode and some of the selected
/// languages (practice-modes "Focus").
library;

/// The practice modes. A mode only narrows which cards are admitted: it
/// never opens a gate, raises a limit or skips a step.
enum PracticeMode {
  /// Every card, as the planner sees fit.
  mix,

  /// Letters only.
  letters,

  /// Words only.
  words,

  /// A short round of reviews: due ones, then the weakest known items.
  review;

  bool get admitsLetters => this != words;
  bool get admitsWords => this != letters;
}

/// A [mode] and the scripts it is for (none: all the selected ones). Stored
/// per profile (prefs key `practiceFocus`).
class PracticeFocus {
  const PracticeFocus({this.mode = PracticeMode.mix, this.scripts = const {}});

  static const everything = PracticeFocus();

  final PracticeMode mode;

  /// Script ids; ids that are not selected any more are ignored.
  final Set<String> scripts;

  /// The [targets] in focus, in their order; all of them when none is.
  List<String> among(List<String> targets) {
    if (scripts.isEmpty) return targets;
    final l = targets.where(scripts.contains).toList();
    return l.isEmpty ? targets : l;
  }

  PracticeFocus withMode(PracticeMode m) => PracticeFocus(mode: m, scripts: scripts);
  PracticeFocus withScript(String id, bool on) =>
      PracticeFocus(mode: mode, scripts: on ? {...scripts, id} : ({...scripts}..remove(id)));
  PracticeFocus allScripts() => PracticeFocus(mode: mode);

  Map<String, Object?> toJson() => {
        'v': 1,
        // A review is a single round: it is never what a run starts with.
        'mode': (mode == PracticeMode.review ? PracticeMode.mix : mode).name,
        'scripts': [...scripts]..sort(),
      };

  /// Tolerant: anything unreadable is [everything].
  static PracticeFocus fromJson(Object? raw) {
    if (raw is! Map) return everything;
    final s = raw['scripts'];
    final mode = PracticeMode.values.where((m) => m.name == raw['mode'] && m != PracticeMode.review).firstOrNull;
    return PracticeFocus(
      mode: mode ?? PracticeMode.mix,
      scripts: {if (s is List) for (final x in s) if (x is String) x},
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PracticeFocus &&
      other.mode == mode &&
      other.scripts.length == scripts.length &&
      other.scripts.containsAll(scripts);

  @override
  int get hashCode => Object.hash(mode, Object.hashAllUnordered(scripts));

  @override
  String toString() => 'PracticeFocus(${[mode.name, ...scripts].join(', ')})';
}
