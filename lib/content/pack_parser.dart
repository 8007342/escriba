/// Parses content-pack schema v1 JSON (pure Dart).
library;

import 'dart:convert';

import 'language.dart';
import 'model.dart';

const int contentSchemaVersion = 2;
const Set<int> supportedContentSchemaVersions = {1, 2};

/// Thrown when a pack does not match schema v1. The message names the pack
/// and field.
class ContentFormatException extends FormatException {
  ContentFormatException(String pack, String field, String message) : super('$pack: $field: $message');
}

class _Reader {
  _Reader(this.pack);
  final String pack;

  Never fail(String field, String msg) => throw ContentFormatException(pack, field, msg);

  Map<String, Object?> map(Object? v, String field) {
    if (v is Map) return v.cast<String, Object?>();
    fail(field, 'expected an object');
  }

  Map<String, Object?> optMap(Object? v, String field) => v == null ? const {} : map(v, field);

  List<Object?> list(Object? v, String field) {
    if (v is List) return v;
    fail(field, 'expected an array');
  }

  List<Object?> optList(Object? v, String field) => v == null ? const [] : list(v, field);

  String str(Object? v, String field) {
    if (v is String && v.isNotEmpty) return v;
    fail(field, 'expected a non-empty string');
  }

  String? optStr(Object? v, String field) {
    if (v == null) return null;
    if (v is String) return v;
    fail(field, 'expected a string');
  }

  int integer(Object? v, String field) {
    if (v is int) return v;
    fail(field, 'expected an integer');
  }

  int? optInt(Object? v, String field) => v == null ? null : integer(v, field);

  bool flag(Object? v) => v == true;

  Map<String, String> strMap(Object? v, String field) {
    final m = optMap(v, field);
    return {
      for (final e in m.entries)
        if (e.value is String) e.key: e.value as String,
    };
  }

  Map<String, int> intMap(Object? v, String field) {
    final m = optMap(v, field);
    return {
      for (final e in m.entries)
        if (e.value is int) e.key: e.value as int,
    };
  }

  List<String> strList(Object? v, String field) =>
      [for (final (i, x) in optList(v, field).indexed) str(x, '$field[$i]')];

  List<PackSource> sources(Object? v, String field) => [
        for (final (i, s) in optList(v, field).indexed)
          () {
            final m = map(s, '$field[$i]');
            return PackSource(
              name: str(m['name'], '$field[$i].name'),
              url: optStr(m['url'], '$field[$i].url'),
              path: optStr(m['path'], '$field[$i].path'),
              license: optStr(m['license'], '$field[$i].license'),
            );
          }(),
      ];
}

Map<String, Object?> _decode(String source, String label) {
  final Object? v;
  try {
    v = jsonDecode(source);
  } on FormatException catch (e) {
    throw ContentFormatException(label, '(file)', 'invalid JSON: ${e.message}');
  }
  if (v is! Map) throw ContentFormatException(label, '(file)', 'expected a JSON object');
  final m = v.cast<String, Object?>();
  final schema = m['schema'];
  if (schema is! int || !supportedContentSchemaVersions.contains(schema)) {
    throw ContentFormatException(label, 'schema', 'unsupported schema $schema (expected 1 or $contentSchemaVersion)');
  }
  return m;
}

