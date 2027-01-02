import 'package:escriba/app/hint_sequence.dart';
import 'package:escriba/app/view_models.dart' show StrokeDemoView;
import 'package:escriba/grading/handwriting_grader.dart' show RefGlyphLoader;
import 'package:escriba/notebook/pages/stroke_demo.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../grading/ref_loader_test.dart' show SpaFallbackBundle;
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import '../perf/idle_frames_test.dart' show expectIdle;
import 'scribble_app.dart';
import 'scribble_page_test.dart' show rubOut;

/// The stroke order on the page of Scribbles (`r2-word-strokes` D5).
void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  tearDown(() => ScribbleController.source = const ScribbleSource());

  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 600 && !done(); i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(done(), isTrue);
  }

  for (final (id, track) in [('es.home.5', 'latn-es'), ('fr.people_family.1', 'latn-fr'), ('ja.people_family.1', 'jpan'), ('he.people_family.1', 'hebr')]) {
    testWidgets('$id: the strokes come last, and stop at the pen', (tester) async {
      ScribbleController.source = FileScribbles(only: sentenceOf(id));
      // One each: files asked for in one test's clock never arrive in the next.
      final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
      final s = (await tester.runAsync(
        () => testServices(grader: FakeGrader(), refFinder: loader.find, profile: calibratedProfile(targets: [track])),
      ))!;
      final c = scribblesOf(await pumpReal(tester, ipad, s));
      await tester.pump(const Duration(milliseconds: 50));
      await toScribble(tester);
      expect(find.byType(StrokeOrderDemo), findsNothing);

      // Long after everything else.
      await until(tester, () => c.demo != null);
      if (track.startsWith('latn')) {
        await tester.pump(const Duration(seconds: 40));
        expect(c.hint.step, HintStep.blank);
        // Who taps the eye has the model at once, and then the strokes, later
        // than on a card.
        await tester.tap(find.byKey(const Key('practice-hint')));
        await until(tester, () => c.hint.step == HintStep.full);
        await tester.pump(const Duration(milliseconds: 3000));
        expect(c.hint.strokes, isFalse);
      } else {
        // In a new alphabet the model is there from the start.
        expect(c.hint.step.index, greaterThanOrEqualTo(HintStep.full.index));
      }
      await until(tester, () => c.hint.strokes);
      final StrokeDemoView demo = c.demo!;
      expect(demo.glyph, c.sentence!.answer);
      expect(find.byType(StrokeOrderDemo), findsOneWidget);
      // Over the letters, in the box where the learner writes.
      final box = tester.getRect(find.byKey(const Key('slot-scribble')));
      expect(box.overlaps(tester.getRect(find.byType(StrokeOrderDemo))), isTrue);

      // Once it has played, the page stands still.
      await expectIdle(tester, 'after the demo');
      expect(tester.state<StrokeOrderDemoState>(find.byType(StrokeOrderDemo)).finished, isTrue);

      await writeInBox(tester, c);
      await tester.pump();
      expect(find.byType(StrokeOrderDemo), findsNothing);
      expect(c.hint.help, HintStep.strokes.name);

      // Played again over the ink, and rubbed out meanwhile: the strokes go
      // at the pen, the ink too, and they come back only when asked for.
      c.hint.tap();
      await tester.pump();
      expect(c.hint.strokes, isTrue);
      await tester.pump(const Duration(milliseconds: 200));
      await rubOut(tester, c);
      await tester.pump();
      expect(c.ink.inkStrokes, isEmpty);
      expect(find.byType(StrokeOrderDemo), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(minutes: 3));
      expect(c.hint.strokes, isFalse);
      await tester.tap(find.byKey(const Key('practice-hint')));
      await tester.pump();
      expect(find.byType(StrokeOrderDemo), findsOneWidget);
      await closeApp(tester, s);
    });
  }
}
