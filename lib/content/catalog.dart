/// The content catalog: every pack merged into one lookup (pure Dart).
library;

import 'enrichment.dart';
import 'model.dart';
import 'pack_parser.dart';

/// First-run defaults (script-catalog spec, "Default selection").
abstract final class DefaultSelection {
  /// Known (reference) languages.
  static const List<String> knownLanguages = ['en', 'fr', 'es'];

  /// Target script ids. `jpan` covers hiragana, katakana and kanji; `hang`
  /// is Korean Hangul.
  static const List<String> targetScripts = ['arab', 'hans', 'hant', 'cyrl', 'jpan', 'hebr', 'deva', 'hang'];
}

class CatalogException implements Exception {
  CatalogException(this.message);
  final String message;
  @override
  String toString() => 'CatalogException: $message';
}

class Catalog {
  Catalog._(this.packs, this.domains, this.enrichment, this._items, this._alias, this._scripts, this._groups);

  /// Builds the catalog. Items sharing a canonical id across packs (D8) are
  /// merged into one item. Throws [CatalogException] on duplicate ids or
  /// unresolved references.
  factory Catalog.fromPacks(List<ContentPack> packs, {DomainsPack? domains, EnrichmentPack enrichment = EnrichmentPack.empty}) {
    final items = <String, Item>{};
    final alias = <String, String>{};
    final scripts = <String, Script>{};
    final groups = <String, List<TeachingGroup>>{};
    final seenPacks = <String>{};
    for (final p in packs) {
      if (!seenPacks.add(p.id)) throw CatalogException('duplicate pack ${p.id}');
      for (final it in p.items) {
        final existing = items[it.id];
        if (existing != null) {
          if (it.id == it.localIds.single || existing.packIds.contains(p.id)) {
            throw CatalogException('duplicate item id ${it.id} (pack ${p.id})');
          }
          items[it.id] = existing.merged(it);
        } else {
          items[it.id] = it;
        }
        for (final l in it.localIds) {
          if (alias.containsKey(l) && alias[l] != it.id) throw CatalogException('duplicate item id $l');
          alias[l] = it.id;
        }
      }
      groups.putIfAbsent(p.scriptId, () => []).addAll(p.teachingGroups);
      final s = scripts[p.scriptId];
      scripts[p.scriptId] = s == null
          ? Script(
              id: p.scriptId,
              name: p.scriptName,
              nativeName: p.scriptNativeName,
              direction: p.direction,
              role: p.role,
              packIds: [p.id],
              iso15924: [p.script],
            )
          : Script(
              id: s.id,
              name: s.name,
              nativeName: s.nativeName,
              direction: s.direction,
              role: s.role,
              packIds: [...s.packIds, p.id],
              iso15924: [...s.iso15924, p.script],
            );
    }
    for (final it in items.values) {
      String check(String? ref, String field) {
        if (ref != null && !items.containsKey(ref) && !alias.containsKey(ref)) {
          throw CatalogException('${it.id}.$field: unknown item $ref');
        }
        return '';
      }

      for (final c in it.confusables) {
        check(c, 'confusables');
      }
      check(it.falseFriendOf, 'falseFriendOf');
      check(it.finalFormOf, 'finalFormOf');
      check(it.counterpart, 'counterpart');
      check(it.hanziLink, 'hanziLink');
      check(it.anchors.shapeItem, 'anchors.shapeItem');
      check(it.anchors.soundItem, 'anchors.soundItem');
    }
    return Catalog._(List.unmodifiable(packs), domains, enrichment, items, alias, scripts, groups);
  }

  /// Loads a catalog through [read], which returns the text of a file below
  /// the content directory (e.g. `index.json`, `arab.json`). Pure: the
  /// Flutter loader passes `rootBundle.loadString`, tests pass `dart:io`.
  static Future<Catalog> load(Future<String> Function(String file) read) async {
    final index = parsePackIndex(await read('index.json'));
    final packs = <ContentPack>[];
    DomainsPack? domains;
    EnrichmentPack enrichment = EnrichmentPack.empty;
    for (final e in index) {
      final text = await read(e.file);
      if (e.kind == 'domains') {
        domains = parseDomainsPack(text, label: e.file);
      } else if (e.kind == 'enrichment') {
        enrichment = EnrichmentPack.parse(text);
      } else {
        packs.add(parseContentPack(text, label: e.file));
      }
    }
    if (identical(enrichment, EnrichmentPack.empty)) {
      try {
        enrichment = EnrichmentPack.parse(await read('enrichment.json'));
      } catch (_) {
        // Optional in minimal test catalogs.
      }
    }
    return Catalog.fromPacks(packs, domains: domains, enrichment: enrichment);
  }

