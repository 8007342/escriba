// Big and small letters on the page (`r4-capitals`): what passes, what is
// said, and what the page shows then.
// --dart-define=SHOTS=<folder> with --update-goldens renders the pages there.
import 'package:escriba/app/app.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/grading/grading_core.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/error_highlight.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import '../scribbles/scribble_app.dart';
import 'app_helpers.dart';

const _shots = String.fromEnvironment('SHOTS');

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  tearDown(() => ScribbleController.source = const ScribbleSource());

  Future<void> shot(String name) async {
    if (_shots.isNotEmpty) await expectLater(find.byType(EscribaApp), matchesGoldenFile('$_shots/$name.png'));
  }

  String said(AttemptFeedbackView f) => f.hints.map((h) => h.text).join(' | ').replaceAll(RegExp('[\u2068\u2069]'), '');
  InkHighlight model(List<GradingStroke> s) => InkHighlight(model: [for (final l in s) [for (final p in l.points) P2(p.x + 6, p.y - 4)]]);

  group('a gap in a Scribble', () {
    for (final (id, answer, reads, off, sentence) in [
      ('en.countries.9', 'Hungary', 'Hungary', [0], 'Hungary is a country, so it starts with a big H.'),
      ('en.sports.2', 'Football', 'Football', [0], 'A sentence starts with a big letter: Football.'),
      ('en.time_calendar.1', 'Wednesday', 'Wednesday', [0], 'In English, days start with a big letter: Wednesday.'),
      // A letter by itself: only its other case is read.
      ('en.people_family.1', 'r', 'R', <int>[], 'I can read it. Here room starts with a small r.'),
      ('en.chemistry.14', 'K', 'k', <int>[], null),
    ]) {
      testWidgets('$id, $answer', (tester) async {
        ScribbleController.source = FileScribbles(only: sentenceOf(id));
        final grader = FakeGrader(legible: false, highlight: model)
          ..reads = {reads}
          ..otherCase = {if (off.isNotEmpty) answer: off};
        final s = await testServices(
          grader: grader,
          profile: calibratedProfile(targets: ['latn-en']).copyWith(settings: {ScribbleKeys.deck: {'seed': 7}, ScribbleKeys.next: 'off'}),
        );
        final c = scribblesOf(await pumpReal(tester, ipad, s));
        await tester.pump(const Duration(milliseconds: 100));
        await toScribble(tester);
        expect(c.sentence!.answer, answer);
        expect(c.caseCue, answer == answer.toLowerCase() ? isNull : contains('big'));
        await writeInBox(tester, c);
        await check(tester);
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 150));
        }
        expect(c.phase, ScribblePhase.right);
        // K and k differ in size alone: nothing is said of it.
        if (sentence == null) {
          expect(said(c.feedback!), isNot(contains('big')));
        } else {
          expect(said(c.feedback!), sentence);
          expect(c.feedback!.hints.first.tone, FeedbackTone.maybe);
          expect(c.feedback!.showsModel, isTrue, reason: 'how it is spelt');
          expect(c.feedback!.highlight!.hasModel, isTrue);
        }
        await shot('scribble-$answer');
        await closeApp(tester, s);
      });
    }

    testWidgets('the right case, and another word', (tester) async {
      ScribbleController.source = FileScribbles(only: sentenceOf('en.countries.9'));
      final grader = FakeGrader(legible: false);
      final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['latn-en']).copyWith(settings: {ScribbleKeys.next: 'off'}));
      final c = scribblesOf(await pumpReal(tester, ipad, s));
      await tester.pump(const Duration(milliseconds: 100));
      await toScribble(tester);
      await writeInBox(tester, c);
      await check(tester);
      expect(c.phase, ScribblePhase.wrong);
      expect(said(c.feedback!), isNot(contains('big')));
      await closeApp(tester, s);
    });
  });

  group('a card', () {
    Future<PracticeController> open(WidgetTester tester, FakeGrader grader, String text, {required bool word}) async {
      final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['latn-en']));
      addTearDown(s.dispose);
      final p = (await pumpReal(tester, ipad, s)).practice as PracticeController..setAutoAdvance(false);
      p.present(learning.Card(
        itemId: word ? s.wordsFor('latn-en').firstWhere((w) => w.text == text).item.id : s.itemsFor('latn-en').firstWhere((i) => s.catalog.item(i.id)!.glyph == text).id,
        script: 'latn-en',
        assistance: learning.Assistance.recall,
        isNew: false,
        isReview: true,
        isWord: word,
      ));
      await tester.pump(const Duration(milliseconds: 300));
      await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
      await tester.tap(find.byKey(const Key('practice-check')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      return p;
    }

    testWidgets('that teaches the small letter says that the big one is another', (tester) async {
      final p = await open(tester, FakeGrader(legible: false, highlight: model)..reads = {'G'}, 'g', word: false);
      expect(p.feedback!.legible, isFalse);
      expect(said(p.feedback!), 'That is the big G. This card asks for the small g.');
      await shot('card-letter');
    });

    testWidgets('whose letter is not the big one either says nothing of it', (tester) async {
      final p = await open(tester, FakeGrader(legible: false, highlight: model), 'g', word: false);
      expect(said(p.feedback!), isNot(contains('big')));
    });

    testWidgets('with a word passes it in big letters, and shows it in small ones', (tester) async {
      final p = await open(tester, FakeGrader(highlight: model)..otherCase = {'green': [0, 1, 2, 3, 4]}, 'green', word: true);
      expect(p.feedback!.legible, isTrue);
      expect(said(p.feedback!), 'I can read your big letters. In small ones it is green.');
      final painter = tester.widget<CustomPaint>(find.byKey(const Key('error-highlight'))).painter! as ErrorHighlightPainter;
      expect(painter.showModel, isTrue);
      await shot('card-word');
    });
  });
}
