// Renders the end of the Settings page into docs/ux:
//   flutter test --update-goldens tool/ux_shots/signature_shots_test.dart
import 'package:escriba/app/app.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  for (final (name, size) in const [('tablet-landscape', Size(1180, 820)), ('tablet-portrait', Size(820, 1180)), ('phone-portrait', Size(390, 844))]) {
    testWidgets('$name signature', (tester) async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
      await pumpReal(tester, size, s);
      await tester.tap(find.byKey(const Key('tab-settings')));
      await tester.pumpAndSettle();
      await Scrollable.ensureVisible(
        tester.element(find.byKey(const Key('signature'), skipOffstage: false)),
        alignment: 0.6,
      );
      await tester.pumpAndSettle();
      // Pictures are decoded outside the test's clock.
      final icon = find.descendant(of: find.byKey(const Key('github-link')), matching: find.byType(Image));
      await tester.runAsync(() => precacheImage(tester.widget<Image>(icon).image, tester.element(icon)));
      await tester.pumpAndSettle();
      await expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/$name-signature.png'));
      s.dispose();
    });
  }
}