  final List<ContentPack> packs;
  final DomainsPack? domains;
  final EnrichmentPack enrichment;
  final Map<String, Item> _items;
  final Map<String, String> _alias;
  final Map<String, Script> _scripts;
  final Map<String, List<TeachingGroup>> _groups;

  /// All scripts, in pack order.
  List<Script> get scripts => List.unmodifiable(_scripts.values);

  Script? script(String id) => _scripts[id];

  /// Reference scripts (Latin).
  List<Script> get referenceScripts => [for (final s in _scripts.values) if (s.role == PackRole.reference) s];

  /// Target scripts.
  List<Script> get targetScripts => [for (final s in _scripts.values) if (s.role == PackRole.target) s];

  /// Default first-run target scripts, resolved.
  List<Script> get defaultTargets => [
        for (final id in DefaultSelection.targetScripts)
          if (_scripts[id] != null) _scripts[id]!,
      ];

  ContentPack? pack(String id) {
    for (final p in packs) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// Looks an item up by canonical id or pack-local id
  /// (`han.u4eba`, `hans.u4eba` and `hant.u4eba` give the same item).
  Item? item(String id) => _items[id] ?? _items[_alias[id]];

  /// Canonical id for any known id, or null.
  String? canonicalId(String id) => _items.containsKey(id) ? id : _alias[id];

  Iterable<Item> get allItems => _items.values;

  /// Items of a script in teaching order (pack order, then item order).
  List<Item> itemsForScript(String scriptId) {
    final s = _scripts[scriptId];
    if (s == null) return const [];
    final out = <Item>[];
    final seen = <String>{};
    for (final pid in s.packIds) {
      for (final it in itemsForPack(pid)) {
        if (seen.add(it.id)) out.add(it);
      }
    }
    return out;
  }

  /// Items of one pack in teaching order.
  List<Item> itemsForPack(String packId) {
    final p = pack(packId);
    if (p == null) return const [];
    final list = [for (final it in p.items) _items[it.id]!];
    list.sort((a, b) => a.order.compareTo(b.order));
    return list;
  }

  /// Teaching groups of a script (all its packs, in order).
  List<TeachingGroup> teachingGroups(String scriptId) => List.unmodifiable(_groups[scriptId] ?? const []);

  TeachingGroup? teachingGroup(String id) {
    for (final gs in _groups.values) {
      for (final g in gs) {
        if (g.id == id) return g;
      }
    }
    return null;
  }

  /// Resolved confusables of [item].
  List<Item> confusablesOf(Item item) => [
        for (final c in item.confusables)
          if (this.item(c) != null) this.item(c)!,
      ];

  /// The reference glyph [item] looks like but does not sound like.
  Item? falseFriendOf(Item item) => item.falseFriendOf == null ? null : this.item(item.falseFriendOf!);

  Item? shapeAnchorOf(Item item) => item.anchors.shapeItem == null ? null : this.item(item.anchors.shapeItem!);

  Item? soundAnchorOf(Item item) => item.anchors.soundItem == null ? null : this.item(item.anchors.soundItem!);

  /// The linked item in the other Han set (学 -> 學), or null.
  Item? counterpartOf(Item item) => item.counterpart == null ? null : this.item(item.counterpart!);

  /// Kanji: the Han item with the same form.
  Item? hanziOf(Item item) => item.hanziLink == null ? null : this.item(item.hanziLink!);

  Item? finalFormBaseOf(Item item) => item.finalFormOf == null ? null : this.item(item.finalFormOf!);

  /// Attributions of every pack, for the attributions page.
  List<Attribution> get attributions => [
        for (final p in packs) p.attribution,
        if (domains != null) domains!.attribution,
      ];
}
