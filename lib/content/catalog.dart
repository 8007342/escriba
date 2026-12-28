/// The content catalog: every pack merged into one lookup (pure Dart).
library;

import 'enrichment.dart';
import 'language.dart';
import 'model.dart';
import 'pack_parser.dart';

/// First-run defaults (script-catalog spec, "Default selection").
abstract final class DefaultSelection {
  /// Known (reference) languages.
  static const List<String> knownLanguages = ['en', 'fr', 'es'];

  /// Target script ids. `jpan` covers hiragana, katakana and kanji; `hang`
  /// is Korean Hangul.
  static const List<String> targetScripts = ['jpan', 'arab', 'hans', 'hant', 'cyrl', 'hebr', 'deva', 'hang'];
}

class CatalogException implements Exception {
  CatalogException(this.message);
  final String message;
  @override
  String toString() => 'CatalogException: $message';
}

class Catalog {
  Catalog._(this.packs, this.domains, this.enrichment, this.languages, this._languagesAttribution, this._items,
      this._alias, this._scripts, this._groups) {
    _buildTracks();
  }

  /// Builds the catalog. Items sharing a canonical id across packs (D8) are
  /// merged into one item. Throws [CatalogException] on duplicate ids or
  /// unresolved references.
  ///
  /// [languages] is the language table; without it every target script is a
  /// track of its own.
  factory Catalog.fromPacks(
    List<ContentPack> packs, {
    DomainsPack? domains,
    EnrichmentPack enrichment = EnrichmentPack.empty,
    List<Language> languages = const [],
    Attribution? languagesAttribution,
  }) {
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
    return Catalog._(List.unmodifiable(packs), domains, enrichment, List.unmodifiable(languages), languagesAttribution,
        items, alias, scripts, groups);
  }