/// Parses a script content pack from its JSON text.
ContentPack parseContentPack(String source, {String label = 'pack'}) {
  final root = _decode(source, label);
  var r = _Reader(label);
  final meta = r.map(root['pack'], 'pack');
  final id = r.str(meta['id'], 'pack.id');
  r = _Reader(id);
  final scriptId = r.str(meta['scriptId'], 'pack.scriptId');
  final iso = r.str(meta['script'], 'pack.script');
  final licenses = r.strList(meta['licenses'], 'pack.licenses');
  if (licenses.isEmpty) r.fail('pack.licenses', 'at least one licence required');

  final items = <Item>[];
  final canonicalOf = <String, String>{};
  for (final (i, raw) in r.list(root['items'], 'items').indexed) {
    final f = 'items[$i]';
    final m = r.map(raw, f);
    final localId = r.str(m['id'], '$f.id');
    final sharedId = r.optStr(m['sharedId'], '$f.sharedId');
    final canonical = sharedId ?? localId;
    if (canonicalOf.containsKey(localId)) r.fail('$f.id', 'duplicate id $localId');
    canonicalOf[localId] = canonical;
    final anchors = r.optMap(m['anchors'], '$f.anchors');
    items.add(Item(
      id: canonical,
      localIds: {localId},
      packIds: {id},
      scriptIds: {scriptId},
      kind: r.optStr(m['kind'], '$f.kind') ?? 'letter',
      glyph: _writable(r.str(m['glyph'], '$f.glyph'), m['forms']),
      order: r.integer(m['order'], '$f.order'),
      stateId: r.optStr(m['stateId'], '$f.stateId'),
      forms: {
        ...r.strMap(m['forms'], '$f.forms'),
        // The bare sign, as words are spelled with it.
        if (_onlyMarks.hasMatch('${m['glyph']}')) 'mark': '${m['glyph']}',
      },
      names: r.strMap(m['names'], '$f.names'),
      meanings: r.strMap(m['meanings'], '$f.meanings'),
      translit: r.optStr(m['translit'], '$f.translit'),
      translitSystems: r.strMap(m['translitSystems'], '$f.translitSystems'),
      sound: r.optStr(m['sound'], '$f.sound'),
      tts: () {
        final tm = r.optMap(m['tts'], '$f.tts');
        if (tm.isEmpty) return TtsCue.empty;
        return TtsCue(
          name: r.optStr(tm['name'], '$f.tts.name'),
          sound: r.optStr(tm['sound'], '$f.tts.sound'),
          carrier: r.optStr(tm['carrier'], '$f.tts.carrier'),
          ipa: r.optStr(tm['ipa'], '$f.tts.ipa'),
        );
      }(),
      languages: r.strList(m['languages'], '$f.languages'),
      ttsByLang: {
        for (final e in r.optMap(m['ttsByLang'], '$f.ttsByLang').entries)
          e.key: () {
            final tm = r.map(e.value, '$f.ttsByLang.${e.key}');
            return TtsCue(
              name: r.optStr(tm['name'], '$f.ttsByLang.${e.key}.name'),
              sound: r.optStr(tm['sound'], '$f.ttsByLang.${e.key}.sound'),
              carrier: r.optStr(tm['carrier'], '$f.ttsByLang.${e.key}.carrier'),
              ipa: r.optStr(tm['ipa'], '$f.ttsByLang.${e.key}.ipa'),
            );
          }(),
      },
      anchors: anchors.isEmpty
          ? Anchors.empty
          : Anchors(
              sound: r.strMap(anchors['sound'], '$f.anchors.sound'),
              match: r.optStr(anchors['match'], '$f.anchors.match'),
              relation: r.optStr(anchors['relation'], '$f.anchors.relation'),
              shapeItem: r.optStr(anchors['shapeItem'], '$f.anchors.shapeItem'),
              soundItem: r.optStr(anchors['soundItem'], '$f.anchors.soundItem'),
            ),
      falseFriendOf: r.optStr(m['falseFriendOf'], '$f.falseFriendOf'),
      finalFormOf: r.optStr(m['finalFormOf'], '$f.finalFormOf'),
      counterpart: r.optStr(m['counterpart'], '$f.counterpart'),
      hanziLink: r.optStr(m['hanziLink'], '$f.hanziLink'),
      confusables: r.strList(m['confusables'], '$f.confusables'),
      strokeCount: r.optInt(m['strokeCount'], '$f.strokeCount'),
      strokeCounts: r.intMap(m['strokeCounts'], '$f.strokeCounts'),
      extended: r.flag(m['extended']),
      verify: r.flag(m['verify']),
      examples: [
        for (final (j, e) in r.optList(m['examples'], '$f.examples').indexed)
          () {
            final em = r.map(e, '$f.examples[$j]');
            return Example(
              text: r.str(em['text'], '$f.examples[$j].text'),
              translit: r.optStr(em['translit'], '$f.examples[$j].translit'),
              reading: r.optStr(em['reading'], '$f.examples[$j].reading'),
              vocalized: r.optStr(em['vocalized'], '$f.examples[$j].vocalized'),
              ttsText: r.optStr(em['ttsText'], '$f.examples[$j].ttsText'),
              position: r.optStr(em['position'], '$f.examples[$j].position'),
              cognateOf: r.strList(em['cognateOf'], '$f.examples[$j].cognateOf'),
              lang: r.optStr(em['lang'], '$f.examples[$j].lang'),
              script: r.optStr(em['script'], '$f.examples[$j].script'),
              meanings: r.strMap(em['meanings'], '$f.examples[$j].meanings'),
            );
          }(),
      ],
      variants: [
        for (final (j, v) in r.optList(m['variants'], '$f.variants').indexed)
          () {
            final vm = r.map(v, '$f.variants[$j]');
            return Variant(
              glyph: r.str(vm['glyph'], '$f.variants[$j].glyph'),
              label: r.optStr(vm['label'], '$f.variants[$j].label'),
              translit: r.optStr(vm['translit'], '$f.variants[$j].translit'),
              sound: r.optStr(vm['sound'], '$f.variants[$j].sound'),
              forms: r.strMap(vm['forms'], '$f.variants[$j].forms'),
            );
          }(),
      ],
      notes: r.strList(m['notes'], '$f.notes'),
      extra: r.optMap(m['extra'], '$f.extra'),
    ));
  }

  final groups = <TeachingGroup>[];
  for (final (i, raw) in r.optList(root['teachingGroups'], 'teachingGroups').indexed) {
    final f = 'teachingGroups[$i]';
    final m = r.map(raw, f);
    final ids = <String>[];
    for (final (j, x) in r.list(m['itemIds'], '$f.itemIds').indexed) {
      final local = r.str(x, '$f.itemIds[$j]');
      final c = canonicalOf[local];
      if (c == null) r.fail('$f.itemIds[$j]', 'unknown item $local');
      ids.add(c);
    }
    groups.add(TeachingGroup(
      id: r.str(m['id'], '$f.id'),
      label: r.optStr(m['label'], '$f.label') ?? '',
      packId: id,
      itemIds: ids,
    ));
  }

  return ContentPack(
    id: id,
    version: r.optInt(meta['version'], 'pack.version') ?? 1,
    role: meta['role'] == 'reference' ? PackRole.reference : PackRole.target,
    scriptId: scriptId,
    script: iso,
    lang: r.str(meta['lang'], 'pack.lang'),
    languages: r.strList(meta['languages'], 'pack.languages'),
    ttsLocale: r.optStr(meta['ttsLocale'], 'pack.ttsLocale'),
    ttsFallbacks: r.strList(meta['ttsFallbacks'], 'pack.ttsFallbacks'),
    direction: parseDirection(r.str(meta['direction'], 'pack.direction')),
    name: r.strMap(meta['name'], 'pack.name'),
    nativeName: r.optStr(meta['nativeName'], 'pack.nativeName') ?? id,
    scriptName: r.strMap(meta['scriptName'], 'pack.scriptName'),
    scriptNativeName: r.optStr(meta['scriptNativeName'], 'pack.scriptNativeName') ?? scriptId,
    sources: r.sources(meta['sources'], 'pack.sources'),
    licenses: licenses,
    items: items,
    teachingGroups: groups,
  );
}

