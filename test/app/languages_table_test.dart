// The table "I understand | Language | I'm learning" (openspec change
// language-pairs-and-latin, group 3).
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/notebook/pages/practice_page.dart' show FitLine;
import 'package:escriba/storage/storage.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts, openTab;
import 'app_helpers.dart';
import 'stored_profiles_test.dart' show fixture;

const tags = ['en', 'es', 'fr', 'ja', 'ar', 'zh-Hans', 'zh-Hant', 'ru', 'he', 'hi', 'ko'];

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  Future<RealLanguages> langs(Profile p) async => RealLanguages(await testServices(profile: p));

  group('view model', () {
    test('eleven rows in a fixed order, named in the first understood language', () async {
      final v = await langs(Profile.defaults().copyWith(knownLanguages: ['es', 'en']));
      expect([for (final r in v.rows) if (!r.beta) r.tag], tags);
      expect(v.rows.skip(tags.length).every((r) => r.beta && !r.learning), isTrue, reason: 'beta ones follow, all off');
      final ar = v.rows.firstWhere((r) => r.tag == 'ar');
      expect(ar.ownName, 'العربية');
      expect(ar.name, 'árabe');
      expect(ar.direction, TextDirection.rtl);
      expect(ar.scriptCode, 'Arab');
    });

    test('both ticks on one row hold', () async {
      final v = await langs(calibratedProfile(targets: ['cyrl']));
      v.setLearning('en', true);
      await pumpEventQueue();
      final en = v.rows.first;
      expect((en.understood, en.learning), (true, true));
      expect((await v.s.repo.loadProfile()).targetScripts, ['cyrl', 'latn-en']);
    });

    test('the last understood language stays ticked', () async {
      final v = await langs(Profile.defaults().copyWith(knownLanguages: ['fr', 'tlh']));
      v.setUnderstood('fr', false);
      expect(v.s.profile.knownLanguages, ['fr', 'tlh']);
      v.setUnderstood('en', true);
      v.setUnderstood('fr', false);
      expect(v.s.profile.knownLanguages, ['en', 'tlh']);
    });

    test('a language without explanations cannot be ticked, a stored one stays', () async {
      final v = await langs(Profile.defaults().copyWith(knownLanguages: ['en', 'ja']));
      expect(v.rows.firstWhere((r) => r.tag == 'ja').understood, isTrue);
      final ko = v.rows.firstWhere((r) => r.tag == 'ko');
      expect(ko.canUnderstand, isFalse);
      expect(ko.note, isNotNull);
      v.setUnderstood('ko', true);
      expect(v.s.profile.knownLanguages, ['en', 'ja']);
    });

    test('an upgraded profile shows the ticks it had', () async {
      final v = await langs(Profile.fromJson(fixture('profile_v2')));
      expect([for (final r in v.rows) if (r.understood) r.tag], ['en', 'es', 'fr']);
      expect([for (final r in v.rows) if (r.learning) r.tag], ['ar', 'ru']);
    });

    test('learn all ticks every language not understood', () async {
      final v = await langs(Profile.defaults().copyWith(knownLanguages: ['en'], targetScripts: ['xx']));
      v.learnAllLanguages();
      expect([for (final r in v.rows) if (r.learning) r.tag], tags.skip(1));
      expect(v.s.profile.targetScripts, contains('xx'));
    });
  });

  testWidgets('ticking both boxes of a row is stored', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']).copyWith(knownLanguages: ['en']));
    await pumpReal(tester, const Size(390, 844), s);
    await openTab(tester, 'languages');
    await tester.tap(find.byKey(const Key('understand-box-fr')));
    await tester.tap(find.byKey(const Key('learn-box-fr')));
    await tester.pump(const Duration(milliseconds: 400));
    final p = await s.repo.loadProfile();
    expect(p.knownLanguages, ['en', 'fr']);
    expect(p.targetScripts, ['cyrl', 'latn-fr']);
  });

  testWidgets('beta languages stand apart under a red warning, and can be ticked', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']).copyWith(knownLanguages: ['en']));
    await pumpReal(tester, const Size(390, 844), s);
    await openTab(tester, 'languages');
    final warning = find.byKey(const Key('beta-warning'));
    await tester.ensureVisible(warning);
    await tester.pump();
    expect(tester.widget<HandText>(warning).color, NotebookPalette.redPen);
    for (final l in s.catalog.languages.where((l) => l.beta)) {
      final row = find.byKey(Key('language-row-${l.tag}'));
      await tester.ensureVisible(row);
      await tester.pump();
      expect(tester.getRect(row).top, greaterThan(tester.getRect(warning).bottom - 1), reason: l.tag);
    }
    await tester.ensureVisible(find.byKey(const Key('learn-box-el')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('learn-box-el')));
    await tester.pump(const Duration(milliseconds: 400));
    expect((await s.repo.loadProfile()).targetScripts, ['cyrl', 'grek']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with nothing to learn, Practice and Alphabets lead to the Languages page', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: []));
    await pumpReal(tester, const Size(390, 844), s);
    expect(find.byKey(const Key('nothing-to-learn')), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-languages')));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(const Key('language-table-header')), findsOneWidget);
    await openTab(tester, 'alphabets');
    expect(find.byKey(const Key('nothing-to-learn')), findsOneWidget);
    await openTab(tester, 'progress');
    expect(tester.takeException(), isNull);
  });

  for (final size in const [
    Size(360, 640),
    Size(640, 360),
    Size(390, 844),
    Size(844, 390),
    Size(800, 1280),
    Size(1280, 720),
  ]) {
    testWidgets('layout at ${size.width.toInt()} × ${size.height.toInt()}', (tester) async {
      final s = await testServices(profile: calibratedProfile());
      await pumpReal(tester, size, s);
      await openTab(tester, 'languages');
      final header = find.byKey(const Key('language-table-header'));
      final headerRect = tester.getRect(header);
      final page = Offset.zero & size;
      for (final tag in tags) {
        final row = find.byKey(Key('language-row-$tag'));
        await tester.ensureVisible(row);
        await tester.pump();
        final box = tester.getRect(row);
        expect(box.top, greaterThanOrEqualTo(headerRect.bottom - .5), reason: '$tag under the header');
        expect(box.bottom, lessThanOrEqualTo(size.height), reason: tag);
        expect(tester.getRect(header), headerRect, reason: 'the header stays');
        for (final key in ['understand-box-$tag', 'learn-box-$tag']) {
          final r = tester.getRect(find.byKey(Key(key)));
          expect(r.width, greaterThanOrEqualTo(43.99), reason: key);
          expect(r.height, greaterThanOrEqualTo(43.99), reason: key);
          expect(page.contains(r.topLeft) && page.contains(r.bottomRight), isTrue, reason: key);
          for (final text in find.descendant(of: row, matching: find.byType(Text)).evaluate()) {
            final n = tester.getRect(find.byWidget(text.widget));
            expect(n.left >= r.right + 8 || n.right <= r.left - 8, isTrue, reason: '$key and its name');
          }
        }
        final name = tester.getRect(find.byKey(Key('language-name-$tag')));
        expect(name.width, greaterThanOrEqualTo(120), reason: tag);
        final learn = tester.getRect(find.byKey(Key('learn-box-$tag')));
        expect(box.right - name.right, lessThanOrEqualTo(math30(box.width) + .5), reason: 'tick column');
        expect(learn.right, lessThanOrEqualTo(box.right + .5));
      }
      // Nothing of the header is cut off.
      for (final t in tester.widgetList<Text>(find.descendant(of: header, matching: find.byType(Text)))) {
        if (t.maxLines != 1) continue;
        final e = find.descendant(of: header, matching: find.text(t.data!));
        expect(tester.getSize(e).width + .5, greaterThanOrEqualTo(FitLine.widthOf(t.data!, t.style!, TextDirection.ltr)));
      }
      expect(tester.takeException(), isNull);
    });
  }
}

double math30(double w) => w * 0.3 < 48 ? 48 : w * 0.3;
