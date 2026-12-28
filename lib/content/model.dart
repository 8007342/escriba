/// Content catalog model (pure Dart, no Flutter imports).
///
/// Mirrors content-pack schema v1 (see `tool/content/README.md`).
library;

/// Writing direction of a script.
enum ScriptDirection { ltr, rtl }

ScriptDirection parseDirection(String s) =>
    s == 'rtl' ? ScriptDirection.rtl : ScriptDirection.ltr;

/// Whether a pack is a reference script (the learner already knows it) or a
/// target script (taught).
enum PackRole { reference, target }

/// A writing system the learner can select, e.g. `arab`, `hans`, `jpan`.
///
/// One script may be fed by several packs (`jpan` = hira + kana + jpan-kanji).
class Script {
  const Script({
    required this.id,
    required this.name,
    required this.nativeName,
    required this.direction,
    required this.role,
    required this.packIds,
    required this.iso15924,
  });

  /// Lowercase id: latn, cyrl, arab, hans, hant, jpan, hebr, deva, hang.
  final String id;

  /// Localised name by language code (en, fr, es).
  final Map<String, String> name;
  final String nativeName;
  final ScriptDirection direction;
  final PackRole role;

  /// Packs that contribute items, in catalog order.
  final List<String> packIds;

  /// ISO 15924 codes of those packs (e.g. Hira, Kana, Jpan).
  final List<String> iso15924;

  bool get isRtl => direction == ScriptDirection.rtl;

  String nameIn(String lang) => name[lang] ?? name['en'] ?? id;

  @override
  String toString() => 'Script($id)';
}

/// A source a pack was compiled from.
class PackSource {
  const PackSource({required this.name, this.url, this.path, this.license});
  final String name;
  final String? url;
  final String? path;
  final String? license;
}

/// Attribution entry for the attributions page, built from pack metadata.
class Attribution {
  const Attribution({
    required this.packId,
    required this.packName,
    required this.version,
    required this.sources,
    required this.licenses,
  });
  final String packId;
  final Map<String, String> packName;
  final int version;
  final List<PackSource> sources;
  final List<String> licenses;
}

/// Explicit TTS pronunciation cues for non-standalone glyphs (bare consonants,
/// silent signs, Han strokes, polyphonic kanji).
class TtsCue {
  const TtsCue({this.name, this.sound, this.carrier, this.ipa});

  final String? name;
  final String? sound;
  final String? carrier;
  final String? ipa;

  bool get isEmpty => name == null && sound == null && carrier == null && ipa == null;

  static const empty = TtsCue();
}

/// Example word for an item.
class Example {
  const Example({
    required this.text,
    this.translit,
    this.reading,
    this.vocalized,
    this.ttsText,
    this.position,
    this.cognateOf = const [],
    this.lang,
    this.script,
    this.meanings = const {},
  });

  /// The word as written in the target script.
  final String text;
  final String? translit;

  /// Kana reading (Japanese).
  final String? reading;

  /// Vocalised / pointed spelling (Arabic, Hebrew).
  final String? vocalized;

  /// Explicit TTS string (e.g. stressed Russian `молоко́`, vocalized Arabic, Japanese kana).
  final String? ttsText;

  /// Position of the target letter inside this sample word: `initial`, `medial`, or `final`.
  final String? position;

  /// Known languages (`en`, `fr`, `es`) for which this example is a cognate/internationalism.
  final List<String> cognateOf;

  /// Language of the word when the pack is multilingual (Latin: en/fr/es).
  final String? lang;

  /// ISO 15924 code when the example applies only to one script of a
  /// shared item ('Hans' / 'Hant'); null means it applies to all.
  final String? script;

  /// Meanings by reference language (en, fr, es).
  final Map<String, String> meanings;

  /// Best string to feed to TTS synthesis.
  String get speakText => ttsText ?? vocalized ?? reading ?? text;
}

/// A variant of an item (Hebrew dagesh/shin dot, Arabic hamza seats, ...).
class Variant {
  const Variant({required this.glyph, this.label, this.translit, this.sound, this.forms = const {}});
  final String glyph;
  final String? label;
  final String? translit;
  final String? sound;
  final Map<String, String> forms;
}

/// Cross-script anchors of an item.
class Anchors {
  const Anchors({this.sound = const {}, this.match, this.relation, this.shapeItem, this.soundItem});

  /// Sound hint per reference language.
  final Map<String, String> sound;

  /// exact | approx | none.
  final String? match;

  /// Cyrillic: true_friend | false_friend | new_shape | sign.
  final String? relation;

  /// Canonical id of a reference glyph with a similar shape.
  final String? shapeItem;

  /// Canonical id of a reference glyph with a similar sound.
  final String? soundItem;

