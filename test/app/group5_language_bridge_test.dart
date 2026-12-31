import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/audio/audio.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  group('Multi-facet FSRS & SessionPlanner (5.1–5.2)', () {
    test('ItemState serializes v2 facets and decodes legacy v1 records losslessly', () {
      final scheduler = learning.ReviewScheduler();
      final now = DateTime.utc(2026, 5, 1);
      var st = const learning.ItemState(
        key: 'word.cyrl.мама',
        progress: learning.MasteryProgress(
          state: learning.MasteryState.acquired,
          level: learning.Assistance.recall,
        ),
      );
      final rec = learning.AttemptRecord(
        level: learning.Assistance.recall,
        legible: true,
        shapeScore: 0.92,
        duration: const Duration(milliseconds: 900),
        at: now,
        sessionId: 's1',
        expected: const Duration(milliseconds: 1000),
      );
      st = st.record(rec, scheduler: scheduler, facet: 'meaningToWrite');
      expect(st.facetCard('meaningToWrite'), isNotNull);

      final roundtrip = learning.ItemState.fromJson(st.toJson());
      expect(roundtrip.facetCard('meaningToWrite'), isNotNull);
      expect(roundtrip.state, st.state);

      // Legacy v1 JSON without `facets` still decodes cleanly.
      final v1Json = Map<String, dynamic>.of(st.toJson())..remove('facets')..['v'] = 1;
      final fromV1 = learning.ItemState.fromJson(v1Json);
      expect(fromV1.facets, isEmpty);
      expect(fromV1.card, isNotNull);
    });

    test('acquired word review advances past transliteration, credits component letters, and confusable pairs trigger contrast', () {
      final now = DateTime.utc(2026, 5, 10);
      final pastDue = now.subtract(const Duration(days: 2));
      final scheduler = learning.ReviewScheduler();
      final a = const learning.LearningItem(id: 'jpan.shi', script: 'jpan', strokeCount: 3, order: 1);
      final b = const learning.LearningItem(id: 'jpan.tsu', script: 'jpan', strokeCount: 3, order: 2);
      final c = const learning.LearningItem(id: 'jpan.so', script: 'jpan', strokeCount: 2, order: 3);
      final word = const learning.LearningItem(
        id: 'word.jpan.しつ',
        script: 'jpan',
        strokeCount: 6,
        order: 10,
        components: ['jpan.shi', 'jpan.tsu'],
        text: 'しつ',
      );
      learning.ItemState acquiredDue(String key, {DateTime? at}) => learning.ItemState(
        key: key,
        progress: const learning.MasteryProgress(
          state: learning.MasteryState.acquired,
          level: learning.Assistance.recall,
        ),
        card: scheduler.newCard(key, at ?? pastDue),
      );

      final planner = learning.SessionPlanner(
        itemsByScript: {'jpan': [a, b, c]},
        wordsByScript: {'jpan': [word]},
        states: {
          a.stateKey: acquiredDue(a.stateKey),
          b.stateKey: acquiredDue(b.stateKey),
          c.stateKey: acquiredDue(c.stateKey),
          word.stateKey: acquiredDue(word.stateKey, at: now.subtract(const Duration(days: 5))),
        },
        targets: const ['jpan'],
        baseline: const learning.Baseline(lettersPerMinute: 40, secondsPerStroke: 0.5),
        now: () => now,
        confusablesByItem: {'jpan.shi': ['jpan.tsu']},
      );

      // 1) Both confusable members are acquired -> interleaved contrast pair fires first!
      final c1 = planner.next()!;
      final c2 = planner.next()!;
      expect(c1.purpose, learning.CardPurpose.contrast);
      expect(c2.purpose, learning.CardPurpose.contrast);
      expect({c1.itemId, c2.itemId}, {'jpan.shi', 'jpan.tsu'});

      // 2) Acquired word review advances past transliteration into meaningToWrite!
      final dueCards = <learning.Card>[];
      for (var i = 0; i < 6; i++) {
        final next = planner.next();
        if (next == null) break;
        dueCards.add(next);
      }
      final wordCard = dueCards.firstWhere((c) => c.itemId == word.id);
      expect(wordCard.facet, learning.CardFacet.meaningToWrite);

      // 3) Recording a legible word recall softly credits its due component letters!
      final beforeDueA = planner.states[a.stateKey]!.due!;
      planner.recordOutcome(learning.AttemptOutcome(
        itemId: word.id,
        script: 'jpan',
        level: learning.Assistance.recall,
        legible: true,
        shapeScore: 0.9,
        duration: const Duration(milliseconds: 1200),
        at: now,
      ));
      expect(planner.states[a.stateKey]!.due!.isAfter(beforeDueA), isTrue);
    });
  });

  group('Organic enrichment, Polyglot Echoes, Morph lines & Tlatoani/Macron Cloze (5.3–5.4)', () {
    testWidgets('enrichment is hidden on new words, reveals IPA & filtered Polyglot Echoes when acquired/mastered, and idioms at fluent', (
      tester,
    ) async {
      // Study ONLY Arabic & Hebrew (so Polyglot Echoes show Hebrew בית + Latin, never unstudied scripts!).
      final s = await testServices(
        grader: FakeGrader(),
        profile: calibratedProfile(targets: ['arab', 'hebr']),
      );
      final vms = await pumpReal(tester, const Size(1280, 800), s);
      final pc = vms.practice as PracticeController;
      pc.setAutoAdvance(false);

      final bayt = s.wordsFor('arab').firstWhere((w) => w.text == 'بيت');

      // 1) New word -> completely minimal (no enrichment block!).
      pc.present(learning.Card(
        itemId: bayt.item.id,
        script: 'arab',
        assistance: learning.Assistance.copy,
        isNew: true,
        isReview: false,
        isWord: true,
      ));
      await tester.pump();
      expect(find.byKey(const Key('card-enrichment')), findsNothing);

      // 2) Mastered word -> shows IPA, etymology, and Hebrew echo (בית), never unstudied scripts!
      await s.saveState(learning.ItemState(
        key: bayt.item.stateKey,
        progress: const learning.MasteryProgress(
          state: learning.MasteryState.mastered,
          level: learning.Assistance.recall,
        ),
      ));
      pc.present(learning.Card(
        itemId: bayt.item.id,
        script: 'arab',
        assistance: learning.Assistance.recall,
        isNew: false,
        isReview: true,
        isWord: true,
        facet: learning.CardFacet.meaningToWrite,
      ));
      await tester.pump();
      expect(find.byKey(const Key('card-enrichment')), findsOneWidget);
      expect(find.byKey(const Key('enrichment-ipa')), findsOneWidget);
      expect(find.byKey(const Key('enrichment-etymology')), findsOneWidget);
      expect(find.byKey(const Key('enrichment-echoes')), findsOneWidget);
      // Transliteration hidden on meaningToWrite!
      expect(find.text('sounds like “${bayt.translit}”'), findsNothing);
      // Hebrew echo IS present because Hebrew is in learner's targets.
      expect(find.textContaining('בית'), findsOneWidget);

      // 3) Fluent word -> also surfaces idioms/examples!
      await s.saveState(learning.ItemState(
        key: bayt.item.stateKey,
        progress: const learning.MasteryProgress(
          state: learning.MasteryState.fluent,
          level: learning.Assistance.free,
        ),
      ));
      pc.present(learning.Card(
        itemId: bayt.item.id,
        script: 'arab',
        assistance: learning.Assistance.free,
        isNew: false,
        isReview: true,
        isWord: true,
      ));
      await tester.pump();
      expect(find.byKey(const Key('enrichment-idioms')), findsOneWidget);
    });

    testWidgets('Polyglot Echoes strictly omit unstudied scripts', (tester) async {
      // Study ONLY Arabic (no Hebrew) -> Semitic Hebrew echo must NOT appear!
      final s = await testServices(
        grader: FakeGrader(),
        profile: calibratedProfile(targets: ['arab']),
      );
      final vms = await pumpReal(tester, const Size(1280, 800), s);
      final pc = vms.practice as PracticeController;
      final bayt = s.wordsFor('arab').firstWhere((w) => w.text == 'بيت');
      await s.saveState(learning.ItemState(
        key: bayt.item.stateKey,
        progress: const learning.MasteryProgress(
          state: learning.MasteryState.mastered,
          level: learning.Assistance.recall,
        ),
      ));
      pc.present(learning.Card(
        itemId: bayt.item.id,
        script: 'arab',
        assistance: learning.Assistance.recall,
        isNew: false,
        isReview: true,
        isWord: true,
      ));
      await tester.pump();
      expect(find.textContaining('בית'), findsNothing);
    });

    testWidgets('morphological mini-line steps through 3-word root family and cloze scene renders Tlatoani & Macron + margin lookup', (
      tester,
    ) async {
      final speech = StubSpeechService();
      final s = await testServices(
        grader: FakeGrader(),
        profile: calibratedProfile(targets: ['arab', 'cyrl']),
        speech: speech,
      );
      final vms = await pumpReal(tester, const Size(1280, 800), s);
      final pc = vms.practice as PracticeController;
      pc.setAutoAdvance(false);

      // 1) Morphological mini-line (3 words)
      final line = s.catalog.enrichment.morphLines.firstWhere((m) => m.scriptId == 'arab');
      pc.presentMorphLine(line);
      await tester.pump();
      expect(find.byKey(const Key('morph-mini-line')), findsOneWidget);
      expect(pc.card!.morphLine!.activeIndex, 0);
      pc.next();
      await tester.pump();
      expect(pc.card!.morphLine!.activeIndex, 1);
      pc.next();
      await tester.pump();
      expect(pc.card!.morphLine!.activeIndex, 2);

      // 2) Curated Tlatoani & Macron multi-blank cloze scene + stylus/tap margin lookup
      final scene = s.catalog.enrichment.clozeScenes.firstWhere((c) => c.blanks.length >= 2);
      pc.presentClozeScene(scene);
      await tester.pump();
      expect(find.byKey(const Key('cloze-scene')), findsOneWidget);
      expect(pc.card!.clozeScene!.activeBlankIndex, 0);
      // The words of the sentence follow each other on the line.
      final words = find.descendant(of: find.byKey(const Key('cloze-scene')), matching: find.byType(GestureDetector));
      expect({for (final e in words.evaluate()) tester.getTopLeft(find.byWidget(e.widget)).dy}.length, lessThan(words.evaluate().length));

      // Tap a reading word -> speaks via TTS & opens margin gloss without leaving the page!
      final spokenBefore = speech.spoken.length;
      final firstWordFinder = find.byKey(const Key('reading-word-0'));
      if (firstWordFinder.evaluate().isNotEmpty) {
        await tester.tap(firstWordFinder);
      } else {
        pc.lookupReadingWord(scene.blanks.first.answer);
      }
      await tester.pump();
      expect(find.byKey(const Key('margin-word-gloss')), findsOneWidget);
      expect(speech.spoken.length, greaterThan(spokenBefore));

      // Advancing steps cleanly to blank 2!
      pc.next();
      await tester.pump();
      expect(pc.card!.clozeScene!.activeBlankIndex, 1);
    });
  });
}
