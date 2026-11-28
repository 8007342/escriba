import 'package:escriba/app/section.dart';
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
    expect(pageTitle(tester), 'Practice');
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
    expect(pageTitle(tester), 'Practice');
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
    await tester.tap(find.byKey(const Key('dogear-next')));
    await finishFlip(tester);
    expect(pageTitle(tester), 'Alphabets');
    await tester.tap(find.byKey(const Key('dogear-prev')));
    await finishFlip(tester);
    expect(pageTitle(tester), 'Practice');
  });

  testWidgets('reduce motion: tabs switch pages without a flip', (tester) async {
    await pumpApp(tester, const Size(1366, 1024), reduceMotion: true);
    await tester.tap(find.byKey(const Key('tab-progress')));
    await tester.pump();
    expect(find.byKey(const Key('page-flip-leaf')), findsNothing);
    expect(pageTitle(tester), 'Progress');
  });

  for (final size in const [Size(1024, 600), Size(1366, 1024), Size(360, 640), Size(800, 360)]) {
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
