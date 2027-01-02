/// Conversions between the engines' own types (content, learning, grading,
/// ink, storage). Each engine stays independent; only this file knows them
/// all.
library;

import 'dart:math' as math;

import '../content/catalog.dart';
import '../content/enrichment.dart';
import '../content/model.dart';
import '../grading/assessment.dart';
import '../grading/input.dart';
import '../ink/codec.dart';
import '../ink/model.dart';
import '../learning/learning.dart' as learning;
import '../storage/records.dart' as storage;
import 'arabic_joining.dart';
import 'familiar_words.dart';
import 'nearness.dart';
import 'script_info.dart';
import 'sentence_words.dart';

// ------------------------------------------------------------ content → learning

/// Default stroke count when the pack gives none (letters, kana rows).
int strokeCountOf(Item item) =>
    item.strokeCount ??
    (item.strokeCounts.isEmpty ? null : item.strokeCounts.values.first) ??
    switch (item.kind) {
      'stroke' => 1,
      _ => 2,
    };

/// The pack-local id of [item] inside [scriptId] (`hans.u4eba` for the
/// shared `han.u4eba` in `hans`), or the canonical id.
String localIdIn(Catalog catalog, Item item, String scriptId) {
  final packs = catalog.trackOrScript(scriptId)?.packIds ?? const <String>[];
  for (final l in item.localIds) {
    final prefix = l.contains('.') ? l.substring(0, l.indexOf('.')) : l;
    if (packs.contains(prefix)) return l;
  }
  return item.id;
}

