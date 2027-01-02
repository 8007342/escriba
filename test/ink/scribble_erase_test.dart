// Rubbing out by scribbling (r2-card D5): writing is not taken for it, and a
// scribble is. The rates are printed.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/grading/grading.dart';
import 'package:escriba/ink/ink_controller.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/ink/scribble_erase.dart';
import 'package:flutter_test/flutter_test.dart';

import '../grading/real_ink.dart';
import '../grading/variant_harness.dart';
import '../grading/word_harness.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scratch_hands.dart';

/// [p] written at [speed] letter heights a second, a sample every 8 ms.
InkStroke strokeOf(Line p, double unit, {double speed = 6}) {
  final out = <InkSample>[];
  final step = speed * unit * 0.008;
  var t = 0;
  void add(double x, double y) => out.add(InkSample(x: x, y: y, tMicros: t += 8000));
  add(p.first.$1, p.first.$2);
  for (var i = 1; i < p.length; i++) {
    final (ax, ay) = p[i - 1];
    final (bx, by) = p[i];
    final d = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
    final n = math.max(1, (d / step).round());
    for (var k = 1; k <= n; k++) {
      add(ax + (bx - ax) * k / n, ay + (by - ay) * k / n);
    }
  }
  return InkStroke(InkPointerKind.pen, samples: out);
}

/// Real or simulated strokes. Their times are made up, so speed never counts
/// against a scribble here; each follows the one before quickly, so that they
/// could be one scratch in several strokes.
List<InkStroke> inkOf(List<GradingStroke> strokes) => quickly([
  for (final s in strokes) [for (final p in s.points) (p.x, p.y)],
]);

List<InkStroke> quickly(List<List<(double, double)>> strokes) {
  var t = 0;
  return [
    for (final s in strokes)
      () {
        t += 150000;
        return InkStroke(InkPointerKind.pen, samples: [for (final (x, y) in s) InkSample(x: x, y: y, tMicros: t += 8000)]);
      }(),
  ];
}

InkStroke joined(List<InkStroke> s) => InkStroke(InkPointerKind.pen, samples: [for (final k in s) ...k.samples]);

/// A zigzag of [legs] about the origin, along [angle].
Line zigzag(math.Random r, {required int legs, required double length, required double width, required double angle, double noise = 0}) {
  final c = math.cos(angle), s = math.sin(angle);
  double u() => (r.nextDouble() * 2 - 1) * noise;
  return [
    for (var i = 0; i <= legs; i++)
      () {
        final x = (i.isEven ? -length : length) / 2 * (1 + u()), y = width * (i / legs - 0.5) + width / legs * u();
        return (x * c - y * s, x * s + y * c);
      }(),
  ];
}

class Rate {
  int tried = 0, fired = 0;
  final Set<String> names = {};
  void add(bool f, String name) {
    tried++;
    if (f) {
      fired++;
      names.add(name);
    }
  }

  double get share => tried == 0 ? 0 : fired / tried;
  @override
  String toString() => '$fired of $tried (${(100 * share).toStringAsFixed(3)}%) ${names.take(12).join(' ')}';
}

