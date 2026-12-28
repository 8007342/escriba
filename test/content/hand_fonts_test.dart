import 'dart:io';
import 'dart:typed_data';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/content/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

/// The code points a TrueType font maps (cmap format 4).
Set<int> codePoints(String path) {
  final d = ByteData.sublistView(File(path).readAsBytesSync());
  final out = <int>{};
  for (var i = 0; i < d.getUint16(4); i++) {
    final rec = 12 + i * 16;
    if (d.getUint32(rec) != 0x636d6170) continue; // 'cmap'
    final cmap = d.getUint32(rec + 8);
    for (var k = 0; k < d.getUint16(cmap + 2); k++) {
      final t = cmap + d.getUint32(cmap + 4 + k * 8 + 4);
      if (d.getUint16(t) != 4) continue;
      final n = d.getUint16(t + 6) ~/ 2;
      for (var s = 0; s < n; s++) {
        final end = d.getUint16(t + 14 + s * 2), start = d.getUint16(t + 16 + n * 2 + s * 2);
        for (var c = start; c <= end && c != 0xFFFF; c++) {
          out.add(c);
        }
      }
    }
  }
  return out;
}

void main() {
  test('every letter and practice word is in the model font of its script (else: tool/fonts/subset.sh)', () async {
    final cat = await Catalog.load((f) => File('assets/content/$f').readAsString());
    for (final (script, family) in [for (final t in cat.tracks) for (final s in ScriptInfo.of(t.id).styles) (t.id, s.fontFamily)]) {
      final font = codePoints([
        for (final d in ['script', 'ui'])
          for (final weight in ['Regular', 'Bold']) 'assets/fonts/$d/$family-$weight.ttf',
      ].firstWhere((p) => File(p).existsSync()));
      final letters = learningItemsFor(cat, script);
      final texts = [for (final l in letters) cat.item(l.id)?.glyph ?? '', for (final w in wordEntriesFor(cat, script, letters)) w.text];
      final missing = {for (final t in texts) for (final c in t.runes) if (c != 0x20 && !font.contains(c)) String.fromCharCode(c)};
      expect(missing, isEmpty, reason: '$script in $family');
    }
  });

  test('the cursive fonts draw every letter of their script', () {
    final hebr = codePoints('assets/fonts/script/GveretLevin-Regular.ttf');
    expect([for (final c in 'אבגדהוזחטיכלמנסעפצקרשתךםןףץ'.runes) if (!hebr.contains(c)) String.fromCharCode(c)], isEmpty);
    final cyrl = codePoints('assets/fonts/script/MarckScript-Regular.ttf');
    const small = 'абвгдеёжзийклмнопрстуфхцчшщъыьэюя';
    expect([for (final c in '$small${small.toUpperCase()}'.runes) if (!cyrl.contains(c)) String.fromCharCode(c)], isEmpty);
  });

  test('Marck Script is the unchanged original: its name is reserved', () {
    // The size of ofl/marckscript/MarckScript-Regular.ttf in google/fonts.
    final bytes = File('assets/fonts/script/MarckScript-Regular.ttf').readAsBytesSync();
    expect(bytes.length, 83664);
    expect(File('assets/fonts/script/OFL-MarckScript.txt').readAsStringSync(), contains('Reserved Font Name'));
  });
}