  static const empty = Anchors();
}

/// One teachable glyph.
///
/// [id] is the canonical id: the pack's `sharedId` when the item is shared
/// by several packs (Han characters identical in Simplified and
/// Traditional), otherwise the pack-local id. Store progress under [id].
class Item {
  const Item({
    required this.id,
    required this.localIds,
    required this.packIds,
    required this.scriptIds,
    required this.kind,
    required this.glyph,
    required this.order,
    this.stateId,
    this.forms = const {},
    this.names = const {},
    this.meanings = const {},
    this.translit,
    this.translitSystems = const {},
    this.sound,
    this.tts = TtsCue.empty,
    this.languages = const [],
    this.ttsByLang = const {},
    this.anchors = Anchors.empty,
    this.falseFriendOf,
    this.finalFormOf,
    this.counterpart,
    this.hanziLink,
    this.confusables = const [],
    this.strokeCount,
    this.strokeCounts = const {},
    this.extended = false,
    this.verify = false,
    this.examples = const [],
    this.variants = const [],
    this.notes = const [],
    this.extra = const {},
  });

  final String id;

  /// Pack-local ids (`hans.u4eba`, `hant.u4eba`) that resolve to this item.
  final Set<String> localIds;
  final Set<String> packIds;

  /// Script ids (`hans`, `hant`, ...) this item belongs to.
  final Set<String> scriptIds;

  /// letter, sign, extra, final, vowel, consonant, conjunct, stroke,
  /// character, kana, yoon.
  final String kind;

  /// The primary form to write.
  final String glyph;

  /// Teaching order within its pack.
  final int order;

  /// The letter of another pack this one is written like (`latin.a` for the
  /// Portuguese a): what is learned of one counts for the other.
  final String? stateId;

  /// The key progress is stored under.
  String get stateKey => stateId ?? id;

  /// Named forms: lower/upper; isolated/initial/medial/final (Arabic,
  /// contextual strings with ZWJ); simplified/traditional; independent/matra/withKa;
  /// full/half.
  final Map<String, String> forms;
  final Map<String, String> names;
  final Map<String, String> meanings;
  final String? translit;
  final Map<String, String> translitSystems;

  /// IPA or sound description.
  final String? sound;
  final TtsCue tts;

  /// Languages that write this letter, when the pack serves several (empty:
  /// all of them).
  final List<String> languages;

  /// Speech cues per language of a pack that serves several.
  final Map<String, TtsCue> ttsByLang;
  final Anchors anchors;
  final String? falseFriendOf;
  final String? finalFormOf;

  /// Linked item in the other Han set (学 <-> 學).
  final String? counterpart;

  /// Kanji: the Han item with the same form.
  final String? hanziLink;

  /// Canonical ids of look-alike items (may be in other packs).
  final List<String> confusables;
  final int? strokeCount;

  /// Han: stroke count of each form.
  final Map<String, int> strokeCounts;
  final bool extended;

  /// Needs native-speaker review.
  final bool verify;
  final List<Example> examples;
  final List<Variant> variants;
  final List<String> notes;

  /// Script-specific data (connectsLeft, dots, shapeFamily, radical,
  /// strokeSequence, readings, row, ...).
  final Map<String, Object?> extra;

  bool get isShared => scriptIds.length > 1;

  /// Whether [lang] writes this letter.
  bool usedIn(String lang) => languages.isEmpty || languages.contains(lang);

  /// The letter as [lang] uses it: its speech cue, name and example words.
  Item forLanguage(String lang) => _copy(
        names: names[lang] == null ? names : {lang: names[lang]!, ...names},
        tts: ttsByLang[lang] ?? tts,
        examples: [for (final e in examples) if (e.lang == null || e.lang == lang) e],
      );

  /// Arabic positional form (isolated, initial, medial, final), if any.
  String? positionalForm(String position) => forms[position];

  /// Arabic: whether the letter joins the following letter.
  bool? get connectsLeft => extra['connectsLeft'] as bool?;

  /// Examples that apply to [script] (ISO 15924 code, e.g. 'Hant').
  List<Example> examplesFor(String? script) =>
      [for (final e in examples) if (e.script == null || script == null || e.script == script) e];

  Item merged(Item other) => _copy(
        localIds: {...localIds, ...other.localIds},
        packIds: {...packIds, ...other.packIds},
        scriptIds: {...scriptIds, ...other.scriptIds},
        tts: tts.isEmpty ? other.tts : tts,
      );

