// The page of Scribbles with the judge that ships, in real time: what it says
// of neat, ugly, unfinished and wrong words, and how long the page stands
// still. All simulated hands; real pens are for the pen bench.
import 'dart:async';
import 'dart:math' as math;

import 'package:escriba/app/app.dart';
import 'package:escriba/app/real_view_models.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/grading/reading.dart' show ReadingConfig;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/scribbles/reading.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/reading/ugly.dart';
import '../app/app_helpers.dart';
import '../grading/word_harness.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_app.dart';

/// The longest the thread was not given back.
class Pulse {
  Pulse() {
    _timer = Timer.periodic(const Duration(milliseconds: 1), (_) => _beat());
  }

  late final Timer _timer;
  final _since = Stopwatch()..start();
  int longest = 0;

  void _beat() {
    longest = math.max(longest, _since.elapsedMilliseconds);
    _since.reset();
  }

  int stop() {
    _beat();
    _timer.cancel();
    return longest;
  }
}

/// [ink] up to where the pen has come after [share] of the word's width.
List<GradingStroke> begun(List<GradingStroke> ink, double share, {required bool rtl}) {
  final xs = [for (final s in ink) for (final p in s.points) p.x], a = xs.reduce(math.min), b = xs.reduce(math.max);
  bool there(GPoint p) => (rtl ? b - p.x : p.x - a) <= (b - a) * share;
  return [
    for (final s in ink)
      if (s.points.where(there).length > 2) GradingStroke(s.points.where(there).toList()),
  ];
}

