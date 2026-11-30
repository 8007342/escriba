/// Conversions between the engines' own types (content, learning, grading,
/// ink, storage). Each engine stays independent; only this file knows them
/// all.
library;

import 'dart:math' as math;

import '../content/catalog.dart';
import '../content/model.dart';
import '../grading/assessment.dart';
import '../grading/input.dart';
import '../ink/codec.dart';
import '../ink/model.dart';
import '../learning/learning.dart' as learning;
import '../storage/records.dart' as storage;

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
  final packs = catalog.script(scriptId)?.packIds ?? const <String>[];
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
List<learning.LearningItem> learningItemsFor(Catalog catalog, String scriptId) {
  final groupOf = <String, String>{};
  for (final g in catalog.teachingGroups(scriptId)) {
    for (final id in g.itemIds) {
      groupOf.putIfAbsent(catalog.canonicalId(id) ?? id, () => g.id);
    }
  }
  final script = catalog.script(scriptId);
  final packOrder = script?.packIds ?? const <String>[];
  final out = <learning.LearningItem>[];
  final items = catalog.itemsForScript(scriptId);
  for (var i = 0; i < items.length; i++) {
    final it = items[i];
    String? variantOf;
    if (scriptId == 'hant' && it.counterpart != null) {
      final base = catalog.item(it.counterpart!);
      if (base != null && base.scriptIds.contains('hans')) variantOf = localIdIn(catalog, base, 'hans');
    }
    final shared = it.isShared;
    out.add(
      learning.LearningItem(
        id: shared ? localIdIn(catalog, it, scriptId) : it.id,
        sharedId: shared ? it.id : null,
        script: scriptId,
        strokeCount: strokeCountOf(it),
        // Multi-pack scripts (jpan: hira, kana, kanji) keep pack order.
        order: _packIndex(packOrder, it) * 10000 + it.order,
        teachingGroup: groupOf[it.id],
        variantOf: variantOf,
        lookalike: switch (it.anchors.relation) {
          'true_friend' => learning.Lookalike.trueFriend,
          'false_friend' => learning.Lookalike.falseFriend,
          _ => learning.Lookalike.none,
        },
      ),
    );
  }
  return out;
}

// ------------------------------------------------------------ words

/// A word the learner can be asked to write: the planner's item plus what
/// the card shows.
class WordEntry {
  const WordEntry({required this.item, required this.text, required this.translit, required this.meanings});

  final learning.LearningItem item;

  /// The word in the target script.
  final String text;

  /// Its sound in Latin letters (transliteration, pinyin, romaji).
  final String translit;

  /// Meaning per known language.
  final Map<String, String> meanings;
}

/// Language keys of a target script in the domains pack: spellings key,
/// short-words key and the field holding the text there.
({String spelling, String short, List<String> shortText})? _wordKeys(String scriptId) => switch (scriptId) {
  'cyrl' => (spelling: 'ru', short: 'ru', shortText: ['text']),
  'arab' => (spelling: 'ar', short: 'ar', shortText: ['text']),
  'hebr' => (spelling: 'he', short: 'he', shortText: ['text']),
  'deva' => (spelling: 'hi', short: 'hi', shortText: ['text']),
  'hans' => (spelling: 'zh-Hans', short: 'zh', shortText: ['simplified']),
  'hant' => (spelling: 'zh-Hant', short: 'zh', shortText: ['traditional']),
  'jpan' => (spelling: 'ja', short: 'ja', shortText: ['kana', 'kanji']),
  'hang' => (spelling: 'ko', short: 'ko', shortText: ['text']),
  _ => null,
};

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

/// Splits [text] into the state keys of [letters] (greedy longest match
/// over each item's glyph, forms and variants; spaces are skipped). Null
/// when a part of the word is not a letter the script teaches, so every
/// word offered is spelled only with teachable letters.
List<String>? spellWith(String text, Map<String, String> letters, int longest) {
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
    if (key == null) return null;
    out.add(key);
    i += len;
  }
  return out.isEmpty ? null : out;
}

