import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/face.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/mulberry.dart';
import 'package:escriba/scribbles/painter.dart';
import 'package:escriba/scribbles/scribble_config.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

/// Looks tried for every sentence on every page: more with
/// `--dart-define=SCRIBBLE_SEEDS=20`.
const _seeds = int.fromEnvironment('SCRIBBLE_SEEDS', defaultValue: 1);

void main() {
  late ScribbleLibrary library;
  final sentences = <ScribbleSentence>[];
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    library = loadShippedLibrary();
    for (final l in scribbleLangs) {
      sentences.addAll(loadShippedSentences(l));
    }
  });

  test('the random numbers are the same everywhere', () {
    // mulberry32(1) as published.
    final r = Mulberry32(1);
    expect([r.nextInt32(), r.nextInt32(), r.nextInt32()], [2693262067, 11749833, 2265367787]);
    expect(hash32([1, 2]), isNot(hash32([2, 1])));
  });

  test('a seed always gives the same page, another seed another look', () {
    final r = Mulberry32(5);
    var other = 0;
    final some = [for (var i = 0; i < 120; i++) r.pick(sentences)];
    for (final (i, s) in some.indexed) {
      final page = testPage(const ['ipad', 'portrait', 'phone'][i % 3], left: i.isOdd);
      String look(int seed) => jsonEncode(compose(s, library, page, seed).toJson());
      expect(look(i), look(i));
      final a = compose(s, library, page, i), b = compose(s, library, page, i + 1000);
      if (a.template != b.template || '${[for (final d in a.drawings) d.id]}' != '${[for (final d in b.drawings) d.id]}') other++;
    }
    expect(other, greaterThanOrEqualTo(108));
  });

  test('templates shown lately are not taken when others fit', () {
    for (final s in sentences.take(60)) {
      final page = testPage('ipad');
      final first = compose(s, library, page, 3).template;
      final next = compose(s, library, page, 3, recent: [first]).template;
      if (next == first) {
        expect(library.templates.where((t) => t.suits(s)).length, lessThan(4), reason: s.id);
      }
      // A postcard asks for the same look again.
      expect(compose(s, library, testPage('card'), 3, template: first).template, isNotEmpty);
    }
  });

  for (final name in const ['ipad', 'portrait', 'phone', 'card']) {
    test('every sentence makes a sound page: $name', () {
      var plain = 0, pages = 0, small = 0;
      final wrong = <String>[];
      final watch = Stopwatch()..start();
      for (final (i, s) in sentences.indexed) {
        for (var n = 0; n < _seeds; n++) {
          final page = testPage(name, left: (i + n).isOdd);
          final spec = compose(s, library, page, hash32([i, n, name.length]));
          pages++;
          if (spec.template == 'plain') plain++;
          final f = _faults(s, spec, page, library);
          if (f.isNotEmpty) wrong.add('${s.id} ${spec.template}: ${f.join(', ')}');
          if (spec.texts.any((t) => t.size < page.size.width * ScribbleConfig.leastText * 0.97)) small++;
        }
      }
      // ignore: avoid_print
      print('$name: $pages pages, ${watch.elapsedMilliseconds / pages} ms each, $plain plain, $small with small text');
      expect(wrong, isEmpty, reason: '${wrong.length} of $pages:\n${wrong.take(25).join('\n')}');
      expect(plain / pages, lessThan(0.04));
      expect(small / pages, lessThan(0.002));
      expect(watch.elapsedMilliseconds / pages, lessThan(50));
    });
  }

  test('a flag keeps its colours, its way round and nearly its level', () {
    final named = [
      for (final s in sentences)
        if (s.tags.any((t) => library.art.any((a) => a.isFlag && a.tags.contains(t) && t != 'flag'))) s,
    ];
    var shown = 0;
    for (final s in named) {
      for (var seed = 0; seed < 3; seed++) {
        final spec = compose(s, library, testPage('portrait'), seed);
        for (final d in spec.drawings.where((d) => library.byId[d.id]!.isFlag)) {
          shown++;
          expect(d.flipX || d.flipY, isFalse);
          expect(d.place.angle.abs(), lessThanOrEqualTo(5 * math.pi / 180 + 1e-9));
          expect(d.place.size.aspectRatio, moreOrLessEquals(library.byId[d.id]!.aspect, epsilon: 1e-6));
          expect(library.layers(d.id).every((l) => l.colour != null), isTrue, reason: d.id);
        }
      }
    }
    expect(shown, greaterThan(20));
  });

  test('the letters beside an Arabic gap stay joined', () {
    expect(arabicJoins('ا', 'ل', 'بيت').$1, 'ا');
    expect(arabicJoins('ب', 'ي', 'ت'), ('ب\u200D', '\u200Dت'));
    expect(arabicJoins('ب', 'ا', 'ب').$2, 'ب');
    expect(arabicJoins('كت', 'ب', ''), ('كت\u200D', ''));
  });

  test('a list and a conversation written in one go get their own lines', () {
    ScribbleSentence s(String kind, String text) =>
        ScribbleSentence(lang: 'en', number: 1, id: 'x', text: text, answer: 'a', kind: kind);
    expect(scribbleLines(s('list', 'Milk, {}, bread.')), ['Milk', '{}', 'bread.']);
    expect(scribbleLines(s('dialogue', '「はい。」「{}。」')), ['「はい。」', '「{}。」']);
    expect(scribbleLines(s('fact', 'One, two, {}.')), ['One, two, {}.']);
    expect(scribbleLines(s('joke', 'Why?\n{}!')), ['Why?', '{}!']);
  });

  test('one letter has a narrow box close to its word, the same for every letter', () {
    for (final lang in scribbleLangs) {
      final wide = <int>{};
      for (final s in sentences.where((s) => s.lang == lang && s.isLetter)) {
        final spec = compose(s, library, testPage('portrait'), 3);
        expect(spec.letter, isTrue);
        wide.add((spec.box.size.width * 10).round());
        final near = [
          for (final t in spec.texts)
            if (!t.title && (t.place.center - spec.box.center).dy.abs() < spec.box.size.height * 0.4) t,
        ];
        // The rest of its word begins closer than half a letter away.
        if (near.isEmpty) continue;
        final gap = near.map((t) => (t.place.center - spec.box.center).distance - (t.place.size.width + spec.box.size.width) / 2).reduce(math.min);
        expect(gap, lessThan(spec.box.size.height * 0.2), reason: s.id);
      }
      expect(wide, hasLength(1), reason: lang);
    }
  });

  test('a page paints, with every template and every sketch', () {
    final seen = <String>{};
    for (var i = 0; i < sentences.length && seen.length < library.templates.length; i += 5) {
      final s = sentences[i];
      final spec = compose(s, library, testPage('portrait'), i, recent: seen.toList());
      if (!seen.add(spec.template)) continue;
      final recorder = ui.PictureRecorder();
      ScribblePainter(spec, library).paint(Canvas(recorder), spec.size);
      recorder.endRecording().dispose();
    }
    expect(library.templates.map((t) => t.id).where((t) => t != 'plain' && !seen.contains(t)), isEmpty);
  });
}

