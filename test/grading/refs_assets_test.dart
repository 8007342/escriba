import 'dart:convert';
import 'dart:io';

import 'package:escriba/grading/ref_strokes.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> readJson(String p) => jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;

void main() {
  const seed = 'docs/research/content-seed';

  Set<String> han() {
    final s = <String>{};
    for (final c in (readJson('$seed/hanzi_starter.json')['characters'] as List).cast<Map<String, dynamic>>()) {
      s.add(c['simplified'] as String);
      if (c['traditional'] != null) s.add(c['traditional'] as String);
    }
    return s;
  }

  Set<String> kanji() => {
    for (final k in (readJson('$seed/kanji_starter.json')['kanji_list'] as List).cast<Map<String, dynamic>>())
      k['kanji'] as String,
  };

  Set<String> kana() => {
    for (final pack in ['assets/content/hira.json', 'assets/content/kana.json'])
      for (final it in (readJson(pack)['items'] as List).cast<Map<String, dynamic>>()) it['glyph'] as String,
    // Taught inside the combinations; a word needs them alone.
    ...'ゃゅょャュョ'.split(''),
  };

  for (final (set, expected) in [('han', han()), ('hant', {'我', '國', '學'}), ('kanji', kanji()), ('kana', kana())]) {
    test('$set references cover the full list', () {
      final index = (readJson('assets/refs/$set/index.json')['glyphs'] as List).cast<String>().toSet();
      expect(index, expected);
      for (final g in index) {
        final cp = g.runes.map((r) => r.toRadixString(16).padLeft(4, '0')).join('_');
        final ref = RefGlyph.fromJson(readJson('assets/refs/$set/$cp.json'));
        expect(ref.glyph, g);
        expect(ref.strokes, isNotEmpty);
        for (final s in ref.strokes) {
          for (final p in s.median) {
            expect(p.x, inInclusiveRange(-0.05, 1.05));
            expect(p.y, inInclusiveRange(-0.05, 1.05));
          }
        }
      }
    });
  }

  test('stroke counts agree with the seed where known', () {
    final mismatches = <String>[];
    for (final c in (readJson('$seed/hanzi_starter.json')['characters'] as List).cast<Map<String, dynamic>>()) {
      final g = c['simplified'] as String;
      final cp = g.runes.first.toRadixString(16).padLeft(4, '0');
      final n = RefGlyph.fromJson(readJson('assets/refs/han/$cp.json')).strokes.length;
      if (n != (c['strokes'] as Map)['simplified']) mismatches.add('$g:$n');
    }
    expect(mismatches, isEmpty);
  });

  test('hangul references cover every item of the hang-ko pack, with its stroke count', () {
    final items = (readJson('assets/content/hang-ko.json')['items'] as List).cast<Map<String, dynamic>>();
    final index = (readJson('assets/refs/hangul/index.json')['glyphs'] as List).cast<String>().toSet();
    expect(index, {for (final it in items) it['glyph'] as String});
    final mismatches = <String>[];
    for (final it in items) {
      final g = it['glyph'] as String;
      final cp = g.runes.first.toRadixString(16).padLeft(4, '0');
      final ref = RefGlyph.fromJson(readJson('assets/refs/hangul/$cp.json'));
      expect(ref.glyph, g);
      for (final s in ref.strokes) {
        expect(s.median.length, greaterThanOrEqualTo(2), reason: g);
        for (final p in s.median) {
          expect(p.x, inInclusiveRange(0, 1), reason: g);
          expect(p.y, inInclusiveRange(0, 1), reason: g);
        }
      }
      if (ref.strokes.length != it['strokeCount']) mismatches.add('$g:${ref.strokes.length}');
    }
    expect(mismatches, isEmpty);
    expect(File('assets/refs/hangul/NOTICE.txt').readAsStringSync(), contains('original work'));
  });

  test('licence files are present', () {
    for (final f in [
      'assets/refs/han/ARPHICPL.TXT',
      'assets/refs/han/MMAH-COPYING.txt',
      'assets/refs/han/NOTICE.txt',
      'assets/refs/hant/ARPHICPL.TXT',
      'assets/refs/hant/ANIMCJK-COPYING.txt',
      'assets/refs/hant/NOTICE.txt',
      'assets/refs/hebr/NOTICE.txt',
      'assets/refs/kanji/KANJIVG-COPYING.txt',
      'assets/refs/kanji/ATTRIBUTION.txt',
      'assets/refs/kana/KANJIVG-COPYING.txt',
      'assets/refs/kana/ATTRIBUTION.txt',
    ]) {
      expect(File(f).existsSync(), isTrue, reason: f);
      expect(File(f).lengthSync(), greaterThan(200), reason: f);
    }
    expect(File('assets/refs/han/ARPHICPL.TXT').readAsStringSync(), contains('ARPHIC PUBLIC LICENSE'));
    expect(File('assets/refs/kanji/KANJIVG-COPYING.txt').readAsStringSync(), contains('Creative Commons'));
  });

  test('files from Arphic data say when and how they were changed', () {
    for (final set in ['han', 'hant']) {
      for (final g in (readJson('assets/refs/$set/index.json')['glyphs'] as List).cast<String>()) {
        final j = readJson('assets/refs/$set/${g.runes.first.toRadixString(16).padLeft(4, '0')}.json');
        expect(j['modified'], matches(RegExp(r'^\d{4}-\d\d-\d\d, escriba: ')), reason: '$set $g');
      }
    }
  });

  test('every folder of stroke data is bundled', () {
    final listed = File('pubspec.yaml').readAsStringSync();
    for (final d in Directory('assets/refs').listSync()) {
      expect(listed, contains('- ${d.path}/'));
    }
  });
}
