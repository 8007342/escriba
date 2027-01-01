import 'dart:math' as math;

import 'package:escriba/app/adapters.dart' show gradingStrokes;
import 'package:escriba/app/reading_margin.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/ink/model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/uji/print_words.dart';
import '../grading/real_ink.dart';
import '../grading/word_harness.dart';
import '../helpers.dart';

InkStroke _ink(Iterable<(double, double)> points, {InkPointerKind kind = InkPointerKind.pen}) {
  var t = 0;
  return InkStroke(kind, samples: [for (final (x, y) in points) InkSample(x: x, y: y, tMicros: t += 8000)]);
}

List<InkStroke> _inks(List<GradingStroke> ink, {double dx = 0, double dy = 0}) => [
  for (final s in ink) _ink([for (final p in s.points) (p.x + dx, p.y + dy)]),
];

LessonFrame _frame(GradingFrame f) => LessonFrame(left: f.box.left, top: f.box.top, width: f.box.width, height: f.box.height, baselineY: f.baselineY, unit: f.unit);

void main() {
  /// [word] by a real writer, its line on the line of [f], from [x] on.
  List<InkStroke> real(String word, GradingFrame f, {required double x, double dy = 0, double size = 1}) {
    final MapEntry(key: id, value: hand) = handsOf(heldOut()).entries.first;
    final w = printWord(word, id, hand, math.Random(3))!;
    final k = .536 / 5.2 * f.unit * size, left = Bounds.of(w.strokes.expand((l) => l))!.minX;
    return [for (final l in w.strokes) _ink([for (final p in l) (x + (p.x - left) * k, f.baselineY + dy + p.y * k)])];
  }

  testWidgets('a word over the edge of its box keeps all its strokes, and passes', (tester) async {
    await tester.runAsync(() async {
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      final b = WordBench(catalog, 'latn-es');
      Future<void> check(WordBench b, String word, List<InkStroke> ink, String where, {String? other}) async {
        final f = b.frameOf(word), read = readInk(ink, _frame(f));
        expect(read, hasLength(ink.length), reason: '$word $where');
        expect((await b.grade(gradingStrokes(read), word, word)).legible, isTrue, reason: '$word $where');
        if (other != null) expect((await b.grade(gradingStrokes(read), word, other)).legible, isFalse, reason: '$word $where, asked $other');
      }

      final f = b.frameOf('pingüino'), h = f.box.height;
      await check(b, 'pingüino', real('pingüino', f, x: f.box.left - .45 * h, size: .6), 'begun left', other: 'ingüino');
      await check(b, 'pingüino', real('pingüino', f, x: f.box.left + .2 * h, dy: .2 * h, size: .8), 'tails below');
      await check(b, 'árbol', real('árbol', b.frameOf('árbol'), x: b.frameOf('árbol').box.left + .2 * h, dy: -.45 * h, size: .8), 'accent above', other: 'arbol');
      for (final (track, word) in const [('arab', 'كتاب'), ('hebr', 'שלום')]) {
        final b = WordBench(catalog, track), f = b.frameOf(word), ink = await b.write(word, 1);
        final right = ink.expand((s) => s.points).map((p) => p.x).reduce(math.max);
        await check(b, word, _inks(ink, dx: f.box.right + .45 * h - right), 'begun right');
      }
    });
  });

  group('what is not the word', () {
    const frame = LessonFrame(left: 200, top: 100, width: 300, height: 140, baselineY: 205, unit: 112);
    final word = [
      for (var i = 0; i < 4; i++) _ink([(230.0 + 40 * i, 160), (245.0 + 40 * i, 205), (255.0 + 40 * i, 165)]),
    ];
    void out(String what, InkStroke s) => test(what, () => expect(readInk([...word, s], frame), word));

    out('the heel of the hand under the word', _ink([(430, 275), (445, 282), (450, 290)]));
    out('a finger beside the pen, however near', _ink([(195, 190), (180, 200), (170, 200)], kind: InkPointerKind.touch));
    out('a tap in the margin', _ink([(150, 190)]));
    out('a stroke over the undo arrow in the margin', _ink([(160, 180), (140, 180), (150, 172)]));
    out('a tap above, where the word to write stands', _ink([(300, 70)]));
    out('a line far off', _ink([(20, 180), (100, 180)]));

    test('a stroke near only to another that is not read stays out', () {
      final a = _ink([(430, 290), (440, 300)]), b = _ink([(445, 302), (455, 310)]);
      expect(readInk([...word, a, b], frame), word);
    });
  });
}
