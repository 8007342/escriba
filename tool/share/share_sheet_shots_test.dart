// The sheet with a postcard, and the icon, on three screens:
//   flutter test --no-pub tool/share/share_sheet_shots_test.dart --update-goldens
// The pictures go to build/share/.
import 'package:escriba/app/platform/share_image.dart';
import 'package:escriba/app/rewards.dart' show RewardLevel;
import 'package:escriba/ink/render/pen.dart';
import 'package:escriba/notebook_ui/theme.dart';
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/painter.dart';
import 'package:escriba/scribbles/share/postcard.dart';
import 'package:escriba/scribbles/share/share_scribble.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import '../../test/scribbles/scribble_helpers.dart';
import '../../test/scribbles/share/share_scribble_test.dart' show FakeSharing;
import '../../test/scribbles/share/written_ink.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });
  for (final (name, size) in const [('landscape', Size(1180, 820)), ('portrait', Size(820, 1180)), ('phone', Size(390, 844)), ('phone-side', Size(844, 390))]) {
    testWidgets(name, (tester) async {
      PictureSharing.instance = FakeSharing();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final library = loadShippedLibrary();
      final s = loadShippedSentences('es').where((s) => s.isLetter).elementAt(12);
      final page = compose(s, library, testPage('ipad'), 9);
      final frame = frameOf(page.box.size);
      late WrittenScribble w;
      await tester.runAsync(() async {
        w = WrittenScribble(
          sentence: s,
          seed: 9,
          template: page.template,
          frame: frame,
          strokes: await writeText(s.answer, frame, 'Kalam'),
          brush: const PenSettings(color: InkColor.plum, shimmer: Shimmer.gold).brushOn(unit: frame.unit, nibWidth: 0.075, nibAngle: -0.61),
        );
      });
      await tester.pumpWidget(
        WidgetsApp(
          color: const Color(0xFFFFFFFF),
          pageRouteBuilder: <T>(s, b) => PageRouteBuilder<T>(settings: s, pageBuilder: (c, _, _) => b(c)),
          home: ColoredBox(
            color: NotebookPalette.desk,
            child: Center(
              child: ColoredBox(
                color: NotebookPalette.paper,
                child: Stack(
                  children: [
                    CustomPaint(size: page.size, painter: ScribblePainter(page, library)),
                    Positioned(
                      right: 72,
                      bottom: 12,
                      child: ShareScribble(level: RewardLevel.woah, scribble: w, library: library, languages: const ['es'], onHold: (_) {}),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await tester.pump();
      if (name == 'landscape') await expectLater(find.byType(WidgetsApp), matchesGoldenFile('../../build/share/icon.png'));
      await tester.tap(find.byType(ShareScribble));
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 70));
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
      }
      await tester.pump();
      await expectLater(find.byType(WidgetsApp), matchesGoldenFile('../../build/share/open-$name.png'));
    });
  }
}
