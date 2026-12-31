/// Languages the learner can tick, and the tracks that practise them (pure
/// Dart). Read from `assets/content/languages.json`.
library;

import 'model.dart';

/// The languages the author reads and writes natively. The texts of every
/// other one are beta: compiled from sources, with no native reader yet.
const authorLanguages = {'en', 'es', 'fr'};

/// A language the learner can tick: one row of the Languages table.
class Language {
  const Language({
    required this.tag,
    required this.ownName,
    required this.trackId,
    required this.names,
    required this.packIds,
    required this.writingSystem,
    required this.direction,
    this.explains = false,
    this.beta = false,
    this.ttsLocale,
    this.ttsFallbacks = const [],
  });

  /// BCP 47 tag: en, es, fr, ja, ar, zh-Hans, zh-Hant, ru, he, hi, ko.
  final String tag;

  /// What its speakers call it.
  final String ownName;

  /// The track that practises writing it.
  final String trackId;

  /// Its name in each of the languages, by tag (Unicode CLDR).
  final Map<String, String> names;
  final List<String> packIds;

  /// latn, cyrl, arab, hani, jpan, hebr, deva, hang.
  final String writingSystem;
  final ScriptDirection direction;

  /// Whether the app can explain things in this language today. The others
  /// wait for their translations.
  final bool explains;

  /// Compiled from sources, not yet read by somebody who writes it.
  final bool beta;
  final String? ttsLocale;
  final List<String> ttsFallbacks;

  bool get isRtl => direction == ScriptDirection.rtl;

  /// Its name in the first of [tags] that has one.
  String nameIn(Iterable<String> tags) {
    for (final t in tags) {
      if (names[t] != null) return names[t]!;
    }
    return names['en'] ?? ownName;
  }

  @override
  String toString() => 'Language($tag)';
}

/// What is practised and scheduled: the planner's "script id". Item states
/// and proficiency records are keyed by it. Most tracks are one catalog
/// script; the Latin tracks share the `latin` pack, each with the letters,
/// sounds and words of its language.
class Track extends Script {
  const Track({
    required super.id,
    required super.name,
    required super.nativeName,
    required super.direction,
    required super.packIds,
    required super.iso15924,
    required this.writingSystem,
    this.language,
  }) : super(role: PackRole.target);

  /// The language it teaches (null in catalogs without a language table).
  final Language? language;

  /// Fonts, hands and guides follow it.
  final String writingSystem;

  /// Whether the letters are filtered by [language]: its pack also serves
  /// other tracks.
  bool get sharesPack => packIds.contains('latin');

  /// Written in Latin letters.
  bool get isLatin => writingSystem == 'latn';

  /// Whether a voice can read it aloud.
  bool get hasVoice => language == null || language!.ttsLocale != null;

  @override
  String toString() => 'Track($id)';
}