List<String> _faults(ScribbleSentence s, ScribbleSpec spec, ScribblePage page, ScribbleLibrary lib) {
  final out = <String>[];
  final w = page.size.width, h = page.size.height;
  final paper = Rect.fromLTWH(0, 0, w, h).inflate(0.5);
  bool inside(Rect r, [double by = 0]) =>
      r.left >= paper.left + by && r.top >= paper.top + by && r.right <= paper.right - by && r.bottom <= paper.bottom - by;
  // The box.
  final small = s.isLetter && s.lang == 'ja' ? ScribbleConfig.letterSquare : 1;
  if (spec.box.size.height < math.max(w * ScribbleConfig.boxHeight, page.leastBox) * small - 0.01) out.add('low box');
  if (spec.box.angle.abs() > ScribbleConfig.boxTurn * math.pi / 180 + 1e-9) out.add('turned box');
  if (spec.box.size.width > w * ScribbleConfig.boxWidest + 0.5) out.add('wide box');
  if (s.answer.runes.length > 2 && spec.box.size.width < spec.box.size.height * 0.95) out.add('narrow box');
  if (!inside(spec.box.bounds, w * ScribbleConfig.edge * 0.5)) out.add('box off the paper');
  if (page.rail != Size.zero && spec.rail == null) out.add('no room for controls');
  final reading = spec.box.grow(spec.box.size.height * (s.isLetter ? 0.03 : 0.08));
  for (final k in page.keepOut) {
    if (spec.parts.any((p) => p is! SpecSketch && p.place.hits(Turned.rect(k)))) out.add('under the corner');
  }
  // The text: all of it, on the paper, clear of the box.
  final words = [for (final t in spec.texts) if (!t.title) t.text].join().replaceAll(RegExp(r'[\s\u200D,،、—]'), '');
  final wanted = s.text.replaceFirst('{}', '').replaceAll(RegExp(r'[\s\u200D,،、—]'), '');
  if (words.length != wanted.length) out.add('text lost: $words / $wanted');
  for (final t in spec.texts) {
    if (!inside(t.place.bounds)) out.add('text off the paper: ${t.text}');
    if (reading.hits(t.place.grow(-0.5, -t.place.size.height * 0.14))) out.add('text in the box: ${t.text}');
    if (spec.rail case final q? when q.grow(-2).hits(t.place.grow(-0.5, -t.place.size.height * 0.14))) out.add('text under the controls: ${t.text}');
  }
  final l = spec.texts.toList();
  for (var i = 0; i < l.length; i++) {
    for (var j = i + 1; j < l.length; j++) {
      if (l[i].place.grow(-1, -l[i].place.size.height * 0.2).hits(l[j].place.grow(-1, -l[j].place.size.height * 0.2))) out.add('text on text');
    }
  }
  // The drawings.
  var ink = 0.0;
  final d = spec.drawings.toList();
  for (final (i, x) in d.indexed) {
    final a = lib.byId[x.id]!;
    ink += x.place.area * a.weight;
    if (a.shows(s.avoid) || a.spoils.contains(s.item)) out.add('${a.id} gives it away');
    if (reading.hits(x.place)) out.add('${a.id} in the box');
    if (l.any((t) => t.place.grow(-1, -t.place.size.height * 0.1).hits(x.place))) out.add('${a.id} on text');
    if (!inside(x.place.bounds)) out.add('${a.id} off the paper');
    for (final o in d.skip(i + 1)) {
      final (small, big) = x.place.area < o.place.area ? (x, o) : (o, x);
      final most = x.adornment || o.adornment ? ScribbleConfig.adornmentOver : ScribbleConfig.mainOver;
      final top = x.adornment || o.adornment ? (o.adornment ? o : x) : small;
      if (top.place.under((identical(top, small) ? big : small).place) > most + 0.03) out.add('${x.id} and ${o.id} on each other');
    }
  }
  final free = w * h - spec.box.area - l.fold(0.0, (a, t) => a + t.place.area);
  if (ink > free * ScribbleConfig.mostInk * 1.02) out.add('too much ink');
  return out;
}