/// Parses the interest-domains pack.
DomainsPack parseDomainsPack(String source, {String label = 'domains'}) {
  final root = _decode(source, label);
  final r = _Reader(label);
  final meta = r.map(root['pack'], 'pack');
  final licenses = r.strList(meta['licenses'], 'pack.licenses');
  if (licenses.isEmpty) r.fail('pack.licenses', 'at least one licence required');
  final domains = <Domain>[];
  for (final (i, raw) in r.list(root['domains'], 'domains').indexed) {
    final f = 'domains[$i]';
    final m = r.map(raw, f);
    domains.add(Domain(
      id: r.str(m['id'], '$f.id'),
      kind: r.optStr(m['kind'], '$f.kind') ?? 'generic',
      name: r.strMap(m['name'], '$f.name'),
      words: [
        for (final (j, w) in r.list(m['words'], '$f.words').indexed)
          () {
            final wm = r.map(w, '$f.words[$j]');
            final sp = r.optMap(wm['spellings'], '$f.words[$j].spellings');
            return DomainWord(
              id: r.str(wm['id'], '$f.words[$j].id'),
              meanings: r.strMap(wm['meanings'], '$f.words[$j].meanings'),
              spellings: {for (final e in sp.entries) e.key: r.map(e.value, '$f.words[$j].spellings.${e.key}')},
              letters: r.intMap(wm['letters'], '$f.words[$j].letters'),
            );
          }(),
      ],
    ));
  }
  final sw = r.optMap(root['shortWords'], 'shortWords');
  return DomainsPack(
    version: r.optInt(meta['version'], 'pack.version') ?? 1,
    name: r.strMap(meta['name'], 'pack.name'),
    sources: r.sources(meta['sources'], 'pack.sources'),
    licenses: licenses,
    domains: domains,
    shortWords: {
      for (final e in sw.entries)
        e.key: [for (final (i, x) in r.list(e.value, 'shortWords.${e.key}').indexed) r.map(x, 'shortWords.${e.key}[$i]')],
    },
  );
}

/// Entry of `assets/content/index.json`.
class PackIndexEntry {
  const PackIndexEntry({required this.id, required this.file, required this.kind});
  final String id;
  final String file;

  /// script | domains.
  final String kind;
}

