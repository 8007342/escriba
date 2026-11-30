/// What the learner asked for more of in a practice run (practice-session
/// "Run overview and preferences"; mastery-pacing "Practice preferences").
library;

/// Kinds of card a learner can ask for more of.
enum CardKind {
  /// Letter cards (anything that is not a word).
  letters('letters'),

  /// Word cards spelled with acquired letters.
  words('words'),

  /// Reviews: due ones always come first; asking for more mixes in early
  /// reviews of the weakest acquired items.
  reviews('reviews'),

  /// New letters (introductions).
  newLetters('new');

  const CardKind(this.jsonName);
  final String jsonName;

  static CardKind? fromJson(Object? v) {
    for (final k in values) {
      if (k.jsonName == v) return k;
    }
    return null;
  }
}

/// The learner's "more of …" choices: scripts and kinds of card. Stored per
/// profile (prefs key `practicePreferences`); a missing or unreadable record
/// is the empty preference (no weighting).
class PracticePreferences {
  const PracticePreferences({this.scripts = const {}, this.kinds = const {}});

  static const none = PracticePreferences();

  /// Script ids the learner wants more of.
  final Set<String> scripts;

  /// Kinds of card the learner wants more of.
  final Set<CardKind> kinds;

  bool get isEmpty => scripts.isEmpty && kinds.isEmpty;

  bool prefersScript(String script) => scripts.contains(script);
  bool prefers(CardKind k) => kinds.contains(k);

  /// More words and not more letters (or the reverse): one cancels the other.
  bool get moreWords => prefers(CardKind.words) && !prefers(CardKind.letters);
  bool get moreLetters => prefers(CardKind.letters) && !prefers(CardKind.words);

  PracticePreferences withScript(String script, bool more) =>
      PracticePreferences(scripts: more ? {...scripts, script} : ({...scripts}..remove(script)), kinds: kinds);

  PracticePreferences withKind(CardKind kind, bool more) =>
      PracticePreferences(scripts: scripts, kinds: more ? {...kinds, kind} : ({...kinds}..remove(kind)));

  Map<String, Object?> toJson() => {
        'version': 1,
        'scripts': [...scripts]..sort(),
        'kinds': [for (final k in CardKind.values) if (kinds.contains(k)) k.jsonName],
      };

  /// Tolerant: anything unreadable becomes [none].
  static PracticePreferences fromJson(Object? raw) {
    if (raw is! Map) return none;
    final s = raw['scripts'];
    final k = raw['kinds'];
    return PracticePreferences(
      scripts: {if (s is List) for (final x in s) if (x is String) x},
      kinds: {if (k is List) for (final x in k) ?CardKind.fromJson(x)},
    );
  }

  @override
  bool operator ==(Object other) =>
      other is PracticePreferences &&
      other.scripts.length == scripts.length &&
      other.scripts.containsAll(scripts) &&
      other.kinds.length == kinds.length &&
      other.kinds.containsAll(kinds);

  @override
  int get hashCode => Object.hash(Object.hashAllUnordered(scripts), Object.hashAllUnordered(kinds));

  @override
  String toString() => 'PracticePreferences(${[...scripts, ...kinds.map((k) => k.jsonName)].join(', ')})';
}