void main() {
  final live = LiveTestWidgetsFlutterBinding.ensureInitialized();
  live.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  const trials = int.fromEnvironment('TRIALS', defaultValue: 1);

  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  tearDown(() {
    ScribbleController.source = const ScribbleSource();
    ScribbleController.readingTime = ReadingConfig.time;
  });

  Future<(AppServices, ScribbleController)> open(WidgetTester tester, String track, String id) async {
    ScribbleController.source = FileScribbles(only: sentenceOf(id));
    final repo = MemoryRepository();
    await repo.open();
    await repo.saveProfile(calibratedProfile(targets: [track]).copyWith(settings: {
      ScribbleKeys.deck: {'seed': 7},
      ScribbleKeys.next: 'off',
      ScribbleKeys.from: 'word',
      SettingKeys.ttsMuted: true,
    }));
    await repo.putPref(PrefKeys.proficiency, {
      track: learning.ScriptProficiency.fromReport(track, learning.SelfReport.never).copyWith(placedAt: DateTime.utc(2026), placedLevel: -1).toJson(),
    });
    AppServices.handFontsByThemselves = false;
    final s = await AppServices.open(catalog: await testCatalog(), repo: repo, persistent: false);
    tester.view.physicalSize = ipad;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vms = realViewModels(s);
    await tester.pumpWidget(EscribaApp(viewModels: vms));
    await tester.pump(const Duration(milliseconds: 300));
    await toScribble(tester);
    await tester.pump(const Duration(milliseconds: 300));
    return (s, scribblesOf(vms));
  }

  /// Writes [ink], made for [from], with a stylus where the box is.
  Future<void> write(WidgetTester tester, ScribbleController c, List<GradingStroke> ink, GradingFrame from) async {
    final box = tester.renderObject<RenderBox>(find.byKey(const Key('slot-scribble')));
    final f = c.ink.frame!, k = f.unit / from.unit;
    Offset at(GPoint p) => box.localToGlobal(Offset(f.left + f.width / 2 + (p.x - from.box.centerX) * k, f.baselineY + (p.y - from.baselineY) * k));
    var t = Duration(milliseconds: DateTime.now().millisecondsSinceEpoch % 100000);
    for (final (i, s) in ink.indexed) {
      final g = TestPointer(i + 20, PointerDeviceKind.stylus);
      tester.binding.handlePointerEventForSource(g.down(at(s.points.first), timeStamp: t), source: TestBindingEventSource.test);
      for (final p in s.points.skip(1)) {
        tester.binding.handlePointerEventForSource(g.move(at(p), timeStamp: t += const Duration(milliseconds: 8)), source: TestBindingEventSource.test);
      }
      tester.binding.handlePointerEventForSource(g.up(timeStamp: t += const Duration(milliseconds: 8)), source: TestBindingEventSource.test);
      t += const Duration(milliseconds: 120);
    }
  }

  // [amount], [hand]: an ugly word the plain check refuses.
  for (final (track, id, word, wrong, amount, hand) in const [
    ('latn-es', 'es.home.5', 'gato', 'mesa', 1.5, 3),
    ('latn-en', 'en.food.8', 'milk', 'bread', 1.5, 3),
    ('hebr', 'he.food.4', 'בננה', 'שלום', 1.0, 7),
    ('arab', 'ar.food.5', 'سكر', 'باب', 1.5, 1),
    ('jpan', 'ja.food.4', 'いちご', 'さかな', 1.5, 3),
  ]) {
    testWidgets('$track: neat, ugly, unfinished, wrong', (tester) async {
      // The verdicts do not depend on how busy the computer is.
      if (trials == 1) ScribbleController.readingTime = const Duration(seconds: 20);
      final b = WordBench(await testCatalog(), track), f = b.frameOf(word);
      for (var seed = 0; seed < trials; seed++) {
        final tidy = await b.write(word, seed), bad = ugly(await b.write(word, hand + seed), f.unit, amount, math.Random(hand + seed));
        for (final (kind, ink, from) in [
          ('neat', tidy, f),
          ('ugly', bad, f),
          ('unfinished', begun(tidy, .55, rtl: track == 'hebr' || track == 'arab'), f),
          ('wrong', await b.write(wrong, seed), b.frameOf(wrong)),
        ]) {
          // Each on a page of its own: the same sentence again asks for more.
          final (s, c) = await open(tester, track, id);
          expect(c.sentence!.answer, word);
          await write(tester, c, ink, from);
          // As fast as a hand gets from the word to the tick.
          await Future<void>.delayed(const Duration(milliseconds: 300));
          final pulse = Pulse(), all = Stopwatch()..start();
          int? closer;
          c.check?.call();
          while ((c.busy || c.feedback == null) && all.elapsed < const Duration(seconds: 25)) {
            await Future<void>.delayed(const Duration(milliseconds: 1));
            if (c.looksCloser) closer ??= all.elapsedMilliseconds;
          }
          final ms = all.elapsedMilliseconds, held = pulse.stop();
          final said = (c.feedback?.compare ?? false) ? 'compare' : c.feedback?.hints.map((h) => h.text).join(' | ');
          // ignore: avoid_print
          print('$track $word $kind $seed: ${c.phase.name}, "$said", second look ${closer == null ? 'none' : 'after $closer ms'}, all $ms ms, longest piece $held ms');
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(milliseconds: 50));
          final phase = c.phase;
          s.dispose();
          if (trials > 1) continue;
          expect(phase, kind == 'neat' || kind == 'ugly' ? ScribblePhase.right : ScribblePhase.wrong, reason: kind);
          switch (kind) {
            case 'neat':
              expect(closer, isNull);
              expect(uglyLines, isNot(contains(said)));
            case 'ugly':
              expect(uglyLines, contains(said));
            default:
              expect(said, isNotEmpty);
              expect(uglyLines, isNot(contains(said)));
          }
        }
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  }

  testWidgets('the pen comes down in the second look: no verdict on the old ink', (tester) async {
    ScribbleController.readingTime = const Duration(seconds: 20);
    final (s, c) = await open(tester, 'jpan', 'ja.food.4');
    final b = WordBench(await testCatalog(), 'jpan'), f = b.frameOf('いちご');
    final ink = ugly(await b.write('いちご', 3), f.unit, 1.5, math.Random(3));
    await write(tester, c, ink, f);
    await Future<void>.delayed(const Duration(milliseconds: 300));
    c.check?.call();
    final all = Stopwatch()..start();
    while (!c.looksCloser && all.elapsed < const Duration(seconds: 10)) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(c.looksCloser, isTrue);
    final box = tester.getCenter(find.byKey(const Key('slot-scribble')));
    final pen = TestPointer(90, PointerDeviceKind.stylus);
    tester.binding.handlePointerEventForSource(pen.down(box), source: TestBindingEventSource.test);
    all.reset();
    while (c.busy && all.elapsed < const Duration(seconds: 10)) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    // ignore: avoid_print
    print('given up ${all.elapsedMilliseconds} ms after the pen came down');
    expect((c.busy, c.looksCloser, c.feedback, c.phase), (false, false, null, ScribblePhase.writing));
    tester.binding.handlePointerEventForSource(pen.up(), source: TestBindingEventSource.test);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
    s.dispose();
  });
}
