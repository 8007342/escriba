// What an answer on the page of Scribbles changes for the next ones, and what
// is said of another word.
import 'dart:async';

import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/audio/audio.dart';
import 'package:escriba/grading/grading.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/quick/scribbles_from.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/reading.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:escriba/scribbles/spoken_place.dart';
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_app.dart';

/// Ugly and readable; the second look waits for [gate].
class _SlowReader extends FakeGrader {
  _SlowReader() : super(legible: false) {
    canBeRead = true;
  }

  final gate = Completer<void>();
  int asked = 0;

  @override
  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String glyph,
    required TextStyle style,
    List<String> confusables = const [],
    List<String> competitors = const [],
    String? styleKey,
    StyleProfile? profile,
    RefGlyph? reference,
    bool forReading = false,
  }) async {
    if (forReading) {
      asked++;
      await gate.future;
    }
    return super.grade(strokes: strokes, frame: frame, glyph: glyph, style: style, forReading: forReading);
  }
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  tearDown(() => ScribbleController.source = const ScribbleSource());

  late FakeGrader grader;
  late AppServices s;
  late NotebookViewModels vms;
  late ScribbleController c;

  Future<void> open(WidgetTester tester, {bool Function(ScribbleSentence)? only, Map<String, Object?> settings = const {}, Size size = ipad, SpeechService? speech, bool strong = false, FakeGrader? by}) async {
    ScribbleController.source = FileScribbles(only: only);
    grader = by ?? FakeGrader();
    final repo = MemoryRepository();
    await repo.open();
    await repo.putPref(PrefKeys.proficiency, {
      'latn-es': learning.ScriptProficiency.fromReport('latn-es', learning.SelfReport.never)
          .copyWith(placedAt: DateTime.utc(2026), placedLevel: -1, theta: strong ? 6 : null)
          .toJson(),
    });
    s = await testServices(
      repo: repo,
      grader: grader,
      speech: speech,
      profile: calibratedProfile(targets: ['latn-es']).copyWith(settings: {ScribbleKeys.deck: {'seed': 7}, ScribbleKeys.next: 'off', ...settings}),
    );
    vms = await pumpReal(tester, size, s);
    c = scribblesOf(vms);
    await tester.pump(const Duration(milliseconds: 50));
    await toScribble(tester);
  }

  Future<void> answer(WidgetTester tester, {bool right = true}) async {
    grader.legible = right;
    await writeInBox(tester, c);
    await check(tester);
    await tester.pump(const Duration(milliseconds: 900));
  }

  double theta() => s.proficiency['latn-es']!.theta + s.proficiency['latn-es']!.wordOffset;

  testWidgets('right answers raise the estimate of the Mix, a miss lowers it', (tester) async {
    await open(tester, only: sentenceOf('es.home.5'), strong: true);
    final before = theta();
    await answer(tester, right: false);
    final low = theta();
    expect(low, lessThan(before));
    // The second try has seen the model.
    await answer(tester);
    expect(theta(), low);
    c.next();
    await tester.pump();
    await answer(tester);
    expect(theta(), greaterThan(low));
    await closeApp(tester, s);
  });

  testWidgets('ugly but readable: right, said kindly, and the same score', (tester) async {
    Future<(String, double, Map<String, Object?>)> once({required bool ugly}) async {
      await open(tester, only: sentenceOf('es.home.5'), strong: true);
      grader.canBeRead = ugly;
      await answer(tester, right: !ugly);
      expect(c.phase, ScribblePhase.right);
      expect(c.feedback!.legible, isTrue);
      expect(c.reward, isNotNull);
      final a = (await s.repo.attempts()).single;
      final got = (c.feedback!.hints.firstOrNull?.text ?? '', theta(), a.toJson());
      await closeApp(tester, s);
      return got;
    }

    final (said, score, kept) = await once(ugly: true);
    final (_, fine, clean) = await once(ugly: false);
    expect(uglyLines, contains(said));
    expect(score, fine);
    expect(kept['legible'], clean['legible']);
    expect(kept['rating'], clean['rating']);
    expect('$kept', contains('ugly'));
    expect('$clean', isNot(contains('ugly')));
  });

  testWidgets('a second look is announced before it is taken, and only when needed', (tester) async {
    final note = find.byKey(const Key('scribble-looks-closer'));
    await open(tester, only: sentenceOf('es.home.5'), strong: true);
    await writeInBox(tester, c);
    grader
      ..legible = false
      ..canBeRead = true;
    await tester.tap(find.byKey(const Key('practice-check')));
    await tester.pump();
    expect(note, findsOneWidget);
    expect((c.busy, c.feedback), (true, null));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(note, findsNothing);
    expect(c.phase, ScribblePhase.right);
    await tester.pump(const Duration(milliseconds: 900));
    // Left in the middle of it: nothing is held against the next one.
    c.next();
    await tester.pump();
    await writeInBox(tester, c);
    await tester.tap(find.byKey(const Key('practice-check')));
    await tester.pump();
    c.next();
    await tester.pump(const Duration(milliseconds: 100));
    expect((c.busy, c.looksCloser, c.feedback), (false, false, null));
    // Plainly right: no note at any time.
    await writeInBox(tester, c);
    grader.legible = true;
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 20));
      expect(note, findsNothing);
    }
    expect(c.phase, ScribblePhase.right);
    await closeApp(tester, s);
  });

  testWidgets('pen down in the second look: the look is given up, the new ink counts', (tester) async {
    final slow = _SlowReader();
    await open(tester, only: sentenceOf('es.home.5'), strong: true, by: slow);
    await writeInBox(tester, c, at: .3);
    await tester.tap(find.byKey(const Key('practice-check')));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect((c.looksCloser, slow.asked), (true, 1));
    await writeInBox(tester, c, at: .6);
    // Found readable, but of ink that is no longer all there is.
    slow.gate.complete();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump();
    expect((c.busy, c.looksCloser, c.feedback, c.phase), (false, false, null, ScribblePhase.writing));
    expect(await s.repo.attempts(), isEmpty);
    // The next check is of both strokes.
    await check(tester);
    await tester.pump(const Duration(milliseconds: 900));
    expect((c.phase, c.ink.inkStrokes.length), (ScribblePhase.right, 2));
    expect((await s.repo.attempts()).length, 1);
    await closeApp(tester, s);
  });

  testWidgets('what cannot be read does not pass', (tester) async {
    await open(tester, only: sentenceOf('es.home.5'), strong: true);
    await answer(tester, right: false);
    expect(c.phase, ScribblePhase.wrong);
    await closeApp(tester, s);
  });

  test('ugly in many words, short and without blame', () {
    expect(uglyLines.toSet().length, greaterThanOrEqualTo(8));
    for (final l in uglyLines) {
      expect(l.length, lessThanOrEqualTo(60));
      expect(l, isNot(contains('\u2014')));
    }
    expect({for (var i = 0; i < 200; i++) uglyFeedback(i).hints.single.text}, uglyLines.toSet());
  });

  testWidgets('a word asked ahead of the estimate only raises it', (tester) async {
    await open(tester, only: sentenceOf('es.home.5'), settings: {ScribbleKeys.from: 'word'});
    final before = theta();
    await answer(tester, right: false);
    expect(theta(), before);
    c.next();
    await tester.pump();
    // With its model: still nothing.
    await tester.tap(find.byKey(const Key('practice-hint')));
    await tester.pump(const Duration(seconds: 4));
    await answer(tester);
    expect(theta(), before);
    c.next();
    await tester.pump();
    await answer(tester);
    expect(theta(), greaterThan(before));
    await closeApp(tester, s);
  });

  testWidgets('another word, well written, is named and is no miss', (tester) async {
    await open(tester, only: sentenceOf('es.home.5'));
    expect(c.sentence!.answer, 'gato');
    final before = theta();
    final f = c.ink.frame!;
    // A word about as wide as the ink written below.
    final other = [for (final w in s.wordsFor('latn-es')) w.text].firstWhere((w) => w.length <= 3 && !w.contains(' ') && !'gato'.contains(w) && w.length > 1);
    grader
      ..legible = false
      ..reads = {for (final w in s.wordsFor('latn-es')) if (w.text != 'gato') w.text};
    expect(f.unit, greaterThan(0));
    await writeInBox(tester, c, at: .2);
    await writeInBox(tester, c, at: .5);
    await check(tester);
    final fb = c.feedback!;
    expect(other, isNotEmpty);
    expect(fb.legible, isFalse);
    expect(fb.verdictTone, FeedbackTone.maybe);
    expect(fb.hints.single.text, contains('"gato"'));
    expect(fb.hints.single.text.length, lessThanOrEqualTo(72));
    await tester.pump(const Duration(milliseconds: 900));
    expect(theta(), before);
    expect(await s.repo.attempts(), isEmpty);
    // New ink is the next try.
    grader.reads = const {};
    await writeInBox(tester, c, at: .8);
    expect(c.phase, ScribblePhase.writing);
    await closeApp(tester, s);
  });

  group('whole sentences', () {
    Map<String, Object?> able(int read) => {
      ScribbleKeys.read: {'es': {'ok': read, 'no': 0, 'rest': 0}},
    };

    Future<Set<ScribbleTask>> run(WidgetTester tester, int n) async {
      final out = <ScribbleTask>{};
      for (var i = 0; i < n; i++) {
        c.next();
        await tester.pump();
        out.add(c.sentence!.task);
      }
      return out;
    }

    testWidgets('come by level only once this hand was read several times', (tester) async {
      await open(tester, size: portrait, settings: able(4), strong: true);
      expect(await run(tester, 40), isNot(contains(ScribbleTask.sentence)));
      await answer(tester);
      expect((s.profile.settings[ScribbleKeys.read] as Map)['es']['ok'], 5);
      expect(await run(tester, 40), containsAll([ScribbleTask.words, ScribbleTask.sentence]));
      await closeApp(tester, s);
    });

    testWidgets('chosen, they come at once; two refused give a rest, and no miss', (tester) async {
      await open(tester, size: portrait, settings: {ScribbleKeys.from: 'sentence'});
      // The test's screen is only known once a page was laid out.
      c.next();
      await tester.pump();
      expect(c.sentence!.isWhole, isTrue);
      final before = theta();
      for (var i = 0; i < 2; i++) {
        await answer(tester, right: false);
        c.next();
        await tester.pump();
      }
      expect(theta(), before);
      expect((s.profile.settings[ScribbleKeys.read] as Map)['es']['rest'], greaterThan(5));
      // Who chose them goes on with them.
      expect(c.sentence!.isWhole, isTrue);
      await answer(tester);
      expect(theta(), greaterThan(before));
      await closeApp(tester, s);
    });

    testWidgets('on a phone they are short enough to be written large, or do not come', (tester) async {
      await open(tester, size: phone, settings: {ScribbleKeys.from: 'sentence'});
      for (var i = 0; i < 12; i++) {
        if (c.sentence!.isWhole) expect(c.ink.frame!.unit, greaterThanOrEqualTo(26), reason: c.sentence!.answer);
        c.next();
        await tester.pump();
      }
      await closeApp(tester, s);
    });
  });

  testWidgets('the row of steps: a tap chooses, and says what it means', (tester) async {
    await open(tester);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RulesScope(metrics: const RuleMetrics(lineSpacing: 32), child: RuledPage(children: [ScribblesFromRow(c)])),
      ),
    );
    expect(find.textContaining('one letter and up'), findsOneWidget);
    for (final t in ScribbleTask.values) {
      final at = find.byKey(Key('quick-scribbles-from-${ScribblesFromRow.nameOf(t)}'));
      expect(tester.getSize(at).height, greaterThanOrEqualTo(44));
      await tester.tap(at);
      await tester.pump();
      expect(c.from, t);
      expect(find.textContaining(ScribblesFromRow.meaningOf(t)), findsOneWidget);
    }
    await closeApp(tester, s);
  });

  testWidgets('the voice is followed on the page', (tester) async {
    final speech = StubSpeechService();
    await open(tester, only: sentenceOf('es.home.5'), speech: speech);
    final m = tester.state<SpokenMarkerState>(find.byType(SpokenMarker));
    speech.spokenRange.value = SpokenRange(spokenText(c.sentence!), 0, 5);
    await tester.pump();
    expect(m.covered, isNotNull);
    speech.spokenRange.value = null;
    await tester.pump();
    expect(m.covered, isNull);
    await closeApp(tester, s);
  });
}
