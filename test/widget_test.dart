import 'package:escriba/app/section.dart';
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/paper_painter.dart';
import 'package:escriba/notebook_ui/theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadUiFonts);

  testWidgets('landscape: a two-page spread with the spiral down the middle', (tester) async {
    await pumpApp(tester, const Size(1366, 1024));
    expect(find.byKey(const Key('page-left')), findsOneWidget);
    expect(find.byKey(const Key('page-right')), findsOneWidget);
    expect(find.byKey(const Key('page-single')), findsNothing);
    final left = tester.getRect(find.byKey(const Key('page-left')));
    final right = tester.getRect(find.byKey(const Key('page-right')));
    final spiral = tester.getRect(find.byKey(const Key('spiral')));
    expect((spiral.center.dx - left.right).abs(), lessThan(2));
    expect((left.right - right.left).abs(), lessThan(1));
    expect(pageTitle(tester), 'trace a letter');
  });

  testWidgets('portrait: one page with the spiral on its left edge', (tester) async {
    await pumpApp(tester, const Size(768, 1024));
    expect(find.byKey(const Key('page-single')), findsOneWidget);
    expect(find.byKey(const Key('page-left')), findsNothing);
    final page = tester.getRect(find.byKey(const Key('page-single')));
    final spiral = tester.getRect(find.byKey(const Key('spiral')));
    expect(spiral.left, lessThan(page.left));
    expect(spiral.center.dx, lessThan(page.left + 20));
  });

  testWidgets('every section has a sticky tab on the page edge', (tester) async {
    await pumpApp(tester, const Size(1366, 1024));
    final right = tester.getRect(find.byKey(const Key('page-right')));
    for (final s in Section.values) {
      final tab = tester.getRect(find.byKey(Key('tab-${s.name}')));
      expect(tab.right, greaterThan(right.right), reason: s.name);
    }
  });

  testWidgets('a tab turns the page with a flip and lands on its section', (tester) async {
    await pumpApp(tester, const Size(1366, 1024));
    await tester.tap(find.byKey(const Key('tab-alphabets')));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('page-flip-leaf')), findsOneWidget);
    await finishFlip(tester);
    expect(find.byKey(const Key('page-flip-leaf')), findsNothing);
    expect(pageTitle(tester), 'Alphabets');

    // Backwards too.
    await openTab(tester, 'practice');
    expect(pageTitle(tester), 'trace a letter', reason: 'the open card names itself');
  });

  testWidgets('portrait flip lands on the right page', (tester) async {
    await pumpApp(tester, const Size(360, 640));
    await tester.tap(find.byKey(const Key('tab-settings')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byKey(const Key('page-flip-leaf')), findsOneWidget);
    await finishFlip(tester);
    expect(pageTitle(tester), 'Settings');
  });

  testWidgets('dog-eared corner turns to the next section', (tester) async {
    await pumpApp(tester, const Size(1366, 1024));
    // None where the palm rests on an open card.
    expect(find.byKey(const Key('dogear-next')), findsNothing);
    await openTab(tester, 'alphabets');
    await tester.tap(find.byKey(const Key('dogear-next')));
    await finishFlip(tester);
    expect(pageTitle(tester), 'Languages');
    await tester.tap(find.byKey(const Key('dogear-prev')));
    await finishFlip(tester);
    expect(pageTitle(tester), 'Alphabets');
  });

  testWidgets('reduce motion: tabs switch pages without a flip', (tester) async {
    await pumpApp(tester, const Size(1366, 1024), reduceMotion: true);
    await tester.tap(find.byKey(const Key('tab-progress')));
    await tester.pump();
    expect(find.byKey(const Key('page-flip-leaf')), findsNothing);
    expect(pageTitle(tester), 'Progress');
  });

  // Fill the screen: only a thin desk margin, room for the sticky tabs.
  for (final size in const [Size(1280, 720), Size(1920, 1080), Size(2560, 1080), Size(1024, 600)]) {
    testWidgets('landscape fills the screen at $size', (tester) async {
      await pumpApp(tester, size);
      final l = tester.getRect(find.byKey(const Key('page-left')));
      final r = tester.getRect(find.byKey(const Key('page-right')));
      final layout = NotebookLayout.of(size);
      expect(l.left, lessThanOrEqualTo(28), reason: 'thin desk margin and cover edge on the left');
      expect(size.width - r.right, lessThanOrEqualTo(layout.tabProtrude + 14), reason: 'only the tabs on the right');
      expect(l.top, lessThan(66), reason: 'a fingertip of tabs');
      expect(size.height - l.bottom, lessThan(48));
      expect((l.width - r.width).abs(), lessThan(1));
      // Every tab is fully on screen, and the ruling scales with the page.
      for (final s in Section.values) {
        final tab = tester.getRect(find.byKey(Key('tab-${s.name}')));
        expect(tab.right, lessThanOrEqualTo(size.width), reason: s.name);
      }
      final m = RuleMetrics.forPage(r.size);
      expect(r.height / m.lineSpacing, inInclusiveRange(18, 23), reason: 'about 21 lines a page');
    });
  }

  for (final size in const [Size(800, 1280), Size(390, 844), Size(768, 1024)]) {
    testWidgets('portrait at $size: a notebook folded back, one page filling the screen', (tester) async {
      await pumpApp(tester, size);
      expect(find.byKey(const Key('page-single')), findsOneWidget);
      expect(find.byKey(const Key('page-left')), findsNothing);
      final page = tester.getRect(find.byKey(const Key('page-single')));
      final spiral = tester.getRect(find.byKey(const Key('spiral')));
      expect(spiral.left, lessThan(page.left), reason: 'the spiral wraps round the left edge');
      expect(spiral.left, greaterThanOrEqualTo(0));
      expect(page.left, lessThan(36));
      expect(page.width, greaterThan(size.width * 0.82));
      expect(page.height, greaterThan(size.height * 0.9));
      // The folded-under back half peeks out below and right of the page.
      final cover = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((c) => c.painter)
          .whereType<CoverPainter>()
          .single;
      final back = cover.foldedBack!;
      expect(back.right, greaterThan(page.right));
      expect(back.bottom, greaterThan(page.bottom));
      expect(cover.stackRight, isFalse, reason: 'no open-book page stack when folded');
      for (final s in Section.values) {
        final tab = tester.getRect(find.byKey(Key('tab-${s.name}')));
        expect(tab.right, lessThanOrEqualTo(size.width), reason: s.name);
        expect(tab.left, lessThan(page.right), reason: '${s.name} tucked under the page');
      }
    });
  }

  for (final size in const [
    Size(1024, 600),
    Size(1366, 1024),
    Size(360, 640),
    Size(800, 360),
    Size(1280, 720),
    Size(1920, 1080),
    Size(800, 1280),
    Size(390, 844),
  ]) {
    testWidgets('no overflow on any page at $size', (tester) async {
      await pumpApp(tester, size);
      expect(tester.takeException(), isNull);
      for (final s in Section.values.skip(1)) {
        await openTab(tester, s.name);
        expect(tester.takeException(), isNull, reason: s.name);
        expect(pageTitle(tester), s.label);
      }
    });
  }
}