void main() {
  const careful = ScribbleErase(config: ScribbleEraseConfig(minSpeed: 0));
  const real = ScribbleErase();

  /// Strokes judged as they are written; written once more over old ink, with
  /// the pen lifted or going back over its line to the next stroke, and so
  /// that one stroke follows the other over it; and all strokes in one line,
  /// over old ink, which nobody writes like that.
  final asWritten = Rate(), over = Rate(), following = Rate(), connected = Rate(), inOne = Rate();
  void judge(String name, List<InkStroke> ink, List<InkStroke> old, double unit, {bool lifts = true}) {
    for (final (k, s) in ink.indexed) {
      if (k > 0) asWritten.add(careful.rubbedOut(s, ink.sublist(0, k), unit).isNotEmpty, name);
      (lifts ? over : connected).add(careful.rubbedOut(s, old, unit).isNotEmpty, name);
      if (k > 0) following.add(careful.judge(s, [...old, ...ink.sublist(0, k)], unit)?.parts.isNotEmpty ?? false, name);
    }
    inOne.add(careful.rubbedOut(joined(ink), old, unit).isNotEmpty, name);
  }

  void report(String what) {
    // ignore: avoid_print
    print('$what\n  as written: $asWritten\n  over older ink: $over\n  taken together with the strokes before: $following\n  connected, over older ink: $connected\n  in one line over older ink: $inOne');
  }

  setUp(() {
    for (final r in [asWritten, over, following, connected, inOne]) {
      r
        ..tried = r.fired = 0
        ..names.clear();
    }
  });

  test('letters by real writers', () {
    final frame = harnessFrame();
    final last = <String, List<InkStroke>>{};
    for (final s in heldOut()) {
      final ink = inkOf(inFrame(s, frame));
      judge(s.char, ink, last[s.char] ?? ink, frame.unit);
      last[s.char] = ink;
    }
    final hebrew = jsonDecode(File('test/grading/data/hebrew_ios_ink.json').readAsStringSync()) as Map<String, dynamic>;
    for (final MapEntry(:key, :value) in hebrew.entries) {
      final ink = quickly([
        for (final s in value as List) [for (final p in s as List) ((p as List)[0] as double, p[1] as double)],
      ]);
      final ys = [for (final s in ink) for (final p in s.samples) p.y];
      judge(key, ink, ink, (ys.reduce(math.max) - ys.reduce(math.min)) / 0.6);
    }
    report('real letters');
    expect(asWritten.fired, 0);
    expect(following.fired, 0);
    expect(over.share, lessThan(0.001));
    expect(inOne.share, lessThan(0.005));
  });

  test('every letter the app has strokes for', () {
    final frame = harnessFrame();
    for (final set in Directory('assets/refs').listSync().whereType<Directory>()) {
      for (final f in set.listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
        final json = jsonDecode(f.readAsStringSync());
        if (json is! Map<String, dynamic> || json['strokes'] is! List) continue;
        final ref = RefGlyph.fromJson(json);
        if (ref.strokes.isEmpty) continue;
        List<InkStroke> by(int seed) => inkOf(strokesFromRef(ref, emFrame(frame), Variant('hand', natural(seed))));
        judge(ref.glyph, by(1), by(2), frame.unit);
      }
    }
    report('letters of all scripts');
    expect(over.tried, greaterThan(3000));
    expect(asWritten.fired, 0);
    expect(following.fired, 0);
    expect(over.share, lessThan(0.001));
  });

  testWidgets('words of all scripts', (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      final catalog = await WordBench.loadCatalog();
      for (final track in catalog.tracks) {
        final bench = WordBench(catalog, track.id);
        final words = bench.words;
        for (var i = 0; i < words.length; i += math.max(1, words.length ~/ 25)) {
          final w = words[i], unit = bench.frameOf(w).unit;
          final a = await bench.write(w, 1), b = await bench.write(w, 2);
          judge(w, inkOf(a), inkOf(b), unit);
          // The pen stays down from letter to letter.
          judge(w, inkOf(joinUp(a, unit * 0.12)), inkOf(b), unit, lifts: false);
        }
      }
    });
    report('words of all scripts');
    expect(over.tried, greaterThan(3000));
    expect(asWritten.fired, 0);
    expect(following.fired, 0);
    expect(over.share, lessThan(0.0005));
    expect(connected.share, lessThan(0.0096));
  });

  test('letters made of zigzags, over older ink', () {
    final r = math.Random(5);
    const u = 100.0;
    // Each corner as (across, up) in letter heights.
    const shapes = <String, List<(double, double)>>{
      'w': [(0, .5), (.15, 0), (.3, .5), (.45, 0), (.6, .5)],
      'm': [(0, 0), (0, .5), (.25, .5), (.25, 0), (.25, .5), (.5, .5), (.5, 0)],
      'M': [(0, 0), (.1, .72), (.35, 0), (.6, .72), (.7, 0)],
      'W': [(0, .72), (.2, 0), (.4, .72), (.6, 0), (.8, .72)],
      'z': [(0, .5), (.4, .5), (0, 0), (.4, 0)],
      'narrow w': [(0, .5), (.08, 0), (.16, .5), (.24, 0), (.32, .5)],
      'ш': [(0, .5), (0, 0), (.25, 0), (.25, .5), (.25, 0), (.5, 0), (.5, .5), (.5, 0)],
      'ш back up': [(0, .5), (0, 0), (.25, 0), (.25, .5), (.25, 0), (.5, 0), (.5, .5)],
      'щ': [(0, .5), (0, 0), (.2, 0), (.2, .5), (.2, 0), (.4, 0), (.4, .5), (.4, 0), (.5, 0), (.5, -.15)],
      'س': [(.8, .2), (.75, 0), (.65, .18), (.6, 0), (.5, .18), (.45, 0), (.3, -.25), (0, 0)],
      'ш twice': [(0, .5), (0, 0), (.25, .5), (.25, 0), (.5, .5), (.5, 0), (.75, .5), (.75, 0), (1, .5), (1, 0), (1.25, .5), (1.25, 0)],
      '彡': [(.5, .8), (0, .6), (.55, .5), (0, .3), (.6, .2), (0, 0)],
    };
    List<(double, double)> chain(int n, double width, double height) => [for (var i = 0; i <= n; i++) (i * width, i.isEven ? 0.0 : height)];
    final all = {
      ...shapes,
      'mmm': [for (var i = 0; i < 9; i++) ...[(i * .22, 0.0), (i * .22 + .03, .5), (i * .22 + .19, .48)]],
      'uuu': [for (var i = 0; i < 6; i++) ...[(i * .25, .5), (i * .25 + .03, 0.0), (i * .25 + .2, .03)]],
      'www': chain(12, .14, .5),
      'минимиши': chain(20, .13, .5),
      'ساس': chain(12, .09, .15),
    };
    for (final MapEntry(:key, value: shape) in all.entries) {
      for (var i = 0; i < 200; i++) {
        // Slant, width, tremor.
        final slant = (r.nextDouble() - 0.3) * 0.6, wide = 0.85 + r.nextDouble() * 0.4;
        Line by() => [
          for (final (x, y) in shape)
            (
              (x * wide + y * slant + (r.nextDouble() - 0.5) * 0.05) * u,
              (-y + (r.nextDouble() - 0.5) * 0.05) * u,
            ),
        ];
        final old = strokeOf(by(), u);
        inOne.add(real.rubbedOut(strokeOf(by(), u), [old], u).isNotEmpty, key);
      }
    }
    // A dot filled in, and a line gone over again and again.
    for (var i = 0; i < 400; i++) {
      final size = 0.04 + r.nextDouble() * 0.08;
      final dot = zigzag(r, legs: 7 + r.nextInt(8), length: size * u, width: size * u, angle: r.nextDouble() * 3.2, noise: 0.2);
      inOne.add(real.rubbedOut(strokeOf(dot, u), [strokeOf(const [(-10, 0), (10, 0)], u)], u).isNotEmpty, 'dot');
      final line = zigzag(r, legs: 7 + r.nextInt(4), length: (0.4 + r.nextDouble() * 0.5) * u, width: 0.05 * u, angle: r.nextDouble() * 3.2, noise: 0.05);
      inOne.add(real.rubbedOut(strokeOf(line, u), [strokeOf([line[0], line[1]], u)], u).isNotEmpty, 'line');
    }
    report('letters of zigzags');
    expect(inOne.share, lessThan(0.005));
  });

  test('a scribble rubs out what it touches, whole, and nothing else', () {
    const u = 100.0;
    final cross = strokeOf(const [(-40, 0), (40, 0)], u), beside = strokeOf(const [(120, -40), (120, 40)], u);
    final z = strokeOf(zigzag(math.Random(1), legs: 8, length: 60, width: 60, angle: 1.4), u, speed: 10);
    expect(real.rubbedOut(z, [cross, beside], u), [cross]);
    expect(real.rubbedOut(z, [beside], u), isEmpty, reason: 'over empty paper it is ink');
    expect(real.rubbedOut(z, const [], u), isEmpty);
    // Slowly drawn, it is a drawing.
    final slow = strokeOf(zigzag(math.Random(1), legs: 8, length: 60, width: 60, angle: 1.4), u, speed: 0.5);
    expect(real.rubbedOut(slow, [cross], u), isEmpty);
  });

  test('over a lone line, whichever way the scribble runs', () {
    final r = math.Random(3);
    const u = 100.0;
    final seen = Rate();
    for (var i = 0; i < 2000; i++) {
      final z = zigzag(r, legs: 7 + r.nextInt(6), length: (0.4 + r.nextDouble() * 0.5) * u, width: (0.2 + r.nextDouble() * 0.15) * u, angle: r.nextDouble() * 3.2, noise: 0.15);
      seen.add(real.rubbedOut(strokeOf(z, u, speed: 10), [strokeOf(const [(0, -35), (0, 35)], u)], u).isNotEmpty, '');
    }
    // ignore: avoid_print
    print('a lone line: $seen');
    expect(seen.share, greaterThan(0.85));
  });

  /// The strokes of [s], one after the other, through the controller that the
  /// pages use.
  InkController write(Scene s, double u) {
    final ink = InkController()..frame = LessonFrame(left: 0, top: 0, width: 2 * u, height: 2 * u, baselineY: u, unit: u);
    void put(InkStroke k, int from) {
      ink.beginStroke(k.kind, k.samples.first.copyWith(tMicros: from + k.downT));
      for (final p in k.samples.skip(1)) {
        ink.addSample(p.copyWith(tMicros: from + p.tMicros));
      }
      ink.endStroke();
    }

    for (final (i, k) in s.ink.indexed) {
      put(k, i * 1000000);
    }
    for (final k in s.scratch) {
      put(k, 60000000);
    }
    return ink;
  }

  test('many ways of rubbing out are seen, at the first go', () {
    // Before r4-ink, of a hundred: usual 99, slow 18, small 27, few turns 0,
    // round 0, over a dot 10, along a word 78, across a word 20, pen lifted 0,
    // flat pen 99, coarse samples 99.
    const least = {'few turns': 0.75, 'over a dot': 0.94};
    for (final MapEntry(key: name, value: hand) in hands.entries) {
      final r = math.Random(name.length), seen = Rate();
      for (var i = 0; i < 1000; i++) {
        seen.add(write(hand(r, 100), 100).canRestore, '');
      }
      // ignore: avoid_print
      print('$name: $seen');
      expect(seen.share, greaterThan(least[name] ?? 0.96), reason: name);
    }
  });

  test('letters that look like rubbing out are written, over older ink too', () {
    final r = math.Random(4), names = lookAlikes.keys.toList();
    const u = 100.0;
    var all = 0, wrong = 0;
    for (final name in names) {
      final rate = Rate();
      for (var i = 0; i < 1000; i++) {
        final s = handwritten(lookAlikes[name]!, u, r);
        final beside = [
          handwritten(lookAlikes[names[r.nextInt(names.length)]]!, u, r, at: 0.1),
          for (final l in targets.values.elementAt(r.nextInt(targets.length))) penned([for (final (x, y) in l) (x + .3, y - .25)], u, r, speed: 3),
        ];
        rate
          ..add(careful.rubbedOut(s, [handwritten(lookAlikes[name]!, u, r)], u).isNotEmpty, 'itself')
          ..add(careful.rubbedOut(s, beside, u).isNotEmpty, 'another');
      }
      if (rate.fired > 0) {
        // ignore: avoid_print
        print('$name: $rate');
      }
      if (name == 'lll') continue;
      all += rate.tried;
      wrong += rate.fired;
    }
    // ignore: avoid_print
    print('look-alikes but lll: $wrong of $all');
    // As before r4-ink: m now and then, and lll in one line over older ink.
    expect(wrong / all, lessThan(0.002));
  });

  test('a dot is ink: of one sample or two, in a series, filled in, after a scratch', () {
    const u = 100.0;
    final r = math.Random(8);
    InkStroke dot(double x, double y, int at, int n) =>
        InkStroke(InkPointerKind.pen, samples: [for (var i = 0; i < n; i++) InkSample(x: x + i, y: y + i, tMicros: at + i * 8000)]);
    for (var n = 1; n <= 7; n++) {
      final bowl = penned(targets['bowl']!.single, u, r, speed: 3);
      final before = [bowl];
      for (var k = 0; k < 3; k++) {
        final d = dot(-10.0 + 10 * k, 4, before.last.upT + 90000, n);
        expect(real.judge(d, before, u), isNull);
        expect(real.judge(d, before, u, gone: [bowl]), isNull, reason: 'right after rubbing out');
        before.add(d);
      }
    }
    // Made bigger.
    final filled = Rate();
    for (var i = 0; i < 1000; i++) {
      final size = 0.04 + r.nextDouble() * 0.08;
      filled.add(careful.judge(penned(scratch(r, legs: 5 + r.nextInt(6), length: size, width: size, angle: r.nextDouble() * 3), u, r, speed: 1.5), [dot(0, 0, 0, 2)], u) != null, '');
    }
    // ignore: avoid_print
    print('a dot filled in: $filled');
    expect(filled.share, lessThan(0.005));
  });

  test('in several strokes: one tap brings the writing back, without the scratch', () {
    const u = 100.0;
    final r = math.Random(2);
    var parts = 0;
    for (var i = 0; i < 200; i++) {
      final s = hands['pen lifted']!(r, u), ink = write(s, u);
      if (!ink.canRestore) continue;
      parts++;
      expect(ink.restore(), isTrue);
      expect(ink.inkStrokes, hasLength(s.ink.length));
      expect([for (final k in ink.inkStrokes) k.samples.first.x], [for (final k in s.ink) k.samples.first.x]);
    }
    expect(parts, greaterThan(190));
  });
}
