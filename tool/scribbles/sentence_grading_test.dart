// How reliably the word grader judges a whole sentence written on one line,
// and how large the letters are in the box (`r2-scribbles` D3a):
//   flutter test --no-pub tool/scribbles/sentence_grading_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:escriba/grading/word_letters.dart' show withoutMarks;
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import '../uji/uji.dart' show UjiSample;

GradingStroke moved(GradingStroke s, double dx) => GradingStroke([for (final p in s.points) GPoint(p.x + dx, p.y, tMicros: p.tMicros)]);

Bounds boxOf(Iterable<GradingStroke> ink) => Bounds.of([for (final s in ink) for (final p in s.points) P2(p.x, p.y)])!;

/// Pieces of ink side by side, [gap] apart, centred in [f].
List<GradingStroke> line(List<List<GradingStroke>> parts, double Function(int i) gap, GradingFrame f, {required bool rtl}) {
  final out = <GradingStroke>[];
  var x = 0.0;
  for (final (i, p) in parts.indexed) {
    if (p.isEmpty) continue;
    final b = boxOf(p);
    final at = rtl ? x - b.maxX : x - b.minX;
    out.addAll([for (final s in p) moved(s, at)]);
    x += (rtl ? -1 : 1) * (b.width + gap(i));
  }
  final dx = f.box.centerX - boxOf(out).centerX;
  return [for (final s in out) moved(s, dx)];
}

void main() {
  const tracks = {'en': 'latn-en', 'es': 'latn-es', 'fr': 'latn-fr', 'ar': 'arab', 'he': 'hebr', 'ja': 'jpan', 'ko': 'hang'};
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });
  final marks = RegExp(r'''[.,!?¡¿;:。、！？「」«»"“”()…؟،]''');

  for (final MapEntry(key: lang, value: track) in tracks.entries) {
    testWidgets('$lang sentences', (tester) async {
      await tester.runAsync(() async {
        final b = WordBench(await WordBench.loadCatalog(), track);
        final rows = (jsonDecode(File('assets/scribbles/$lang.json').readAsStringSync()) as Map)['sentences'] as List;
        final all = {
          for (final r in rows)
            if ((r as List)[14] != null) ((r[14] as List)[0] as String).replaceAll(marks, '').replaceAll('’', '').replaceAll("'", '').trim(),
        }.toList()..sort((a, b) => a.length != b.length ? a.length - b.length : a.compareTo(b));
        final real = <String, Map<String, UjiSample>>{};
        if (track.startsWith('latn')) {
          for (final s in heldOut()) {
            (real['${s.writer}/${s.session}'] ??= {})[s.char] = s;
          }
        }
        for (final (least, most) in lang == 'ja' || lang == 'ko' ? const [(4, 6), (7, 9), (10, 14)] : const [(6, 10), (11, 15), (16, 20), (21, 28)]) {
          final some = [for (final t in all) if (t.length >= least && t.length <= most && t.contains(' ')) t];
          if (some.isEmpty) continue;
          final step = math.max(1, some.length ~/ 12);
          var n = 0, ok = 0, rn = 0, rok = 0, eye = 0;
          final wrong = {'letter': [0, 0], 'word': [0, 0], 'missing': [0, 0], 'swapped': [0, 0]};
          final watch = Stopwatch();
          var calls = 0;
          Future<Assessment> judge(List<GradingStroke> ink, String written, String asked) async {
            watch.start();
            final a = await b.grade(ink, written, asked);
            watch.stop();
            calls++;
            return a;
          }

          for (var i = 0; i < some.length; i += step) {
            final t = some[i], f = b.frameOf(t), words = t.split(' '), rtl = lang == 'ar' || lang == 'he';
            for (var seed = 0; seed < 2; seed++) {
              final r = math.Random(i * 77 + seed);
              Future<List<GradingStroke>> hand(String w) async {
                final wf = b.frameOf(w);
                final ink = lang == 'ar' || lang == 'ja' || lang == 'ko' || w.length == 1 ? await b.write(w, seed * 100 + i) : await b.writeApart(w, seed * 100 + i);
                final k = f.unit / wf.unit;
                return [for (final s in ink) GradingStroke([for (final p in s.points) GPoint(p.x * k, f.baselineY + (p.y - wf.baselineY) * k, tMicros: p.tMicros)])];
              }

              final ink = line([for (final w in words) await hand(w)], (_) => f.unit * (lang == 'ja' ? 0.12 : 0.35 + 0.3 * r.nextDouble()), f, rtl: rtl);
              final a = await judge(ink, t, t);
              n++;
              if (a.legible) ok++;
              if (a.byEye) eye++;
              if (seed > 0) continue;
              final chars = t.split('');
              var at = r.nextInt(chars.length);
              while (chars[at] == ' ') {
                at = r.nextInt(chars.length);
              }
              final other = some[(i + 1) % some.length].split(' ');
              final long = words.indexed.reduce((a, b) => b.$2.length > a.$2.length ? b : a).$1;
              final asked = {
                'letter': ([...chars]..[at] = b.letters[r.nextInt(b.letters.length)]).join(),
                'word': ([...words]..[long] = other.reduce((a, b) => b.length > a.length ? b : a)).join(' '),
                'missing': ([...words]..insert(r.nextInt(words.length + 1), other.first)).join(' '),
                'swapped': [words[1], words[0], ...words.skip(2)].join(' '),
              };
              for (final e in asked.entries) {
                if (withoutMarks(e.value) == withoutMarks(t)) continue;
                wrong[e.key]![1]++;
                if ((await judge(ink, t, e.value)).legible) wrong[e.key]![0]++;
              }
            }
            // Letters of real writers, put side by side.
            for (final w in real.values.skip(i % 7).take(3)) {
              // The donors wrote small letters only.
              final small = t.toLowerCase();
              if (!small.split('').every((c) => c == ' ' || w.containsKey(c))) continue;
              final parts = <List<GradingStroke>>[], gaps = <double>[];
              for (final c in small.split('')) {
                if (c == ' ') {
                  gaps.last = 0.5;
                } else {
                  parts.add(inFrame(w[c]!, f));
                  gaps.add(0.1);
                }
              }
              rn++;
              if ((await judge(line(parts, (k) => gaps[k] * f.unit, f, rtl: false), small, small)).legible) rok++;
            }
          }
          String share(List<int> l) => '${l[0]}/${l[1]}';
          // ignore: avoid_print
          print('SENT $lang $least-$most chars (${some.length} there): right $ok/$n, by eye $eye${rn > 0 ? ', real letters $rok/$rn' : ''}; '
              'accepted wrong: ${wrong.entries.map((e) => '${e.key} ${share(e.value)}').join(', ')}; ${(watch.elapsedMilliseconds / calls).round()} ms each');
        }
      });
    }, timeout: const Timeout(Duration(minutes: 12)));
  }
}
