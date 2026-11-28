// Renders UX screenshots into docs/ux/ (not part of the test suite):
//   flutter test tool/ux_shots/ux_shots_test.dart --update-goldens
// Native-script fonts are not bundled yet, so Arabic/CJK/Hebrew render as
// boxes in these offline shots.
import 'package:escriba/app/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart';

void main() {
  setUpAll(loadUiFonts);

  Future<void> shot(WidgetTester tester, Size size, String name, {String? tab, double? flipAt}) async {
    await pumpApp(tester, size);
    if (tab != null) {
      await tester.tap(find.byKey(Key('tab-$tab')));
      if (flipAt != null) {
        await tester.pump();
        await tester.pump(Duration(milliseconds: (700 * flipAt).round()));
      } else {
        await finishFlip(tester);
      }
    }
    await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/$name.png'));
  }

  const ipad = Size(1366, 1024), phone = Size(390, 844);
  testWidgets('ipad practice', (t) => shot(t, ipad, 'ipad-landscape-practice'));
  testWidgets('ipad languages', (t) => shot(t, ipad, 'ipad-landscape-languages', tab: 'languages'));
  testWidgets('ipad alphabets', (t) => shot(t, ipad, 'ipad-landscape-alphabets', tab: 'alphabets'));
  testWidgets('ipad progress', (t) => shot(t, ipad, 'ipad-landscape-progress', tab: 'progress'));
  testWidgets('ipad settings', (t) => shot(t, ipad, 'ipad-landscape-settings', tab: 'settings'));
  testWidgets('ipad flip', (t) => shot(t, ipad, 'ipad-landscape-flip', tab: 'progress', flipAt: 0.35));
  testWidgets('phone practice', (t) => shot(t, phone, 'phone-portrait-practice'));
  testWidgets('phone languages', (t) => shot(t, phone, 'phone-portrait-languages', tab: 'languages'));
  testWidgets('phone settings', (t) => shot(t, phone, 'phone-portrait-settings', tab: 'settings'));
  testWidgets('phone flip', (t) => shot(t, phone, 'phone-portrait-flip', tab: 'alphabets', flipAt: 0.3));
}
