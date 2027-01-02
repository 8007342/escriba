// Hangul read letter by letter (openspec change `r4-hangul`): one wrong letter
// does not hide in its syllable, and ugly but right writing is read.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart' show benchServices;
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/reading/ugly.dart';
import '../helpers.dart';
import 'hangul_hands.dart';
import 'word_harness.dart';

final _files = [
  for (final f in Directory('assets/refs/hangul_words').listSync())
    if (RegExp(r'[0-9a-f]{4}\.json$').hasMatch(f.path) && !f.path.endsWith('index.json')) f as File,
]..sort((a, b) => a.path.compareTo(b.path));

const _frame = GradingFrame(box: GRect.fromLTWH(0, 0, 125, 125), baselineY: 100.5, unit: 100);

List<List<P2>> _lines(List<GradingStroke> s) => [for (final l in s) [for (final p in l.points) P2(p.x, p.y)]];

List<List<P2>> _write(String c, int seed, double amount) =>
    _lines(ugly(hangulWord(c, _frame, seed, wild: amount == 0 ? 0.35 : 0.6), 100, amount, math.Random(seed * 31 + amount.round())));

void main() {
  test('a syllable and its letters', () {
    expect(hangulLetters('한'), ['ㅎ', 'ㅏ', 'ㄴ']);
    expect(hangulLetters('가'), ['ㄱ', 'ㅏ', '']);
    expect(hangulLetters('값'), ['ㄱ', 'ㅏ', 'ㅄ']);
    expect(hangulLetters('ㅊ'), ['ㅊ']);
    expect(hangulLetters('a'), isNull);
    expect(hangulLetters('漢'), isNull);
    for (final c in ['가', '한', '값', '힣', 'ㅊ']) {
      expect(hangulOf(hangulLetters(c)!), c);
    }
    // 18 other first letters, 20 middle ones, and 27 others at the foot.
    expect(HangulReader.rivalsOf('한'), hasLength(65));
    expect(HangulReader.rivalsOf('한'), containsAll(['간', '힌', '하', '함']));
  });

  test('every guide, followed exactly, is its own syllable', () {
    final taken = <String>[], poor = <String>[];
    for (final f in _files) {
      final j = jsonDecode(f.readAsStringSync()) as Map, glyph = j['glyph'] as String;
      final r = HangulReader.read([
        for (final s in j['strokes'] as List) [for (final p in s['median'] as List) P2((p[0] as num).toDouble(), (p[1] as num).toDouble())],
      ], glyph)!;
      if (r.taken) taken.add('$glyph as ${r.rival}');
      if (!r.reads) poor.add(glyph);
    }
    expect(_files.length, greaterThan(800));
    expect(taken, isEmpty);
    expect(poor.length, lessThan(5), reason: '$poor');
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('hands of their own: right ones are read, one wrong letter is not', () {
    final r = math.Random(3), glyphs = [for (final f in _files) String.fromCharCode(int.parse(f.uri.pathSegments.last.split('.').first, radix: 16))];
    for (final (amount, right, wrong) in const [(0.0, 0.95, 0.05), (1.0, 0.82, 0.16)]) {
      var n = 0, read = 0, slips = 0, let = 0;
      for (var i = 0; i < 160; i++) {
        final c = glyphs[r.nextInt(glyphs.length)], others = hangulSlips(c);
        n++;
        if (HangulReader.read(_write(c, i, amount), c)!.reads) read++;
        if (others.isEmpty) continue;
        slips++;
        if (HangulReader.read(_write(others[r.nextInt(others.length)].$1, i, amount), c)!.reads) let++;
      }
      // ignore: avoid_print
      print('amount $amount: right read $read/$n, one letter off read $let/$slips');
      expect(read / n, greaterThanOrEqualTo(right));
      expect(let / slips, lessThanOrEqualTo(wrong));
    }
  }, timeout: const Timeout(Duration(minutes: 6)));

  test('another syllable, a scrawl or half of one is not read', () {
    for (final (asked, written) in const [('한', '글'), ('밥', '물'), ('나', '도'), ('책', '집')]) {
      for (var seed = 0; seed < 3; seed++) {
        expect(HangulReader.read(_write(written, seed, 0), asked)!.reads, isFalse, reason: '$written for $asked');
        expect(HangulReader.read(_lines(scrawl(hangulWord(asked, _frame, seed), math.Random(seed))), asked)!.reads, isFalse);
      }
      final ink = _write(asked, 1, 0);
      expect(HangulReader.read(ink.take(ink.length ~/ 2).toList(), asked)!.reads, isFalse, reason: 'half of $asked');
    }
    expect(HangulReader.read(const [], '한'), isNull);
    expect(HangulReader.read([[const P2(1, 1)]], '한'), isNull);
  });

  testWidgets('a word with a stroke too many or too few is refused, on its card and in Scribbles', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog), b = WordBench(catalog, 'hang'), id = b.info.styles.first.id;
      Future<Assessment> judge(String asked, String written, int seed) async {
        final f = b.frameOf(asked), ink = hangulWord(written, f, seed, wild: .3), style = b.style.copyWith(fontSize: f.unit);
        final a = await s.gradeWord(strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: 'hang', track: 'hang');
        return a.legible ? a : s.readWord(a, look: Look(limit: const Duration(seconds: 30)), strokes: ink, frame: f, word: asked, style: style, styleKey: id, script: 'hang', track: 'hang');
      }

      // ㅣ and ㅓ, ㅁ and ㅂ, ㅅ and ㅈ, ㄴ and ㄷ, ㅗ and ㅡ, ㅇ and ㅁ, ㅜ and ㅡ.
      final wrong = <String>[], lost = <String>[];
      for (final (asked, written) in const [('모기', '모거'), ('머리', '머러'), ('이미', '어미'), ('나무', '나부'), ('바다', '마다'), ('사과', '자과'), ('나라', '다라'), ('고기', '그기'), ('아이', '마이'), ('구두', '구드')]) {
        for (var seed = 0; seed < 3; seed++) {
          final right = await judge(asked, asked, seed), slip = await judge(asked, written, seed);
          if (!right.legible && !right.readable) lost.add(asked);
          if (slip.legible || slip.readable) wrong.add('$written for $asked');
        }
      }
      expect(wrong.length, lessThanOrEqualTo(1), reason: '$wrong');
      expect(lost.length, lessThanOrEqualTo(1), reason: '$lost');
    });
  }, timeout: const Timeout(Duration(minutes: 6)));
}
