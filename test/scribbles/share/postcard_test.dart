import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:escriba/ink/model.dart';
import 'package:escriba/ink/render/brushes.dart';
import 'package:escriba/ink/render/pen.dart';
import 'package:escriba/notebook_ui/theme.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/share/postcard.dart';
import 'package:escriba/scribbles/share/share_lines.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers.dart';
import '../scribble_helpers.dart';
import 'written_ink.dart';

const _pen = PenSettings(tip: PenTip.round, color: InkColor.rose);

InkStroke strokeOf(List<Offset> l) => InkStroke(
  InkPointerKind.pen,
  samples: [for (final (i, p) in l.indexed) InkSample(x: p.dx, y: p.dy, tMicros: i * 8000)],
);

/// A cross from corner to corner of the box.
WrittenScribble crossed(ScribbleSentence s, {int seed = 5, LessonFrame? frame, List<Offset>? line, Brush? brush}) {
  final f = frame ?? frameOf(s.isLetter ? const Size(100, 100) : const Size(260, 100));
  return WrittenScribble(
    sentence: s,
    seed: seed,
    frame: f,
    strokes: [
      strokeOf(line ?? [for (var i = 0; i <= 20; i++) Offset(f.left + f.width * i / 20, f.top + f.height * i / 20)]),
    ],
    brush: brush ?? _pen.brushOn(unit: f.unit, nibWidth: 0.075, nibAngle: -0.61),
  );
}

/// The names of a PNG's parts.
List<String> chunks(Uint8List png) => [
  for (var at = 8; at < png.length; at += 12 + ByteData.sublistView(png).getUint32(at)) String.fromCharCodes(png, at + 4, at + 8),
];

