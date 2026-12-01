/// Schema v2 enrichment models: polyglot cognate webs, word etymology/IPA,
/// morphological word-builder mini-lines, survival micro-phrases, and curated
/// illustrated cloze scenes (pure Dart).
library;

import 'dart:convert';

/// One script's entry in a cross-script polyglot cognate group.
class CognateEntry {
  const CognateEntry({
    required this.scriptId,
    required this.langLabel,
    required this.text,
    required this.translit,
    this.ipa,
    this.meaning,
  });

  final String scriptId;
  final String langLabel;
  final String text;
  final String translit;
  final String? ipa;
  final String? meaning;

  factory CognateEntry.fromJson(String scriptId, Map<String, Object?> j) => CognateEntry(
    scriptId: scriptId,
    langLabel: (j['lang'] as String?) ?? scriptId,
    text: j['text'] as String,
    translit: (j['translit'] as String?) ?? '',
    ipa: j['ipa'] as String?,
    meaning: j['meaning'] as String?,
  );
}

/// A cross-language cognate/root web grounding multiple scripts together.
class CognateGroup {
  const CognateGroup({
    required this.id,
    required this.family,
    required this.origin,
    required this.entries,
  });

  final String id;

  /// e.g. 'Semitic', 'Sino-Xenic', 'Indo-European', 'Wanderwort'.
  final String family;
  final String origin;

  /// Keyed by scriptId (`arab`, `hebr`, `cyrl`, `deva`, `hans`, `hant`, `jpan`, `hang`, `latn`).
  final Map<String, CognateEntry> entries;

  /// Returns echoes strictly in scripts the learner knows or actively studies,
  /// excluding [currentScriptId].
  List<CognateEntry> echoesFor({
    required String currentScriptId,
    required Set<String> activeScripts,
  }) => [
    for (final e in entries.entries)
      if (e.key != currentScriptId && activeScripts.contains(e.key)) e.value,
  ];

  factory CognateGroup.fromJson(Map<String, Object?> j) {
    final raw = (j['entries'] as Map?)?.cast<String, Object?>() ?? const {};
    return CognateGroup(
      id: j['id'] as String,
      family: (j['family'] as String?) ?? '',
      origin: (j['origin'] as String?) ?? '',
      entries: {
        for (final e in raw.entries)
          if (e.value is Map) e.key: CognateEntry.fromJson(e.key, (e.value as Map).cast<String, Object?>()),
      },
    );
  }
}

/// An everyday idiom or contextual usage example surfaced at mastered/fluent stages.
class UsageNote {
  const UsageNote({
    required this.text,
    required this.translit,
    required this.meaning,
    this.ttsText,
    this.literal,
  });

  final String text;
  final String translit;
  final String meaning;
  final String? ttsText;
  final String? literal;

  factory UsageNote.fromJson(Map<String, Object?> j) => UsageNote(
    text: j['text'] as String,
    translit: (j['translit'] as String?) ?? '',
    meaning: (j['meaning'] as String?) ?? '',
    ttsText: j['ttsText'] as String?,
    literal: j['literal'] as String?,
  );
}

/// Rich linguistic metadata attached to a specific `(scriptId, text)` word.
class WordEnrichment {
  const WordEnrichment({
    required this.scriptId,
    required this.text,
    this.ttsText,
    this.ipa,
    this.etymology,
    this.morphology,
    this.cognateGroup,
    this.cognateOf = const [],
    this.examples = const [],
    this.idioms = const [],
  });

  final String scriptId;
  final String text;
  final String? ttsText;
  final String? ipa;
  final String? etymology;
  final String? morphology;
  final String? cognateGroup;
  final List<String> cognateOf;
  final List<UsageNote> examples;
  final List<UsageNote> idioms;

