import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/uji/print_words.dart';
import '../../tool/uji/uji.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'real_ink.dart';
import 'word_harness.dart';

/// Print words of writers whose letters are neither templates nor used to
/// choose a limit, in languages and words that were not used for it either
/// (openspec `r2-latin-words` D3), through the grader of the app. The words
/// are put together from their letters: nobody wrote them as words.
///
/// `--dart-define=EACH=12` writes more words, for the table of the design.
const _each = int.fromEnvironment('EACH', defaultValue: 3);

/// Long words, which the app's lists have few of.
const _long = {
  'latn-en': ['afternoon', 'vegetable', 'newspaper', 'blackboard', 'motorcycle', 'grandfather', 'hospital', 'question', 'exercise', 'dictionary', 'photograph', 'gymnastics'],
  'latn-es': ['aeropuerto', 'biblioteca', 'periódico', 'zanahoria', 'chocolate', 'mariposa', 'montaña', 'elefante', 'calabacín', 'matemática', 'autobús', 'teléfono'],
  'latn-fr': ['bouteille', 'grenouille', 'chaussure', 'téléphone', 'printemps', 'montagne', 'écureuil', 'champignon', 'parapluie', 'couverture', 'éléphant', 'fenêtre'],
};

/// The words the limits were chosen on.
const _seen = {'calendar', 'elephant', 'mountain', 'umbrella', 'breakfast', 'chocolate', 'telephone', 'butterfly', 'strawberry', 'basketball', 'helicopter', 'watermelon'};

typedef _Seen = ({int length, String track, Slip slip, int touching, Assessment a});

String _table(List<_Seen> rows) {
  final out = StringBuffer('letters     n | right unsure refused | alike random dropped doubled accent another accepted\n');
  void line(String name, List<_Seen> of) {
    String pct(Slip s, bool Function(Assessment) f) {
      final some = [for (final r in of) if (r.slip == s) r];
      return some.isEmpty ? '    -' : (100 * some.where((r) => f(r.a)).length / some.length).toStringAsFixed(1).padLeft(5);
    }

    out.writeln('${name.padRight(8)}${of.where((r) => r.slip == Slip.right).length.toString().padLeft(5)} | '
        '${pct(Slip.right, (a) => a.legible)} ${pct(Slip.right, (a) => a.byEye)}  ${pct(Slip.right, (a) => !a.legible && !a.byEye)}  | '
        '${[for (final s in Slip.values.skip(1)) pct(s, (a) => a.legible)].join('  ')}');
  }

  for (var n = 2; n <= 10; n++) {
    line('$n', [for (final r in rows) if (r.length == n) r]);
  }
  line('all', rows);
  line('lifted', [for (final r in rows) if (r.touching == 0) r]);
  line('touching', [for (final r in rows) if (r.touching > 0) r]);
  for (final t in _long.keys) {
    line(t, [for (final r in rows) if (r.track == t) r]);
  }
  return out.toString();
}

double _share(List<_Seen> rows, Slip s, bool Function(Assessment) f) {
  final some = [for (final r in rows) if (r.slip == s) r];
  return some.where((r) => f(r.a)).length / some.length;
}

/// The letters and more of the writers held out.
List<UjiSample> _held() => [
  ...heldOut(),
  for (final j in jsonDecode(File('test/grading/data/uji/held_out_more.json').readAsStringSync()) as List)
    UjiSample(j['char'] as String, j['writer'] as String, j['session'] as int)
      ..strokes.addAll([
        for (final l in j['strokes'] as List)
          [for (var i = 0; i + 1 < (l as List).length; i += 2) P2((l[i] as int) / 100, (l[i + 1] as int) / 100)],
      ]),
];

/// [w] on the line of [frame], an x as tall as Noto Sans's.
List<GradingStroke> _inFrame(PrintWord w, GradingFrame frame) {
  final k = 0.536 / 5.2 * frame.unit, b = Bounds.of(w.strokes.expand((s) => s))!;
  var t = 0;
  return [
    for (final l in w.strokes)
      GradingStroke([
        for (final p in l) GPoint(frame.box.centerX + (p.x - b.centerX) * k, frame.baselineY + p.y * k, tMicros: t += 8000),
      ]),
  ];
}

void main() {
  setUpAll(loadUiFonts);

  testWidgets('print words of people never seen, in English, Spanish and French', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final hands = handsOf(_held());
      final rows = <_Seen>[];
      final times = <int>[];
      for (final MapEntry(key: track, value: long) in _long.entries) {
        final b = WordBench(catalog, track);
        final words = [
          for (final (i, w) in b.words.indexed)
            if (!_seen.contains(w) && (track != 'latn-en' || i.isOdd)) w,
          ...long.where((w) => !_seen.contains(w)),
        ];
        final by = <int, List<String>>{};
        for (final w in words) {
          if (w.length <= 10) (by[w.length] ??= []).add(w);
        }
        final lengths = by.keys.toList()..sort();
        for (final (h, MapEntry(key: writer, value: hand)) in hands.entries.indexed) {
          final r = math.Random(77 + h);
          for (var n = 0, tries = 0; n < _each && tries < 20 * _each; tries++) {
            final some = by[lengths[r.nextInt(lengths.length)]]!, word = some[r.nextInt(some.length)];
            final ink = printWord(word, writer, hand, r);
            if (ink == null) continue;
            n++;
            Future<void> ask(PrintWord ink, String asked, Slip slip) async {
              final strokes = _inFrame(ink, b.frameOf(ink.word));
              final clock = Stopwatch()..start();
              final a = await b.grade(strokes, ink.word, asked);
              times.add(clock.elapsedMicroseconds);
              rows.add((length: word.length, track: track, slip: slip, touching: ink.touching, a: a));
            }

            for (final MapEntry(key: slip, value: asked) in askedFor(word, words, b.letters, r).entries) {
              // One of two letters left out is a slip of its own.
              if (slip != Slip.doubled) await ask(ink, asked, slip);
            }
            final twice = printWord(doubled(word, r), writer, hand, r);
            if (twice != null) await ask(twice, word, Slip.doubled);
          }
        }
      }
      times.sort();
      // ignore: avoid_print
      print('${_table(rows)}ms a word with the outline: median ${(times[times.length ~/ 2] / 1000).toStringAsFixed(0)}, 95% ${(times[times.length * 95 ~/ 100] / 1000).toStringAsFixed(0)}');
      expect(_share(rows, Slip.right, (a) => a.legible), greaterThanOrEqualTo(0.85));
      expect(_share(rows, Slip.right, (a) => !a.legible && !a.byEye), lessThanOrEqualTo(0.07));
      expect(_share(rows, Slip.alike, (a) => a.legible), lessThanOrEqualTo(0.06));
      for (final s in [Slip.random, Slip.dropped, Slip.another]) {
        expect(_share(rows, s, (a) => a.legible), lessThanOrEqualTo(0.03), reason: s.name);
      }
      expect(_share(rows, Slip.doubled, (a) => a.legible), lessThanOrEqualTo(0.06));
    });
  }, timeout: const Timeout(Duration(minutes: 30)));
}
