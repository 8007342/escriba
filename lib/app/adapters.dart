/// Conversions between the engines' own types (content, learning, grading,
/// ink, storage). Each engine stays independent; only this file knows them
/// all.
library;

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
      ),
    );
  }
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
