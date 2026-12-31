// The calligraphy page and the pen in the writing slots (calligraphy-pens spec).
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/notebook/pages/common.dart';
import 'package:escriba/notebook/pages/practice_page.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'app_helpers.dart';

const sizes = [Size(1180, 820), Size(800, 1280), Size(390, 844)];

Future<void> openPen(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('tab-practice-pen')));
  await finishFlip(tester);
}

Future<void> tapOn(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.pump();
  await tester.tap(find.byKey(Key(key)));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  for (final size in sizes) {
    testWidgets('a pen chosen on the calligraphy page writes the card and is kept, at $size', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
      final pc = (await pumpReal(tester, size, s)).practice as PracticeController;
      final note = tester.getRect(find.byKey(const Key('tab-practice-pen')));
      expect(note.right, lessThanOrEqualTo(size.width));
      expect(note.top, greaterThan(tester.getRect(find.byKey(const Key('tab-practice-now'))).bottom));
      expect(find.byType(FountainPen), findsOneWidget);
      expect(find.text('calligraphy'), findsNothing);

      await openPen(tester);
      expect(tester.takeException(), isNull);
      await tapOn(tester, 'pen-ink-sepia');
      await tapOn(tester, 'pen-shimmer-gold');
      await tapOn(tester, 'pen-tip-brush');
      await tapOn(tester, 'pen-tilt-box');
      expect(tester.takeException(), isNull);
      const want = PenSettings(tip: PenTip.brush, color: InkColor.sepia, shimmer: Shimmer.gold, tilt: true);
      expect(pc.quickSettings.pen, want);
      expect((await s.repo.loadProfile()).settings['pen'], want.toJson());

      // Tried out on the page, sparkles and all.
      await tester.ensureVisible(find.byKey(const Key('pen-try')));
      await tester.pump();
      await tester.dragFrom(tester.getRect(find.byKey(const Key('pen-try'))).centerLeft + const Offset(20, 0), const Offset(80, 10));
      await tester.pump();
      expect(tester.takeException(), isNull);
      InkSurface surface(Key within) =>
          tester.widget<InkSurface>(find.descendant(of: find.byKey(within), matching: find.byType(InkSurface)));
      expect(surface(const Key('pen-try')).controller.inkStrokes, hasLength(1));

      await tester.tap(find.byKey(const Key('tab-practice-now')));
      await finishFlip(tester);
      final brush = surface(const Key('slot-target')).brush;
      expect(brush.color, InkColor.sepia.color);
      expect(brush.shimmer, Shimmer.gold);
      s.dispose();
    });
  }

  testWidgets('the icons are right of the box for a right hand, and left of it for a left hand', (tester) async {
    final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
    final pc = (await pumpReal(tester, sizes.first, s)).practice as PracticeController;
    double eraser() => tester.getCenter(find.byKey(const Key('ink-reset'))).dx;
    Rect ink() => tester.getRect(find.descendant(of: find.byType(PracticeSlotView), matching: find.byType(InkSurface)).first);
    expect(eraser(), greaterThan(ink().right));
    pc.setPen(const PenSettings(leftHanded: true));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(eraser(), lessThan(ink().left));
    s.dispose();
  });

  for (final (track, beta) in [('telu', true), ('cyrl', false)]) {
    testWidgets('$track cards are ${beta ? '' : 'not '}marked beta', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: [track]));
      final pc = (await pumpReal(tester, sizes.first, s)).practice;
      expect(pc.card!.target.beta, beta);
      expect(find.byType(BetaMark), beta ? findsWidgets : findsNothing);
      s.dispose();
    });
  }
}