List<PackIndexEntry> parsePackIndex(String source) {
  final root = _decode(source, 'index.json');
  final r = _Reader('index.json');
  return [
    for (final (i, raw) in r.list(root['packs'], 'packs').indexed)
      () {
        final m = r.map(raw, 'packs[$i]');
        return PackIndexEntry(
          id: r.str(m['id'], 'packs[$i].id'),
          file: r.str(m['file'], 'packs[$i].file'),
          kind: r.optStr(m['kind'], 'packs[$i].kind') ?? 'script',
        );
      }(),
  ];
}

/// The language table named by `index.json` (null: none).
String? languagesFileOf(String indexSource) => _decode(indexSource, 'index.json')['languages'] as String?;

/// Parses `languages.json`: the rows of the Languages table, in order.
List<Language> parseLanguages(String source, {String label = 'languages.json'}) {
  final root = _decode(source, label);
  final r = _Reader(label);
  final out = <Language>[];
  final tags = <String>{};
  final tracks = <String>{};
  for (final (i, raw) in r.list(root['languages'], 'languages').indexed) {
    final f = 'languages[$i]';
    final m = r.map(raw, f);
    final tag = r.str(m['tag'], '$f.tag');
    if (!tags.add(tag)) r.fail('$f.tag', 'duplicate tag $tag');
    final track = r.str(m['track'], '$f.track');
    if (!tracks.add(track)) r.fail('$f.track', 'duplicate track $track');
    out.add(_language(r, m, f));
  }
  return out;
}

Language _language(_Reader r, Map<String, Object?> m, String f) => Language(
      tag: r.str(m['tag'], '$f.tag'),
      ownName: r.str(m['ownName'], '$f.ownName'),
      trackId: r.str(m['track'], '$f.track'),
      names: r.strMap(m['names'], '$f.names'),
      packIds: r.strList(m['packs'], '$f.packs'),
      writingSystem: r.str(m['writingSystem'], '$f.writingSystem'),
      direction: parseDirection(r.str(m['direction'], '$f.direction')),
      explains: r.flag(m['explains']),
      beta: r.flag(m['beta']),
      ttsLocale: r.optStr(m['ttsLocale'], '$f.ttsLocale'),
      ttsFallbacks: r.strList(m['ttsFallbacks'], '$f.ttsFallbacks'),
    );

/// A language in a file of its own: its row in the table, its letters, its
/// spellings of the topic words (by word id) and words of its own.
class LanguagePack {
  const LanguagePack({required this.language, required this.pack, required this.spellings, required this.ownWords});

  final Language language;
  final ContentPack pack;
  final Map<String, Map<String, Object?>> spellings;
  final List<Map<String, Object?>> ownWords;
}

/// Parses `lang/<tag>.json` (see docs/research/languages).
LanguagePack parseLanguagePack(String source, {required String label}) {
  final root = _decode(source, label);
  final r = _Reader(label);
  return LanguagePack(
    language: _language(r, r.map(root['language'], 'language'), 'language'),
    pack: parseContentPack(source, label: label),
    spellings: {
      for (final e in r.optMap(root['spellings'], 'spellings').entries) e.key: r.map(e.value, 'spellings.${e.key}'),
    },
    ownWords: [for (final (i, w) in r.optList(root['ownWords'], 'ownWords').indexed) r.map(w, 'ownWords[$i]')],
  );
}

/// The attribution of the language table.
Attribution parseLanguagesAttribution(String source, {String label = 'languages.json'}) {
  final root = _decode(source, label);
  final r = _Reader(label);
  return Attribution(
    packId: 'languages',
    packName: const {'en': 'Language names', 'fr': 'Noms des langues', 'es': 'Nombres de los idiomas'},
    version: 1,
    sources: [
      for (final (i, raw) in r.optList(root['sources'], 'sources').indexed)
        () {
          final m = r.map(raw, 'sources[$i]');
          return PackSource(
            name: r.str(m['name'], 'sources[$i].name'),
            url: r.optStr(m['url'], 'sources[$i].url'),
            license: r.optStr(m['license'], 'sources[$i].license'),
          );
        }(),
    ],
    licenses: r.strList(root['licenses'], 'licenses'),
  );
}

final _onlyMarks = RegExp(r'^\p{M}+$', unicode: true);

/// What the learner writes for [glyph]: a vowel point or a sign cannot stand
/// alone, so it is written on the letter the pack shows it with (אַ, कं).
String _writable(String glyph, Object? forms) {
  final display = forms is Map ? forms['display'] : null;
  return display is String && display.isNotEmpty && _onlyMarks.hasMatch(glyph) ? display : glyph;
}
