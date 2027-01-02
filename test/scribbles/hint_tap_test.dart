// How soon a tapped hint icon answers (r4-ink D5).
import 'package:escriba/scribbles/hint_layer.dart';
import 'package:escriba/scribbles/labels.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import '../perf/idle_frames_test.dart' show expectIdle;
import 'scribble_app.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  tearDown(() => ScribbleController.source = const ScribbleSource());

  const ms = Duration(milliseconds: 1);
  final icon = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('hint-icon-'));

  /// How far each part of the hints has come in.
  List<double> parts(WidgetTester tester) => [
    for (final e in find.descendant(of: find.byType(HintLayer), matching: find.byType(CustomPaint)).evaluate())
      if ((e.widget as CustomPaint).painter case final LabelPainter p)
        for (var i = 0; i < p.labels.length; i++) p.shown!(i),
    for (final e in find.descendant(of: find.byType(HintLayer), matching: find.byType(FadeTransition)).evaluate())
      if (e.findAncestorWidgetOfExactType<AnimatedSwitcher>() == null) (e.widget as FadeTransition).opacity.value,
  ];

  for (final id in ['es.home.5', 'ja.people_family.1', 'ar.travel_places.15']) {
    for (final size in [ipad, phone]) {
      testWidgets('$id at ${size.width.round()}: a tap is answered within 100 ms; untouched they come calmly', (tester) async {
        ScribbleController.source = FileScribbles(only: sentenceOf(id));
        final track = {'es': 'latn-es', 'ja': 'jpan', 'ar': 'arab'}[id.substring(0, 2)]!;
        final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: [track]));
        final c = scribblesOf(await pumpReal(tester, size, s));
        await tester.pump(ms * 50);
        await toScribble(tester);
        await tester.pump(ms * 500);

        for (var tap = 0; tap < 2; tap++) {
          final finger = await tester.startGesture(tester.getCenter(icon.first));
          await tester.pump();
          final pressed = tester.widget<Transform>(find.descendant(of: icon.first, matching: find.byType(Transform)).first);
          expect(pressed.transform.storage[0], lessThan(0.9), reason: 'under the finger');
          await finger.up();
          await tester.pump();
          await tester.pump(ms * 100);
          final seen = [for (final v in parts(tester)) if (v < 1) v];
          expect(seen.where((v) => v > 0.6), isNotEmpty, reason: 'tap ${tap + 1}: $seen');
          if (seen.length > 2) expect(seen.where((v) => v < 0.05), isNotEmpty, reason: 'the others follow');
          await tester.pump(const Duration(seconds: 12));
          await tester.pump();
          expect(parts(tester), everyElement(1));
          await expectIdle(tester, 'the hints lie');
        }

        // By themselves: no start.
        c.next();
        await tester.pump(ms * 500);
        if (c.sentence != null && c.flow.notes.index == 0) {
          for (var i = 0; i < 2000 && c.flow.notes.index == 0; i++) {
            await tester.pump(ms * 50);
          }
          await tester.pump(ms * 50);
          expect(parts(tester), everyElement(lessThan(0.1)));
        }
        await closeApp(tester, s);
      });
    }
  }
}