/// Learning items of one catalog script, in teaching order.
///
/// Item ids are pack-local inside shared Han items (`hans.u4eba` and
/// `hant.u4eba`), with the canonical id as `sharedId`, so both scripts
/// share one item state. A Traditional item linked to a Simplified
/// counterpart (學 → 学) becomes its variant.
///
/// [understood]: the languages the learner understands. When one of them is
/// written in the letters of a track, the letters none of them uses (ç for an
/// English speaker, ѓ for a Russian one, the characters that Traditional
/// Chinese writes otherwise) are marked unfamiliar and come last.
List<learning.LearningItem> learningItemsFor(
  Catalog catalog,
  String scriptId, {
  List<String> understood = const [],
}) {
  // The Latin tracks teach the same letters: one state (`latin.a`), an id
  // per track (`latn-fr.a`) that looks up the letter as French uses it.
  final track = catalog.track(scriptId);
  final ofTrack = track?.sharesPack ?? false;
  final alphabet = {
    if (track?.isLatin ?? false)
      for (final t in understood)
        if (catalog.language(t)?.writingSystem == track!.writingSystem) t,
  };
  final system = track?.writingSystem;
  final systems = {for (final t in understood) ?catalog.language(t)?.writingSystem};
  // Outside Latin: what the tracks of the languages understood teach.
  final own = system == null || track!.isLatin || !systems.contains(system)
      ? null
      : {
          for (final t in understood)
            if (catalog.language(t) case final l? when l.writingSystem == system)
              for (final it in catalog.itemsForScript(l.trackId)) it.stateId ?? it.id,
        };
  final kanji = {
    if (system == 'jpan' && systems.contains('hani'))
      for (final t in understood)
        if (catalog.language(t) case final l? when l.writingSystem == 'hani')
          for (final it in catalog.itemsForScript(l.trackId)) it.stateId ?? it.id,
  };
  final groupOf = <String, String>{};
  for (final g in catalog.teachingGroups(scriptId)) {
    for (final id in g.itemIds) {
      groupOf.putIfAbsent(catalog.canonicalId(id) ?? id, () => g.id);
    }
  }
  // The Latin pack lists its letters alphabetically; they are taught by how
  // the pen moves (the groups), as in school.
  final taught = ofTrack ? groupOf.keys.toList() : const <String>[];
  final script = catalog.trackOrScript(scriptId);
  final packOrder = script?.packIds ?? const <String>[];
  final out = <learning.LearningItem>[];
  final items = catalog.itemsForScript(scriptId);
  final plainKeys = {for (final it in items) it.glyph: ofTrack ? it.id : it.stateId ?? it.id};
  final jamo = {
    if (scriptId == 'hang')
      for (final it in items)
        if (it.glyph.runes.length == 1 && decomposeHangulSyllable(it.glyph.runes.single) == null) it.glyph: it.stateId ?? it.id,
  };
  for (var i = 0; i < items.length; i++) {
    final it = items[i];
    String? variantOf;
    if (scriptId == 'hant' && it.counterpart != null) {
      final base = catalog.item(it.counterpart!);
      if (base != null && base.scriptIds.contains('hans')) variantOf = localIdIn(catalog, base, 'hans');
    }
    final letter = ofTrack || it.stateId == null ? it : catalog.item(it.stateId!);
    // A letter only this language's own file has (ã, ș, ā) is in no other.
    final ownFile = !ofTrack && it.stateId == null && !alphabet.contains(track?.language?.tag);
    final unfamiliar = own != null
        ? !own.contains(it.stateId ?? it.id)
        : alphabet.isNotEmpty && (ownFile || !(letter != null && alphabet.any(letter.usedIn)));
    final group = groupOf[it.id];
    out.add(
      learning.LearningItem(
        id: ofTrack
            ? Catalog.trackItemId(scriptId, it)
            : it.isShared
            ? localIdIn(catalog, it, scriptId)
            : it.id,
        sharedId: it.stateId ?? (ofTrack || it.isShared ? it.id : null),
        script: scriptId,
        strokeCount: strokeCountOf(it),
        // Multi-pack scripts (jpan: hira, kana, kanji) keep pack order.
        order: ofTrack
            ? taught.indexOf(it.id) + (unfamiliar ? 1000 : 0)
            : _packIndex(packOrder, it) * 10000 + it.order + (unfamiliar ? 1000 : 0),
        teachingGroup: unfamiliar && group != null ? '$group.unfamiliar' : group,
        unfamiliar: unfamiliar,
        madeOf: jamo.isEmpty || it.glyph.runes.length != 1 ? const [] : _blockOf(it.glyph.runes.single, jamo),
        accentOf: plainKeys[plainLetter(it.glyph)],
        variantOf: variantOf,
        lookalike: system != null && sharesShape(it.glyph, system, systems) || kanji.contains(it.stateId ?? it.id)
            ? learning.Lookalike.trueFriend
            : switch ((it.anchors.relation == null ? letter : it)?.anchors.relation) {
                'true_friend' => learning.Lookalike.trueFriend,
                'false_friend' => learning.Lookalike.falseFriend,
                _ => learning.Lookalike.none,
              },
      ),
    );
  }
  return (track?.isLatin ?? false) || own != null ? (out..sort((a, b) => a.order.compareTo(b.order))) : out;
}

/// The characters a letter is easily taken for, by grading script and as
/// written in words (lower case for Latin and Cyrillic).
class LookalikeIndex {
  LookalikeIndex(this.catalog);

  final Catalog catalog;
  final Map<String, Map<String, List<String>>> _byScript = {};

  List<String> of(String script, String glyph) =>
      (_byScript[script] ??= _index(script))[glyph] ?? const [];

  /// The letters of [track], as written in words.
  List<String> alphabetOf(String track) => _alphabets[track] ??= [
    for (final it in catalog.itemsForScript(track))
      if (_inWords(it) case final g when g.runes.length == 1) g,
  ];
  final Map<String, List<String>> _alphabets = {};

  Map<String, List<String>> _index(String script) {
    final out = <String, Set<String>>{};
    for (final id in script == 'hani' ? const ['hans', 'hant'] : [script]) {
      for (final it in catalog.itemsForScript(id)) {
        final g = _inWords(it);
        for (final c in catalog.confusablesOf(it)) {
          final o = _inWords(c);
          if (o == g || o.runes.length != 1 || !c.scriptIds.contains(id)) continue;
          (out[g] ??= {}).add(o);
          (out[o] ??= {}).add(g);
        }
      }
    }
    return {for (final e in out.entries) e.key: e.value.toList()};
  }

  static String _inWords(Item it) => it.forms['lower'] ?? it.glyph;
}

