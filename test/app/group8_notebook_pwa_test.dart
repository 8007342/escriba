import 'dart:convert';
import 'dart:io';

import 'package:escriba/app/platform/pwa_install.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/audio/audio.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  group('Exploratory AlphabetsPage detail strip (8.1)', () {
    testWidgets('tapping a glyph cell opens inline detail strip with audio and "practice this"', (tester) async {
      final speech = StubSpeechService();
      final s = await testServices(
        grader: FakeGrader(),
        profile: calibratedProfile(targets: ['arab']),
        speech: speech,
      );
      await pumpReal(tester, const Size(1280, 800), s);

      // Switch to Alphabets tab.
      await tester.tap(find.byKey(const Key('tab-alphabets')));
      await tester.pumpAndSettle();

      // Tap Arabic beh cell.
      final behCell = find.byKey(const Key('glyph-arab.beh'));
      expect(behCell, findsOneWidget);
      await tester.tap(behCell);
      await tester.pump();

      expect(find.byKey(const Key('alphabet-glyph-detail')), findsOneWidget);
      expect(find.byKey(const Key('alphabet-speak')), findsOneWidget);
      expect(find.byKey(const Key('alphabet-practice-this')), findsOneWidget);

      // Tap "hear it" -> triggers TTS.
      final beforeSpeak = speech.spoken.length;
      await tester.tap(find.byKey(const Key('alphabet-speak')));
      await tester.pump();
      expect(speech.spoken.length, greaterThan(beforeSpeak));
    });
  });

  group('Local-only personal hand adapter & opt-in CC0 stroke export (8.3)', () {
    test('LocalHandAdapter exports scrubbed CC0 NDJSON with normalized strokes and zero personal IDs/timestamps', () {
      final adapter = LocalHandAdapter();
      adapter.record(
        script: 'hang',
        targetGlyph: 'ㄱ',
        strokes: [
          const GradingStroke([
            GPoint(120, 80, tMicros: 999999, pressure: 0.8),
            GPoint(220, 80, tMicros: 1200000, pressure: 0.7),
            GPoint(220, 180, tMicros: 1500000, pressure: 0.6),
          ]),
        ],
      );
      final ndjson = adapter.exportCc0Ndjson();
      expect(ndjson, isNotEmpty);
      final obj = jsonDecode(ndjson) as Map<String, dynamic>;
      expect(obj['license'], 'CC0-1.0');
      expect(obj['script'], 'hang');
      expect(obj['targetGlyph'], 'ㄱ');
      expect(obj.keys.toSet(), {'license', 'script', 'targetGlyph', 'strokes'});
      final st = ((obj['strokes'] as List).first as List);
      for (final pt in st) {
        final x = (pt[0] as num).toDouble();
        final y = (pt[1] as num).toDouble();
        expect(x, inInclusiveRange(0.0, 1.0));
        expect(y, inInclusiveRange(0.0, 1.0));
      }
    });

    test('RealSettings exportAnonymousStrokes saves scrubbed NDJSON locally without network upload', () async {
      final s = await testServices(profile: calibratedProfile(targets: ['hang']));
      await s.recordPersonalHand('hang', 'ㄱ', [
        const GradingStroke([GPoint(10, 10), GPoint(90, 10), GPoint(90, 90)]),
      ]);
      String? savedName;
      String? savedText;
      final settings = RealSettings(
        s,
        save: (name, text) async {
          savedName = name;
          savedText = text;
          return true;
        },
      );
      settings.exportAnonymousStrokes();
      await pumpEventQueue();
      expect(savedName, 'escriba-anonymous-strokes-cc0.ndjson');
      expect(savedText, contains('"license":"CC0-1.0"'));
      expect(settings.exportNote, contains('CC0'));
    });
  });

  group('PWA Icon Set & Web Install App Button (8.4)', () {
    test('all PWA PNG icons & favicon exist and match manifest.json', () {
      final manifest = jsonDecode(File('web/manifest.json').readAsStringSync()) as Map<String, dynamic>;
      expect(manifest['name'], 'Escriba');
      expect(manifest['display'], 'standalone');
      final icons = manifest['icons'] as List;
      expect(icons.length, greaterThanOrEqualTo(4));
      for (final icon in icons) {
        final src = (icon as Map)['src'] as String;
        final f = File('web/$src');
        expect(f.existsSync(), isTrue, reason: 'web/$src exists');
        final bytes = f.readAsBytesSync();
        // Valid PNG signature: 89 50 4E 47
        expect(bytes.sublist(0, 4), [0x89, 0x50, 0x4E, 0x47], reason: 'web/$src is valid PNG');
      }
      final fav = File('web/favicon.png');
      expect(fav.existsSync(), isTrue);
      expect(fav.readAsBytesSync().sublist(0, 4), [0x89, 0x50, 0x4E, 0x47]);

      final html = File('web/index.html').readAsStringSync();
      expect(html, contains('beforeinstallprompt'));
      expect(html, contains('__escribaPwa'));
    });

    testWidgets('SettingsPage surfaces tactile "install Escriba app" button when installable and hides after install', (
      tester,
    ) async {
      final pwa = PwaInstallBridge(canInstall: true);
      final s = await testServices(
        profile: calibratedProfile(targets: ['cyrl']),
        pwaInstall: pwa,
      );
      await pumpReal(tester, const Size(1280, 800), s);

      await tester.tap(find.byKey(const Key('tab-settings')));
      await tester.pumpAndSettle();

      final btn = find.byKey(const Key('pwa-install-btn'));
      expect(btn, findsOneWidget);
      expect(find.byKey(const Key('export-strokes-cc0')), findsOneWidget);
      expect(find.byKey(const Key('setting-local-adapt')), findsOneWidget);

      await tester.tap(btn);
      await tester.pumpAndSettle();
      expect(pwa.promptCount, 1);
      expect(find.byKey(const Key('pwa-install-btn')), findsNothing, reason: 'hides automatically after install');
    });
  });
}
