import 'dart:io';
import 'dart:typed_data';

import 'package:escriba/scribbles/misspell.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scribble_helpers.dart';

/// The characters a font has (formats 4 and 12 of its cmap).
Set<int> charactersOf(String path) {
  final d = ByteData.sublistView(File(path).readAsBytesSync());
  final u16 = d.getUint16, u32 = d.getUint32;
  final at = [for (var i = 0; i < u16(4); i++) if (u32(12 + i * 16) == 0x636D6170) u32(12 + i * 16 + 8)].single;
  final out = <int>{};
  for (var i = 0; i < u16(at + 2); i++) {
    final t = at + u32(at + 4 + i * 8 + 4);
    if (u16(t) == 12) {
      for (var g = 0; g < u32(t + 12); g++) {
        out.addAll([for (var c = u32(t + 16 + g * 12); c <= u32(t + 20 + g * 12); c++) c]);
      }
    } else if (u16(t) == 4) {
      final n = u16(t + 6) ~/ 2;
      for (var g = 0; g < n; g++) {
        final off = t + 16 + n * 6 + g * 2, by = u16(off), delta = u16(t + 16 + n * 4 + g * 2);
        final first = u16(t + 16 + n * 2 + g * 2);
        for (var c = first; c <= u16(t + 14 + g * 2) && c < 0xFFFF; c++) {
          final glyph = by == 0 ? (c + delta) & 0xFFFF : u16(off + by + (c - first) * 2);
          if (glyph != 0) out.add(c);
        }
      }
    }
  }
  return out;
}

void main() {
  test('mistakes people make', () {
    expect(mistakesOf('es', 'abeja'), contains('aveja'));
    expect(mistakesOf('es', 'hola').first, 'ola');
    expect(mistakesOf('fr', 'bateau'), contains('batau'));
    expect(mistakesOf('en', 'friend').first, 'freind');
    expect(mistakesOf('ar', 'مدرسة'), contains('مدرسه'));
    expect(mistakesOf('he', 'שעון'), contains('שאון'));
    expect(mistakesOf('ja', 'きっぷ').first, 'きぷ');
    expect(mistakesOf('ko', '무지개'), contains('무지게'));
    expect(mistakesOf('ko', '많이').first, '만이');
    expect(mistakesOf('th', 'สวัสดี'), isEmpty, reason: 'a language without a list');
  });

  test('never the ñ, and never rude', () {
    for (final w in ['año', 'caña', 'moño']) {
      expect(mistakesOf('es', w).where((x) => !x.contains('ñ')), isEmpty);
    }
    // These mistakes would be.
    expect(mistakesOf('ko', '새끼'), isEmpty);
    expect(mistakesOf('he', 'מעונן'), isNot(contains('מאונן')));
    expect(mistakesOf('es', 'pollo'), isNot(contains('poyo')));
  });

  test('every mistake the shipped words can give is one, and clean', () {
    for (final lang in scribbleLangs) {
      final words = {for (final s in loadShippedSentences(lang)) for (final w in s.words) w.text};
      var with_ = 0;
      for (final w in words) {
        final wrong = mistakesOf(lang, w);
        if (wrong.isNotEmpty) with_++;
        for (final x in wrong) {
          expect(x, isNot(w));
          expect(x.trim(), x);
          expect((x.length - w.length).abs(), lessThanOrEqualTo(2), reason: '$w $x');
          expect(isRude(lang, x), isFalse);
        }
      }
      // Enough of them that nearly every page can have one.
      expect(with_ / words.length, greaterThan(lang == 'ko' ? 0.1 : 0.2), reason: lang);
    }
  });

  test('every mistake can be drawn with the letters that ship', () {
    const fonts = {'ko': 'GowunDodum', 'ja': 'KleeOne', 'he': 'NotoSansHebrew', 'ar': 'Amiri'};
    for (final MapEntry(key: lang, value: font) in fonts.entries) {
      final has = charactersOf('assets/fonts/script/$font-Regular.ttf');
      final missing = {
        for (final s in withSteps(loadShippedSentences(lang), const ['en']))
          for (final w in s.words)
            for (final x in mistakesOf(lang, w.text))
              for (final c in x.runes)
                if (c > 0x250 && !has.contains(c)) String.fromCharCode(c),
      };
      expect((missing.toList()..sort()).join(), isEmpty, reason: lang);
    }
  });
}