  /// Loads a catalog through [read], which returns the text of a file below
  /// the content directory (e.g. `index.json`, `arab.json`). Pure: the
  /// Flutter loader passes `rootBundle.loadString`, tests pass `dart:io`.
  static Future<Catalog> load(Future<String> Function(String file) read) async {
    final indexText = await read('index.json');
    final index = parsePackIndex(indexText);
    final languagesFile = languagesFileOf(indexText);
    final languagesText = languagesFile == null ? null : await read(languagesFile);
    final packs = <ContentPack>[];
    DomainsPack? domains;
    EnrichmentPack enrichment = EnrichmentPack.empty;
    final own = <LanguagePack>[];
    for (final e in index) {
      final text = await read(e.file);
      if (e.kind == 'domains') {
        domains = parseDomainsPack(text, label: e.file);
      } else if (e.kind == 'enrichment') {
        enrichment = EnrichmentPack.parse(text);
      } else if (e.kind == 'language') {
        own.add(parseLanguagePack(text, label: e.file));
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
    return Catalog.fromPacks(
      [...packs, for (final l in own) l.pack],
      domains: domains == null ? null : _spelled(domains, own),
      enrichment: enrichment,
      languages: [
        if (languagesText != null) ...parseLanguages(languagesText, label: languagesFile!),
        for (final l in own) l.language,
      ],
      languagesAttribution: languagesText == null ? null : parseLanguagesAttribution(languagesText, label: languagesFile!),
    );
  }

  /// [d] with the words of the languages that come in a file of their own.
  static DomainsPack _spelled(DomainsPack d, List<LanguagePack> own) => own.isEmpty
      ? d
      : DomainsPack(
          version: d.version,
          name: d.name,
          sources: d.sources,
          licenses: d.licenses,
          domains: [
            for (final dom in d.domains)
              Domain(
                id: dom.id,
                kind: dom.kind,
                name: dom.name,
                words: [
                  for (final w in dom.words)
                    own.fold(w, (w, l) => l.spellings[w.id] == null ? w : w.spelled(l.language.tag, l.spellings[w.id]!)),
                ],
              ),
          ],
          shortWords: {...d.shortWords, for (final l in own) l.language.tag: l.ownWords},
        );

  void _buildTracks() {
    for (final l in languages) {
      if (_tracks.containsKey(l.trackId)) throw CatalogException('language ${l.tag}: duplicate track ${l.trackId}');
      final own = [for (final p in packs) if (l.packIds.contains(p.id)) p];
      if (own.length != l.packIds.length) throw CatalogException('language ${l.tag}: unknown pack in ${l.packIds}');
      final s = _scripts[l.trackId];
      _tracks[l.trackId] = Track(
        id: l.trackId,
        // A Latin track goes by its language: "French", not "Latin".
        name: s?.name ?? l.names,
        nativeName: s?.nativeName ?? l.ownName,
        direction: l.direction,
        packIds: l.packIds,
        iso15924: [for (final p in own) p.script],
        writingSystem: l.writingSystem,
        language: l,
      );
    }
    if (languages.isEmpty) {
      for (final s in targetScripts) {
        _tracks[s.id] = Track(
          id: s.id,
          name: s.name,
          nativeName: s.nativeName,
          direction: s.direction,
          packIds: s.packIds,
          iso15924: s.iso15924,
          writingSystem: s.id == 'hans' || s.id == 'hant' ? 'hani' : s.id,
        );
      }
    }
    for (final t in _tracks.values) {
      if (!t.sharesPack) continue;
      final lang = t.language!.tag;
      final byId = <String, Item>{};
      for (final pid in t.packIds) {
        for (final it in itemsForPack(pid)) {
          if (it.usedIn(lang)) byId[it.id] = it.forLanguage(lang);
        }
      }
      _trackItems[t.id] = byId;
      for (final it in byId.values) {
        _byTrackItemId[trackItemId(t.id, it)] = it;
      }
      _groups[t.id] = [
        for (final pid in t.packIds)
          for (final g in pack(pid)!.teachingGroups)
            if (g.itemIds.any(byId.containsKey))
              TeachingGroup(id: g.id, label: g.label, packId: g.packId, itemIds: [
                for (final id in g.itemIds) if (byId.containsKey(id)) id,
              ]),
      ];
    }
  }

  /// The id of [item] on a track that shares its pack: `latn-fr.e_acute`.
  static String trackItemId(String trackId, Item item) => '$trackId${item.id.substring(item.id.indexOf('.'))}';

  final List<ContentPack> packs;
  final DomainsPack? domains;
  final EnrichmentPack enrichment;

  /// The languages the learner can tick, in table order (empty in minimal
  /// test catalogs).
  final List<Language> languages;
  final Attribution? _languagesAttribution;
  final Map<String, Track> _tracks = {};

  /// Letters of the tracks that share a pack, by canonical id.
  final Map<String, Map<String, Item>> _trackItems = {};
  final Map<String, Item> _byTrackItemId = {};
  final Map<String, Item> _items;
  final Map<String, String> _alias;
  final Map<String, Script> _scripts;
  final Map<String, List<TeachingGroup>> _groups;

  /// All scripts, in pack order.
  List<Script> get scripts => List.unmodifiable(_scripts.values);

  Script? script(String id) => _scripts[id];

  /// Every track that can be practised, in language order.
  List<Track> get tracks => List.unmodifiable(_tracks.values);

  /// The track with [id] (`arab`, `latn-fr`), or null when unknown.
  Track? track(String id) => _tracks[id];

  /// What a card's "script id" names: a track, or a catalog script that is
  /// no track (`latn`, the reference letters).
  Script? trackOrScript(String id) => track(id) ?? script(id);

  /// The language with BCP 47 [tag], or null when unknown.
  Language? language(String tag) {
    for (final l in languages) {
      if (l.tag == tag) return l;
    }
    return null;
  }

  /// The track that practises the language [tag].
  Track? trackOf(String tag) => _tracks[language(tag)?.trackId];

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
  /// A track id (`latn-fr.c`) gives the letter as that language uses it.
  Item? item(String id) => _items[id] ?? _items[_alias[id]] ?? _byTrackItemId[id];

  /// Canonical id for any known id, or null.
  String? canonicalId(String id) => _items.containsKey(id) ? id : _alias[id] ?? _byTrackItemId[id]?.id;

  Iterable<Item> get allItems => _items.values;

  /// Items of a script or track in teaching order (pack order, then item
  /// order). A Latin track gives the letters of its language only.
  List<Item> itemsForScript(String scriptId) {
    final shared = _trackItems[scriptId];
    if (shared != null) return List.unmodifiable(shared.values);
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

  /// Teaching groups of a script or track (all its packs, in order).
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
        ?_languagesAttribution,
      ];
}