void main() {
  late ScribbleLibrary library;
  late Map<String, List<ScribbleSentence>> sentences;
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    library = loadShippedLibrary();
    sentences = {for (final l in scribbleLangs) l: loadShippedSentences(l)};
  });

  test('the strokes lie in the gap, turned with it, for every language and kind of gap', () {
    var turned = 0;
    for (final l in scribbleLangs) {
      for (final s in sentences[l]!.where((s) => s.number % 9 == 0)) {
        final card = PostcardLayout(crossed(s, seed: s.number), library);
        final box = card.spec.box, f = card.written.frame;
        if (box.angle.abs() > 0.01) turned++;
        // The middle stays the middle, and right stays right: also in a text
        // that runs from the right.
        final mid = card.place(Offset(f.centerX, f.centerY)), right = card.place(Offset(f.right, f.centerY));
        expect((mid - box.center).distance, lessThan(0.01), reason: s.id);
        final d = right - mid;
        expect(math.atan2(d.dy, d.dx), moreOrLessEquals(box.angle, epsilon: 1e-6), reason: s.id);
        expect(d.distance, lessThanOrEqualTo(box.size.width / 2 + 0.01), reason: s.id);
        for (final p in card.written.strokes.single.samples) {
          expect(card.spec.reading.holds(card.place(Offset(p.x, p.y))), isTrue, reason: s.id);
        }
        // Nothing of the scribble's text reaches into the foot.
        for (final t in card.spec.texts) {
          expect(t.place.bounds.bottom, lessThanOrEqualTo(PostcardLayout.height - PostcardLayout.foot), reason: s.id);
        }
      }
    }
    expect(turned, greaterThan(20));
  });

  test('ink that ran far over the box is made smaller, not cut', () {
    final s = sentences['en']!.first;
    final f = frameOf(const Size(100, 100));
    final wild = crossed(s, frame: f, line: [Offset(f.left - 80, f.top), Offset(f.right + 150, f.bottom + 60)]);
    final card = PostcardLayout(wild, library);
    for (final p in wild.strokes.single.samples) {
      expect(card.spec.reading.holds(card.place(Offset(p.x, p.y))), isTrue);
    }
  });

  testWidgets('a picture of 1080 by 1350 with the ink in it, the same for the same seed', (tester) async {
    await tester.runAsync(() async {
      final axolotl = await loadAxolotl(bundle: rootBundle);
      Future<(Uint8List, Uint8List)> card(WrittenScribble w) async {
        final image = await drawPostcard(w, library, axolotl: axolotl);
        expect((image.width, image.height), (1080, 1350));
        final raw = Uint8List.sublistView((await image.toByteData())!);
        final png = await encodePostcard(image);
        image.dispose();
        return (raw, png);
      }

      final s = sentences['he']!.first;
      final w = crossed(s);
      final (raw, png) = await card(w);
      expect((await card(crossed(s))).$2, png);
      expect((await card(crossed(s, seed: 6))).$2, isNot(png));

      // The pen's colour where the stroke runs.
      final layout = PostcardLayout(w, library), f = w.frame;
      final at = layout.place(Offset(f.centerX, f.centerY));
      final ink = InkColor.rose.color, rose = [(ink.r * 255).round(), (ink.g * 255).round(), (ink.b * 255).round()];
      // A thin line in a wide box: within a few pixels.
      final near = [
        for (var y = at.dy.round() - 6; y <= at.dy.round() + 6; y++)
          raw.sublist((y * 1080 + at.dx.round()) * 4, (y * 1080 + at.dx.round()) * 4 + 3),
      ];
      expect(near, contains(equals(rose)));

      // It says nothing but pixels: no text, time or Exif.
      expect(chunks(png).toSet().difference({'IHDR', 'IDAT', 'IEND', 'sRGB', 'sBIT', 'iCCP', 'cICP', 'gAMA', 'cHRM'}), isEmpty);
      final codec = await ui.instantiateImageCodec(png);
      final again = (await codec.getNextFrame()).image;
      expect(again.width, 1080);
      again.dispose();
      codec.dispose();
    });
  });

  test('parts of a PNG that could tell of the learner are left out', () {
    Uint8List chunk(String name, List<int> data) => Uint8List.fromList([0, 0, 0, data.length, ...name.codeUnits, ...data, 1, 2, 3, 4]);
    final head = [137, 80, 78, 71, 13, 10, 26, 10];
    final png = Uint8List.fromList([
      ...head, ...chunk('IHDR', [1]), ...chunk('tEXt', 'Author'.codeUnits), ...chunk('tIME', [7]), ...chunk('eXIf', [1, 2]), //
      ...chunk('IDAT', [5, 6]), ...chunk('IEND', []),
    ]);
    expect(barePng(png), [...head, ...chunk('IHDR', [1]), ...chunk('IDAT', [5, 6]), ...chunk('IEND', [])]);
    expect(() => barePng(png.sublist(0, png.length - 3)), throwsFormatException);
  });

  test('the packed axolotl is the one on the cover', () async {
    final r = await Process.run('lua', ['tool/share/axolotl.lua', '--check']);
    expect(r.exitCode, 0, reason: '${r.stderr}');
  }, skip: Process.runSync('sh', ['-c', 'command -v lua']).exitCode == 0 ? false : 'needs lua');

  group('one-liners', () {
    final source = File(ShareLines.asset).readAsStringSync();

    test('each once before any comes again, and never twice running', () {
      final lines = ShareLines.parse(source, random: math.Random(3));
      final all = (jsonDecode(source) as Map).cast<String, Object?>();
      expect({for (final e in all.entries) e.key: (e.value! as List).length}, {'en': 8, 'es': 7, 'fr': 7});
      for (final lang in all.keys) {
        String? last;
        for (var round = 0; round < 30; round++) {
          final seen = <String>{};
          for (var i = 0; i < (all[lang]! as List).length; i++) {
            final l = lines.next(lang);
            expect(l, isNot(last));
            last = l;
            seen.add(l);
          }
          expect(seen, (all[lang]! as List).toSet());
        }
      }
    });

    test('in the first language that has some, else English', () {
      final lines = ShareLines.parse(source);
      expect(lines.languageOf(['de', 'fr', 'es']), 'fr');
      expect(lines.languageOf(['de']), 'en');
      expect(shareText('Hi.'), 'Hi.\nhttps://escriba.tlatoani.net');
    });

    test('the fonts have every character of the lines and of the foot', () {
      final words = [for (final l in (jsonDecode(source) as Map).values) ...(l as List).cast<String>(), stylusLine, appAddress];
      for (final file in ['Kalam-Regular', 'Caveat-Bold']) {
        final has = _characters(File('assets/fonts/ui/$file.ttf').readAsBytesSync());
        expect({for (final w in words) ...w.runes}.difference(has).map(String.fromCharCode), isEmpty, reason: file);
      }
      expect(NotebookFonts.hand, 'Kalam');
    });
  });
}

/// The characters of a font by its cmap (formats 4 and 12).
Set<int> _characters(Uint8List font) {
  final d = ByteData.sublistView(font), out = <int>{};
  for (var i = 0; i < d.getUint16(4); i++) {
    final r = 12 + 16 * i;
    if (String.fromCharCodes(font, r, r + 4) != 'cmap') continue;
    final base = d.getUint32(r + 8);
    for (var t = 0; t < d.getUint16(base + 2); t++) {
      final at = base + d.getUint32(base + 4 + 8 * t + 4);
      if (d.getUint16(at) == 4) {
        final n = d.getUint16(at + 6);
        for (var k = 0; k < n; k += 2) {
          for (var c = d.getUint16(at + 16 + n + k), end = d.getUint16(at + 14 + k); c <= end && c < 0xFFFF; c++) {
            out.add(c);
          }
        }
      }
    }
  }
  return out;
}
