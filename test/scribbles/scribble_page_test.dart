// The page of Scribbles in the app: the way in and out, the box, what an
// answer does, and when the page turns.
import 'dart:convert';
import 'dart:math' as math;

import 'dart:typed_data';

import 'package:escriba/app/app.dart';
import 'package:escriba/app/bootstrap.dart' show openingPlace;
import 'package:escriba/app/platform/share_image.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/section.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/audio/audio.dart';
import 'package:escriba/grading/grading_core.dart' show Assessment;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/notebook.dart';
import 'package:escriba/notebook/page_riffle.dart';
import 'package:escriba/notebook/pages/scribble_page.dart';
import 'package:escriba/notebook/pages/settings/scribble_beta.dart';
import 'package:escriba/scribbles/compose.dart' as compose;
import 'package:escriba/scribbles/hint_icons.dart' show HintDoodle;
import 'package:escriba/scribbles/labels.dart' show LabelPainter;
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:escriba/scribbles/share/share_scribble.dart';
import 'package:escriba/scribbles/share/share_sheet.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;
import '../perf/idle_frames_test.dart' show expectIdle;
import 'scribble_app.dart';
import 'scribble_helpers.dart';


/// Until as many words are asked for.
Future<void> several(WidgetTester tester, ScribbleController c, int words) async {
  for (var i = 0; i < 20 && c.sentence!.answer.split(' ').length != words; i++) {
    c.next();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(c.sentence!.answer.split(' '), hasLength(words));
}

class Shares extends PictureSharing {
  @override
  PictureWays get ways => (share: true, copy: true, save: true);
  @override
  Future<PictureOutcome> share(Uint8List png, String text) async => PictureOutcome.done;
  @override
  Future<PictureOutcome> copy(Uint8List png) async => PictureOutcome.done;
  @override
  Future<PictureOutcome> save(Uint8List png) async => PictureOutcome.done;
}

/// Scribbles over the last stroke in the box.
Future<void> rubOut(WidgetTester tester, ScribbleController c) async {
  final f = c.ink.frame!;
  final box = tester.renderObject<RenderBox>(find.byKey(const Key('slot-scribble')));
  final old = c.ink.inkStrokes.last.samples;
  final mid = old[old.length ~/ 2];
  // Along the stroke's own direction and across it, so that it is crossed.
  await writeStroke(tester, [
    for (var i = 0; i <= 10; i++)
      for (final k in const [0.0, 0.5])
        box.localToGlobal(Offset(
          mid.x + f.unit * (0.03 * (i + k) - 0.15),
          mid.y + f.unit * (i.isEven ? -0.3 + 0.6 * k : 0.3 - 0.6 * k),
        )),
  ], start: Duration(milliseconds: DateTime.now().millisecondsSinceEpoch % 100000), ms: 8, kind: PointerDeviceKind.stylus);
}

const cat = 'es.home.5', ball = 'es.sports.1', noItem = 'es.animals.9';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  final sharing = PictureSharing.instance;
  setUp(() => PictureSharing.instance = Shares());
  tearDown(() {
    ScribbleController.source = const ScribbleSource();
    PictureSharing.instance = sharing;
  });

  late FakeGrader grader;
  late AppServices s;
  late NotebookViewModels vms;
  late ScribbleController c;

  Future<void> open(
    WidgetTester tester, {
    Size size = ipad,
    String? only = cat,
    List<String> targets = const ['latn-es'],
    Map<String, Object?> settings = const {},
    SpeechService? speech,
    Repository? repo,
    bool go = true,
  }) async {
    if (only != null) ScribbleController.source = FileScribbles(only: sentenceOf(only));
    grader = FakeGrader();
    s = await testServices(
      grader: grader,
      speech: speech,
      repo: repo,
      profile: repo != null ? null : calibratedProfile(targets: targets).copyWith(settings: {ScribbleKeys.deck: {'seed': 7}, ...settings}),
    );
    vms = await pumpReal(tester, size, s);
    c = scribblesOf(vms);
    await tester.pump(const Duration(milliseconds: 50));
    if (go) await toScribble(tester);
  }

  Future<void> answer(WidgetTester tester, {bool right = true}) async {
    grader.legible = right;
    await writeInBox(tester, c);
    await check(tester);
    expect(c.phase, right ? ScribblePhase.right : ScribblePhase.wrong);
    // The grace of a check is over.
    await tester.pump(const Duration(milliseconds: 900));
  }

  Future<List<StoredAttempt>> scribbled() async => [
    for (final a in await s.repo.attempts())
      if (a.meta['scribble'] != null) a,
  ];
  String states() => jsonEncode({for (final e in s.states.entries) e.key: e.value.toJson()});

  group('the sticker', () {
    testWidgets('only for a language with scribbles', (tester) async {
      ScribbleController.source = FileScribbles();
      await open(tester, only: null, targets: ['cyrl'], go: false);
      expect(find.byKey(const Key('scribble-sticker')), findsNothing);
      await s.updateProfile(s.profile.copyWith(targetScripts: ['cyrl', 'latn-es', 'hebr']));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('scribble-sticker')), findsOneWidget);
      // The sentences of every language learned, before they are asked for.
      expect((ScribbleController.source as FileScribbles).asked.toSet(), {'es', 'he'});
      await closeApp(tester, s);
    });

    testWidgets('gives another each time it is opened, and keeps the open one', (tester) async {
      ScribbleController.source = FileScribbles();
      for (final size in [ipad, phone]) {
        await open(tester, only: null, size: size);
        final seen = [c.sentence!.id];
        for (var i = 0; i < 4; i++) {
          // The open tab does nothing.
          await toScribble(tester);
          expect(c.sentence!.id, seen.last);
          await tester.tap(find.byKey(Key(i.isOdd ? 'tab-practice-now' : 'tab-alphabets')));
          await finishFlip(tester);
          await toScribble(tester);
          expect(seen, isNot(contains(c.sentence!.id)));
          seen.add(c.sentence!.id);
          expect(tester.takeException(), isNull);
        }
        await closeApp(tester, s);
      }
    });

    testWidgets('says so while the files are not here, and tries again', (tester) async {
      final files = FileScribbles(only: sentenceOf(cat), offline: true);
      ScribbleController.source = files;
      await open(tester, only: null);
      expect(find.byKey(const Key('scribbles-missing')), findsOneWidget);
      files.offline = false;
      await toScribble(tester);
      await tester.pump();
      expect(c.sentence?.id, cat);
      expect(find.byKey(const Key('slot-scribble')), findsOneWidget);
      await closeApp(tester, s);
    });
  });

  testWidgets('there is no way past it: only the rail, the tools, the hint icons, the sticker and the tabs', (tester) async {
    for (final size in [ipad, portrait, phone]) {
      await open(tester, size: size);
      Set<String> buttons() => {
        for (final e in find.descendant(of: find.byType(ScribblePage), matching: find.byType(GestureDetector)).evaluate())
          if ((e.widget as GestureDetector).onTap != null)
            for (final id in ['practice-check', 'ink-reset', 'practice-hint', 'practice-model', 'hint-icon-full', 'scribble-read', 'scribble-sounds', 'scribble-meaning', for (final d in HintDoodle.values) 'hint-icon-${d.name}'])
              if (find.ancestor(of: find.byWidget(e.widget), matching: find.byKey(Key(id))).evaluate().isNotEmpty) id,
      };
      final all = find.descendant(of: find.byType(ScribblePage), matching: find.byType(GestureDetector)).evaluate().where((e) => (e.widget as GestureDetector).onTap != null);
      expect(all.length, buttons().length);
      for (final key in ['practice-next', 'practice-know', 'practice-not-now', 'dogear-next', 'dogear-previous', 'scribble-corner']) {
        expect(find.byKey(Key(key)), findsNothing, reason: key);
      }
      await answer(tester, right: false);
      expect(find.byKey(const Key('scribble-corner')), findsNothing);
      expect(find.byKey(const Key('practice-next')), findsNothing);
      await tester.tap(find.byKey(const Key('ink-reset')));
      await tester.pump();
      await answer(tester);
      expect(find.byKey(const Key('scribble-corner')), findsOneWidget);
      expect(find.byKey(const Key('practice-next')), findsNothing);
      await closeApp(tester, s);
    }
  });

  group('what an answer does:', () {
    testWidgets('never met, from memory: met, with one recall and no introduction', (tester) async {
      await open(tester);
      expect(c.hint.reached.index, lessThanOrEqualTo(learning.HintStep.flash.index));
      final introduced = (vms.practice.done, vms.practice.planned);
      await answer(tester);
      final st = s.states[c.itemKey]!;
      expect(st.met, isTrue);
      expect(st.recent.single.level, learning.Assistance.recall);
      expect(st.recent.single.legible, isTrue);
      // Its next card asks from memory.
      expect(st.progress.level, learning.Assistance.recall);
      expect((vms.practice.done, vms.practice.planned), introduced);
      final a = (await scribbled()).single;
      expect(a.meta['scribble'], {'id': cat, 'seed': c.seed, 'template': c.answer!.template});
      expect(a.meta['help'], isNotNull);
      expect((s.profile.settings[ScribbleKeys.done] as Map).keys, ['es']);
      await closeApp(tester, s);
    });

    testWidgets('never met, with the model shown: introduced', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('practice-hint')));
      for (var i = 0; i < 100 && c.hint.step != learning.HintStep.full; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      await answer(tester);
      final st = s.states[c.itemKey]!;
      expect(st.met, isFalse);
      expect(st.recent.single.level, learning.Assistance.copy);
      expect(st.state.isAcquiredOrBetter, isFalse);
      await closeApp(tester, s);
    });

    testWidgets('a word credits the word', (tester) async {
      await open(tester, only: ball);
      await answer(tester);
      expect(s.states.keys, [c.itemKey]);
      expect(c.itemKey, 'word.latn-es.pelota');
      await closeApp(tester, s);
    });

    testWidgets('a word nobody teaches: only the attempt', (tester) async {
      await open(tester, only: noItem);
      await answer(tester);
      expect(s.states, isEmpty);
      expect(await scribbled(), hasLength(1));
      await closeApp(tester, s);
    });

    testWidgets('wrong: nothing but the attempt, and it can be written again', (tester) async {
      await open(tester);
      final before = states(), heat = vms.practice.fire;
      await answer(tester, right: false);
      expect(states(), before);
      expect(vms.practice.fire, heat);
      expect(s.profile.settings[ScribbleKeys.done], isNull);
      expect(await scribbled(), hasLength(1));
      // New ink is the next try.
      await writeInBox(tester, c, at: .7);
      expect(c.phase, ScribblePhase.writing);
      await answer(tester);
      // The correction showed the model.
      expect(s.states[c.itemKey]!.recent.single.level, learning.Assistance.copy);
      expect(await scribbled(), hasLength(2));
      await closeApp(tester, s);
    });

    testWidgets('joined writing only the eye can compare: no miss, no pass, nothing kept', (tester) async {
      await open(tester);
      final before = states();
      grader.judge = Assessment.eye;
      await answer(tester, right: false);
      expect(c.feedback!.compare, isTrue);
      expect(find.text('compare it with the model'), findsOneWidget);
      expect(c.reward, isNull);
      expect(states(), before);
      expect(s.profile.settings[ScribbleKeys.done], isNull);
      expect(await scribbled(), isEmpty);
      // New ink is the next try, and it can still be right.
      grader.judge = null;
      await writeInBox(tester, c, at: .7);
      expect(c.phase, ScribblePhase.writing);
      await answer(tester);
      expect(await scribbled(), hasLength(1));
      await closeApp(tester, s);
    });

    testWidgets('rubbed out by scribbling: a wrong one goes on, a right one counts once', (tester) async {
      await open(tester);
      await answer(tester, right: false);
      await rubOut(tester, c);
      expect(c.phase, ScribblePhase.writing);
      expect(c.ink.inkStrokes, isEmpty);
      expect(find.byKey(const Key('ink-bring-back')), findsOneWidget);

      await answer(tester);
      final kept = states();
      await rubOut(tester, c);
      expect(c.phase, ScribblePhase.writing);
      expect(c.answer, isNull);
      await answer(tester);
      expect(states(), kept, reason: 'the second right answer changes nothing');
      expect([for (final a in await scribbled()) a.meta['retry']], [false, true, true]);
      await closeApp(tester, s);
    });

    for (final (what, id, from, size) in [
      ('one word', ball, ScribbleTask.word, ipad),
      ('one word on a phone', ball, ScribbleTask.word, phone),
      ('a whole sentence', null, ScribbleTask.sentence, ipad),
      ('a whole sentence, upright', null, ScribbleTask.sentence, portrait),
    ]) {
      testWidgets('rubbed out and brought back: $what', (tester) async {
        ScribbleController.source = FileScribbles();
        await open(tester, only: id, size: size, settings: {ScribbleKeys.from: from.name});
        for (var i = 0; i < 6 && c.sentence!.task != from; i++) {
          c.next();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(c.sentence!.task, from);
        await writeInBox(tester, c, at: .25);
        await writeInBox(tester, c, at: .75);
        final before = c.ink.inkStrokes;
        expect(before, hasLength(2));
        await rubOut(tester, c);
        expect(c.ink.inkStrokes, [before.first], reason: 'only what was touched');
        // The arrow is on the paper and takes the tap there.
        await tester.tap(find.byKey(const Key('ink-bring-back')));
        await tester.pump();
        expect(c.ink.inkStrokes, before);
        await rubOut(tester, c);
        await rubOut(tester, c);
        expect(c.ink.inkStrokes, isEmpty);
        expect(c.phase, ScribblePhase.writing);
        await answer(tester);
        expect(tester.takeException(), isNull);
        await closeApp(tester, s);
      });
    }

    testWidgets('left before it is done: nothing', (tester) async {
      await open(tester);
      final before = states();
      await writeInBox(tester, c);
      await tester.tap(find.byKey(const Key('tab-practice-now')));
      await finishFlip(tester);
      expect(states(), before);
      expect(await scribbled(), isEmpty);
      await closeApp(tester, s);
    });
  });

  group('the page turns', () {
    Future<String> right(WidgetTester tester, {String? next, SpeechService? speech}) async {
      ScribbleController.source = FileScribbles(only: (x) => const {cat, ball, noItem}.contains(x.id));
      await open(tester, only: null, settings: {ScribbleKeys.next: ?next}, speech: speech);
      grader.legible = true;
      await writeInBox(tester, c);
      await check(tester);
      expect(c.phase, ScribblePhase.right);
      return c.sentence!.id;
    }

    testWidgets('off: only by the corner', (tester) async {
      final id = await right(tester, next: 'off');
      await tester.pump(const Duration(seconds: 30));
      expect(c.sentence!.id, id);
      await tester.tap(find.byKey(const Key('scribble-corner')));
      await landed(tester);
      expect(c.sentence!.id, isNot(id));
      expect(c.phase, ScribblePhase.writing);
      expect(c.ink.strokes, isEmpty);
      await closeApp(tester, s);
    });

    testWidgets('slowly by itself, after the reading, with no frames in between', (tester) async {
      final voice = StubSpeechService(speakDuration: const Duration(seconds: 2));
      final id = await right(tester, speech: voice);
      expect(voice.spoken.map((r) => r.text).join(' '), contains(c.sentence!.answer));
      await tester.pump(const Duration(milliseconds: 2100));
      expect(c.turnsByItself, isTrue);
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(const Duration(milliseconds: 3700));
      expect(c.sentence!.id, id);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(PageRiffle), findsOneWidget);
      await landed(tester);
      expect(c.sentence!.id, isNot(id));
      await closeApp(tester, s);
    });

    testWidgets('fast; a hand on the page stops it', (tester) async {
      var id = await right(tester, next: 'fast');
      await tester.pump(const Duration(milliseconds: 1300));
      await landed(tester);
      expect(c.sentence!.id, isNot(id));
      id = c.sentence!.id;
      await writeInBox(tester, c);
      await check(tester);
      await tester.tapAt(tester.getCenter(find.byKey(const Key('slot-scribble'))));
      await tester.pump(const Duration(seconds: 20));
      expect(c.sentence!.id, id);
      expect(find.byKey(const Key('scribble-corner')), findsOneWidget);
      await closeApp(tester, s);
    });

    testWidgets('a right answer can be shared, whatever its level', (tester) async {
      ScribbleController.source = FileScribbles(only: (x) => x.id == ball || x.id == cat && c.answer != null);
      await open(tester, only: ball, settings: {ScribbleKeys.next: 'fast'});
      grader.even = 0.97;
      await writeInBox(tester, c);
      await check(tester);
      final a = c.answer!;
      expect(a.strokes, hasLength(1));
      // The same look on another paper.
      final card = compose.compose(a.sentence, c.library!, compose.ScribblePage(const Size(1080, 1350)), a.seed, template: a.template);
      expect(card.seed, a.seed);
      final icon = tester.getRect(find.byType(ShareScribble)), corner = tester.getRect(find.byKey(const Key('scribble-corner')));
      expect(icon.size, const Size.square(ShareScribble.tap));
      expect(icon.overlaps(corner), isFalse);
      // Left alone, it goes on as chosen.
      await tester.pump(const Duration(milliseconds: 1300));
      await landed(tester);
      expect(c.answer, isNull);
      await closeApp(tester, s);
    });
  });

  testWidgets('sharing keeps the page', (tester) async {
    await open(tester, only: ball, settings: {ScribbleKeys.next: 'fast'});
    grader.even = 0.97;
    await writeInBox(tester, c);
    await check(tester);
    final a = c.answer;
    await tester.tapAt(tester.getCenter(find.byType(ShareScribble)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ShareSheet), findsOneWidget);
    await tester.pump(const Duration(seconds: 30));
    expect(identical(c.answer, a), isTrue);
    // Closed again, the page goes on by itself.
    tester.widget<ShareSheet>(find.byType(ShareSheet)).onClose();
    await tester.pump();
    expect(find.byType(ShareSheet), findsNothing);
    expect(c.turnsByItself, isTrue);
    await closeApp(tester, s);
  });

  testWidgets('opens on a scribble; on the card when no language has any', (tester) async {
    for (final (targets, leaf) in [(['latn-es'], PracticeLeaf.scribble), (['cyrl'], PracticeLeaf.now)]) {
      ScribbleController.source = FileScribbles();
      s = await testServices(profile: calibratedProfile(targets: targets).copyWith(settings: {SettingKeys.openLast: {'leaf': 'scribble'}}));
      vms = realViewModels(s);
      c = scribblesOf(vms);
      tester.view.physicalSize = ipad;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(EscribaApp(viewModels: vms, initial: openingPlace(vms.practice)));
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.state<NotebookState>(find.byType(Notebook)).practiceLeaf, leaf);
      expect(c.sentence, leaf == PracticeLeaf.scribble ? isNotNull : isNull);
      await closeApp(tester, s);
    }
  });

  group('the look', () {
    testWidgets('comes back after a reload, and not after an hour', (tester) async {
      ScribbleController.source = FileScribbles();
      await open(tester, only: null);
      String look() => jsonEncode(
        c.layOut(compose.ScribblePage(const Size(500, 700), margin: 70, leastBox: 96))!.toJson(),
      );
      final id = c.sentence!.id, seed = c.seed, repo = s.repo;
      await tester.pump(const Duration(seconds: 1));
      final template = (s.profile.settings[ScribbleKeys.deck] as Map)['recentTemplates'][0];
      final first = look();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await open(tester, only: null, repo: repo, go: false);
      c.reopen();
      expect((c.sentence!.id, c.seed), (id, seed));
      expect(look(), first);
      expect((s.profile.settings[ScribbleKeys.deck] as Map)['recentTemplates'][0], template);
      await closeApp(tester, s);
    });

    testWidgets('a turned box gives the grader upright ink', (tester) async {
      ScribbleController.source = FileScribbles();
      await open(tester, only: null, size: portrait);
      var most = 0.0;
      for (var i = 0; i < 25 && most < 2.5; i++) {
        if (i > 0) await tester.tap(find.byKey(const Key('tab-practice-now')));
        await finishFlip(tester);
        await toScribble(tester);
        final t = tester.widget<Transform>(find.ancestor(of: find.byKey(const Key('slot-scribble')), matching: find.byType(Transform)).first);
        most = math.atan2(t.transform.entry(1, 0), t.transform.entry(0, 0)).abs() * 180 / math.pi;
      }
      expect(most, greaterThan(2.4));
      await writeInBox(tester, c);
      final f = c.ink.frame!, ink = c.ink.inkStrokes.single.samples;
      for (final (p, i) in [(ink.first, 0), (ink.last, 5)]) {
        expect(p.x, closeTo(f.left + f.width * .5 + (i - 3) * f.height * .06, 0.5));
        expect(p.y, closeTo(f.top + f.height * (.3 + i * .08), 0.5));
      }
      await closeApp(tester, s);
    });
  });

  group('hints', () {
    Finder icon({bool full = false}) => find.byWidgetPredicate((w) {
      final k = w.key;
      return k is ValueKey<String> && k.value.startsWith('hint-icon-') && (k.value == 'hint-icon-full') == full;
    });

    testWidgets('off, then a tap, then another: nothing else moves', (tester) async {
      for (final size in [ipad, portrait, phone]) {
        await open(tester, size: size, only: 'es.weather.6');
        expect(find.byKey(const Key('scribble-notes')), findsNothing);
        expect(icon(), findsAtLeastNWidgets(1));
        expect(icon(full: true), findsNothing);
        await expectIdle(tester, 'a page with its icons');
        final box = tester.getRect(find.byKey(const Key('slot-scribble')));
        final first = tester.getRect(icon().first);
        expect(first.shortestSide, greaterThanOrEqualTo(44));
        await tester.tap(icon().first);
        await tester.pump();
        // One after another: at first hardly anything is there.
        expect(c.flow.notes, ScribbleHints.low);
        expect(tester.binding.hasScheduledFrame, isTrue);
        await tester.pump(const Duration(seconds: 4));
        expect(find.byKey(const Key('scribble-notes')), findsAtLeastNWidgets(1));
        expect(icon(), findsNothing);
        expect(icon(full: true), findsOneWidget);
        expect(tester.getRect(icon(full: true)).overlaps(first), isFalse);
        await expectIdle(tester, 'low hints');
        await tester.tap(icon(full: true));
        await tester.pump();
        await tester.pump(const Duration(seconds: 6));
        expect(c.flow.notes, ScribbleHints.full);
        expect(icon(full: true), findsNothing);
        expect(tester.getRect(find.byKey(const Key('slot-scribble'))), box);
        await expectIdle(tester, 'full hints');
        // The notes cost nothing.
        await answer(tester);
        expect(s.states[c.itemKey]?.recent.single.level ?? learning.Assistance.recall, learning.Assistance.recall);
        await closeApp(tester, s);
      }
    });

    testWidgets('untouched they come late; a tap on the paper puts them off', (tester) async {
      await open(tester);
      final calm = c.flow.calm;
      await tester.pump(calm - const Duration(seconds: 2));
      await tester.tapAt(tester.getTopRight(find.byKey(const Key('scribble-sheet'))) + const Offset(-30, 6));
      await tester.pump(calm - const Duration(seconds: 2));
      expect(c.flow.notes, ScribbleHints.off);
      await tester.pump(const Duration(seconds: 3));
      expect(c.flow.notes, ScribbleHints.low);
      expect(c.hint.step, learning.HintStep.blank);
      await tester.pump(calm * 1.25);
      await tester.pump(const Duration(seconds: 1));
      expect(c.hint.step, learning.HintStep.blankAgain);
      await closeApp(tester, s);
    });

    testWidgets('the start that was chosen, once under another name', (tester) async {
      for (final (stored, shown) in [('few', ScribbleHints.low), ('lots', ScribbleHints.full), ('off', ScribbleHints.off)]) {
        await open(tester, settings: {ScribbleKeys.hints: stored});
        expect((c.hints, c.flow.notes), (shown, shown));
        await closeApp(tester, s);
      }
    });
  });

  group('a page that explains itself', () {
    String said(StubSpeechService v) => v.spoken.map((r) => r.text).join(' | ');
    const three = 'es.food.6', pun = 'en.countries.9', arabic = 'ar.cooking.1';

    testWidgets('says what is asked for, and of what kind it is', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final (id, asked) in [(ball, 'one word'), (three, '3 words')]) {
        await open(tester, only: id, size: phone, settings: {ScribbleKeys.from: id == ball ? 'word' : 'words', ScribbleKeys.read: {'es': {'ok': 100}}});
        await several(tester, c, id == ball ? 1 : 3);
        expect(find.bySemanticsLabel(RegExp(asked)), findsAtLeastNWidgets(1), reason: id);
        expect(find.byKey(Key('scribble-kind-${c.sentence!.kind}')), findsOneWidget);
        await closeApp(tester, s);
      }
      semantics.dispose();
    });

    testWidgets('a box for each word, each read with its own word', (tester) async {
      for (final size in [ipad, phone]) {
        await open(tester, only: three, size: size, settings: {ScribbleKeys.from: 'words', ScribbleKeys.next: 'off'});
        await several(tester, c, 3);
        expect(c.cells, hasLength(3));
        final words = [for (final cell in c.cells) cell.text];
        expect(words.join(' '), c.sentence!.answer);
        for (var i = 0; i < 3; i++) {
          await writeInBox(tester, c, cell: i);
          expect(c.cells[i].ink.inkStrokes, hasLength(1));
        }
        // The second one cannot be read.
        grader
          ..legible = false
          ..reads = {words[0], words[2]};
        await check(tester);
        expect(c.phase, ScribblePhase.wrong);
        expect(c.sentence!.answer.split(' '), contains(words[1]));
        await tester.pump(const Duration(milliseconds: 900));
        await expectIdle(tester, 'three boxes, wrong');
        await tester.tap(find.byKey(const Key('ink-reset')));
        await tester.pump();
        expect([for (final cell in c.cells) cell.ink.inkStrokes.length], [0, 0, 0]);
        grader.reads = words.toSet();
        for (var i = 0; i < 3; i++) {
          await writeInBox(tester, c, cell: i);
        }
        await check(tester);
        expect(c.phase, ScribblePhase.right);
        expect(c.answer!.strokes, hasLength(3));
        await closeApp(tester, s);
      }
    });

    testWidgets('a box left empty is not right', (tester) async {
      await open(tester, only: three, settings: {ScribbleKeys.from: 'words'});
      await several(tester, c, 3);
      grader
        ..legible = false
        ..reads = {for (final cell in c.cells) cell.text};
      await writeInBox(tester, c);
      await writeInBox(tester, c, cell: 1);
      await check(tester);
      expect(c.phase, isNot(ScribblePhase.right));
      await closeApp(tester, s);
    });

    testWidgets('lines broken elsewhere than the paper does are right too', (tester) async {
      await open(tester, only: three, size: phone, settings: {ScribbleKeys.from: 'words', ScribbleKeys.next: 'off', ScribbleKeys.read: {'es': {'ok': 100}}});
      for (var i = 0; i < 40 && !(c.cells.length > 1 && !c.apart); i++) {
        c.next();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(c.apart, isFalse);
      expect(c.cells.length, greaterThan(1));
      // Neither line is what was expected there, all of it is.
      grader
        ..legible = false
        ..reads = {c.sentence!.answer};
      for (var i = 0; i < c.cells.length; i++) {
        await writeInBox(tester, c, cell: i);
      }
      await check(tester);
      expect(c.phase, ScribblePhase.right);
      expect(c.answer!.strokes, hasLength(c.cells.length));
      await closeApp(tester, s);
    });

    testWidgets('nothing says the missing word before it is there', (tester) async {
      final voice = StubSpeechService(speakDuration: const Duration(milliseconds: 300));
      await open(tester, only: three, speech: voice, settings: {ScribbleKeys.next: 'off'});
      final x = c.sentence!, word = x.answer.split(' ').first;
      expect(c.aloud, hasLength(2));
      await tester.tap(find.byKey(const Key('scribble-read')));
      await tester.pump(const Duration(milliseconds: 310));
      expect(voice.spoken, hasLength(1));
      // The pause stands for it.
      await tester.pump(ScribbleController.gapPause - const Duration(milliseconds: 50));
      expect(voice.spoken, hasLength(1));
      await tester.pump(const Duration(milliseconds: 500));
      expect(voice.spoken, hasLength(2));
      // A tap that reaches over the gap says nothing of it either.
      for (var i = 0; i < x.full.length; i++) {
        c.sayWord(i, x.full.length);
        await tester.pump(const Duration(milliseconds: 20));
      }
      await tester.pump(const Duration(seconds: 1));
      expect(said(voice), isNot(contains(word)));
      voice.spoken.clear();
      await answer(tester);
      await tester.pump(const Duration(seconds: 2));
      expect(said(voice), contains(x.answer));
      voice.spoken.clear();
      await tester.tap(find.byKey(const Key('scribble-read')));
      await tester.pump(const Duration(seconds: 2));
      expect(said(voice), contains(x.answer));
      await closeApp(tester, s);
    });

    testWidgets('a tap on a word says that word', (tester) async {
      final voice = StubSpeechService();
      await open(tester, only: three, speech: voice);
      await tester.pump(const Duration(milliseconds: 100));
      final layer = tester.getRect(find.byKey(const Key('scribble-words')));
      for (var y = layer.top + 8; y < layer.bottom && voice.spoken.isEmpty; y += 12) {
        await tester.tapAt(Offset(layer.left + layer.width * 0.4, y));
        await tester.pump(const Duration(milliseconds: 20));
      }
      expect(voice.spoken, isNotEmpty);
      final t = voice.spoken.first.text;
      expect('${c.sentence!.title} ${c.sentence!.text}', contains(t));
      expect(t, isNot(contains(c.sentence!.answer)));
      await closeApp(tester, s);
    });

    testWidgets('Latin letters on a tap, kept for the next page; the translation only afterwards', (tester) async {
      for (final size in [ipad, portrait, phone]) {
        await open(tester, only: arabic, size: size, targets: ['arab'], settings: {ScribbleKeys.next: 'off'});
        expect(find.byKey(const Key('scribble-meaning')), findsNothing);
        final box = tester.getRect(find.byKey(const Key('slot-scribble')));
        expect(c.soundsShown, isFalse);
        await tester.tap(find.byKey(const Key('scribble-sounds')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(c.soundsShown, isTrue);
        expect(s.profile.settings[ScribbleKeys.sounds], isTrue);
        final gap = c.sentence!.text.indexOf('{}'), end = gap + c.sentence!.answer.length;
        expect([for (final r in c.readings) if (!r.inTitle && r.start < end && r.end > gap) r.text], isEmpty);
        await expectIdle(tester, 'how it sounds');
        await answer(tester);
        expect([for (final r in c.readings) if (!r.inTitle && r.start < end && r.end > gap) r.text], isNotEmpty);
        expect(find.byKey(const Key('scribble-translation')), findsNothing);
        await tester.tap(find.byKey(const Key('scribble-meaning')));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byKey(const Key('scribble-translation')), findsOneWidget);
        expect(tester.getRect(find.byKey(const Key('slot-scribble'))), box);
        await expectIdle(tester, 'the translation');
        await tester.tap(find.byKey(const Key('scribble-meaning')));
        await tester.pump();
        expect(find.byKey(const Key('scribble-translation')), findsNothing);
        await closeApp(tester, s);
      }
    });

    testWidgets('the Latin letters grow pale over known words, and come back on a tap', (tester) async {
      await open(tester, only: arabic, targets: ['arab'], settings: {ScribbleKeys.next: 'off', ScribbleKeys.sounds: true});
      final words = [for (final w in c.readings) if (!w.inTitle) w];
      expect(words.length, greaterThanOrEqualTo(2));
      String textOf(WordReading w) => c.sentence!.full.substring(w.start, w.end);
      void know(WordReading w, learning.MasteryState state) =>
          s.states['word.arab.${textOf(w)}'] = learning.ItemState(key: 'word.arab.${textOf(w)}', progress: learning.MasteryProgress(state: state));
      know(words[0], learning.MasteryState.mastered);
      know(words[1], learning.MasteryState.acquired);
      List<LabelPainter> painted() => [
        for (final e in find.descendant(of: find.byType(ScribblePage), matching: find.byType(CustomPaint)).evaluate())
          if (e.widget case CustomPaint(key: const Key('scribble-labels'), :final LabelPainter painter)) painter,
      ];
      // What lies there stays as it is.
      expect([for (final w in words) c.soundOf(w)], everyElement(1));
      final asked = c.sentence!.id;
      for (var i = 0; i < 12 && (i == 0 || c.sentence!.id != asked); i++) {
        c.next();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect([for (final w in c.readings) if (!w.inTitle) w], words);
      expect([c.soundOf(words[0]), c.soundOf(words[1])], [0, 0.5]);
      expect([for (final l in painted().single.labels) l.of], isNot(contains(words[0])));
      c.sayWord(words[0].start, words[0].end);
      await tester.pump();
      expect(c.soundOf(words[0]), 1);
      expect([for (final l in painted().single.labels) l.of], contains(words[0]));
      expect(c.soundOf(words[1]), 0.5);
      await closeApp(tester, s);
    });

    testWidgets('a wanted capital is announced under the box, until it is right', (tester) async {
      for (final size in [ipad, portrait, phone]) {
        await open(tester, only: pun, size: size, targets: ['latn-en'], settings: {ScribbleKeys.next: 'off'});
        final cue = find.byKey(const Key('scribble-case-cue')), box = tester.getRect(find.byKey(const Key('slot-scribble')));
        expect(tester.widget<Text>(cue).data, c.caseCue);
        expect(tester.widget<Text>(cue).data!.toLowerCase(), isNot(contains(c.sentence!.answer.toLowerCase())));
        final r = tester.getRect(cue);
        // The outer band of the box is turned with it.
        expect(r.top, greaterThan(box.bottom - 14));
        expect(r.left, lessThan(box.center.dx));
        await answer(tester);
        expect(cue, findsNothing);
        expect(tester.getRect(find.byKey(const Key('slot-scribble'))), box);
        await closeApp(tester, s);
        await open(tester, only: cat, size: size);
        expect(cue, findsNothing);
        await closeApp(tester, s);
      }
    });

    testWidgets('a refusal leaves a quiet place beside the tools', (tester) async {
      for (final size in [ipad, portrait, phone]) {
        for (final (id, track) in [(cat, 'latn-es'), (arabic, 'arab')]) {
          await open(tester, only: id, size: size, targets: [track]);
          final free = find.byKey(const Key('scribble-after-refusal'));
          expect(free, findsNothing);
          await answer(tester, right: false);
          expect(tester.getSize(free).width, greaterThanOrEqualTo(100), reason: '$id $size');
          expect(tester.getSize(free).height, greaterThan(43.99));
          await closeApp(tester, s);
        }
      }
    });

    testWidgets('the joke is explained after the answer, beside the text and the box', (tester) async {
      for (final size in [ipad, portrait, phone]) {
        for (final id in [pun, 'en.food.12', 'en.biology.7']) {
          await open(tester, only: id, size: size, targets: ['latn-en'], settings: {ScribbleKeys.next: 'off'});
          expect(c.help?.note, isNotNull, reason: id);
          expect(find.byKey(const Key('scribble-why')), findsNothing);
          await answer(tester);
          final why = find.byKey(const Key('scribble-why'));
          expect(why, findsOneWidget, reason: '$id $size');
          final r = tester.getRect(why);
          expect(r.overlaps(tester.getRect(find.byKey(const Key('slot-scribble'))).deflate(6)), isFalse, reason: '$id $size');
          expect(r.height, greaterThan(70));
          expect((Offset.zero & size).contains(r.topLeft) && (Offset.zero & size).contains(r.bottomRight), isTrue);
          await tester.pump(const Duration(seconds: 2));
          await expectIdle(tester, 'the explanation');
          expect(tester.takeException(), isNull);
          await closeApp(tester, s);
        }
      }
    });

    testWidgets('without help its icons are not there', (tester) async {
      ScribbleController.source = FileScribbles(only: sentenceOf(cat))..helpless = true;
      await open(tester, only: null, settings: {ScribbleKeys.next: 'off'});
      await answer(tester);
      for (final k in ['scribble-meaning', 'scribble-why', 'scribble-sounds']) {
        expect(find.byKey(Key(k)), findsNothing, reason: k);
      }
      expect(tester.takeException(), isNull);
      await closeApp(tester, s);
    });
  });

  testWidgets('words from the first one on, also for who was at single letters', (tester) async {
    ScribbleController.source = FileScribbles();
    const old = {'ok': 1, 'no': 0, 'rest': 0, 'one': 3};
    await open(tester, only: null, settings: {ScribbleKeys.from: 'letter', ScribbleKeys.read: {'es': old}});
    expect(c.from, ScribbleTask.word);
    for (var i = 0; i < 12; i++) {
      c.next();
      expect(c.sentence!.isLetter, isFalse);
      expect(c.hint.step, learning.HintStep.blank, reason: 'the letters are the own ones');
    }
    await tester.pump();
    await answer(tester);
    expect((s.profile.settings[ScribbleKeys.read]! as Map)['es'], {...old, 'ok': 2});
    await closeApp(tester, s);
  });

  testWidgets('a new alphabet: the first words stand in grey in the box', (tester) async {
    ScribbleController.source = FileScribbles();
    await open(tester, only: null, targets: const ['hang']);
    s.proficiency['hang'] = learning.ScriptProficiency.fromReport('hang', learning.SelfReport.never);
    c.next();
    await tester.pump();
    expect(c.hint.step, learning.HintStep.full);
    expect(c.sentence!.answer.length, lessThanOrEqualTo(3));
    final before = s.proficiency['hang']!.toJson().toString(), word = c.itemKey;
    await writeInBox(tester, c);
    c.erase();
    expect(c.hint.step, learning.HintStep.full, reason: 'the eraser leaves the model');
    await answer(tester, right: false);
    expect(s.proficiency['hang']!.toJson().toString(), before, reason: 'a traced word says nothing about the level');
    await answer(tester);
    if (word != null) expect(s.states[word]!.met, isFalse, reason: 'copied, not known');
    await closeApp(tester, s);
  });

  testWidgets('no frames while it lies there, written, wrong and right', (tester) async {
    for (final size in [ipad, phone]) {
      await open(tester, size: size, settings: {ScribbleKeys.next: 'off'});
      await expectIdle(tester, 'a scribble');
      await answer(tester, right: false);
      await expectIdle(tester, 'a wrong scribble');
      await tester.tap(find.byKey(const Key('ink-reset')));
      await answer(tester);
      await expectIdle(tester, 'a right scribble');
      await closeApp(tester, s);
    }
  });

  testWidgets('the settings of Scribbles: next, notes and a topic', (tester) async {
    ScribbleController.source = FileScribbles();
    await open(tester, only: null);
    Future<void> page(String leaf) async {
      await tester.tap(find.byKey(Key('tab-practice-$leaf')));
      await finishFlip(tester);
    }

    Future<void> tap(String key) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pump(const Duration(milliseconds: 500));
    }

    final ticks = s.profile.interests;
    await page('pace');
    await tap('quick-next-scribble-off');
    await page('eye');
    await tap('quick-scribble-hints-full');
    await page('ideas');
    await tap('quick-topic-business');
    expect((c.nextScribble, c.hints, c.topic), (NextScribble.off, ScribbleHints.full, 'business'));
    expect(s.profile.interests, ticks);
    // The open one is kept; the next is about it.
    await tester.tap(find.byKey(const Key('tab-practice-now')));
    await finishFlip(tester);
    await toScribble(tester);
    expect(c.sentence!.topics, contains('business'));
    await closeApp(tester, s);
  });

  test('settings name only the unchecked languages one learns', () {
    final index = ScribbleIndex.parse(readScribbles('index.json'));
    expect(scribbleNote(index, ['arab', 'latn-es', 'cyrl']), allOf(contains('Arabic'), isNot(contains('Hebrew'))));
    expect(scribbleNote(index, ['latn-es']), isNull);
    expect(scribbleNote(index, ['cyrl']), allOf(contains('English'), contains('Hebrew'), contains('Korean')));
  });
}