  factory WordEnrichment.fromJson(Map<String, Object?> j) => WordEnrichment(
    scriptId: j['scriptId'] as String,
    text: j['text'] as String,
    ttsText: j['ttsText'] as String?,
    ipa: j['ipa'] as String?,
    etymology: j['etymology'] as String?,
    morphology: j['morphology'] as String?,
    cognateGroup: j['cognateGroup'] as String?,
    cognateOf: [for (final c in ((j['cognateOf'] as List?) ?? const [])) '$c'],
    examples: [
      for (final e in ((j['examples'] as List?) ?? const []))
        UsageNote.fromJson((e as Map).cast<String, Object?>()),
    ],
    idioms: [
      for (final e in ((j['idioms'] as List?) ?? const []))
        UsageNote.fromJson((e as Map).cast<String, Object?>()),
    ],
  );
}

/// One step in a 3-word morphological word-builder mini-line.
class MorphWord {
  const MorphWord({required this.text, required this.translit, required this.meaning, this.ttsText, this.gloss});

  final String text;
  final String translit;
  final String meaning;
  final String? ttsText;
  final String? gloss;

  factory MorphWord.fromJson(Map<String, Object?> j) => MorphWord(
    text: j['text'] as String,
    translit: (j['translit'] as String?) ?? '',
    meaning: (j['meaning'] as String?) ?? '',
    ttsText: j['ttsText'] as String?,
    gloss: j['gloss'] as String?,
  );
}

/// A 3-word morphological family written across one ruled line.
class MorphLine {
  const MorphLine({
    required this.id,
    required this.scriptId,
    required this.pattern,
    required this.explanation,
    required this.words,
  });

  final String id;
  final String scriptId;
  final String pattern;
  final String explanation;
  final List<MorphWord> words;

  factory MorphLine.fromJson(Map<String, Object?> j) => MorphLine(
    id: j['id'] as String,
    scriptId: j['scriptId'] as String,
    pattern: (j['pattern'] as String?) ?? '',
    explanation: (j['explanation'] as String?) ?? '',
    words: [
      for (final w in ((j['words'] as List?) ?? const []))
        MorphWord.fromJson((w as Map).cast<String, Object?>()),
    ],
  );
}

/// A joining pair (`formsInContext`), survival micro-phrase (`phrases`), or sentence (`sentences`).
class PhraseEntry {
  const PhraseEntry({
    required this.id,
    required this.scriptId,
    required this.tier,
    required this.text,
    required this.translit,
    required this.meaning,
    this.ttsText,
    this.ipa,
    this.idiom = false,
  });

  final String id;
  final String scriptId;

  /// `'formsInContext'` | `'phrases'` | `'sentences'`
  final String tier;
  final String text;
  final String translit;
  final String meaning;
  final String? ttsText;
  final String? ipa;
  final bool idiom;

  factory PhraseEntry.fromJson(Map<String, Object?> j) => PhraseEntry(
    id: j['id'] as String,
    scriptId: j['scriptId'] as String,
    tier: (j['tier'] as String?) ?? 'phrases',
    text: j['text'] as String,
    translit: (j['translit'] as String?) ?? '',
    meaning: (j['meaning'] as String?) ?? '',
    ttsText: j['ttsText'] as String?,
    ipa: j['ipa'] as String?,
    idiom: j['idiom'] == true,
  );
}

/// One blank inside a cloze fill-in-the-blank sentence.
class ClozeBlank {
  const ClozeBlank({
    required this.answer,
    required this.translit,
    required this.hint,
    this.ttsText,
  });

  final String answer;
  final String translit;
  final String hint;
  final String? ttsText;

  factory ClozeBlank.fromJson(Map<String, Object?> j) => ClozeBlank(
    answer: j['answer'] as String,
    translit: (j['translit'] as String?) ?? '',
    hint: (j['hint'] as String?) ?? '',
    ttsText: j['ttsText'] as String?,
  );
}

/// A fill-in-the-blank sentence card (optionally paired with a curated Tlatoani & Macron scene).
class ClozeScene {
  const ClozeScene({
    required this.id,
    required this.scriptId,
    required this.sceneId,
    required this.title,
    required this.caption,
    required this.complexity,
    required this.template,
    required this.blanks,
    required this.translation,
    this.fullTtsText,
  });

  final String id;
  final String scriptId;

  /// Visual scene identifier (e.g. `tlatoani-macron-cafe`, `tlatoani-market`, `macron-library`, `tlatoani-macron-garden`).
  final String sceneId;
  final String title;
  final String caption;

