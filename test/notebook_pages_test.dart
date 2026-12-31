import 'dart:math' as math;

import 'package:escriba/app/mock_view_models.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

void main() {
  setUpAll(loadUiFonts);

  testWidgets('Practice: Latin B → Cyrillic Б card with collapsed known slot', (tester) async {
    await pumpApp(tester, const Size(1366, 1024));
    expect(find.text('B · bé · be'), findsOneWidget);
    expect(find.text('Б'), findsWidgets);
    expect(find.text('бэ (be)'), findsOneWidget);
    expect(find.byKey(const Key('slot-known')), findsNothing);
    expect(find.byKey(const Key('slot-target')), findsOneWidget);
    expect(find.byKey(const Key('assistance-level')), findsOneWidget);
    expect(find.textContaining('(Cyrillic)'), findsWidgets);
  });

  testWidgets('Practice: check shows red-pen feedback; next card is Arabic with an RTL slot', (tester) async {
    await pumpApp(tester, const Size(1366, 1024));
    await tester.tap(find.byKey(const Key('practice-check')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('feedback')), findsOneWidget);
    expect(find.textContaining('1.4× the expected time'), findsOneWidget);
    await tester.tap(find.byKey(const Key('practice-next')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('slot-target-rtl')), findsOneWidget);
    expect(find.byKey(const Key('feedback')), findsNothing);
  });

  testWidgets('Practice portrait: prompt on top, writing below', (tester) async {
    await pumpApp(tester, const Size(360, 640));
    final target = tester.getRect(find.byKey(const Key('target-glyph')));
    final slot = tester.getRect(find.byKey(const Key('slot-target')));
    // The slot is the box and the tenth of its height around it that is read.
    expect(target.bottom, lessThanOrEqualTo(slot.top + slot.height / 12 + 0.01));
  });

  testWidgets('Languages: tick by tap and by a drawn stroke', (tester) async {
    final vms = await pumpApp(tester, const Size(1366, 1024));
    await openTab(tester, 'languages');
    final langs = vms.languages as MockLanguages;
    expect(langs.rows.firstWhere((o) => o.tag == 'es').understood, isFalse);

    await tester.tap(find.byKey(const Key('understand-box-es')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(langs.rows.firstWhere((o) => o.tag == 'es').understood, isTrue);

    final r = tester.getRect(find.byKey(const Key('learn-box-fr')));
    await drawStroke(tester, [
      r.topLeft + Offset(r.width * .15, r.height * .5),
      r.topLeft + Offset(r.width * .4, r.height * .85),
      r.topLeft + Offset(r.width * .95, r.height * .05),
    ], kind: PointerDeviceKind.stylus);
    expect(langs.rows.firstWhere((o) => o.tag == 'fr').learning, isTrue);

    // Unticking a target keeps it listed (progress is kept).
    await tester.tap(find.byKey(const Key('learn-box-ru')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(langs.rows.firstWhere((o) => o.tag == 'ru').learning, isFalse);
    expect(find.byKey(const Key('language-row-ru')), findsOneWidget);
  });

  testWidgets('Settings: erasing needs a cross-out AND the "yes, really" tick', (tester) async {
    final vms = await pumpApp(tester, const Size(1366, 1024));
    await openTab(tester, 'settings');
    final settings = vms.settings as MockSettings;

    // No confirm box until the item is crossed out; a tap does not cross it.
    expect(find.byKey(const Key('erase-confirm')), findsNothing);
    await tester.tap(find.byKey(const Key('erase-item')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('erase-confirm')), findsNothing);

    final r = tester.getRect(find.text('Erase all my data'));
    await tester.dragFrom(r.centerLeft + const Offset(2, 0), Offset(r.width + 4, -2));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('erase-confirm')), findsOneWidget);
    expect(settings.erased, 0, reason: 'crossing out alone must not erase');

    // Changing your mind: strike again restores it, confirm disappears.
    await tester.dragFrom(r.centerLeft + const Offset(2, 0), Offset(r.width + 4, -2));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('erase-confirm')), findsNothing);

    await tester.dragFrom(r.centerLeft + const Offset(2, 0), Offset(r.width + 4, -2));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('erase-confirm-box')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(settings.erased, 1);
    expect(find.byKey(const Key('erased-note')), findsOneWidget);
  });

  testWidgets('Settings: toggles are ticks; the speed is only told', (tester) async {
    final vms = await pumpApp(tester, const Size(1366, 1024));
    await openTab(tester, 'practice-eye');
    expect(vms.practice.quickSettings.calligraphyFeedback, isTrue);
    await tester.tap(find.byKey(const Key('quick-calligraphy-box')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(vms.practice.quickSettings.calligraphyFeedback, isFalse, reason: 'on by default; the tick turns it off');
    await openTab(tester, 'settings');
    expect(find.text('about 38 letters/min'), findsOneWidget);
    expect(find.byKey(const Key('recalibrate')), findsNothing);
  });

  testWidgets('Alphabets: circling a script opens its page; thumbs vote', (tester) async {
    final vms = await pumpApp(tester, const Size(1366, 1024));
    await openTab(tester, 'alphabets');
    expect(find.byKey(const Key('glyph-ru-0')), findsOneWidget);
    final r = tester.getRect(find.byKey(const Key('script-ar')));
    await drawStroke(tester, [
      for (var i = 0; i <= 24; i++)
        r.center + Offset(r.width * 0.42 * _cos(i / 24 * 6.5), r.height * 0.4 * _sin(i / 24 * 6.5)),
    ]);
    expect(vms.alphabets.selectedId, 'ar');
    expect(find.byKey(const Key('glyph-ar-0')), findsOneWidget);
    await tester.tap(find.byKey(const Key('vote-up-ar-print')));
    await tester.pump();
    expect(vms.alphabets.styles.first.vote, isTrue);
  });
}

double _cos(double a) => _trig(a, true);
double _sin(double a) => _trig(a, false);
double _trig(double a, bool cos) => cos ? math.cos(a) : math.sin(a);
