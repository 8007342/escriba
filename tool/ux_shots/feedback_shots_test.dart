// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders the teacher's notes with the real grader into docs/ux: a red, a
// yellow and a green one on a letter, a long word, an Arabic word and a
// Chinese character, and two on the page of Scribbles.
//   flutter test --update-goldens tool/ux_shots/feedback_shots_test.dart
// --dart-define=SHOTS=<folder> renders them there instead, on every screen.
import 'dart:async';

import 'package:escriba/app/app.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/view_models.dart' show PenSettings, PracticeSlot;
import 'package:escriba/app/services.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/ink/ink_controller.dart' as ink;
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/grading/variant_harness.dart' show loadRef;
import '../../test/grading/word_harness.dart';
import '../../test/scribbles/scribble_app.dart';
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import '../feedback/hands.dart';

typedef Ink = List<List<P2>>;

const screens = {'tablet-landscape': Size(1180, 820), 'tablet-portrait': Size(820, 1180), 'phone': Size(390, 844)};

/// Fault of one letter: [box] is its own.
typedef Spoil = Ink Function(Ink ink, Bounds box);

Ink move(Ink i, double dx, double dy) => [
  for (final s in i) [for (final p in s) P2(p.x + dx, p.y + dy)],
];

/// It asks for بيت.
const _dotted = 'ar.clothing.9b';

