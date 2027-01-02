import 'dart:math' as math;

/// How near a language is to those the learner understands, for the hand
/// ([script]) and for the words ([language]): 0 nothing in common, 1 the
/// same. It sets how fast new letters come and where words begin; what counts
/// as known, and when it is due, is the same for everybody.
///
/// The numbers and where they come from: docs/research/pace-by-distance.md.
class Nearness {
  const Nearness({this.script = 0, this.language = 0, this.sameScript = false, this.writes = false});

  /// Nothing is known of it: the pace of before.
  static const none = Nearness();

  /// [language] (its tag) written in [system], for who understands
  /// [understood] (tag to writing system).
  factory Nearness.of(String language, String system, Map<String, String> understood) {
    final systems = understood.values.toSet();
    final same = systems.contains(system);
    var script = 0.0;
    for (final s in systems) {
      script = math.max(script, s == system ? 1 : _scripts[system]?[s] ?? 0);
    }
    // Every further way of writing helps a little.
    if (!same) script = math.min(0.95, script + 0.05 * math.min(2, math.max(0, systems.length - 1)));
    var words = 0.0;
    for (final l in understood.keys) {
      words = math.max(words, l == language ? 1 : _languages['$l $language'] ?? _languages['$language $l'] ?? 0.1);
    }
    return Nearness(script: script, language: words, sameScript: same, writes: same && system == 'latn');
  }

  final double script, language;

  /// A language understood is written in the same letters or characters.
  final bool sameScript;

  /// And the learner surely writes them. (Who understands Russian may never
  /// have written it, so there the first words find out.)
  final bool writes;

  /// More letters begun at once than for a script with nothing in common.
  int get moreLetters => (3 * script).round();

  /// Added to the share of words while letters are left.
  double get moreWords => 0.6 * script;

  /// How many letters the first words have, about.
  double get firstLength => sameScript ? 2.5 + 2.5 * language : 2;

  /// By the script learned, then the one known.
  static const _scripts = <String, Map<String, double>>{
    'latn': {'cyrl': 0.6, 'grek': 0.5},
    'cyrl': {'latn': 0.5, 'grek': 0.6},
    'grek': {'latn': 0.5, 'cyrl': 0.6},
    'hang': {'latn': 0.25, 'cyrl': 0.25, 'grek': 0.25, 'hani': 0.15, 'jpan': 0.15},
    'hebr': {'latn': 0.1, 'cyrl': 0.1, 'grek': 0.15, 'arab': 0.3},
    'arab': {'latn': 0.1, 'cyrl': 0.1, 'grek': 0.1, 'hebr': 0.25},
    'deva': {'latn': 0.1, 'cyrl': 0.1, 'grek': 0.1, 'telu': 0.3},
    'telu': {'latn': 0.1, 'cyrl': 0.1, 'grek': 0.1, 'deva': 0.3},
    'hani': {'jpan': 0.5},
    'jpan': {'hani': 0.4},
  };

  static const _languages = <String, double>{
    'es pt': 0.89, 'fr it': 0.89, 'es it': 0.82, 'it pt': 0.80, 'it ro': 0.77, 'es fr': 0.75, 'fr pt': 0.75, 'fr ro': 0.75, //
    'pt ro': 0.72, 'es ro': 0.71, 'en fr': 0.5, 'en es': 0.45, 'en it': 0.45, 'en pt': 0.45, 'en ro': 0.4, //
    'hr mk': 0.6, 'ru mk': 0.55, 'hr ru': 0.45, 'en ru': 0.24, 'ar he': 0.3, 'zh-Hans zh-Hant': 1, //
    'ja zh-Hans': 0.3, 'ja zh-Hant': 0.3, 'ja ko': 0.2, 'ko zh-Hans': 0.2, 'ko zh-Hant': 0.2, 'es nah': 0.15, 'hi te': 0.2,
  };

  @override
  String toString() => 'Nearness(script $script, language $language)';
}