// ------------------------------------------------------------ words

/// A word the learner can be asked to write: the planner's item plus what
/// the card shows, speaks, and progressively reveals as mastery climbs.
class WordEntry {
  const WordEntry({
    required this.item,
    required this.text,
    required this.translit,
    required this.meanings,
    this.ttsText,
    this.ipa,
    this.etymology,
    this.morphology,
    this.cognateGroup,
    this.cognateOf = const [],
    this.examples = const [],
    this.idioms = const [],
    this.domainId,
  });

  final learning.LearningItem item;

  /// The word in the target script.
  final String text;

  /// Its sound in Latin letters (transliteration, pinyin, romaji).
  final String translit;

  /// Meaning per language; for a topic word also its spellings in the other
  /// languages of the table.
  final Map<String, String> meanings;

  /// TTS-accurate string (Arabic vocalized harakat, Hebrew pointed niqqud,
  /// stressed Russian U+0301, Japanese kana).
  final String? ttsText;
  final String? ipa;
  final String? etymology;
  final String? morphology;
  final String? cognateGroup;
  final List<String> cognateOf;
  final List<UsageNote> examples;
  final List<UsageNote> idioms;
  final String? domainId;

  String get speakText => (ttsText != null && ttsText!.isNotEmpty) ? ttsText! : text;
}

// Standard Hangul compatibility jamo tables for algorithmic Unicode syllable
// decomposition: 0xAC00 + (L * 21 + V) * 28 + T.
const _hangulLead = [
  'ㄱ', 'ㄲ', 'ㄴ', 'ㄷ', 'ㄸ', 'ㄹ', 'ㅁ', 'ㅂ', 'ㅃ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ', 'ㅉ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ',
];
const _hangulVowel = [
  'ㅏ', 'ㅐ', 'ㅑ', 'ㅒ', 'ㅓ', 'ㅔ', 'ㅕ', 'ㅖ', 'ㅗ', 'ㅘ', 'ㅙ', 'ㅚ', 'ㅛ', 'ㅜ', 'ㅝ', 'ㅞ', 'ㅟ', 'ㅠ', 'ㅡ', 'ㅢ', 'ㅣ',
];
const _hangulTail = <List<String>>[
  [],
  ['ㄱ'], ['ㄲ'], ['ㄱ', 'ㅅ'], ['ㄴ'], ['ㄴ', 'ㅈ'], ['ㄴ', 'ㅎ'], ['ㄷ'], ['ㄹ'],
  ['ㄹ', 'ㄱ'], ['ㄹ', 'ㅁ'], ['ㄹ', 'ㅂ'], ['ㄹ', 'ㅅ'], ['ㄹ', 'ㅌ'], ['ㄹ', 'ㅍ'], ['ㄹ', 'ㅎ'],
  ['ㅁ'], ['ㅂ'], ['ㅂ', 'ㅅ'], ['ㅅ'], ['ㅆ'], ['ㅇ'], ['ㅈ'], ['ㅊ'], ['ㅋ'], ['ㅌ'], ['ㅍ'], ['ㅎ'],
];

/// Decomposes a precomposed Hangul syllable rune (`U+AC00..U+D7A3`) into its
/// constituent compatibility jamo (`ㄱ..ㅎ`, `ㅏ..ㅣ`). Returns null for non-Hangul runes.
List<String>? decomposeHangulSyllable(int rune) {
  if (rune < 0xAC00 || rune > 0xD7A3) return null;
  final idx = rune - 0xAC00;
  final l = idx ~/ (21 * 28);
  final v = (idx % (21 * 28)) ~/ 28;
  final t = idx % 28;
  return [_hangulLead[l], _hangulVowel[v], ..._hangulTail[t]];
}

/// The state keys of the jamo of a Hangul block ([jamo]: by letter); empty for
/// anything else, or when one is not taught.
List<String> _blockOf(int rune, Map<String, String> jamo) {
  final parts = decomposeHangulSyllable(rune) ?? const <String>[];
  return parts.every(jamo.containsKey) ? [for (final j in parts) jamo[j]!] : const [];
}