void main() {
  const define = String.fromEnvironment('SHOTS');
  const extra = define == '' ? null : define;
  late WordBench Function(String) bench;
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    final catalog = await testCatalog();
    bench = (script) => WordBench(catalog, script);
  });

  Future<AppServices> services(String script) async {
    installScriptFonts();
    AppServices.handFontsByThemselves = false;
    final r = MemoryRepository();
    await r.open();
    await r.saveProfile(calibratedProfile(targets: [script]));
    await r.putPref(PrefKeys.proficiency, {
      script: learning.ScriptProficiency.fromReport(
        script,
        learning.SelfReport.never,
      ).copyWith(placedAt: DateTime.utc(2026), placedLevel: -1).toJson(),
    });
    return AppServices.open(catalog: await testCatalog(), repo: r, persistent: true, refs: (g, sets) async => loadRef(g, sets));
  }

  /// [strokes] laid from the bench's frame into the box on screen.
  Future<void> write(WidgetTester tester, ink.InkController c, WordBench b, String text, Ink strokes) async {
    final surface = find.byWidgetPredicate((w) => w is InkSurface && identical(w.controller, c));
    final at = tester.getTopLeft(surface.first), to = c.frame!, from = b.frameOf(text);
    final k = to.unit / from.unit;
    var t = Duration.zero;
    for (final s in strokes) {
      final pts = pathLength(s) < 3 ? [s.first, s.first + const P2(1, 1)] : resample(s, 28);
      await writeStroke(
        tester,
        [
          for (final p in pts)
            at + Offset(to.left + to.width / 2 + (p.x - from.box.centerX) * k, to.baselineY + (p.y - from.baselineY) * k),
        ],
        start: t,
        ms: 12,
      );
      t += const Duration(milliseconds: 500);
    }
  }

  Future<Ink> hand(WidgetTester tester, WordBench b, String text, int seed, Map<int, Spoil> spoil, Spoil? all) async {
    final strokes = (await tester.runAsync(() async {
      final joined = b.script == 'arab' || b.script == 'deva';
      return pointsOf(
        await letters(
          b,
          [for (final r in text.runes) String.fromCharCode(r)],
          seed,
          joined,
          spoil: (i, ink) => spoil[i]?.call(ink, Bounds.of(ink.expand((s) => s))!) ?? ink,
        ),
      );
    }))!;
    return all?.call(strokes, Bounds.of(strokes.expand((s) => s))!) ?? strokes;
  }

  void shot(
    String name,
    String script,
    String text, {
    Map<int, Spoil> spoil = const {},
    Spoil? all,
    bool thenRight = false,
    String? written,
    int seed = 3,
    bool scribble = false,
    int times = 1,
    bool none = false,
    bool left = false,
    Future<void> Function(WidgetTester, PracticeController)? then,
  }) {
    for (final MapEntry(key: screen, value: size) in screens.entries) {
      if (extra == null && screen == 'tablet-portrait') continue;
      testWidgets('$screen $name', (tester) async {
        final s = await services(script);
        final b = bench(script);
        final word = text.runes.length > 1;
        final vms = await pumpReal(tester, size, s);
        final p = vms.practice as PracticeController..setAutoAdvance(false);
        if (left) p.setPen(const PenSettings(leftHanded: true));
        final id = word
            ? s.wordsFor(script).firstWhere((w) => w.text == text).item.id
            : s.itemsFor(script).firstWhere((i) => s.catalog.item(i.id)!.glyph == text).id;
        p.present(
          learning.Card(itemId: id, script: script, assistance: learning.Assistance.copy, isNew: false, isReview: false, isWord: word),
        );
        await tester.pump(const Duration(milliseconds: 400));
        Future<void> attempt(Ink ink) async {
          await write(tester, p.inkFor(PracticeSlot.target), b, text, ink);
          // The look at whether it is finished runs while the pen rests.
          for (var i = 0; i < 6; i++) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
            await tester.pump(const Duration(milliseconds: 120));
          }
          // Joined writing is read over several frames.
          unawaited(p.submitAttempt());
          for (var i = 0; i < 100 && p.feedback == null; i++) {
            await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
            await tester.pump(const Duration(milliseconds: 50));
          }
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 150));
          }
        }

        if (!none) await attempt(await hand(tester, b, written ?? text, seed, spoil, all));
        for (var i = 1; i < times; i++) {
          p.resetInk();
          await tester.pump(const Duration(milliseconds: 600));
          await attempt(await hand(tester, b, written ?? text, seed + i, spoil, all));
        }
        if (then != null) {
          await then(tester, p);
          await tester.pump(const Duration(milliseconds: 600));
          await tester.pump(const Duration(milliseconds: 600));
        }
        if (thenRight) {
          p.resetInk();
          await tester.pump(const Duration(milliseconds: 600));
          await attempt(await hand(tester, b, text, seed, const {}, null));
        }
        expect(tester.takeException(), isNull);
        // ignore: avoid_print
        print('$screen $name: ${p.feedback?.hints} remark ${p.feedback?.remark?.id}');
        await expectLater(find.byType(EscribaApp), matchesGoldenFile('${extra ?? '../../docs/ux'}/note-$screen-$name.png'));
        await tester.pumpWidget(const SizedBox());
        s.dispose();
      });
    }
  }

  Ink without(Ink i, int k) => [...i]..removeAt(k);

  Ink small(Ink i, Bounds b) => [
    for (final s in i) [for (final p in s) P2(b.centerX + (p.x - b.centerX) * .55, b.maxY + (p.y - b.maxY) * .55)],
  ];
  Ink last(Ink i, Bounds b) => without(i, i.length - 1);
  // The dots of an Arabic letter, too high or too low.
  Spoil dots(double by) => (i, b) => [for (final s in i) if (pathLength(s) < .3 * b.width) ...move([s], 0, by * b.height) else s];

  shot('letter-red', 'cyrl', 'ф', all: (i, b) => without(i, 0));
  shot('letter-yellow', 'cyrl', 'к', all: (i, b) => move(i, 0, -b.height * .5));
  shot('letter-green', 'cyrl', 'ф', all: (i, b) => without(i, 0), thenRight: true);
  shot('word-red', 'cyrl', 'медведь', spoil: {3: last, 6: last});
  shot('word-yellow', 'hans', '大学生', all: (i, b) => [i[0], i[1], i[2].reversed.toList(), ...i.skip(3)]);
  shot('word-green', 'cyrl', 'медведь', spoil: {3: last, 6: last}, thenRight: true);
  if (extra != null) {
    shot('case-big', 'latn-en', 'green', written: 'Green');
    shot('case-all', 'latn-en', 'green', written: 'GREEN');
    final low = dots(.5);
    shot('dots-low', 'arab', 'ت', all: low);
    shot('dots-low-left', 'arab', 'ت', all: low, left: true);
    // The dot of one letter far too low, or too high.
    Spoil dotOf(int k, double by) => (i, b) => [for (final (j, s) in i.indexed) if (j == k) ...move([s], 0, by * b.height) else s];
    shot('word-dots', 'arab', 'بيانو', all: dotOf(3, .3));
    shot('word-dots-left', 'arab', 'بيانو', all: dotOf(6, -.4), left: true);
    shot('remark', 'arab', 'ت', all: last, times: 4);
    shot('remark-left', 'arab', 'ت', all: last, times: 4, left: true);
    shot('first-met', 'arab', 'ب', none: true);
    shot('first-met-left', 'cyrl', 'д', none: true, left: true);
    shot('kept', 'cyrl', 'медведь', spoil: {3: last, 6: last}, then: (_, p) async => p.inkFor(PracticeSlot.target).undo());
    shot('third', 'cyrl', 'ф', all: (i, b) => without(i, 0), times: 3);
    shot('third-left', 'hebr', 'ה', all: (i, b) => without(i, 0), times: 3, left: true);
    shot('fifth', 'cyrl', 'ф', all: (i, b) => without(i, 0), times: 5);
    shot('tenth', 'cyrl', 'ф', all: (i, b) => without(i, 0), times: 10);
    shot('disputed', 'cyrl', 'ф', all: (i, b) => without(i, 0), then: (_, p) async => p.dispute());
    shot('narrow', 'cyrl', 'и', all: (i, b) => [for (final s in i) [for (final p in s) P2(b.centerX + (p.x - b.centerX) * .58, p.y)]]);
    shot('my-data', 'cyrl', 'ф', all: (i, b) => without(i, 0), then: (tester, p) async {
      p.dispute();
      await tester.pump();
      await p.s.disputes.add(p.s.disputes.records.single);
      await tester.tap(find.text('Settings').first);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.ensureVisible(find.byKey(const Key('my-disputes')));
      await tester.pump(const Duration(milliseconds: 600));
    });
    shot('case-letter', 'latn-en', 'g', written: 'G');
  }
  shot('arabic-red', 'arab', 'بيت', all: last);
  shot('arabic-yellow', 'arab', 'بيت', all: small);
  shot('arabic-green', 'arab', 'بيت', all: last, thenRight: true);
  shot('han-red', 'hans', '学', all: (i, b) => without(i, 7));
  shot('han-yellow', 'hans', '我', all: (i, b) => [i[0], i[1], i[2].reversed.toList(), ...i.skip(3)]);
  shot('han-green', 'hans', '学', all: (i, b) => without(i, 7), thenRight: true);

  // What is said of a refused scribble, with what was seen given: the letter
  // [off] of the word is not clear, or its dots stand on another letter.
  void refused(String name, String track, String id, {int times = 1, bool left = false, bool dots = false, bool none = false, bool settle = true, int off = -1, Future<void> Function(WidgetTester, ScribbleController)? then}) {
    for (final MapEntry(key: screen, value: size) in screens.entries) {
      testWidgets('$screen scribble-$name', (tester) async {
        ScribbleController.source = FileScribbles(only: sentenceOf(id));
        var word = '';
        final s = await testServices(
          grader: FakeGrader(
            legible: false,
            highlight: (s) => InkHighlight(model: [for (final l in s) [for (final p in l.points) P2(p.x + 8, p.y - 6)]]),
            detail: (s) {
              if (off < 0) return AssessmentDetail.none;
              final ink = [for (final l in s) [for (final p in l.points) P2(p.x, p.y)]];
              final chars = word.split(''), at = Bounds.of(ink.last)!;
              return AssessmentDetail(
                letters: [
                  for (final (i, x) in chars.indexed)
                    LetterDetail(
                      x,
                      [ink.last],
                      Assessment(
                        legible: i != off,
                        scores: Stage0Scores(shape: .5, proportion: .5, position: .5, coverage: .5, extraInk: 0, match: i == off && !dots ? .1 : .7),
                        feedbackKeys: const [],
                        detail: !dots || i != off ? AssessmentDetail.none : AssessmentDetail(dots: DotDetail(fault: DotFault.misplaced, want: 2, have: 2, above: true, places: [P2(at.centerX, at.minY - 12)], radius: 9)),
                      ),
                    ),
                ],
              );
            },
          ),
          profile: calibratedProfile(targets: [track]).copyWith(settings: {ScribbleKeys.deck: {'seed': 1}, ScribbleKeys.from: 'words'}),
        );
        final vms = await pumpReal(tester, size, s), c = scribblesOf(vms);
        if (left) (vms.practice as PracticeController).setPen(const PenSettings(leftHanded: true));
        await tester.pump(const Duration(milliseconds: 100));
        await toScribble(tester);
        word = c.cells.first.text;
        for (var i = 0; i < times && !none; i++) {
          if (i > 0) c.erase();
          for (var k = 0; k < c.cells.length; k++) {
            await writeInBox(tester, c, cell: k, at: .3);
            await writeInBox(tester, c, cell: k, at: .7);
          }
          await check(tester);
          await tester.pump(const Duration(milliseconds: 1500));
        }
        await then?.call(tester, c);
        for (var i = 0; i < (settle ? 4 : 0); i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
        await expectLater(find.byType(EscribaApp), matchesGoldenFile('${extra ?? '../../docs/ux'}/note-$screen-scribble-$name.png'));
        await closeApp(tester, s);
      });
    }
  }

  if (extra != null) {
    refused('note', 'latn-es', 'es.home.5', off: 1);
    refused('kept', 'latn-es', 'es.home.5', off: 1, settle: false, then: (tester, c) => writeInBox(tester, c, at: .5));
    refused('fifth', 'latn-es', 'es.home.5', off: 2, times: 5);
    refused('fifth-left', 'latn-es', 'es.home.5', off: 2, times: 5, left: true);
    refused('tenth', 'latn-es', 'es.home.5', off: 2, times: 10);
    refused('disputed', 'latn-es', 'es.home.5', off: 2, then: (_, c) async => c.dispute());
    refused('boxes', 'latn-es', 'es.food.6', times: 5);
    refused('arabic-remark', 'arab', _dotted, dots: true, off: 2, times: 3);
    refused('arabic-fifth', 'arab', _dotted, dots: true, off: 2, times: 6);
    refused('first-met', 'arab', _dotted, none: true, then: (_, c) async => c
      ..next()
      ..next());
  }

  // On the page of Scribbles, with what was seen given.
  // --dart-define=PAGES=track:id,track:id looks at other pages.
  const pages = String.fromEnvironment('PAGES', defaultValue: 'latn-es:es.cooking.8');
  for (final [track, id] in [for (final p in pages.split(',')) p.split(':')]) {
    for (final red in [true, false]) {
      for (final MapEntry(key: screen, value: size) in screens.entries) {
        if (extra == null && screen == 'tablet-portrait') continue;
        testWidgets('$screen scribble ${pages.contains(',') ? '$id ' : ''}${red ? 'red' : 'yellow'}', (tester) async {
          ScribbleController.source = FileScribbles(only: sentenceOf(id));
          final s = await testServices(
            grader: FakeGrader(
              legible: !red,
              feedbackKeys: [if (red) FeedbackKeys.shape],
              highlight: red
                  ? (s) => InkHighlight(
                      model: [
                        for (final l in s) [for (final p in l.points) P2(p.x + 8, p.y - 6)],
                      ],
                    )
                  : null,
              detail: red
                  ? null
                  : (s) {
                      final b = Bounds.of([
                        for (final l in s)
                          for (final p in l.points) P2(p.x, p.y),
                      ])!;
                      final up = 0.4 * b.width;
                      return AssessmentDetail(home: Bounds(b.minX, b.minY - up, b.maxX, b.maxY - up), footY: b.maxY - up);
                    },
            ),
            profile: calibratedProfile(targets: [track]).copyWith(
              settings: {
                ScribbleKeys.deck: {'seed': 1},
              },
            ),
          );
          final vms = await pumpReal(tester, size, s), c = scribblesOf(vms);
          await tester.pump(const Duration(milliseconds: 100));
          await toScribble(tester);
          await writeInBox(tester, c, at: .3);
          await writeInBox(tester, c, at: pages.contains(',') ? .97 : .55);
          await check(tester);
          await tester.pump(const Duration(milliseconds: 1500));
          await expectLater(
            find.byType(EscribaApp),
            matchesGoldenFile(
              '${extra ?? '../../docs/ux'}/note-$screen-scribble-${pages.contains(',') ? '$id-' : ''}${red ? 'red' : 'yellow'}.png',
            ),
          );
          await closeApp(tester, s);
        });
      }
    }
  }
}
