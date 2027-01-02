import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/reading/ugly.dart';
import 'hebrew_hands.dart';

const _frame = GradingFrame(box: GRect.fromLTWH(0, 0, 125, 125), baselineY: 100.5, unit: 100);
List<List<P2>> _lines(List<GradingStroke> s) => [for (final l in s) [for (final p in l.points) P2(p.x, p.y)]];

/// Hebrew words by their letters (`r4-hebrew`): a letter that clearly is
/// another is found, and ugly writing stays right.
void main() {
  const words = ['שלום', 'ילד', 'ספר', 'מים', 'בית', 'גדול', 'חתול', 'תפוח', 'אדום', 'כלב', 'סוס', 'עץ', 'לחם', 'חג', 'זהב', 'מחר', 'כן', 'קטן', 'צהוב', 'נר', 'דג', 'סוף', 'טוב', 'הר', 'ארוך'];

  test('the strokes of the guide are no other letter', () {
    for (final f in Directory('assets/refs/hebr').listSync().whereType<File>().where((f) => f.uri.pathSegments.last.startsWith('05'))) {
      final d = jsonDecode(f.readAsStringSync()) as Map, letter = d['glyph'] as String;
      final ink = [
        for (final s in d['strokes'] as List)
          [for (final p in (s as Map)['median'] as List) P2(12.5 + ((p as List)[0] as num) * 100, 12.5 + (p[1] as num) * 100)],
      ];
      final r = HebrewReader.onCard(ink, _frame, letter)!;
      expect(r.taken, isNull, reason: '$letter ${r.measures}');
      expect(r.reads, isTrue, reason: '$letter ${r.measures}');
    }
  });

  for (final (amount, right, wrong) in const [(0.0, 0.98, 0.08), (1.0, 0.85, 0.16)]) {
    test('one letter off is found, amount $amount', () {
      var n = 0, good = 0, m = 0, bad = 0;
      for (final (i, w) in words.indexed) {
        final slips = hebrewSlips(w);
        for (var seed = 0; seed < 4; seed++) {
          final k = i * 10 + seed, r = math.Random(k);
          HebrewReading? read(String written) => HebrewReader.read(
            _lines(ugly(hebrewWord(written, _frame, k, wild: amount == 0 ? 0.35 : 0.6), _frame.unit, amount, math.Random(k), rtl: true)),
            w,
          );
          n++;
          if (read(w)?.reads ?? false) good++;
          if (slips.isEmpty) continue;
          m++;
          if (read(slips[r.nextInt(slips.length)].$1)?.reads ?? false) bad++;
        }
      }
      // ignore: avoid_print
      print('amount $amount: right read $good/$n, one letter off read $bad/$m');
      expect(good / n, greaterThan(right));
      expect(bad / m, lessThan(wrong));
    });
  }

  test('another word, a scrawl or half a word is not read', () {
    for (final (i, w) in words.indexed) {
      final other = words[(i + 7) % words.length];
      expect(HebrewReader.read(_lines(hebrewWord(other, _frame, i)), w)?.reads ?? false, isFalse, reason: '$other for $w');
      final ink = hebrewWord(w, _frame, i);
      expect(HebrewReader.read(_lines(scrawl(ink, math.Random(i))), w)?.reads ?? false, isFalse, reason: 'scrawl for $w');
      if (w.length > 2) {
        expect(HebrewReader.read(_lines(ink.take(ink.length ~/ 2).toList()), w)?.reads ?? false, isFalse, reason: 'half of $w');
      }
    }
  });
}