  /// 1 = single simple blank; 2 = deeper sentence / longer word; 3 = multiple blanks at once.
  final int complexity;

  /// Sentence containing one `____` marker per entry in [blanks].
  final String template;
  final List<ClozeBlank> blanks;
  final String translation;
  final String? fullTtsText;

  factory ClozeScene.fromJson(Map<String, Object?> j) => ClozeScene(
    id: j['id'] as String,
    scriptId: j['scriptId'] as String,
    sceneId: (j['sceneId'] as String?) ?? 'notebook',
    title: (j['title'] as String?) ?? '',
    caption: (j['caption'] as String?) ?? '',
    complexity: (j['complexity'] as int?) ?? 1,
    template: j['template'] as String,
    blanks: [
      for (final b in ((j['blanks'] as List?) ?? const []))
        ClozeBlank.fromJson((b as Map).cast<String, Object?>()),
    ],
    translation: (j['translation'] as String?) ?? '',
    fullTtsText: j['fullTtsText'] as String?,
  );
}

/// Bundle of polyglot cognate webs, word enrichment, morphological mini-lines,
/// phrases, and curated illustrated cloze scenes (`assets/content/enrichment.json`).
class EnrichmentPack {
  const EnrichmentPack({
    this.cognateGroups = const {},
    this.words = const {},
    this.morphLines = const [],
    this.phrases = const [],
    this.clozeScenes = const [],
  });

  static const empty = EnrichmentPack();

  final Map<String, CognateGroup> cognateGroups;

  /// Keyed by `'$scriptId|$text'`.
  final Map<String, WordEnrichment> words;
  final List<MorphLine> morphLines;
  final List<PhraseEntry> phrases;
  final List<ClozeScene> clozeScenes;

  WordEnrichment? wordFor(String scriptId, String text) => words['$scriptId|$text'];

  CognateGroup? cognateGroupFor(String scriptId, String text) {
    final direct = wordFor(scriptId, text)?.cognateGroup;
    if (direct != null) return cognateGroups[direct];
    for (final g in cognateGroups.values) {
      if (g.entries[scriptId]?.text == text) return g;
    }
    return null;
  }

  List<MorphLine> morphLinesFor(String scriptId) => [
    for (final m in morphLines)
      if (m.scriptId == scriptId) m,
  ];

  List<PhraseEntry> phrasesFor(String scriptId, {String? tier}) => [
    for (final p in phrases)
      if (p.scriptId == scriptId && (tier == null || p.tier == tier)) p,
  ];

  List<ClozeScene> clozeFor(String scriptId, {int? maxComplexity}) => [
    for (final c in clozeScenes)
      if (c.scriptId == scriptId && (maxComplexity == null || c.complexity <= maxComplexity)) c,
  ];

  static EnrichmentPack parse(String source) {
    final root = (jsonDecode(source) as Map).cast<String, Object?>();
    final groups = <String, CognateGroup>{};
    for (final raw in ((root['cognateGroups'] as List?) ?? const [])) {
      final g = CognateGroup.fromJson((raw as Map).cast<String, Object?>());
      groups[g.id] = g;
    }
    final words = <String, WordEnrichment>{};
    for (final raw in ((root['words'] as List?) ?? const [])) {
      final w = WordEnrichment.fromJson((raw as Map).cast<String, Object?>());
      words['${w.scriptId}|${w.text}'] = w;
    }
    return EnrichmentPack(
      cognateGroups: groups,
      words: words,
      morphLines: [
        for (final raw in ((root['morphLines'] as List?) ?? const []))
          MorphLine.fromJson((raw as Map).cast<String, Object?>()),
      ],
      phrases: [
        for (final raw in ((root['phrases'] as List?) ?? const []))
          PhraseEntry.fromJson((raw as Map).cast<String, Object?>()),
      ],
      clozeScenes: [
        for (final raw in ((root['clozeScenes'] as List?) ?? const []))
          ClozeScene.fromJson((raw as Map).cast<String, Object?>()),
      ],
    );
  }
}
