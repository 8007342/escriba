// Every step of the first launch, from the closed book to the first card, on
// three screens, into docs/ux/axolotl/.
//   flutter test --no-pub --update-goldens tool/axolotl/first_launch_shots_test.dart
import 'package:escriba/app/bootstrap.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/axolotl/figure.dart';
import 'package:escriba/axolotl/first_launch.dart';
import 'package:escriba/notebook/opening/closed_cover.dart';
import 'package:escriba/notebook/pages/hello_page.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/axolotl/judge_test.dart' show shaky;
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  for (final (name, size, still) in const [
    ('landscape', Size(1180, 820), false),
    ('portrait', Size(820, 1180), false),
    ('phone', Size(390, 844), false),
    ('phone-landscape', Size(844, 390), false),
    ('still', Size(1180, 820), true),
  ]) {
    testWidgets(name, (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = size;
      addTearDown(t.view.reset);
      if (still) {
        t.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      }
      late AppServices s;
      await t.pumpWidget(const SizedBox());
      final context = t.element(find.byType(SizedBox));
      await t.runAsync(() async {
        s = await testServices(placed: false, deviceLanguage: 'es');
        for (final a in CoverArt.values) {
          await precacheImage(AssetImage(a.cover), context);
          await precacheImage(AssetImage(a.press), context);
        }
      });
      final hello = (await t.runAsync(() => FirstLaunch.of(s)))!;
      await t.pumpWidget(EscribaBootstrap(start: () async => realViewModels(s, hello: hello)));
      var n = 0;
      Future<void> shot(String what) => expectLater(
        find.byType(EscribaBootstrap),
        matchesGoldenFile('../../docs/ux/axolotl/$name-${n++}-$what.png'),
      );
      if (!still) {
        for (var i = 0; i < 300 && !hello.shown.value; i++) {
          await t.pump(const Duration(milliseconds: 10));
          if (i == 20) await shot('closed');
          if (i == 85) await shot('opening');
        }
      } else {
        await t.pumpAndSettle(const Duration(milliseconds: 50), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 1));
      }
      await t.pump(const Duration(milliseconds: 100));
      await shot('open');
      await t.pump(const Duration(milliseconds: 1100));
      await t.pump(const Duration(milliseconds: 3000));
      await shot('strokes');
      final state = t.state<HelloDrawingState>(find.byType(HelloDrawing));
      final f = state.ink.frame!;
      final origin = t.getTopLeft(find.byKey(const Key('hello-drawing')));
      final drawing = shaky(axolotlStrokes, 7, 0.03);
      var at = Duration.zero;
      Future<void> draw(int from, int to) async {
        for (final d in drawing.sublist(from, to)) {
          await writeStroke(
            t,
            [for (final p in d) origin + Offset(f.left + p.dx * f.width, f.top + p.dy * f.height)],
            start: at += const Duration(seconds: 2),
            ms: 24,
            kind: PointerDeviceKind.stylus,
          );
        }
      }

      await draw(0, 4);
      await t.pump(const Duration(milliseconds: 300));
      await shot('drawing');
      await t.pump(const Duration(milliseconds: 4600));
      await t.pump(const Duration(milliseconds: 1500));
      await shot('missing');
      await draw(4, 6);
      await t.pump(const Duration(milliseconds: 500));
      await shot('check');
      await t.pump(const Duration(milliseconds: 400));
      await t.pump(const Duration(milliseconds: 10));
      await t.pump(const Duration(milliseconds: 620));
      await shot('alive');
      await t.pump(const Duration(milliseconds: 700));
      await shot('alive');
      await t.pump(const Duration(milliseconds: 700));
      await t.pump(const Duration(milliseconds: 10));
      await t.pump(const Duration(milliseconds: 300));
      await shot('turning');
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 1000));
      await shot('card');
      expect(hello.due, isFalse);
      // Seen again at the end of a round.
      final p = (t.widget<Notebook>(find.byType(Notebook)).viewModels.practice) as PracticeController;
      for (var i = 0; i < p.roundCards; i++) {
        // ignore: invalid_use_of_visible_for_testing_member
        p.recordForTest(p.plannerCard!, legible: true);
      }
      await t.pump(const Duration(milliseconds: 10));
      await t.pump(const Duration(milliseconds: 600));
      await shot('round-end');
      await t.pumpWidget(const SizedBox());
      s.dispose();
    });
  }
}
