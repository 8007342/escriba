// Several words in a box each or on several lines (`r4-page` D2): what goes
// where, and whose ink a stroke is.
import 'dart:math' as math;

import 'package:escriba/ink/model.dart';
import 'package:escriba/scribbles/cells.dart';
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/scribble_config.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

InkStroke line(double x, double y, double x2, double y2, [int t = 0]) => InkStroke(
  InkPointerKind.pen,
  samples: [for (var i = 0; i <= 8; i++) InkSample(x: x + (x2 - x) * i / 8, y: y + (y2 - y) * i / 8, tMicros: t + i)],
);

const frame = LessonFrame(left: 10, top: 10, width: 200, height: 100, baselineY: 75, unit: 60);

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });

  test('lines as even as can be, and no word broken', () {
    expect(linesOf('un huevo en', 2), ['un huevo', 'en']);
    expect(linesOf('La gallina canta por la mañana', 3), ['La gallina', 'canta por', 'la mañana']);
    expect(linesOf('leche', 1), ['leche']);
    expect(linesOf('a b', 5), ['a', 'b']);
    expect(linesOf('猫が好きです', 2).join(), '猫が好きです');
  });

  test('ink stays in its line; a dot over the edge goes to its letter', () {
    final first = [line(30, 50, 80, 75)];
    final letter = line(40, 24, 45, 75);
    // Put down a little above the edge, over the letter of the second line.
    final dot = line(42, 103, 43, 105);
    final sorted = sortLines([(strokes: [...first, dot], frame: frame), (strokes: [letter], frame: frame)]);
    expect(sorted[0].strokes, first);
    expect(sorted[1].strokes, hasLength(2));
    final d = sorted[1].strokes.first.samples.first;
    // In the coordinates of the second line: just above its top.
    expect((d.x, d.y), (42, 3));
    // A deep tail of the first line stays there.
    final tail = line(78, 70, 76, 118);
    final kept = sortLines([(strokes: [...first, tail], frame: frame), (strokes: [line(160, 40, 165, 75)], frame: frame)]);
    expect(kept[0].strokes, hasLength(2));
  });

  test('laid end to end in reading order', () {
    final lines = [(strokes: [line(30, 50, 80, 75)], frame: frame), (strokes: [line(30, 40, 90, 75, 99)], frame: frame)];
    final ltr = endToEnd(lines, rtl: false), rtl = endToEnd(lines, rtl: true);
    double left(InkStroke s) => s.samples.map((p) => p.x).reduce(math.min);
    expect(left(ltr.strokes[0]), lessThan(left(ltr.strokes[1])));
    expect(left(rtl.strokes[0]), greaterThan(left(rtl.strokes[1])));
    for (final l in [ltr, rtl]) {
      for (final s in l.strokes) {
        expect(s.samples.every((p) => p.x >= 0 && p.x <= l.frame.width), isTrue);
      }
    }
  });

  test('on every page: room for all words, in reading order, nothing in the way', () {
    final library = loadShippedLibrary();
    var apart = 0, stacked = 0;
    for (final lang in scribbleLangs) {
      final all = [for (final s in withSteps(loadShippedSentences(lang), const ['en'])) if (s.task != ScribbleTask.word && s.answer.contains(' ')) s];
      for (var i = 0; i < all.length; i += math.max(1, all.length ~/ 30)) {
        final s = all[i];
        for (final name in ['ipad', 'portrait', 'phone']) {
          for (final boxes in [true, false]) {
            final base = testPage(name);
            final page = ScribblePage(
              base.size,
              margin: base.margin,
              leastBox: base.leastBox,
              rail: base.rail,
              keepOut: base.keepOut,
              lines: ScribbleConfig.mostLines,
              apart: boxes,
              above: 15,
              foot: 44,
            );
            final spec = compose(s, library, page, i), why = '${s.id} $name ${boxes ? 'boxes' : 'lines'}';
            expect(compose(s, library, page, i).toJson().toString(), spec.toJson().toString());
            final foot = spec.foot!;
            expect((Offset.zero & page.size).inflate(0.5).contains(foot.bounds.topLeft), isTrue, reason: why);
            expect((Offset.zero & page.size).inflate(0.5).contains(foot.bounds.bottomRight), isTrue, reason: why);
            for (final r in [...spec.readings, foot, ?spec.buttons]) {
              for (final t in spec.texts) {
                // The line's own leading may touch, its letters may not.
                expect(r.hits(Turned(t.place.center, Size(t.place.size.width, t.size * 0.7), t.place.angle)), isFalse, reason: '$why ${t.text}');
              }
            }
            for (final (k, r) in spec.readings.indexed) {
              expect(r.hits(foot) || spec.readings.skip(k + 1).any(r.hits), isFalse, reason: why);
            }
            if (spec.cells.isEmpty) continue;
            spec.stacked ? stacked++ : apart++;
            expect(spec.cells.map((c) => c.text).join(' '), s.answer, reason: why);
            for (var k = 1; k < spec.cells.length; k++) {
              final a = spec.cells[k - 1].place, b = spec.cells[k].place;
              final below = b.center.dy - a.center.dy > a.size.height * 0.5;
              expect(below || (spec.texts.first.rtl ? b.center.dx < a.center.dx : b.center.dx > a.center.dx), isTrue, reason: '$why: reading order');
              if (spec.stacked) expect(below, isTrue);
            }
          }
        }
      }
    }
    expect(apart, greaterThan(100));
    expect(stacked, greaterThan(20));
  });
}
