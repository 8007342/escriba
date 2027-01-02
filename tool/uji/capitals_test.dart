// What the word grader says of big and small letters (`r4-capitals`): words of
// the 20 writers held out, and of simulated hands, each written small, with a
// big first letter and all big, and asked in each case:
//   flutter test --no-pub tool/uji/capitals_test.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/real_ink.dart';
import '../../test/grading/word_harness.dart';
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import 'print_words.dart';
import 'uji.dart';

const _each = int.fromEnvironment('EACH', defaultValue: 4);

/// As they are spelt: the first ones with a capital.
const words = {
  'latn-en': ['Hungary', 'Italy', 'Spain', 'Rome', 'Earth', 'Mars', 'Monday', 'Friday', 'English', 'Greece', 'Brazil', 'Peru', 'Korea', 'Dad', 'Nine', //
    'uncle', 'bread', 'window', 'house', 'egg', 'green', 'milk', 'ten', 'friend', 'birthday', 'north', 'rabbit', 'apple', 'queen', 'jam'],
  'latn-es': ['Japón', 'Madrid', 'Tierra', 'Luz', 'Abril', 'Ácido', 'lunes', 'inglés', 'gato', 'niño', 'hermano', 'queso'],
  'latn-fr': ['Noël', 'Terre', 'Décembre', 'Asie', 'École', 'lundi', 'français', 'maison', 'forêt', 'garçon'],
};
const others = {
  'cyrl': ['Земля', 'Марс', 'Россия', 'Анна', 'Берлин', 'дядя', 'хлеб', 'окно', 'рыба', 'ёлка'],
  'grek': ['Άρης', 'Γη', 'Ελλάδα', 'Αθήνα', 'γάτα', 'ψωμί', 'νερό', 'μητέρα'],
};

enum Case { small, first, all }

String inCase(String w, Case c) => switch (c) {
  Case.small => w.toLowerCase(),
  Case.first => w[0].toUpperCase() + w.substring(1).toLowerCase(),
  Case.all => w.toUpperCase(),
};

/// The writers held out, with É À Ñ and the like made of their own ink.
Map<String, Hand> bigHands() {
  final hands = handsOf([
    ...heldOut(),
    for (final j in jsonDecode(File('test/grading/data/uji/held_out_more.json').readAsStringSync()) as List)
      UjiSample(j['char'] as String, j['writer'] as String, j['session'] as int)
        ..strokes.addAll([
          for (final l in j['strokes'] as List)
            [for (var i = 0; i + 1 < (l as List).length; i += 2) P2((l[i] as int) / 100, (l[i + 1] as int) / 100)],
        ]),
  ]);
  for (final h in hands.values) {
    for (final small in 'áéíóúñàâèêëôûç'.split('')) {
      final m = splitMark(h[small]?.firstOrNull ?? const [], below: small == 'ç'), base = markedLetter(small)?.base.toUpperCase(), big = h[base]?.firstOrNull;
      if (m == null || big == null) continue;
      final b = Bounds.of(big.expand((s) => s))!, a = Bounds.of(m.mark.expand((s) => s))!;
      final dy = small == 'ç' ? b.maxY - a.minY - 0.2 : b.minY - a.maxY - 0.6;
      h[small.toUpperCase()] = [
        [...big, for (final l in m.mark) [for (final p in l) P2(p.x + b.centerX - a.centerX, p.y + dy)]],
      ];
    }
  }
  return hands;
}

List<GradingStroke> inWordFrame(PrintWord w, GradingFrame frame) {
  final k = 0.536 / 5.2 * frame.unit, b = Bounds.of(w.strokes.expand((s) => s))!;
  var t = 0;
  return [
    for (final l in w.strokes)
      GradingStroke([for (final p in l) GPoint(frame.box.centerX + (p.x - b.centerX) * k, frame.baselineY + p.y * k, tMicros: t += 8000)]),
  ];
}

/// Words with a letter said to be in the wrong case that was not.
final blamed = <String>[];

class Tally {
  int n = 0, right = 0, eye = 0, reads = 0;
  final Map<String, int> notes = {};

  /// [truly]: where the case really is another one.
  void add(Assessment a, [List<int> truly = const [], String? written]) {
    n++;
    if (a.readable) reads++;
    if (a.legible && a.otherCase.any((i) => !truly.contains(i))) {
      notes['FALSE'] = (notes['FALSE'] ?? 0) + 1;
      if (written != null) blamed.add('$written: ${[for (final i in a.otherCase) if (!truly.contains(i)) written[i]].join(' ')}');
    }
    if (a.legible && truly.any((i) => !a.otherCase.contains(i))) notes['not all said'] = (notes['not all said'] ?? 0) + 1;
    if (a.legible) right++;
    if (a.byEye) eye++;
    final note = a.legible ? _case(a) : a.byEye ? null : 'refused: ${a.feedbackKeys.firstOrNull?.replaceFirst('grading.', '')}${a.confusedWith == null ? '' : ' (another letter)'}';
    if (note != null) notes[note] = (notes[note] ?? 0) + 1;
  }