  Item _copy({
    Set<String>? localIds,
    Set<String>? packIds,
    Set<String>? scriptIds,
    Map<String, String>? names,
    TtsCue? tts,
    List<Example>? examples,
  }) =>
      Item(
        id: id,
        localIds: localIds ?? this.localIds,
        packIds: packIds ?? this.packIds,
        scriptIds: scriptIds ?? this.scriptIds,
        kind: kind,
        glyph: glyph,
        order: order,
        stateId: stateId,
        forms: forms,
        names: names ?? this.names,
        meanings: meanings,
        translit: translit,
        translitSystems: translitSystems,
        sound: sound,
        tts: tts ?? this.tts,
        languages: languages,
        ttsByLang: ttsByLang,
        anchors: anchors,
        falseFriendOf: falseFriendOf,
        finalFormOf: finalFormOf,
        counterpart: counterpart,
        hanziLink: hanziLink,
        confusables: confusables,
        strokeCount: strokeCount,
        strokeCounts: strokeCounts,
        extended: extended,
        verify: verify,
        examples: examples ?? this.examples,
        variants: variants,
        notes: notes,
        extra: extra,
      );

  @override
  String toString() => 'Item($id $glyph)';
}

/// An ordered set of items taught together.
class TeachingGroup {
  const TeachingGroup({required this.id, required this.label, required this.packId, required this.itemIds});
  final String id;
  final String label;
  final String packId;

  /// Canonical item ids.
  final List<String> itemIds;
}

/// A parsed content pack (one script pack file).
class ContentPack {
  const ContentPack({
    required this.id,
    required this.version,
    required this.role,
    required this.scriptId,
    required this.script,
    required this.lang,
    required this.direction,
    required this.name,
    required this.nativeName,
    required this.scriptName,
    required this.scriptNativeName,
    required this.sources,
    required this.licenses,
    required this.items,
    required this.teachingGroups,
    this.languages = const [],
    this.ttsLocale,
    this.ttsFallbacks = const [],
  });

  final String id;
  final int version;
  final PackRole role;

  /// Catalog script id (latn, cyrl, arab, hans, hant, jpan, hebr, deva, hang).
  final String scriptId;

  /// ISO 15924 code.
  final String script;
  final String lang;
  final List<String> languages;

  /// Explicit BCP-47 locale for browser TTS (e.g. `ar-SA`, `ru-RU`, `zh-CN`).
  final String? ttsLocale;
  final List<String> ttsFallbacks;

  /// Resolved BCP-47 TTS locale with sensible default derived from [lang].
  String get effectiveTtsLocale =>
      ttsLocale ??
      switch (lang) {
        'ar' => 'ar-SA',
        'ru' => 'ru-RU',
        'zh-Hans' => 'zh-CN',
        'zh-Hant' => 'zh-TW',
        'ja' => 'ja-JP',
        'he' => 'he-IL',
        'hi' => 'hi-IN',
        'ko' => 'ko-KR',
        _ => 'en-US',
      };
  final ScriptDirection direction;
  final Map<String, String> name;
  final String nativeName;
  final Map<String, String> scriptName;
  final String scriptNativeName;
  final List<PackSource> sources;
  final List<String> licenses;
  final List<Item> items;
  final List<TeachingGroup> teachingGroups;

  Attribution get attribution =>
      Attribution(packId: id, packName: name, version: version, sources: sources, licenses: licenses);
}

/// A word of an interest domain.
class DomainWord {
  /// The same word with its spelling in the language [tag].
  DomainWord spelled(String tag, Map<String, Object?> spelling) =>
      DomainWord(id: id, meanings: meanings, spellings: {...spellings, tag: spelling}, letters: letters);

  const DomainWord({required this.id, required this.meanings, required this.spellings, required this.letters});
  final String id;
  final Map<String, String> meanings;

  /// Spelling per language tag (ru, ar, zh-Hans, zh-Hant, ja, he, hi):
  /// {text, translit|pinyin|romaji|romanized, kana?, differs?}.
  final Map<String, Map<String, Object?>> spellings;

  /// Letters the learner writes per language (ja uses `ja_kana`).
  final Map<String, int> letters;
}

class Domain {
  const Domain({required this.id, required this.kind, required this.name, required this.words});
  final String id;

  /// generic | hobby.
  final String kind;
  final Map<String, String> name;
  final List<DomainWord> words;
}

/// The interest-domains pack.
class DomainsPack {
  const DomainsPack({
    required this.version,
    required this.sources,
    required this.licenses,
    required this.domains,
    required this.shortWords,
    this.name = const {},
  });
  final int version;
  final Map<String, String> name;
  final List<PackSource> sources;
  final List<String> licenses;
  final List<Domain> domains;

  /// Short practice words per key (ru, ar, zh, he, hi, ja), raw records.
  final Map<String, List<Map<String, Object?>>> shortWords;

  Attribution get attribution =>
      Attribution(packId: 'domains', packName: name, version: version, sources: sources, licenses: licenses);
}
