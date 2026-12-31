import 'dart:io';

import 'package:escriba/content/content.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String> _read(String file) => File('assets/content/$file').readAsString();

void main() {
  late Catalog catalog;

  setUpAll(() async {
    catalog = await Catalog.load(_read);
  });

  group('bundled packs', () {
    test('every pack listed in index.json loads', () async {
      final index = parsePackIndex(await _read('index.json'));
      expect(index.map((e) => e.id), containsAll(<String>[
        'latin', 'cyrl-ru', 'arab', 'hans', 'hant', 'hira', 'kana', 'jpan-kanji', 'hebr', 'deva-hi', 'hang-ko', 'domains',
      ]));
      for (final e in index) {
        final text = await _read(e.file);
        if (e.kind == 'domains') {
          expect(parseDomainsPack(text).domains, isNotEmpty, reason: e.file);
        } else {
          final p = parseContentPack(text, label: e.file);
          expect(p.id, e.id);
          expect(p.items, isNotEmpty, reason: e.file);
          expect(p.teachingGroups, isNotEmpty, reason: e.file);
          for (final it in p.items) {
            expect(it.glyph, isNotEmpty, reason: it.id);
          }
        }
      }
    });

    test('every pack declares a licence and a source', () {
      // The script packs, the domains and the language names.
      expect(catalog.attributions, hasLength(catalog.packs.length + 2));
      for (final a in catalog.attributions) {
        expect(a.licenses, isNotEmpty, reason: a.packId);
        expect(a.sources, isNotEmpty, reason: a.packId);
        expect(a.version, greaterThanOrEqualTo(1));
      }
    });

    test('all supported scripts are listed with direction and native name', () {
      final ids = catalog.scripts.map((s) => s.id).toSet();
      expect(ids, containsAll(<String>['latn', 'cyrl', 'arab', 'hans', 'hant', 'jpan', 'hebr', 'deva', 'hang']));
      expect(catalog.script('hang')!.direction, ScriptDirection.ltr);
      expect(catalog.script('hang')!.nativeName, '한글');
      expect(catalog.script('arab')!.direction, ScriptDirection.rtl);
      expect(catalog.script('hebr')!.isRtl, isTrue);
      expect(catalog.script('cyrl')!.direction, ScriptDirection.ltr);
      expect(catalog.script('jpan')!.packIds, ['hira', 'kana', 'jpan-kanji']);
      for (final s in catalog.scripts) {
        expect(s.nativeName, isNotEmpty);
        expect(s.nameIn('fr'), isNotEmpty);
      }
      expect(catalog.referenceScripts.map((s) => s.id), ['latn']);
    });

    test('every confusable resolves and teaching groups reference known items', () {
      for (final it in catalog.allItems) {
        expect(catalog.confusablesOf(it), hasLength(it.confusables.length), reason: it.id);
      }
      for (final s in catalog.scripts) {
        for (final g in catalog.teachingGroups(s.id)) {
          for (final id in g.itemIds) {
            expect(catalog.item(id), isNotNull, reason: '${g.id} -> $id');
          }
        }
      }
    });
  });

  group('glyph model', () {
    test('Arabic beh has positional forms, translit and a trilingual example', () {
      final beh = catalog.item('arab.beh')!;
      expect(beh.glyph, 'ب');
      for (final f in ['isolated', 'initial', 'medial', 'final']) {
        expect(beh.positionalForm(f), isNotNull, reason: f);
      }
      expect(beh.translit, 'b');
      expect(beh.connectsLeft, isTrue);
      expect(beh.examples.first.meanings.keys, containsAll(<String>['en', 'fr', 'es']));
      expect(catalog.confusablesOf(beh).map((i) => i.glyph), containsAll(<String>['ت', 'ث']));
    });

    test('a non-connecting Arabic letter has no initial or medial form', () {
      final alef = catalog.item('arab.alef')!;
      expect(alef.connectsLeft, isFalse);
      expect(alef.positionalForm('initial'), isNull);
      expect(alef.positionalForm('final'), isNotNull);
    });

    test('Cyrillic Р is a false friend of Latin P anchored to Latin R', () {
      final er = catalog.itemsForScript('cyrl').firstWhere((i) => i.forms['upper'] == 'Р');
      expect(catalog.falseFriendOf(er)!.forms['upper'], 'P');
      expect(catalog.soundAnchorOf(er)!.glyph, 'r');
    });

    test('学 exposes both forms, pinyin, stroke counts and meanings', () {
      final xue = catalog.itemsForScript('hans').firstWhere((i) => i.glyph == '学');
      expect(xue.forms, {'simplified': '学', 'traditional': '學'});
      expect(xue.translit, 'xué');
      expect(xue.strokeCounts, {'simplified': 8, 'traditional': 16});
      expect(xue.meanings.keys, containsAll(<String>['en', 'fr', 'es']));
    });

    test('Hebrew final kaf links to its base letter', () {
      final finalKaf = catalog.item('hebr.final_kaf')!;
      expect(catalog.finalFormBaseOf(finalKaf)!.glyph, 'כ');
    });
  });

  group('D8 Simplified / Traditional linking', () {
    test('人 is one shared item reachable from hans and hant', () {
      final a = catalog.item('hans.u4eba')!;
      final b = catalog.item('hant.u4eba')!;
      expect(identical(a, b), isTrue);
      expect(a.id, 'han.u4eba');
      expect(a.scriptIds, {'hans', 'hant'});
      expect(a.isShared, isTrue);
      expect(catalog.itemsForScript('hans').where((i) => i.glyph == '人'), hasLength(1));
      expect(catalog.itemsForScript('hant').where((i) => i.glyph == '人'), hasLength(1));
      expect(catalog.itemsForScript('hant').firstWhere((i) => i.glyph == '人').id, 'han.u4eba');
    });

    test('学 and 學 are two linked items', () {
      final s = catalog.item('hans.u5b66')!;
      final t = catalog.item('hant.u5b78')!;
      expect(identical(s, t), isFalse);
      expect(s.scriptIds, {'hans'});
      expect(t.scriptIds, {'hant'});
      expect(catalog.counterpartOf(s), same(t));
      expect(catalog.counterpartOf(t), same(s));
      expect(t.examples.first.text, '學校');
    });

    test('kanji link to Han items', () {
      final ichi = catalog.itemsForScript('jpan').firstWhere((i) => i.glyph == '一');
      expect(catalog.hanziOf(ichi)!.id, 'han.u4e00');
      final gaku = catalog.itemsForScript('jpan').firstWhere((i) => i.glyph == '学' && i.kind == 'character');
      expect(catalog.hanziOf(gaku)!.glyph, '学');
    });
  });

  group('Korean Hangul', () {
    test('jamo carry their names, Revised Romanization and an example; blocks their jamo', () {
      final giyeok = catalog.item('hang-ko.giyeok')!;
      expect(giyeok.glyph, 'ㄱ');
      expect(giyeok.names['ko'], '기역');
      expect(giyeok.names['romanized'], 'giyeok');
      expect(giyeok.translit, 'g / k');
      expect(giyeok.strokeCount, 1);
      expect(giyeok.examples.first.meanings.keys, containsAll(['en', 'fr', 'es']));
      expect(catalog.confusablesOf(giyeok).map((i) => i.glyph), containsAll(['ㅋ', 'ㄲ']));
      final ieung = catalog.item('hang-ko.ieung')!;
      expect(catalog.falseFriendOf(ieung)!.id, 'latin.o');
      final ga = catalog.itemsForScript('hang').firstWhere((i) => i.glyph == '가');
      expect(ga.kind, 'syllable');
      expect(ga.translit, 'ga');
      expect(ga.strokeCount, 3);
      expect(ga.extra['jamo'], {'initial': 'ㄱ', 'medial': 'ㅏ'});
    });

    test('teaching order: basic vowels, first consonants, then the blocks they make', () {
      final groups = catalog.teachingGroups('hang');
      expect(groups.first.itemIds.map((id) => catalog.item(id)!.glyph), ['ㅏ', 'ㅓ', 'ㅗ', 'ㅜ', 'ㅡ', 'ㅣ']);
      expect(groups[1].itemIds.map((id) => catalog.item(id)!.glyph), ['ㄱ', 'ㄴ', 'ㄷ', 'ㅁ', 'ㅇ']);
      final items = catalog.itemsForScript('hang');
      final firstBlock = items.indexWhere((i) => i.kind == 'syllable');
      expect(firstBlock, 11, reason: 'blocks follow the first 11 jamo');
      // Every block comes after all of its jamo.
      final pos = {for (var i = 0; i < items.length; i++) items[i].glyph: i};
      for (final it in items.where((i) => i.kind == 'syllable')) {
        final j = (it.extra['jamo'] as Map).values.cast<String>();
        for (final x in j) {
          expect(pos[x]!, lessThan(pos[it.glyph]!), reason: '${it.glyph} after $x');
        }
      }
      expect(catalog.script('hang')!.direction, ScriptDirection.ltr);
    });
  });

  group('default selection', () {
    test('known en/fr/es and eight targets', () {
      expect(DefaultSelection.knownLanguages, ['en', 'fr', 'es']);
      expect(catalog.defaultTargets.map((s) => s.id), ['jpan', 'arab', 'hans', 'hant', 'cyrl', 'hebr', 'deva', 'hang']);
    });

    test('jpan targets cover hiragana, katakana and kanji items', () {
      final packs = catalog.itemsForScript('jpan').expand((i) => i.packIds).toSet();
      expect(packs, {'hira', 'kana', 'jpan-kanji'});
    });
  });

  group('parser errors name pack and field', () {
    test('missing licence', () {
      const src = '{"schema":1,"pack":{"id":"x","scriptId":"x","script":"Latn","lang":"en","direction":"ltr",'
          '"licenses":[]},"items":[]}';
      expect(() => parseContentPack(src),
          throwsA(isA<ContentFormatException>().having((e) => e.message, 'message', contains('x: pack.licenses'))));
    });

    test('item without glyph', () {
      const src = '{"schema":1,"pack":{"id":"x","scriptId":"x","script":"Latn","lang":"en","direction":"ltr",'
          '"licenses":["CC0-1.0"]},"items":[{"id":"x.a","order":1}]}';
      expect(() => parseContentPack(src),
          throwsA(isA<ContentFormatException>().having((e) => e.message, 'message', contains('items[0].glyph'))));
    });

    test('unknown confusable fails the catalog', () {
      const src = '{"schema":1,"pack":{"id":"x","scriptId":"x","script":"Latn","lang":"en","direction":"ltr",'
          '"licenses":["CC0-1.0"]},"items":[{"id":"x.a","glyph":"a","order":1,"names":{"en":"a"},'
          '"confusables":["x.nope"]}]}';
      expect(() => Catalog.fromPacks([parseContentPack(src)]), throwsA(isA<CatalogException>()));
    });

    test('wrong schema version', () {
      expect(() => parseContentPack('{"schema":2}'), throwsA(isA<ContentFormatException>()));
    });
  });

  test('domains pack', () {
    final d = catalog.domains!;
    expect(d.domains, hasLength(33));
    final mother = d.domains.first.words.first;
    expect(mother.meanings['fr'], 'mère');
    expect(mother.spellings['ru']!['text'], 'мама');
    expect(d.shortWords.keys, containsAll(<String>['ru', 'ar', 'zh', 'he', 'hi', 'ja']));
  });
}