  static String? _case(Assessment a) => a.otherCase.isEmpty ? null : 'case said';

  @override
  String toString() {
    String pct(int k) => (100 * k / math.max(1, n)).toStringAsFixed(1).padLeft(5);
    final l = notes.entries.toList()..sort((a, b) => b.value - a.value);
    return '${'$n'.padLeft(5)} | pass ${pct(right)} compare ${pct(eye)} refused ${pct(n - right - eye)} readable ${pct(reads)} | ${[for (final e in l.take(5)) '${e.key} ${pct(e.value).trim()}'].join(', ')}';
  }
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });

  testWidgets('big and small letters, Latin words of people never seen', (tester) async {
    await tester.runAsync(() async {
      final catalog = await WordBench.loadCatalog(), hands = bigHands();
      final table = <String, Tally>{}, asRead = <String, Tally>{}, half = [<String, Tally>{}, <String, Tally>{}], letters = <String, Tally>{};
      for (final MapEntry(key: track, value: some) in words.entries) {
        final b = WordBench(catalog, track);
        for (final (h, MapEntry(key: writer, value: hand)) in hands.entries.indexed) {
          final r = math.Random(41 + h);
          for (final w in ([...some]..shuffle(r)).take(_each)) {
            for (final c in Case.values) {
              final written = inCase(w, c), ink = printWord(written, writer, hand, r);
              if (ink == null) continue;
              for (final asked in {w, if (w == w.toLowerCase()) inCase(w, Case.first) else w.toLowerCase()}) {
                final strokes = inWordFrame(ink, b.frameOf(written));
                final truly = otherCases(asked, written);
                final a = await b.grade(strokes, written, asked);
                final key = '${asked == asked.toLowerCase() ? 'uncle' : 'Uncle'} asked, ${inCase('uncle', c)} written';
                (table[key] ??= Tally()).add(a, truly, written);
                (half[h.isEven ? 0 : 1][key] ??= Tally()).add(a, truly);
                if (!a.legible) (asRead[key] ??= Tally()).add(await b.grader.read(a, strokes: strokes, frame: b.frameOf(written), word: asked, style: b.style, script: 'latn', track: track));
                if (c != Case.all) (letters['$key: ${written[0]}'] ??= Tally()).add(a, truly);
              }
            }
          }
        }
      }
      // ignore: avoid_print
      print([
        'Latin, held-out writers',
        for (final k in table.keys.toList()..sort()) '${k.padRight(30)}${table[k]}',
        for (final k in asRead.keys.toList()..sort()) 'second look: ${k.padRight(30)}${asRead[k]}',
        for (final (i, t) in half.indexed) for (final k in t.keys.toList()..sort()) 'writers ${i + 1}: ${k.padRight(30)}${t[k]}',
        for (final k in letters.keys.toList()..sort()) '  ${k.padRight(34)}${letters[k]}',
        'blamed wrongly: ${([...blamed]..sort()).join(', ')}',
      ].join('\n'));
      blamed.clear();
    });
  }, timeout: const Timeout(Duration(minutes: 30)));

  for (final MapEntry(key: track, value: some) in {...others, 'latn-en': [...words['latn-en']!.take(6), ...words['latn-en']!.skip(15).take(6)]}.entries) {
    testWidgets('big and small letters, simulated hands: $track', (tester) async {
      await tester.runAsync(() async {
        final b = WordBench(await WordBench.loadCatalog(), track);
        final table = <String, Tally>{};
        for (final w in some) {
          for (final c in Case.values) {
            final written = inCase(w, c);
            for (var seed = 0; seed < 3; seed++) {
              for (final (way, ink) in [('apart', await b.writeApart(written, seed)), ('joined', joinUp(await b.write(written, seed), 0.05 * b.frameOf(written).unit))]) {
                for (final asked in {w, if (w == w.toLowerCase()) inCase(w, Case.first) else w.toLowerCase()}) {
                  final key = '$way, ${asked == asked.toLowerCase() ? 'uncle' : 'Uncle'} asked, ${inCase('uncle', c)} written';
                  (table[key] ??= Tally()).add(await b.grade(ink, written, asked), otherCases(asked, written), written);
                }
              }
            }
          }
        }
        // ignore: avoid_print
        print(['$track, simulated hands', for (final k in table.keys.toList()..sort()) '${k.padRight(40)}${table[k]}', 'blamed wrongly: ${([...blamed]..sort()).join(', ')}'].join('\n'));
        blamed.clear();
      });
    }, timeout: const Timeout(Duration(minutes: 30)));
  }
}