/// Words for practice in [scriptId], from the domains pack (short words,
/// then domain words, the learner's [interests] first) and the letters'
/// example words; only words made entirely of the script's letters (2–7 of
/// them), shortest first. Ids are `word.<script>.<text>`.
List<WordEntry> wordEntriesFor(Catalog catalog, String scriptId, List<learning.LearningItem> letters,
    {List<String> interests = const []}) {
  final keyOf = <String, String>{};
  var longest = 1;
  for (final l in letters) {
    final it = catalog.item(l.id);
    if (it == null) continue;
    for (final g in {it.glyph, ...it.forms.values, for (final v in it.variants) v.glyph}) {
      if (g.isEmpty) continue;
      keyOf.putIfAbsent(g, () => l.stateKey);
      longest = math.max(longest, g.runes.length);
    }
  }
  if (keyOf.isEmpty) return const [];
  final strokesOf = {for (final l in letters) l.stateKey: l.strokeCount};
  final out = <WordEntry>[];
  final seen = <String>{};
  var source = 0;
  void add(String? text, String? translit, Map<String, String> meanings, {int bonus = 0}) {
    source++;
    if (text == null || !seen.add(text)) return;
    final parts = spellWith(text, keyOf, longest);
    if (parts == null || parts.length < 2 || parts.length > 7) return;
    final id = 'word.$scriptId.$text';
    out.add(WordEntry(
      item: learning.LearningItem(
        id: id,
        script: scriptId,
        strokeCount: parts.fold(0, (a, k) => a + (strokesOf[k] ?? 2)),
        order: parts.length * 10000 + bonus + source,
        components: parts,
        text: text,
      ),
      text: text,
      translit: translit ?? '',
      meanings: meanings,
    ));
  }

  final keys = _wordKeys(scriptId);
  final d = catalog.domains;
  if (keys != null && d != null) {
    for (final w in d.shortWords[keys.short] ?? const <Map<String, Object?>>[]) {
      final meaning = {for (final e in ((w['meaning'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}'};
      final tr = _str(w['translit']) ?? _str(w['romanized']) ?? _str(w['pinyin']) ?? _str(w['romaji']);
      for (final f in keys.shortText) {
        add(_str(w[f]), tr, meaning);
      }
    }
    final ordered = [...d.domains]..sort((a, b) => (interests.contains(a.id) ? 0 : 1).compareTo(interests.contains(b.id) ? 0 : 1));
    for (final dom in ordered) {
      final bonus = interests.contains(dom.id) ? 0 : 5000;
      for (final w in dom.words) {
        final sp = w.spellings[keys.spelling];
        if (sp == null) continue;
        final tr = _str(sp['translit']) ?? _str(sp['romanized']) ?? _str(sp['pinyin']) ?? _str(sp['romaji']);
        add(_str(sp['text']), tr, w.meanings, bonus: bonus);
        if (scriptId == 'jpan') add(_str(sp['kana']), tr, w.meanings, bonus: bonus);
      }
    }
  }
  for (final l in letters) {
    final it = catalog.item(l.id);
    for (final e in it?.examples ?? const <Example>[]) {
      add(e.text, e.translit ?? e.reading, e.meanings, bonus: 8000);
    }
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
  );
}

// ------------------------------------------------------------ baselines

learning.Baseline? learningBaseline(storage.Baseline? b) {
  if (b == null || b.lettersPerMinute == null || b.secondsPerStroke == null) return null;
  return learning.Baseline(lettersPerMinute: b.lettersPerMinute!, secondsPerStroke: b.secondsPerStroke!);
}

storage.Baseline storageBaseline(learning.Baseline b) =>
    storage.Baseline(lettersPerMinute: b.lettersPerMinute, secondsPerStroke: b.secondsPerStroke);

/// Used for expected times until the learner has calibrated.
const learning.Baseline fallbackBaseline = learning.Baseline(lettersPerMinute: 30, secondsPerStroke: 0.8);
