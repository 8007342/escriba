// Renders the page of Scribbles into docs/ux/:
//   flutter test tool/ux_shots/scribble_shots_test.dart --update-goldens
import 'package:escriba/app/app.dart';
import 'package:escriba/app/platform/share_image.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/grading/handwriting_grader.dart' show RefGlyphLoader;
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/page_riffle.dart';
import 'package:escriba/audio/audio.dart';
import 'package:escriba/grading/grading_core.dart' show InkHighlight, P2;
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:escriba/scribbles/spoken_place.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/grading/ref_loader_test.dart' show SpaFallbackBundle;
import '../../test/helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;
import '../../test/scribbles/scribble_app.dart';
import '../../test/scribbles/scribble_page_test.dart' show Shares;

/// What to do before the picture.
enum Then { nothing, tap, tapTwice, quiet, flash, spoken, guessed, demo, settings, right, ugly, closer, wrong, riffle, sounds, rightSounds, meaning, too }

void main() {
  setUpAll(() async {
    PictureSharing.instance = Shares();
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  Future<void> shot(
    WidgetTester tester,
    String name,
    Size size, {
    required String track,
    required String id,
    ScribbleHints hints = ScribbleHints.low,
    int seed = 1,
    ScribbleTask from = ScribbleTask.word,
    bool left = false,
    Then then = Then.nothing,
    String fits = '',
  }) async {
    // The system's larger, bold text: --dart-define=TEXT=1.35
    if (const String.fromEnvironment('TEXT') case final big when big.isNotEmpty) {
      tester.platformDispatcher
        ..textScaleFactorTestValue = double.parse(big)
        ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(boldText: true);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    }
    ScribbleController.source = FileScribbles(only: sentenceOf(id));
    final voice = StubSpeechService();
    final loader = RefGlyphLoader(bundle: SpaFallbackBundle());
    final s = (await tester.runAsync(() => testServices(
      refFinder: loader.find,
      speech: voice,
      grader: FakeGrader(
        legible: !const [Then.wrong, Then.ugly, Then.closer, Then.too].contains(then),
        even: 0.97,
        highlight: then != Then.ugly ? null : (strokes) => InkHighlight(extra: [[for (final p in strokes.last.points.skip(strokes.last.points.length ~/ 2)) P2(p.x, p.y)]]),
      )..canBeRead = then == Then.ugly
        ..reads = {if (then == Then.too) fits}
        ..otherCase = {if (fits == 'Soccer') fits: const [0]},
      profile: calibratedProfile(targets: [track]).copyWith(
        settings: {ScribbleKeys.deck: {'seed': seed}, ScribbleKeys.from: from.name,
          // READ=20: as if that many answers had been read.
          if (const int.fromEnvironment('READ') > 0)
            ScribbleKeys.read: {id.split('.').first: {'ok': const int.fromEnvironment('READ')}},
        },
      ),
    )))!;
    final vms = await pumpReal(tester, size, s);
    if (left || const bool.fromEnvironment('LEFT')) vms.practice.setPen(const PenSettings(leftHanded: true));
    final c = scribblesOf(vms)..hints = hints;
    await tester.pump(const Duration(milliseconds: 100));
    await toScribble(tester);
    if (from == ScribbleTask.sentence) {
      // Whether one fits is known once a page was laid out.
      for (var i = 0; i < 12 && !c.sentence!.isWhole; i++) {
        c.next();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
    if (then == Then.closer) {
      await writeInBox(tester, c, at: .3);
      await tester.tap(find.byKey(const Key('practice-check')));
      await tester.pump();
    }
    if ((then == Then.sounds || then == Then.rightSounds) && find.byKey(const Key('scribble-sounds')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('scribble-sounds')));
      await tester.pump();
    }
    if (const [Then.right, Then.ugly, Then.wrong, Then.riffle, Then.rightSounds, Then.meaning, Then.too].contains(then)) {
      for (var i = 0; i < c.cells.length; i++) {
        await writeInBox(tester, c, at: .3, cell: i);
        await writeInBox(tester, c, at: .55, cell: i);
      }
      await check(tester);
      await tester.pump(const Duration(milliseconds: 1500));
    }
    // Some have none: a translation would mislead.
    if (then == Then.meaning && find.byKey(const Key('scribble-meaning')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('scribble-meaning')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }
    if (then == Then.too) {
      // The voice at the learner's own word.
      final text = spokenText(c.said!), at = text.indexOf(fits);
      voice.spokenRange.value = SpokenRange(text, at, at + fits.length);
      await tester.pump();
    }
    if (then == Then.spoken || then == Then.guessed) {
      final text = spokenText(c.sentence!), words = RegExp(r'\S+').allMatches(text).toList(), w = words[words.length ~/ 2];
      voice.spokenRange.value = SpokenRange(text, w.start, w.end, certain: then == Then.spoken);
      await tester.pump();
    }
    Finder icon() => find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('hint-icon-'));
    for (var n = switch (then) { Then.tap => 1, Then.tapTwice => 2, _ => 0 }; n > 0; n--) {
      await tester.tap(icon().first);
      await tester.pump();
      await tester.pump(const Duration(seconds: 6));
    }
    if (then == Then.quiet || then == Then.flash) {
      await tester.pump(c.flow.calm);
      // In the middle of fading in.
      await tester.pump(const Duration(milliseconds: 1100));
    }
    if (then == Then.flash) {
      await tester.pump(c.flow.calm * 1.25 - const Duration(milliseconds: 800));
      await tester.pump(const Duration(milliseconds: 200));
    }
    if (then == Then.demo) {
      for (var i = 0; i < 4000 && !c.hint.strokes; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1)));
        await tester.pump(const Duration(milliseconds: 50));
      }
      // Fitted to the model by now.
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump();
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
    }
    if (then == Then.settings) {
      tester.state<NotebookState>(find.byType(Notebook)).openPracticeLeaf(PracticeLeaf.ideas);
      await finishFlip(tester);
    }
    if (then == Then.riffle) {
      await tester.tap(find.byKey(const Key('scribble-corner')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(PageRiffle), findsOneWidget);
    }
    await expectLater(find.byType(EscribaApp), matchesGoldenFile('${const String.fromEnvironment('DIR', defaultValue: '../../docs/ux')}/scribble-$name.png'));
    await closeApp(tester, s);
  }

  const shots = String.fromEnvironment('IDS');
  if (shots.isNotEmpty) {
    // Any sentences: --dart-define=IDS=track:id,track:id, and HINTS=full,
    // FROM=words, THEN=spoken, SEED=3
    final hints = ScribbleHints.values.byName(const String.fromEnvironment('HINTS', defaultValue: 'off'));
    final from = ScribbleTask.values.byName(const String.fromEnvironment('FROM', defaultValue: 'word'));
    final then = Then.values.byName(const String.fromEnvironment('THEN', defaultValue: 'nothing'));
    const seed = int.fromEnvironment('SEED', defaultValue: 1);
    for (final x in shots.split(',')) {
      final [track, id] = x.split(':');
      for (final (n, size) in [('ipad', ipad), ('portrait', portrait), ('phone', phone), ('side', const Size(844, 390))]) {
        testWidgets('$id $n', (t) => shot(t, 'try-$id-$n', size, track: track, id: id, hints: hints, from: from, seed: seed, then: then));
      }
    }
    return;
  }
  const es = 'latn-es', en = 'latn-en', ar = 'arab', he = 'hebr', ja = 'jpan';
  testWidgets('landscape', (t) => shot(t, 'landscape', ipad, track: es, id: 'es.holidays.8', hints: ScribbleHints.full));
  testWidgets('portrait', (t) => shot(t, 'portrait', portrait, track: es, id: 'es.weather.6', hints: ScribbleHints.full, seed: 4));
  testWidgets('phone', (t) => shot(t, 'phone', phone, track: es, id: 'es.numbers_math.2', hints: ScribbleHints.full));
  for (final (n, size) in [('landscape', ipad), ('portrait', portrait), ('phone', phone)]) {
    for (final then in [Then.nothing, Then.tap, Then.tapTwice, Then.quiet]) {
      testWidgets('$n over time: ${then.name}', (t) => shot(t, '$n-time-${then.index}', size, track: es, id: 'es.weather.6', hints: ScribbleHints.off, seed: 3, then: then));
    }
  }
  testWidgets('ugly, but readable', (t) => shot(t, 'phone-ugly', phone, track: es, id: 'es.home.5', hints: ScribbleHints.off, then: Then.ugly));
  testWidgets('a second look', (t) => shot(t, 'phone-closer', phone, track: es, id: 'es.home.5', hints: ScribbleHints.off, then: Then.closer));
  testWidgets('another word that fits', (t) => shot(t, 'landscape-too', ipad, track: en, id: 'en.people_family.4', hints: ScribbleHints.off, then: Then.too, fits: 'sibling'));
  testWidgets('another word that fits, upright', (t) => shot(t, 'portrait-too', portrait, track: es, id: 'es.cooking.3', hints: ScribbleHints.off, then: Then.too, fits: 'trastes'));
  testWidgets('another word that fits, its capital missing', (t) => shot(t, 'phone-too-case', phone, track: en, id: 'en.sports.2', hints: ScribbleHints.off, then: Then.too, fits: 'Soccer'));
  testWidgets('another word that fits, on a phone', (t) => shot(t, 'phone-too', phone, track: en, id: 'en.business.4', hints: ScribbleHints.off, then: Then.too, fits: 'conference'));
  testWidgets('left hand', (t) => shot(t, 'landscape-left-hand', ipad, track: en, id: 'en.gardening.1', left: true, then: Then.right));
  testWidgets('arabic', (t) => shot(t, 'landscape-arabic', ipad, track: ar, id: 'ar.travel_places.15'));
  testWidgets('hebrew', (t) => shot(t, 'phone-hebrew', phone, track: he, id: 'he.clothing.2'));
  testWidgets('japanese', (t) => shot(t, 'portrait-japanese', portrait, track: ja, id: 'ja.sports.4', hints: ScribbleHints.full));
  testWidgets('korean', (t) => shot(t, 'landscape-korean', ipad, track: 'hang', id: 'ko.countries.6'));
  testWidgets('korean upright', (t) => shot(t, 'portrait-korean', portrait, track: 'hang', id: 'ko.travel_places.19'));
  testWidgets('korean on a phone', (t) => shot(t, 'phone-korean', phone, track: 'hang', id: 'ko.food.19'));
  testWidgets('right', (t) => shot(t, 'portrait-right', portrait, track: en, id: 'en.chemistry.18', then: Then.right, seed: 2));
  testWidgets('right on a phone', (t) => shot(t, 'phone-right', phone, track: es, id: 'es.holidays.8', then: Then.right));
  testWidgets('wrong', (t) => shot(t, 'landscape-wrong', ipad, track: es, id: 'es.cooking.8', then: Then.wrong));
  testWidgets('wrong, among everything', (t) => shot(t, 'portrait-wrong-full', portrait, track: es, id: 'es.home.5', hints: ScribbleHints.full, seed: 3, then: Then.wrong));
  testWidgets('riffle', (t) => shot(t, 'landscape-riffle', ipad, track: es, id: 'es.cooking.8', then: Then.riffle));
}
