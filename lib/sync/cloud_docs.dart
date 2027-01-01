import 'dart:convert';

import 'shared_progress.dart';
import 'stamp.dart';

/// The names of the documents in iCloud, one record each
/// (openspec/changes/progress-sync, D5).
const generationDoc = 'generation', languagesDoc = 'languages', daysDoc = 'days';
String itemDoc(String key) => 'item/$key';
String levelDoc(String script) => 'level/$script';

/// [p] as documents. Every one says to which generation it belongs, for they
/// travel alone and in any order.
Map<String, String> toDocs(SharedProgress p) {
  String doc(Object? value) => stableText({'v': SharedProgress.version, 'g': p.generation.toJson(), 'd': value});
  return {
    generationDoc: doc(null),
    for (final e in p.items.entries) itemDoc(e.key): doc(e.value.toJson()),
    for (final e in p.proficiency.entries) levelDoc(e.key): doc(e.value.toJson()),
    languagesDoc: ?(p.languages == null ? null : doc(p.languages!.toJson())),
    daysDoc: ?(p.days.isEmpty ? null : doc(p.days.toList()..sort())),
  };
}

/// What [fromDocs] made of some documents.
typedef ReadDocs = ({SharedProgress progress, Map<String, Stamp> generations});

/// Reads what arrived. Of several generations only the newest counts. A
/// document this version cannot read is left out: it is for a newer one.
ReadDocs fromDocs(Map<String, String> docs) {
  final read = <String, ({Stamp g, Object? d})>{};
  for (final e in docs.entries) {
    try {
      final j = jsonDecode(e.value) as Map, v = j['v'];
      if (v is! int || v > SharedProgress.version) continue;
      final one = (g: Stamp.fromJson(j['g']), d: j['d'] as Object?);
      _put(e.key, one.d, {}, {}, (_) {}, {});
      read[e.key] = one;
    } on Object {
      continue;
    }
  }
  var newest = Stamp.zero;
  for (final r in read.values) {
    if (r.g > newest) newest = r.g;
  }
  final items = <String, SharedItem>{}, levels = <String, Shared>{}, days = <String>{};
  Shared? languages;
  for (final e in read.entries) {
    if (e.value.g == newest) _put(e.key, e.value.d, items, levels, (l) => languages = l, days);
  }
  return (
    progress: SharedProgress(generation: newest, items: items, proficiency: levels, languages: languages, days: days),
    generations: {for (final e in read.entries) e.key: e.value.g},
  );
}

void _put(String name, Object? d, Map<String, SharedItem> items, Map<String, Shared> levels, void Function(Shared) languages,
    Set<String> days) {
  final cut = name.indexOf('/');
  final key = name.substring(cut + 1);
  switch (cut < 0 ? name : name.substring(0, cut)) {
    case 'item':
      items[key] = SharedItem.fromJson(d as Map);
    case 'level':
      levels[key] = Shared.fromJson(d as Map);
    case languagesDoc:
      languages(Shared.fromJson(d as Map));
    case daysDoc:
      days.addAll((d as List).cast<String>());
  }
}
