import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart' show SettingKeys;
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/paper_page.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

/// Ink lands exactly under the pointer (ink-capture spec, "Ink lands under
/// the pointer") and the lesson box has a physical size (notepad-shell
/// spec, "Physical writing size").
void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  const phone = Size(390, 844);
  const phoneLandscape = Size(844, 390);
  const laptop = Size(1280, 720);
  const laptop14 = Size(1440, 900);
  const tablet = Size(800, 1280);

  Finder slot(String key) => find.byKey(Key(key));

  /// The writing surface inside [slotFinder] (global rect).
  Rect surfaceOf(WidgetTester tester, Finder slotFinder) =>
      tester.getRect(find.descendant(of: slotFinder, matching: find.byType(InkSurface)));

  /// The centre of the lesson box of [which] (global).
  Offset boxCentre(
    WidgetTester tester,
    PracticeController pc,
    Finder slotFinder, [
    PracticeSlot which = PracticeSlot.target,
  ]) {
    final f = pc.inkFor(which).frame!;
    return surfaceOf(tester, slotFinder).topLeft + Offset(f.centerX, f.centerY);
  }

  /// Presents a Cyrillic card at [level] (and the known slot when [known]).
  Future<PracticeController> card(
    WidgetTester tester,
    Size size, {
    learning.Assistance level = learning.Assistance.copy,
    bool known = false,
    double topInset = 0,
    String? writingSize,
  }) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['cyrl']));
    if (known) await s.setSetting(SettingKeys.showKnownSlot, true);
    if (writingSize != null) await s.setSetting(SettingKeys.writingSize, writingSize);
    if (topInset > 0) {
      // A phone's notch / status bar under viewport-fit=cover.
      tester.view.padding = FakeViewPadding(top: topInset);
      tester.view.viewPadding = FakeViewPadding(top: topInset);
    }
    final vms = await pumpReal(tester, size, s);
    final pc = vms.practice as PracticeController;
    final it = s.itemsFor('cyrl').first;
    pc.present(learning.Card(itemId: it.id, script: 'cyrl', assistance: level, isNew: false, isReview: false));
    await tester.pump();
    return pc;
  }

  /// Touches [at] (global), drags 12 px, and returns where the first ink
  /// sample of the stroke is on screen once the page has rebuilt.
  Future<Offset> inkAt(
    WidgetTester tester,
    PracticeController pc,
    Finder slotFinder,
    Offset at, {
    PracticeSlot which = PracticeSlot.target,
    PointerDeviceKind kind = PointerDeviceKind.touch,
  }) async {
    final g = await tester.createGesture(kind: kind);
    await g.down(at, timeStamp: const Duration(milliseconds: 10));
    await tester.pump(const Duration(milliseconds: 16));
    await g.moveTo(at + const Offset(12, 12), timeStamp: const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 16));
    final surface = find.descendant(of: slotFinder, matching: find.byType(InkSurface));
    final box = tester.renderObject<RenderBox>(surface);
    final ink = pc.inkFor(which);
    final first = ink.activeStroke!.samples.first;
    final onScreen = box.localToGlobal(Offset(first.x, first.y));
    await g.up(timeStamp: const Duration(milliseconds: 90));
    await tester.pump(const Duration(milliseconds: 50));
    return onScreen;
  }

  group('ink lands under the finger', () {
    testWidgets('Pencil keeps palms out of both slots after input and settings updates', (tester) async {
      final pc = await card(tester, tablet, known: true);
      final target = slot('slot-target');
      final at = boxCentre(tester, pc, target);
      expect(await inkAt(tester, pc, target, at, kind: PointerDeviceKind.stylus), at);
      pc.setWritingSize(WritingSize.medium);
      await tester.pump();
      expect(pc.quickSettings.touchWriting, isFalse);
      final ink = pc.inkFor(PracticeSlot.target);
      final before = ink.strokes.length;
      await tester.tapAt(boxCentre(tester, pc, target));
      await tester.tapAt(boxCentre(tester, pc, slot('slot-known'), PracticeSlot.known));
      expect(ink.strokes, hasLength(before));
      expect(pc.inkFor(PracticeSlot.known).strokes, isEmpty);
      expect(pc.observedInput, InputClass.fine);
      pc.setTouchWriting(true);
      await tester.pump();
      await tester.tapAt(boxCentre(tester, pc, target));
      expect(pc.observedInput, InputClass.coarse);
      await tester.pump();
    });

    for (final (name, size) in [('phone', phone), ('phone landscape', phoneLandscape), ('laptop', laptop)]) {
      for (final inset in [0.0, 47.0]) {
        testWidgets('$name, top inset $inset: the ink point is the touch point', (tester) async {
          final pc = await card(tester, size, topInset: inset);
          final f = slot('slot-target');
          final r = tester.getRect(f);
          final at = boxCentre(tester, pc, f);
          expect(await inkAt(tester, pc, f, at) - at, Offset.zero);
          // The slot did not move while the stroke was written.
          expect(tester.getRect(f), r);
        });
      }
    }

    testWidgets('with a top inset, the page sits below the inset and touches still match', (tester) async {
      final pc0 = await card(tester, phone);
      final r0 = tester.getRect(find.byType(PaperPage));
      await tester.pumpWidget(const SizedBox());
      final pc = await card(tester, phone, topInset: 47);
      final r = tester.getRect(find.byType(PaperPage));
      expect(r.top, greaterThanOrEqualTo(math.max(47, r0.top)), reason: 'SafeArea keeps the notebook out from under the status bar');
      final at = boxCentre(tester, pc, slot('slot-target'));
      expect(await inkAt(tester, pc, slot('slot-target'), at) - at, Offset.zero);
      expect(pc0, isNotNull);
    });

    testWidgets('the known slot (shown) and the collapsed layout both map touches exactly', (tester) async {
      final pc = await card(tester, phone, known: true);
      final k = slot('slot-known');
      final atK = boxCentre(tester, pc, k, PracticeSlot.known);
      expect(await inkAt(tester, pc, k, atK, which: PracticeSlot.known) - atK, Offset.zero);
      final t = slot('slot-target');
      final atT = boxCentre(tester, pc, t);
      expect(await inkAt(tester, pc, t, atT) - atT, Offset.zero);
    });

    testWidgets('cover-write-compare: covering the model on pen-down does not move the slot', (tester) async {
      final pc = await card(tester, phone, level: learning.Assistance.coverWriteCompare);
      final f = slot('slot-target');
      final r = tester.getRect(f);
      final at = boxCentre(tester, pc, f);
      expect(await inkAt(tester, pc, f, at) - at, Offset.zero);
      expect(pc.cwcCovered, isTrue);
      expect(tester.getRect(f), r);
    });

    testWidgets('a first touch on a laptop does not resize the box under it (next card does)', (tester) async {
      final pc = await card(tester, laptop);
      final f = slot('slot-target');
      final before = pc.inkFor(PracticeSlot.target).frame!;
      final at = boxCentre(tester, pc, f);
      expect(await inkAt(tester, pc, f, at) - at, Offset.zero);
      expect(pc.observedInput, InputClass.coarse);
      expect(pc.inkFor(PracticeSlot.target).frame!.width, before.width, reason: 'latched while ink is on the slot');
    });
  });

  group('physical writing size', () {
    double side(PracticeController pc) => pc.inkFor(PracticeSlot.target).frame!.height;

    /// The page-filling lesson box of a surface of [s] (`slotFrame` before
    /// physical sizing: 90% of the height, or the width less the padding).
    double fillSide(Size s) => math.min(s.height * 0.9, s.width - s.height * 0.1);

    testWidgets('phone 390×844: the finger cell fills the slot as before', (tester) async {
      final pc = await card(tester, phone);
      final r = surfaceOf(tester, slot('slot-target'));
      expect(side(pc), closeTo(fillSide(r.size), 0.01));
      expect(side(pc), greaterThan(200));
    });

    for (final (name, size, scale) in [
      ('phone', phone, 1.0),
      ('tablet', tablet, 0.55),
      ('laptop', laptop, 0.55),
    ]) {
      testWidgets('$name: brush follows the input class', (tester) async {
        final pc = await card(tester, size);
        final surface = tester.widget<InkSurface>(
          find.descendant(of: slot('slot-target'), matching: find.byType(InkSurface)),
        );
        final defaults = ScriptStyle.defaultBrushSize(pc.card!.target.brushKind);
        expect(surface.brush.size, closeTo(defaults * scale, 0.01));
      });
    }

    testWidgets('laptop: a smaller writing size gets a finer pen tip', (tester) async {
      double tip() => tester
          .widget<InkSurface>(find.descendant(of: slot('slot-target'), matching: find.byType(InkSurface)))
          .brush
          .size;
      await card(tester, laptop, writingSize: 'large');
      final large = tip();
      await tester.pumpWidget(const SizedBox());
      await card(tester, laptop, writingSize: 'small');
      expect(tip(), lessThan(large));
    });

    testWidgets('phone landscape 844×390 is unchanged too', (tester) async {
      final pc = await card(tester, phoneLandscape);
      final r = surfaceOf(tester, slot('slot-target'));
      expect(side(pc), closeTo(fillSide(r.size), 0.01));
    });

    for (final size in [laptop, laptop14, tablet]) {
      testWidgets('${size.width.toInt()}×${size.height.toInt()}: a ≈37.5 mm cell (142 px), not the page', (tester) async {
        final pc = await card(tester, size);
        expect(side(pc), closeTo(37.5 * 96 / 25.4, 0.5));
        final r = tester.getRect(slot('slot-target'));
        expect(r.height, lessThan(200), reason: 'the slot takes whole lines around the cell, not the page');
      });
    }

    testWidgets('laptop: at most half of the old page-filling cell', (tester) async {
      final pc = await card(tester, laptop, writingSize: 'large');
      expect(side(pc), closeTo(42 * 96 / 25.4, 0.5));
      // The old cell filled the 434 px slot: 0.9 × 434 ≈ 390 px.
      expect(side(pc), lessThan(390 / 2));
    });

    testWidgets('writing size small on a laptop: 22 mm', (tester) async {
      final pc = await card(tester, laptop, writingSize: 'small');
      expect(side(pc), closeTo(22 * 96 / 25.4, 0.5));
    });

    testWidgets('writing size medium on a phone: smaller than the filling cell', (tester) async {
      final pc = await card(tester, phone, writingSize: 'medium');
      expect(side(pc), closeTo(42 * 96 / 25.4, 0.5));
    });

    testWidgets('the quick settings sheet offers the writing size', (tester) async {
      final pc = await card(tester, laptop);
      await tester.tap(find.byKey(const Key('practice-quick')));
      await tester.pumpAndSettle();
      final small = find.byKey(const Key('quick-writing-size-small'));
      expect(small, findsOneWidget);
      await tester.tap(small);
      await tester.pump(const Duration(milliseconds: 100));
      expect(pc.quickSettings.writingSize, WritingSize.small);
    });
  });

  testWidgets('the tap that closes Quick Settings does not ink the slot beneath', (tester) async {
    final pc = await card(tester, phone);
    final ink = pc.inkFor(PracticeSlot.target);
    final r = surfaceOf(tester, slot('slot-target'));
    await tester.tap(find.byKey(const Key('practice-quick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-settings-sheet')), findsOneWidget);
    // Tap the dimmed lower half of the pad, over the writing slot.
    final sheet = tester.getRect(
      find.ancestor(of: find.byKey(const Key('quick-settings-sheet')), matching: find.byType(PaperPage)).first,
    );
    final below = Offset(r.center.dx, (math.max(r.top, sheet.bottom) + r.bottom) / 2);
    expect(
      r.contains(below) && !sheet.contains(below),
      isTrue,
      reason: 'the tap is over the slot, below the sheet ($r, $sheet)',
    );
    await tester.tapAt(below);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-settings-sheet')), findsNothing);
    expect(ink.strokes, isEmpty);
    expect(ink.activeStroke, isNull);
  });

  test('web/index.html restores viewport-fit=cover after the engine replaces the viewport tag', () {
    final html = File('web/index.html').readAsStringSync();
    expect(html, contains('viewport-fit=cover'));
    expect(html, contains('MutationObserver(fix)'));
    expect(html, contains("'viewport-fit': 'cover'"));
    expect(html, isNot(contains('content="black-translucent"')));
  });
}
