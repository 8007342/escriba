// The end of the Settings page: what is beta, the signature and its link.
import 'package:escriba/app/platform/open_link_stub.dart';
import 'package:escriba/notebook/pages/signature.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  for (final size in const [Size(1180, 820), Size(820, 1180), Size(390, 844)]) {
    testWidgets('signed above the credits, with a link to a new tab, at $size', (tester) async {
      openedLinks.clear();
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
      await pumpReal(tester, size, s);
      await tester.tap(find.byKey(const Key('tab-settings')));
      await tester.pumpAndSettle();

      final link = find.byKey(const Key('signature-link'), skipOffstage: false);
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      expect(find.text('Made with love'), findsOneWidget);
      expect(find.text('by Tlatoāni'), findsOneWidget);
      final credits = find.text('Thanks to', skipOffstage: false);
      expect(tester.getTopLeft(credits).dy, greaterThan(tester.getBottomLeft(link).dy));

      // As wide as the notes above it, not indented a second time.
      expect(
        tester.getTopLeft(find.byKey(const Key('signature'))).dx,
        moreOrLessEquals(tester.getTopLeft(find.byKey(const Key('beta-languages'), skipOffstage: false)).dx, epsilon: 1),
      );

      // The version is written once, under the link.
      final version = find.byKey(const Key('app-version'));
      expect(find.textContaining('version ', skipOffstage: false), findsOneWidget);
      expect(tester.getTopLeft(version).dy, greaterThan(tester.getBottomLeft(find.text('tlatoani.net')).dy - 1));
      expect(tester.getBottomLeft(version).dy, lessThan(tester.getTopLeft(credits).dy));

      // Two links, each a finger wide and high, and apart.
      final github = find.byKey(const Key('github-link'));
      await Scrollable.ensureVisible(tester.element(github), alignment: 0.5);
      await tester.pumpAndSettle();
      final (a, b) = (tester.getRect(link), tester.getRect(github));
      for (final r in [a, b]) {
        expect(r.width, greaterThanOrEqualTo(44));
        expect(r.height, greaterThanOrEqualTo(44));
      }
      expect(a.overlaps(b), isFalse);
      expect(b.left, greaterThanOrEqualTo(tester.getRect(version).right - 0.01));
      expect(a.contains(tester.getCenter(find.text('tlatoani.net'))), isTrue);

      await tester.tap(link);
      expect(openedLinks, [Uri.parse('https://tlatoani.net')]);
      await tester.tapAt(b.topLeft + const Offset(1, 1));
      await tester.tapAt(b.bottomRight - const Offset(1, 1));
      expect(openedLinks.skip(1), List.filled(2, Uri.parse('https://github.com/8007342/escriba')));
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse, reason: 'an idle page renders no frames');
      s.dispose();
    });
  }

  test('the version line names the release and its day', () {
    expect(versionLine(version: '1.1.1+3', date: '2026-12-31'), 'version 1.1.1+3 · 2026-12-31');
    expect(versionLine(version: 'dev', date: ''), 'version dev');
  });

  testWidgets('only the author\'s languages are free of the beta note', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
    await pumpReal(tester, const Size(1180, 820), s);
    await tester.tap(find.byKey(const Key('tab-settings')));
    await tester.pumpAndSettle();
    String textOf(String key) {
      final row = tester.widget(find.byKey(Key(key), skipOffstage: false));
      return row is HandText ? row.text : '';
    }

    final beta = textOf('beta-languages');
    for (final name in ['Arabic', 'Hebrew', 'Japanese', 'Hindi']) {
      expect(beta, contains(name));
    }
    for (final name in ['English', 'Spanish', 'French']) {
      expect(beta, isNot(contains(name)));
      expect(find.textContaining(name, skipOffstage: false), findsWidgets);
    }
    s.dispose();
  });
}