/// Language keys of a target script in the domains pack: spellings key,
/// short-words key and the field holding the text there.
({String spelling, String short, List<String> shortText})? _wordKeys(String scriptId, String? tag) => switch (scriptId) {
  'cyrl' => (spelling: 'ru', short: 'ru', shortText: ['text']),
  'arab' => (spelling: 'ar', short: 'ar', shortText: ['text']),
  'hebr' => (spelling: 'he', short: 'he', shortText: ['text']),
  'deva' => (spelling: 'hi', short: 'hi', shortText: ['text']),
  'hans' => (spelling: 'zh-Hans', short: 'zh', shortText: ['simplified']),
  'hant' => (spelling: 'zh-Hant', short: 'zh', shortText: ['traditional']),
  'jpan' => (spelling: 'ja', short: 'ja', shortText: ['kana', 'kanji']),
  'hang' => (spelling: 'ko', short: 'ko', shortText: ['text']),
  // A language in a file of its own.
  _ => tag == null ? null : (spelling: tag, short: tag, shortText: ['text']),
};

/// The word to write for a topic meaning in [lang]: "to eat" is written
/// "eat" and "yarn (wool)" "yarn". Phrases stay phrases, which no Latin track
/// takes as a word.
String latinWord(String meaning, String lang) {
  final s = meaning.replaceAll(RegExp(r'\s*\([^)]*\)'), '').trim();
  return lang == 'en' && s.startsWith('to ') ? s.substring(3) : s;
}

/// The meanings of a topic word in every language: the pack's meanings, and
/// its spellings elsewhere.
Map<String, String> topicMeanings(DomainWord w) => {
  ...w.meanings,
  for (final e in w.spellings.entries) e.key: ?_str(e.value['text']),
};

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

/// Splits [text] into the state keys of [letters] (greedy longest match
/// over each item's glyph, forms and variants; spaces are skipped). For Hangul
/// syllables not listed as standalone starter blocks, decomposes algorithmically
/// into constituent jamo so all Korean domain words unlock as soon as their jamo
/// are acquired. Returns null when any part is unteachable.
List<String>? spellWith(String text, Map<String, String> letters, int longest, {bool decomposeHangul = false}) {
  final runes = text.runes.toList();
  final out = <String>[];
  var i = 0;
  while (i < runes.length) {
    if (runes[i] == 0x20) {
      i++;
      continue;
    }
    String? key;
    var len = 0;
    for (var n = math.min(longest, runes.length - i); n >= 1; n--) {
      final k = letters[String.fromCharCodes(runes.sublist(i, i + n))];
      if (k != null) {
        key = k;
        len = n;
        break;
      }
    }
    if (key != null) {
      out.add(key);
      i += len;
      continue;
    }
    if (decomposeHangul) {
      final jamo = decomposeHangulSyllable(runes[i]);
      if (jamo != null) {
        final jkeys = <String>[];
        var ok = true;
        for (final j in jamo) {
          final jk = letters[j];
          if (jk == null) {
            ok = false;
            break;
          }
          jkeys.add(jk);
        }
        if (ok && jkeys.isNotEmpty) {
          out.addAll(jkeys);
          i++;
          continue;
        }
      }
    }
    return null;
  }
  return out.isEmpty ? null : out;
}

/// Words most languages share (coffee, taxi): for everyone, not an interest.
const worldWords = 'world';

/// The state key of every form of a track's [letters], and how many characters
/// the longest has.
typedef LetterKeys = ({Map<String, String> keyOf, int longest});

LetterKeys letterKeys(Catalog catalog, String scriptId, List<learning.LearningItem> letters) {
  final keyOf = <String, String>{};
  // A Chinese item names both its forms; a track teaches one of them.
  final otherForm = switch (scriptId) { 'hans' => 'traditional', 'hant' => 'simplified', _ => null };
  var longest = 1;
  for (final l in letters) {
    final it = catalog.item(l.id);
    if (it == null) continue;
    for (final g in {it.glyph, for (final f in it.forms.entries) if (f.key != otherForm) f.value, for (final v in it.variants) v.glyph}) {
      if (g.isEmpty) continue;
      keyOf.putIfAbsent(g, () => l.stateKey);
      longest = math.max(longest, g.runes.length);
    }
  }
  return (keyOf: keyOf, longest: longest);
}

