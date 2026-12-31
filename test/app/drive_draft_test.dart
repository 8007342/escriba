// The Google Drive draft on the Settings page: shown, and nothing more.
import 'dart:io';

import 'package:escriba/app/platform/open_link_stub.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  final row = find.byKey(const Key('settings-drive-draft'), skipOffstage: false);

  for (final size in const [Size(1180, 820), Size(820, 1180), Size(390, 844)]) {
    testWidgets('an adult sees it, and a tap does nothing, at $size', (tester) async {
      openedLinks.clear();
      final semantics = tester.ensureSemantics();
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
      await pumpReal(tester, size, s);
      await tester.tap(find.byKey(const Key('tab-settings')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final before = tester.getRect(row);
      final page = tester.getRect(find.byKey(const Key('signature'), skipOffstage: false));
      for (final t in find.descendant(of: row, matching: find.byType(Text)).evaluate()) {
        final r = tester.getRect(find.byWidget(t.widget));
        expect(r.right, lessThanOrEqualTo(page.right), reason: 'it stays on the page');
      }
      expect(
        tester.getSemantics(row),
        isSemantics(label: 'Keep my progress in Google Drive, coming soon', hasEnabledState: true, isEnabled: false, hasTapAction: false),
      );

      // The page's scroll view answers any tap; the row adds nothing to what
      // a tap on bare writing does.
      Future<int> framesOf(Offset at) async {
        await tester.tapAt(at);
        return tester.pumpAndSettle();
      }

      final note = tester.getCenter(find.text('today everything stays on this device'));
      expect(await framesOf(before.center), await framesOf(note));
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.getRect(row), before);
      expect(openedLinks, isEmpty);
      semantics.dispose();
      s.dispose();
    });

    testWidgets('a child does not see it, at $size', (tester) async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']).copyWith(ageBand: AgeBand.child));
      await pumpReal(tester, size, s);
      await tester.tap(find.byKey(const Key('tab-settings')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('erase-item'), skipOffstage: false), findsOneWidget);
      expect(row, findsNothing);
      s.dispose();
    });
  }

  test('no sign-in code ships with the draft', () {
    final forbidden = RegExp(r'accounts\.google\.com|googleapis\.com|gsi/client|google_sign_in|client_secret');
    final files = [
      File('pubspec.yaml'),
      for (final dir in ['lib', 'web']) ...Directory(dir).listSync(recursive: true).whereType<File>(),
    ];
    expect(files.length, greaterThan(50));
    for (final f in files) {
      expect(String.fromCharCodes(f.readAsBytesSync()), isNot(contains(forbidden)), reason: f.path);
    }
  });
}
