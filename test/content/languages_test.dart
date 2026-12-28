// The language table and the tracks behind it (openspec change
// language-pairs-and-latin, design D1).
import 'dart:convert';
import 'dart:io';

import 'package:escriba/app/script_info.dart';
import 'package:escriba/content/content.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> _read(String file) => File('assets/content/$file').readAsString();

const _tags = ['en', 'es', 'fr', 'ja', 'ar', 'zh-Hans', 'zh-Hant', 'ru', 'he', 'hi', 'ko'];

void main() {
  late Catalog catalog;
  // The others come in files of their own: beta_languages_test.dart.
  List<Language> table() => [for (final l in catalog.languages) if (!l.beta) l];
  setUpAll(() async => catalog = await Catalog.load(_read));

  test('eleven languages in the order of the table, each with a track', () {
    expect(table().map((l) => l.tag), _tags);
    expect({for (final l in table()) l.tag: catalog.trackOf(l.tag)!.id}, {
      'en': 'latn-en',
      'es': 'latn-es',
      'fr': 'latn-fr',
      'ja': 'jpan',
      'ar': 'arab',
      'zh-Hans': 'hans',
      'zh-Hant': 'hant',
      'ru': 'cyrl',
      'he': 'hebr',
      'hi': 'deva',
      'ko': 'hang',
    });
    expect({for (final t in catalog.tracks) if (!t.language!.beta) t.id: t.writingSystem}, {
      'latn-en': 'latn',
      'latn-es': 'latn',
      'latn-fr': 'latn',
      'jpan': 'jpan',
      'arab': 'arab',
      'hans': 'hani',
      'hant': 'hani',
      'cyrl': 'cyrl',
      'hebr': 'hebr',
      'deva': 'deva',
      'hang': 'hang',
    });
    for (final l in table()) {
      final t = catalog.track(l.trackId)!;
      expect(t.language, same(l));
      expect(t.direction, l.direction);
      expect(l.ttsLocale, isNotEmpty);
      expect(catalog.itemsForScript(t.id), isNotEmpty, reason: t.id);
      expect(catalog.teachingGroups(t.id), isNotEmpty, reason: t.id);
    }
    expect(catalog.track('jpan')!.packIds, ['hira', 'kana', 'jpan-kanji']);
    expect(catalog.track('jpan')!.name, catalog.script('jpan')!.name);
    expect(catalog.track('latn-fr')!.nameIn('en'), 'French');
  });

  test('unknown ids give null', () {
    expect(catalog.track('xx'), isNull);
    expect(catalog.track('latn'), isNull, reason: 'the reference script is not a track');
    expect(catalog.trackOf('xx'), isNull);
    expect(catalog.language('de'), isNull);
  });

  test('121 names from CLDR', () {
    var n = 0;
    for (final l in table()) {
      expect(l.names.keys.toSet(), _tags.toSet(), reason: l.tag);
      expect(l.names.values.every((s) => s.trim().isNotEmpty), isTrue);
      n += l.names.length;
    }
    expect(n, 121);
    expect(catalog.language('ar')!.nameIn(['ja', 'en']), 'アラビア語');
    expect(catalog.language('ar')!.nameIn(['xx']), 'Arabic', reason: 'English when nothing fits');
    final a = catalog.attributions.firstWhere((a) => a.packId == 'languages');
    expect(a.sources.single.name, contains('CLDR'));
    expect(a.licenses, ['Unicode-3.0']);
    expect(File('assets/content/LICENSE-Unicode-3.0.txt').readAsStringSync(), contains('UNICODE LICENSE V3'));
  });

  test('a repeated tag or track is refused', () async {
    final root = jsonDecode(await _read('languages.json')) as Map<String, Object?>;
    final rows = (root['languages']! as List).cast<Map<String, Object?>>();
    String variant(Map<String, Object?> change) => jsonEncode({
      ...root,
      'languages': [rows[0], {...rows[1], ...change}],
    });
    Matcher named(String field) =>
        throwsA(isA<ContentFormatException>().having((e) => e.message, 'message', contains('languages[1].$field')));
    expect(() => parseLanguages(variant({'tag': 'en'})), named('tag'));
    expect(() => parseLanguages(variant({'track': 'latn-en'})), named('track'));
    expect(() => parseLanguages(variant({'track': null})), named('track'));
  });

  test('fonts and hands follow the writing system of a track', () {
    expect(ScriptInfo.of('arab').styles.single.id, 'arab-naskh');
    expect(ScriptInfo.of('hans').gradingKey, 'hani');
    for (final t in catalog.tracks.where((t) => t.writingSystem == 'latn')) {
      final info = ScriptInfo.of(t.id);
      expect(info, same(ScriptInfo.of('latn')), reason: t.id);
      expect(info.gradingKey, 'latn');
      expect(info.styles.map((s) => s.id), ['latn-school', 'latn-print', 'latn-quick']);
    }
  });

  group('Latin tracks', () {
    Set<String> glyphs(String track) => {for (final i in catalog.itemsForScript(track)) i.glyph};

    test('each has the letters its language writes', () {
      expect(catalog.itemsForScript('latn-en'), hasLength(26));
      expect(catalog.itemsForScript('latn-fr'), hasLength(42));
      expect(catalog.itemsForScript('latn-es'), hasLength(33));
      for (final t in ['latn-en', 'latn-fr', 'latn-es']) {
        expect(glyphs(t).contains('ñ'), t == 'latn-es');
        expect(glyphs(t).contains('ç'), t == 'latn-fr');
        final inGroups = {for (final g in catalog.teachingGroups(t)) ...g.itemIds};
        expect(inGroups, {for (final i in catalog.itemsForScript(t)) i.id});
      }
      expect(catalog.teachingGroups('latn-en').map((g) => g.id.split('.').last), [
        'curly_caterpillar', 'long_ladder', 'one_armed_robot', 'zigzag', //
      ]);
    });

    test('a letter is one item, seen as its language uses it', () {
      final fr = catalog.item('latn-fr.h')!, es = catalog.item('latn-es.h')!;
      expect(fr.id, 'latin.h');
      expect(es.id, 'latin.h');
      expect(catalog.canonicalId('latn-fr.h'), 'latin.h');
      expect(fr.tts.name, 'ache');
      expect(es.tts.name, 'hache');
      expect(fr.examples.single.text, 'hibou');
      expect(es.examples.single.text, 'helado');
      expect(catalog.item('latn-fr.n_tilde'), isNull);
      expect(catalog.track('latn-es')!.language!.ttsLocale, 'es-ES');
      for (final t in ['latn-en', 'latn-fr', 'latn-es']) {
        for (final i in catalog.itemsForScript(t)) {
          expect(i.tts.name, isNotEmpty, reason: '$t ${i.id}');
          expect(i.tts.name, isNot(contains('(')));
        }
      }
    });
  });

  test('every Latin example word has its meaning in English, French and Spanish', () {
    final pack = jsonDecode(File('assets/content/latin.json').readAsStringSync()) as Map<String, Object?>;
    final missing = [
      for (final i in (pack['items']! as List).cast<Map<String, Object?>>())
        for (final e in ((i['examples'] as List?) ?? const []).cast<Map<String, Object?>>())
          for (final l in const ['en', 'fr', 'es'])
            if (l != e['lang'] && ((e['meanings']! as Map)[l] as String? ?? '').isEmpty) '${e['text']}: $l',
    ];
    expect(missing, isEmpty);
  });

  test('normalize.lua names a missing track and a repeated tag', () {
    final lua = Process.runSync('sh', ['-c', 'command -v lua']).exitCode == 0;
    if (!lua) return markTestSkipped('lua is not installed');
    final dir = Directory.systemTemp.createTempSync('escriba_seed');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final f in Directory('docs/research/content-seed').listSync().whereType<File>()) {
      f.copySync('${dir.path}/${f.uri.pathSegments.last}');
    }
    ProcessResult check() =>
        Process.runSync('lua', ['tool/content/normalize.lua', '--seed', dir.path, '--out', dir.path, '--check']);
    expect(check().exitCode, 0);
    final file = File('${dir.path}/languages.json');
    final root = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    final rows = (root['languages']! as List).cast<Map<String, Object?>>();
    rows[2].remove('track');
    rows[4]['tag'] = 'en';
    file.writeAsStringSync(jsonEncode(root));
    final r = check();
    expect(r.exitCode, 1);
    expect(r.stderr, contains('languages[3] (fr).track: missing track'));
    expect(r.stderr, contains('languages[5] (en).tag: duplicate tag en'));
  });
}