/// Words for practice in [scriptId], from the domains pack (short words,
/// then domain words, cognates and the learner's [interests] first) and the
/// letters' example words; only words made entirely of the script's letters
/// (2–7 characters/syllables), shortest first. Ids are `word.<script>.<text>`.
/// A Latin track writes the topic words as its own language spells them.
/// [explained]: words the Scribbles sentences explain, after the others of
/// their length, and only those that mean something new.
List<WordEntry> wordEntriesFor(
  Catalog catalog,
  String scriptId,
  List<learning.LearningItem> letters, {
  List<String> interests = const [],
  List<String> knownLanguages = const ['en', 'fr', 'es'],
  List<SentenceWord> explained = const [],
}) {
  final (:keyOf, :longest) = letterKeys(catalog, scriptId, letters);
  final iso = ScriptInfo.of(scriptId).iso;
  if (keyOf.isEmpty) return const [];
  final strokesOf = {for (final l in letters) l.stateKey: l.strokeCount};
  final enrich = catalog.enrichment;
  final out = <WordEntry>[];
  final seen = <String>{};
  var source = 0;
  final isHangul = scriptId == 'hang';
  final track = catalog.track(scriptId);
  final latin = track != null && track.sharesPack ? track.language!.tag : null;

  void add(
    String? text,
    String? translit,
    Map<String, String> meanings, {
    int bonus = 0,
    String? ttsText,
    String? domainId,
    List<String> cognateOf = const [],
    List<String> knownForms = const [],
  }) {
    source++;
    if (text == null || latin != null && text.contains(' ') || !seen.add(text)) return;
    final parts = spellWith(text, keyOf, longest, decomposeHangul: isHangul);
    if (parts == null) return;
    final unitCount = isHangul ? text.runes.where((r) => r != 0x20).length : parts.length;
    if (unitCount < 2 || unitCount > 7) return;
    final components = parts.length <= 7 ? parts : parts.toSet().toList();
    if (components.length < 2 || components.length > 7) return;
    final meta = enrich.wordFor(scriptId, text);
    final cogGroup = meta?.cognateGroup ?? enrich.cognateGroupFor(scriptId, text)?.id;
    final cogs = {
      ...cognateOf,
      ...?meta?.cognateOf,
      if (cogGroup != null && enrich.cognateGroups[cogGroup]?.entries.containsKey('latn') == true) ...knownLanguages,
    }.toList();
    final isCognateBridge = cogs.any(knownLanguages.contains);
    final likeness = familiarityOf(track?.isLatin ?? false ? text : translit ?? '', knownForms);
    final cognateRank = isCognateBridge ? 0 : 10000;
    final id = 'word.$scriptId.$text';
    out.add(WordEntry(
      item: learning.LearningItem(
        id: id,
        script: scriptId,
        strokeCount: parts.fold(0, (a, k) => a + (strokesOf[k] ?? 2)),
        order: components.length * 100000 + cognateRank + bonus + source,
        components: components,
        text: text,
        joinedForms: scriptId == 'arab' ? arabicJoinedForms(text) : const {},
        familiarity: isCognateBridge ? math.max(0.8, likeness) : likeness,
      ),
      text: text,
      translit: translit ?? '',
      meanings: meanings,
      ttsText: meta?.ttsText ?? ttsText,
      ipa: meta?.ipa,
      etymology: meta?.etymology,
      morphology: meta?.morphology,
      cognateGroup: cogGroup,
      cognateOf: cogs,
      examples: meta?.examples ?? const [],
      idioms: meta?.idioms ?? const [],
      domainId: domainId,
    ));
  }

  final keys = _wordKeys(scriptId, track?.language?.tag);
  final d = catalog.domains;
  final own = latin ?? keys?.spelling;
  bool wanted(Domain d) => d.id == worldWords || interests.contains(d.id);

  // The word for the same thing, in Latin letters, in each language known.
  String? sound(Map<String, Object?>? sp) =>
      sp == null ? null : _str(sp['translit']) ?? _str(sp['romanized']) ?? _str(sp['pinyin']) ?? _str(sp['romaji']);
  List<String> formsKnown(DomainWord w) => [
    for (final l in knownLanguages)
      if (l != own) ?(w.meanings[l] ?? sound(w.spellings[l])),
  ];
  // Spellings of the topic words double as meanings of the short words, when
  // they are the same word and not just written alike (日: fire, day).
  Map<String, String> alsoTopic(String text, Map<String, String> meaning) {
    final en = meaning['en'];
    for (final dom in d?.domains ?? const <Domain>[]) {
      for (final w in dom.words) {
        final sp = keys == null ? null : w.spellings[keys.spelling];
        if (sp != null && w.meanings['en'] == en && (sp['text'] == text || sp['kana'] == text)) {
          return {...topicMeanings(w), ...meaning};
        }
      }
    }
    return meaning;
  }

  if (latin != null && d != null) {
    final ordered = [...d.domains]..sort((a, b) => (wanted(a) ? 0 : 1).compareTo(wanted(b) ? 0 : 1));
    for (final dom in ordered) {
      for (final w in dom.words) {
        final m = w.meanings[latin];
        if (m == null) continue;
        add(latinWord(m, latin), null, topicMeanings(w),
            bonus: wanted(dom) ? 0 : 5000, domainId: dom.id, knownForms: formsKnown(w));
      }
    }
  } else if (keys != null && d != null) {
    for (final w in d.shortWords[keys.short] ?? const <Map<String, Object?>>[]) {
      final meaning = {for (final e in ((w['meaning'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'};
      final tr = _str(w['translit']) ?? _str(w['romanized']) ?? _str(w['pinyin']) ?? _str(w['romaji']);
      final tts = _str(w['ttsText']) ?? _str(w['vocalized']) ?? _str(w['pointed']) ?? _str(w['stressed']) ?? _str(w['kana']);
      for (final f in keys.shortText) {
        final text = _str(w[f]);
        add(text, tr, text == null ? meaning : alsoTopic(text, meaning),
            ttsText: tts, knownForms: [for (final l in knownLanguages) if (l != own) ?meaning[l]]);
      }
    }
    final ordered = [...d.domains]..sort((a, b) => (wanted(a) ? 0 : 1).compareTo(wanted(b) ? 0 : 1));
    for (final dom in ordered) {
      final bonus = wanted(dom) ? 0 : 5000;
      for (final w in dom.words) {
        final sp = w.spellings[keys.spelling];
        if (sp == null) continue;
        final tr = _str(sp['translit']) ?? _str(sp['romanized']) ?? _str(sp['pinyin']) ?? _str(sp['romaji']);
        final tts = _str(sp['ttsText']) ?? _str(sp['vocalized']) ?? _str(sp['pointed']) ?? _str(sp['stressed']) ?? _str(sp['kana']);
        final known = formsKnown(w);
        add(_str(sp['text']), tr, topicMeanings(w), bonus: bonus, ttsText: tts, domainId: dom.id, knownForms: known);
        if (scriptId == 'jpan') {
          add(_str(sp['kana']), tr, topicMeanings(w), bonus: bonus, ttsText: _str(sp['kana']), domainId: dom.id, knownForms: known);
        }
      }
    }
  }
  for (final l in letters) {
    final it = catalog.item(l.id);
    for (final e in it?.examplesFor(iso) ?? const <Example>[]) {
      add(e.text, e.translit ?? e.reading, e.meanings, bonus: 8000, ttsText: e.speakText, cognateOf: e.cognateOf);
    }
  }
  // Two words for one meaning could not be told apart on a card.
  final by = own == 'en' ? 'es' : 'en';
  final meant = {for (final w in out) ?w.meanings[by]?.toLowerCase()};
  for (final w in explained) {
    final m = w.meanings[by]?.toLowerCase();
    if (m != null && !meant.add(m)) continue;
    add(latin == null ? w.text : latinWord(w.text, latin), w.sound, w.meanings,
        bonus: w.topics.any(interests.contains) ? 5000 : 9000,
        domainId: w.topics.firstOrNull,
        knownForms: [for (final l in knownLanguages) if (l != own) ?w.meanings[l]]);
  }
  out.sort((a, b) => a.item.order.compareTo(b.item.order));
  return out;
}

int _packIndex(List<String> packOrder, Item it) {
  var best = packOrder.length;
  for (final p in it.packIds) {
    final i = packOrder.indexOf(p);
    if (i >= 0 && i < best) best = i;
  }
  return best;
}

// ------------------------------------------------------------ ink → grading / storage

GradingStroke gradingStroke(InkStroke s) =>
    GradingStroke([for (final p in s.samples) GPoint(p.x, p.y, tMicros: p.tMicros, pressure: p.pressure)]);

/// Grading strokes from the ink (palm-cancelled strokes are dropped).
List<GradingStroke> gradingStrokes(Iterable<InkStroke> strokes) => [
  for (final s in strokes)
    if (!s.cancelled && s.samples.isNotEmpty) gradingStroke(s),
];

GradingFrame gradingFrame(LessonFrame f) =>
    GradingFrame(box: GRect.fromLTWH(f.left, f.top, f.width, f.height), baselineY: f.baselineY, unit: f.unit);

/// Writing time: first pen-down to last pen-up of the ink strokes.
Duration writingTime(Iterable<InkStroke> strokes) {
  final ink = [
    for (final s in strokes)
      if (!s.cancelled && s.samples.isNotEmpty) s,
  ];
  if (ink.isEmpty) return Duration.zero;
  final t0 = ink.map((s) => s.downT).reduce((a, b) => a < b ? a : b);
  final t1 = ink.map((s) => s.upT).reduce((a, b) => a > b ? a : b);
  return Duration(microseconds: t1 - t0);
}

/// The stored form of an ink attempt ([extraMeta] adds grading results).
storage.StoredAttempt storedAttempt(Attempt a, {required String itemId, Map<String, Object?> extraMeta = const {}}) {
  final p = InkCodec.encodeAttempt(a);
  return storage.StoredAttempt(
    itemId: itemId,
    createdAt: a.presentedAt,
    meta: {...p.meta, ...extraMeta},
    samples: p.samples,
    strokeOffsets: p.offsets,
  );
}

// ------------------------------------------------------------ grading → learning

learning.AttemptOutcome attemptOutcome(
  Assessment a, {
  required String itemId,
  required String script,
  required Assistance level,
  required Duration duration,
  required DateTime at,
  int? initiationLatencyMs,
  double? rhythmVariance,
  double? smoothness,
  bool hinted = false,
  bool scheduled = true,
}) {
  final s = a.scores;
  // Shape score: stage-0 match, with stroke shape folded in when graded.
  var shape = s.match > 0 ? s.match : s.shape;
  if (a.order != null) shape = 0.7 * shape + 0.3 * a.order!.strokeShapeScore;
  final o = a.order;
  return learning.AttemptOutcome(
    itemId: itemId,
    script: script,
    level: level,
    legible: a.legible,
    shapeScore: shape.clamp(0.0, 1.0),
    orderCorrect: o == null ? null : o.countOk && o.orderErrors.isEmpty && o.directionErrors.isEmpty,
    duration: duration,
    at: at,
    initiationLatencyMs: initiationLatencyMs,
    rhythmVariance: rhythmVariance,
    smoothness: smoothness,
    letters: a.letters,
    hinted: hinted,
    scheduled: scheduled,
    inOtherHand: a.otherHand != null,
  );
}

// ------------------------------------------------------------ baselines

learning.Baseline? learningBaseline(storage.Baseline? b) {
  if (b == null || b.lettersPerMinute == null || b.secondsPerStroke == null) return null;
  return learning.Baseline(lettersPerMinute: b.lettersPerMinute!, secondsPerStroke: b.secondsPerStroke!);
}



/// Used for expected times until the learner has calibrated.
const learning.Baseline fallbackBaseline = learning.Baseline(lettersPerMinute: 30, secondsPerStroke: 0.8);

/// The same for a child.
const learning.Baseline childBaseline = learning.Baseline(lettersPerMinute: 15, secondsPerStroke: 1.6);
