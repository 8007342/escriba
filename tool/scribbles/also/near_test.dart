/// What the lists change for a word one letter off (`r4-open-answers` D5).
///
///     flutter test --no-pub tool/scribbles/also/near_test.dart --dart-define=TRACK=arab --dart-define=ALSO=ar \
///       --dart-define=OUT=build/near-ar.jsonl
///     lua tool/scribbles/also/near.lua build/near-*.jsonl
///
/// Every shipped gap with other words: the word asked for and one of the
/// others, each written rightly and with one letter changed into one it is
/// easily taken for, tidy and careless. All the ink is judged as each word
/// of the gap would be. One line for each piece of ink.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart';
import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../test/grading/real_ink.dart';
import '../../../test/grading/word_harness.dart';
import '../../../test/helpers.dart';
import '../../reading/ugly.dart';
import '../../uji/print_words.dart';

// A Korean letter is a part of its syllable. The groups are letters one
// stroke apart, or the same strokes turned.
const _first = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ', _middle = 'ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ', _last = '-ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ';
const _alike = ['ㄱㅋ', 'ㄴㄷ', 'ㄷㅌ', 'ㄷㄹ', 'ㅁㅂ', 'ㅁㅇ', 'ㅂㅍ', 'ㅅㅈ', 'ㅈㅊ', 'ㅇㅎ', 'ㄱㄴ', 'ㄱㄲ', 'ㅅㅆ', 'ㅏㅑ', 'ㅓㅕ', 'ㅗㅛ', 'ㅜㅠ', 'ㅏㅓ', 'ㅗㅜ', 'ㅐㅔ', 'ㅏㅐ', 'ㅓㅔ', 'ㅣㅏ', 'ㅣㅓ', 'ㅡㅗ', 'ㅡㅜ'];

/// [word] with one letter changed, and which into which.
(String, String, String)? _slip(String word, math.Random r, List<String> Function(String) alike) {
  final cs = [for (final c in word.runes) String.fromCharCode(c)], all = <(String, String, String)>[];
  for (final (at, c) in cs.indexed) {
    String put(String n) => ([...cs]..[at] = n).join();
    final k = c.runes.single - 0xAC00;
    if (k >= 0 && k < 11172) {
      final parts = [k ~/ 588, k % 588 ~/ 28, k % 28];
      for (final (p, set) in const [_first, _middle, _last].indexed) {
        for (final pair in _alike) {
          final from = pair.indexOf(set[parts[p]]);
          final to = from < 0 ? -1 : set.indexOf(pair[1 - from]);
          if (to < 0) continue;
          final q = [...parts]..[p] = to;
          all.add((put(String.fromCharCode(0xAC00 + (q[0] * 21 + q[1]) * 28 + q[2])), pair[from], pair[1 - from]));
        }
      }
    } else {
      for (final o in alike(c)) {
        all.add((put(o), c, o));
      }
    }
  }
  return all.isEmpty ? null : all[r.nextInt(all.length)];
}

void main() {
  const track = String.fromEnvironment('TRACK'), lang = String.fromEnvironment('ALSO'), out = String.fromEnvironment('OUT');
  const seeds = int.fromEnvironment('SEEDS', defaultValue: 2), every = int.fromEnvironment('EVERY', defaultValue: 1);
  testWidgets('a word one letter off a listed one', skip: track == '', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      // ignore: invalid_use_of_visible_for_testing_member
      AppServices.handFontsByThemselves = false;
      final catalog = await WordBench.loadCatalog(), s = await benchServices(catalog);
      final people = handsOf(heldOut()).entries.toList(), hands = people.skip(people.length ~/ 2).toList();
      final b = WordBench(catalog, track), info = b.info, latin = info.gradingKey == 'latn', rtl = track == 'arab' || track == 'hebr';
      final alike = LookalikeIndex(catalog), sink = File(out).openWrite();
      final gaps = (jsonDecode(File('assets/scribbles/$lang.also.json').readAsStringSync()) as Map)['also'] as List;

      Future<List<GradingStroke>?> write(String w, GradingFrame f, int i, double amount, math.Random r) async {
        if (!latin) return ugly(await b.write(w, i), f.unit, amount, r, rtl: rtl);
        final h = hands[i % hands.length], p = printWord(w, h.key, h.value, math.Random(i));
        if (p == null) return null;
        final box = Bounds.of(p.strokes.expand((l) => l))!, k = 0.536 / 5.2 * f.unit;
        var t = 0;
        return ugly([for (final l in p.strokes) GradingStroke([for (final q in l) GPoint(f.box.centerX + (q.x - box.centerX) * k, f.baselineY + q.y * k, tMicros: t += 8000)])], f.unit, amount, r);
      }

      for (final (g, row) in gaps.indexed) {
        if (g % every != 0) continue;
        final [String id, String asked, List words, List forms] = row as List;
        final others = [...words.cast<String>(), ...forms.cast<String>()];
        if (words.isEmpty || others.any((w) => w.contains(' ')) || asked.contains(' ') || asked.runes.length < 2) continue;
        for (var seed = 0; seed < seeds; seed++) {
          for (final amount in const [0.0, 1.0]) {
            final i = g * 7 + seed, r = math.Random(i * 31 + amount.round());
            final other = words[(g + seed) % words.length] as String;
            for (final (kind, of) in [('asked', asked), ('other', other)]) {
              final slip = _slip(of, r, (c) => alike.of(info.gradingKey, c));
              for (final (written, from, to) in [(of, '', ''), ?slip]) {
                if (written != of && (written == asked || others.contains(written))) continue;
                final f = b.frameOf(written), ink = await write(written, f, i, amount, r);
                if (ink == null) continue;
                final judged = <Object>[];
                for (final w in [asked, ...others]) {
                  final style = b.style.copyWith(fontSize: f.unit), hand = info.styles.first.id;
                  final a = await s.gradeWord(strokes: ink, frame: f, word: w, style: style, styleKey: hand, script: info.gradingKey, track: track);
                  final c = a.legible
                      ? a
                      : await s.readWord(a, look: Look(limit: const Duration(seconds: 1)), strokes: ink, frame: f, word: w, style: style, styleKey: hand, script: info.gradingKey, track: track);
                  double n(double x) => x.isFinite ? double.parse(x.toStringAsFixed(3)) : 0;
                  judged.add([w, a.legible, c.readable, n(a.scores.match), n(a.scores.iou), n(a.scores.coverage), n(a.scores.extraInk)]);
                }
                sink.writeln(jsonEncode([lang, id, kind, of, written, from, to, amount, judged]));
              }
            }
          }
        }
        if (g % 20 == 0) await sink.flush();
      }
      await sink.close();
    });
  }, timeout: const Timeout(Duration(minutes: 90)));
}
