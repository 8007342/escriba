// A contact sheet of postcards, to look at by eye:
//   flutter test --no-pub tool/share/sheet_test.dart --update-goldens
// The pictures go to build/share/. --dart-define=SHARE_SEED=n shows others.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:escriba/ink/render/pen.dart';
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/face.dart';
import 'package:escriba/scribbles/mulberry.dart';
import 'package:escriba/scribbles/share/postcard.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import '../../test/scribbles/scribble_helpers.dart';
import '../../test/scribbles/share/written_ink.dart';

void main() {
  const seed = int.fromEnvironment('SHARE_SEED', defaultValue: 1);
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });

  testWidgets('postcards', (tester) async {
    final library = loadShippedLibrary();
    final r = Mulberry32(seed);
    const inks = [InkColor.blueBlack, InkColor.sky, InkColor.plum, InkColor.black, InkColor.blossom, InkColor.teal, InkColor.mint, InkColor.sepia];
    final cards = <ui.Image>[];
    await tester.runAsync(() async {
      final axolotl = await loadAxolotl(bundle: rootBundle);
      for (var i = 0; i < 18; i++) {
        final lang = scribbleLangs[i % 6];
        final all = [for (final s in loadShippedSentences(lang)) if (s.isLetter == (i ~/ 6 != 1)) s];
        all.sort((a, b) => a.text.length - b.text.length);
        // Short ones, long ones, any.
        final s = switch (i % 3) { 0 => all[r.below(20)], 1 => all[all.length - 1 - r.below(20)], _ => r.pick(all) };
        final own = r.nextInt32(), face = ScribbleFace.of(lang);
        final page = compose(s, library, testPage('ipad'), own);
        final frame = frameOf(page.box.size);
        final pen = PenSettings(
          color: inks[i % inks.length],
          tip: PenTip.values[i % 3],
          shimmer: Shimmer.values[(i ~/ 2) % 4],
        );
        final w = WrittenScribble(
          sentence: s,
          seed: own,
          template: page.template,
          frame: frame,
          strokes: await writeText(s.answer, frame, face.body, rtl: face.rtl),
          brush: pen.brushOn(unit: frame.unit, nibWidth: 0.075, nibAngle: -0.61),
        );
        final watch = Stopwatch()..start();
        final card = await drawPostcard(w, library, axolotl: axolotl);
        final drawn = watch.elapsedMilliseconds;
        final png = await encodePostcard(card);
        // ignore: avoid_print
        print('$i ${s.id} ${page.template} $drawn ms, png ${watch.elapsedMilliseconds - drawn} ms ${png.length ~/ 1024} KB');
        File('build/share/$i.png')
          ..parent.createSync(recursive: true)
          ..writeAsBytesSync(png);
        cards.add(card);
      }
    });
    tester.view.physicalSize = const Size(6 * 440, 3 * 545);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: const Color(0xFF8B5A2B),
          child: Wrap(
            children: [
              for (final c in cards)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: RawImage(image: c, width: 424, height: 529, filterQuality: FilterQuality.medium),
                ),
            ],
          ),
        ),
      ),
    );
    await expectLater(find.byType(Wrap), matchesGoldenFile('../../build/share/sheet.png'));
    await tester.pumpWidget(const SizedBox());
    for (final c in cards) {
      c.dispose();
    }
  });
}
