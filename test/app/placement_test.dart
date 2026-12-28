import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/grading/grading.dart' show Assessment, Stage0Scores;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/storage/storage.dart';
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

const ipad = Size(1366, 1024);
const phone = Size(390, 844);

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  group('words from the content', () {
    test('every default target script has practice words spelled with its own letters', () async {
      final cat = await testCatalog();
      for (final script in ['arab', 'cyrl', 'hans', 'hant', 'jpan', 'hebr', 'deva', 'hang']) {
        final letters = learningItemsFor(cat, script);
        final keys = {for (final l in letters) l.stateKey};
        final words = wordEntriesFor(cat, script, letters);
        expect(words.length, greaterThanOrEqualTo(5), reason: script);
        for (final w in words) {
          expect(w.item.isWord, isTrue);
          expect(w.item.components.length, inInclusiveRange(2, 7), reason: '${w.text} in $script');
          expect(keys, containsAll(w.item.components.toSet()), reason: '${w.text} in $script');
        }
        // Shortest first.
        final lengths = [for (final w in words) w.item.components.length];
        expect(lengths, [...lengths]..sort(), reason: script);
      }
    });

    test('Russian мама is spelled м-а-м-а and means mother', () async {
      final cat = await testCatalog();
      final letters = learningItemsFor(cat, 'cyrl');
      final mama = wordEntriesFor(cat, 'cyrl', letters).firstWhere((w) => w.text == 'мама');
      expect(mama.item.components, ['cyrl-ru.em', 'cyrl-ru.a', 'cyrl-ru.em', 'cyrl-ru.a']);
      expect(mama.meanings['en'], 'mother');
      expect(mama.translit, 'mama');
    });

    test('Korean 나무 is spelled with the blocks 나 and 무 and means tree', () async {
      final cat = await testCatalog();
      final letters = learningItemsFor(cat, 'hang');
      final words = wordEntriesFor(cat, 'hang', letters);
      final namu = words.firstWhere((w) => w.text == '나무');
      expect(namu.item.components, ['hang-ko.ub098', 'hang-ko.ubb34']);
      expect(namu.meanings['en'], 'tree');
      expect(namu.translit, 'namu');
      expect(words.length, greaterThanOrEqualTo(40));
    });
  });

  test('a fresh script asks one letter first; "I don\'t know" and it is taught at once', () async {
    final s = await testServices(profile: calibratedProfile(), placed: false);
    final p = PracticeController(s);
    expect(p.placement, isNull);
    expect(p.plannerCard!.script, 'jpan');
    expect(p.plannerCard!.purpose, learning.CardPurpose.placement);
    expect(p.canNotKnow, isTrue);
    final asked = p.plannerCard!.itemId;
    p.dontKnow();
    expect((p.plannerCard!.itemId, p.plannerCard!.assistance), (asked, learning.Assistance.trace));
    expect(p.canNotKnow, isFalse);
    expect((p.done, p.runSettings.cards), (1, 1));
    // One answer is enough: no second question about this script.
    for (var i = 0; i < 12; i++) {
      final c = p.plannerCard!;
      expect(c.script == 'jpan' && c.purpose == learning.CardPurpose.placement, isFalse);
      p.recordForTest(c, legible: c.assistance != learning.Assistance.recall);
    }
  });

  test('the verdict on each letter of a word reaches the planner', () {
    const a = Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [], letters: [true, false, true]);
    final o = attemptOutcome(a, itemId: 'word.x', script: 'cyrl', level: learning.Assistance.recall, duration: const Duration(seconds: 5), at: DateTime(2026));
    expect(o.letters, [true, false, true]);
  });

  test('card 81 of a sitting comes without an end', () async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
    final p = PracticeController(s);
    for (var i = 0; i < 100; i++) {
      // Only the rounds have ends.
      if (p.plannerCard == null) {
        expect(i % 30, 0, reason: 'card ${i + 1}');
        p.anotherRound();
      }
      p.recordForTest(p.plannerCard!, legible: true);
    }
    expect(p.done, 10);
  });

  testWidgets('time to think: a question never shows its answer, an ordinary recall does', (tester) async {
    String? model() => tester.widget<InkSurface>(find.byType(InkSurface).last).traceGlyph;
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']), placed: false);
    final p = (await pumpReal(tester, phone, s)).practice as PracticeController;
    expect(p.canNotKnow, isTrue);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(model(), isNull);
    await tester.tap(find.byKey(const Key('practice-dont-know')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(p.plannerCard!.assistance, learning.Assistance.trace);
    expect(model(), 'а');
    p.present(learning.Card(itemId: p.plannerCard!.itemId, script: 'cyrl', assistance: learning.Assistance.recall, isNew: false, isReview: true));
    await tester.pump();
    expect(model(), isNull);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    expect(model(), 'а');
  });

  test('a child is not asked', () async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']).copyWith(ageBand: AgeBand.child), placed: false);
    expect(PracticeController(s).plannerCard!.assistance, learning.Assistance.trace);
  });

  group('optional placement page', () {
    for (final (label, size) in [('tablet', ipad), ('phone', phone)]) {
      testWidgets('a fresh profile is asked where it starts ($label), then probe cards follow', (tester) async {
        final s = await testServices(profile: calibratedProfile(targets: ['cyrl', 'arab']).copyWith(settings: {'askPlacement': true}), placed: false);
        await pumpReal(tester, size, s);
        expect(find.byKey(const Key('placement')), findsOneWidget);
        expect(find.byKey(const Key('slot-known')), findsNothing);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('placement-cyrl-fluent')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('placement-arab-never')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('placement-start-box')));
        await tester.pump(const Duration(milliseconds: 300));

        expect(s.proficiency['cyrl']!.selfReport, learning.SelfReport.fluent);
        expect(s.proficiency['arab']!.selfReport, learning.SelfReport.never);
        expect(find.byKey(const Key('placement')), findsNothing);
        expect(find.byKey(const Key('slot-target')), findsOneWidget);
        final dontKnow = find.byKey(const Key('practice-dont-know'));
        expect(dontKnow, findsOneWidget);
        expect(tester.getRect(dontKnow).overlaps(tester.getRect(find.byKey(const Key('slot-target')))), isFalse);
        expect(find.byKey(const Key('practice-know')), findsNothing);
        expect(find.byKey(const Key('recall-mark')), findsWidgets, reason: 'a probe hides the model');
        expect(tester.takeException(), isNull);
      });
    }

    test('"I don\'t know" on every probe places a beginner at the first group', () async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']).copyWith(settings: {'askPlacement': true}), placed: false);
      final p = PracticeController(s);
      expect(p.placement, isNotNull);
      p.choosePlacement('cyrl', learning.SelfReport.little);
      p.startPractice();
      await pumpEventQueue();
      var probes = 0;
      while (p.plannerCard?.isProbe ?? false) {
        probes++;
        p.recordForTest(p.plannerCard!, legible: false);
        if (probes > 10) fail('probe did not end');
      }
      await pumpEventQueue();
      expect(probes, inInclusiveRange(2, 4));
      expect(s.proficiency['cyrl']!.placedLevel, -1);
      expect(p.plannerCard!.assistance, learning.Assistance.trace, reason: 'taught from the guide');
    });

    test('a wiped profile is placed again, and a fluent writer reaches words quickly', () async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
      // Some progress, then "Erase all my data".
      final first = s.itemsFor('cyrl').first;
      await s.saveState(
        learning.ItemState.placed(first.stateKey, DateTime.now(), score: 1, scheduler: learning.ReviewScheduler()),
      );
      await s.eraseAll();
      expect(s.proficiency, isEmpty);
      expect(s.states, isEmpty);
      await s.updateProfile(calibratedProfile(targets: ['cyrl']).copyWith(settings: {'askPlacement': true}));

      final p = PracticeController(s);
      expect(p.placement!.scripts.map((x) => x.id), ['cyrl']);
      p.choosePlacement('cyrl', learning.SelfReport.fluent);
      p.startPractice();
      await pumpEventQueue();
      var n = 0;
      // A learner who writes everything: every probe passes ("submit" is
      // simulated by recording through the planner's outcome path).
      while (p.plannerCard != null && p.plannerCard!.isProbe && n < 40) {
        n++;
        final c = p.plannerCard!;
        p.recordForTest(c, legible: true);
      }
      await pumpEventQueue();
      expect(s.itemsFor('cyrl').where((i) => !i.unfamiliar && !(s.states[i.stateKey]?.state.isAcquiredOrBetter ?? false)), isEmpty,
          reason: 'every letter known after $n cards');
      expect(n, lessThanOrEqualTo(25));
      expect(s.proficiency['cyrl']!.placedAt, isNotNull, reason: 'stored');
      expect(s.states.values.where((x) => x.progress.placed), isNotEmpty, reason: 'placed letters stored');
    });
  });

  group('letters the learner already writes', () {
    Future<(AppServices, PracticeController)> start(List<String> known, List<String> targets, {bool ask = true, AgeBand? age}) async {
      final s = await testServices(
        profile: calibratedProfile(targets: targets).copyWith(
          knownLanguages: known,
          ageBand: age,
          settings: {if (ask) 'askPlacement': true},
        ),
        placed: false,
      );
      return (s, PracticeController(s));
    }

    /// Writes every probe card with [legible] and returns their number.
    Future<int> probe(PracticeController p, {required bool legible}) async {
      var n = 0;
      while (p.plannerCard!.purpose == learning.CardPurpose.placement) {
        n++;
        p.recordForTest(p.plannerCard!, legible: legible);
        if (n > 8) fail('more than 8 probe cards');
      }
      await pumpEventQueue();
      return n;
    }

    /// Writes every card that asks what they know, words and letters.
    Future<int> confirmed(PracticeController p) async {
      var n = 0;
      while (p.plannerCard!.isProbe) {
        expect(p.plannerCard!.isNew, isFalse, reason: '${p.plannerCard}');
        p.recordForTest(p.plannerCard!, legible: true);
        if (++n > 40) fail('more than 40 cards');
      }
      await pumpEventQueue();
      return n;
    }

    test('a Spanish speaker learning French is probed, not asked', () async {
      final (s, p) = await start(['es'], ['latn-fr']);
      expect(p.placement, isNull);
      expect(p.plannerCard!.purpose, learning.CardPurpose.placement);
      expect(p.plannerCard!.isWord, isTrue, reason: 'starts at the words');
      expect(s.states, isEmpty, reason: 'nothing is acquired on the tick');
    });

    test('an Arabic speaker learning English is asked', () async {
      final (_, p) = await start(['ar'], ['latn-en']);
      expect(p.placement!.scripts.map((x) => x.name), ['الإنجليزية']);
    });

    test('only the scripts to ask about are listed', () async {
      final (_, p) = await start(['es'], ['latn-fr', 'cyrl']);
      expect(p.placement!.scripts.map((x) => x.id), ['cyrl']);
    });

    test('Spanish to French: é and ü are placed; ç, œ and è are new, taught with a model', () async {
      final (s, p) = await start(['es'], ['latn-fr']);
      await confirmed(p);
      bool acquired(String glyph) =>
          s.states[s.itemsFor('latn-fr').firstWhere((i) => s.catalog.item(i.id)!.glyph == glyph).stateKey]?.state.isAcquiredOrBetter ?? false;
      for (final g in ['a', 'z', 'k', 'é', 'ü']) {
        expect(acquired(g), isTrue, reason: g);
      }
      for (final g in ['ç', 'œ', 'è']) {
        expect(acquired(g), isFalse, reason: g);
      }
      final fresh = <String, learning.Assistance>{};
      for (var i = 0; i < 12; i++) {
        final c = p.plannerCard!;
        if (c.isNew && !c.isWord) fresh[s.catalog.item(c.itemId)!.glyph] = c.assistance;
        p.recordForTest(c, legible: true);
      }
      expect(fresh, isNotEmpty);
      expect(fresh.keys, everyElement(isIn(['à', 'â', 'æ', 'ç', 'è', 'ê', 'ë', 'î', 'ï', 'ô', 'œ', 'ù', 'û', 'ÿ'])));
      expect(fresh.values.toSet(), {learning.Assistance.trace});
    });

    test('an English speaker practising English goes on with words', () async {
      final (s, p) = await start(['en'], ['latn-en']);
      expect(await confirmed(p), lessThanOrEqualTo(25));
      expect(s.states.keys.where((k) => k.startsWith('latin.')), hasLength(26));
      for (var i = 0; i < 6; i++) {
        final c = p.plannerCard!;
        expect(c.isWord || !c.isNew, isTrue, reason: '$c');
        p.recordForTest(c, legible: true);
      }
    });

    test('a failed probe teaches from the first letters', () async {
      final (s, p) = await start(['en'], ['latn-en']);
      await probe(p, legible: false);
      expect(s.states.values.where((x) => x.state.isAcquiredOrBetter), isEmpty);
      expect((p.plannerCard!.isWord, p.plannerCard!.assistance), (false, learning.Assistance.trace));
      for (var i = 0; i < 20 && !p.plannerCard!.isNew; i++) {
        p.recordForTest(p.plannerCard!, legible: true);
      }
      expect(['c', 'a', 'd', 'g'], contains(s.catalog.item(p.plannerCard!.itemId)!.glyph),
          reason: 'the first new letter is of the first family');
    });

    test('French after English offers no base letter as new', () async {
      final (s, p) = await start(['en'], ['latn-en']);
      await probe(p, legible: true);
      await s.updateProfile(s.profile.copyWith(targetScripts: ['latn-en', 'latn-fr']));
      for (var i = 0; i < 30 && p.plannerCard != null; i++) {
        final c = p.plannerCard!;
        if (c.isNew && !c.isWord) {
          expect('abcdefghijklmnopqrstuvwxyz', isNot(contains(s.catalog.item(c.itemId)!.glyph)));
        }
        p.recordForTest(c, legible: true);
      }
    });

    test('children start guided', () async {
      final (_, p) = await start(['en'], ['latn-en'], age: AgeBand.child);
      expect(p.plannerCard!.assistance, learning.Assistance.trace);
    });
  });

  testWidgets('a word card: the word in a wide box, hidden until checked, graded as a word', (tester) async {
    final grader = FakeGrader();
    final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['cyrl']));
    final vms = await pumpReal(tester, ipad, s);
    final p = vms.practice as PracticeController;
    final mama = s.wordsFor('cyrl').firstWhere((w) => w.text == 'мама');
    p.present(learning.Card(
      itemId: mama.item.id,
      script: 'cyrl',
      assistance: learning.Assistance.recall,
      isNew: true,
      isReview: false,
      isWord: true,
      purpose: learning.CardPurpose.word,
    ));
    await tester.pump();
    expect(p.card!.isWord, isTrue);
    expect(find.text('мама'), findsNothing, reason: 'recall: from its sound and meaning');
    expect(find.textContaining('mama'), findsWidgets);
    final slot = tester.getRect(find.byKey(const Key('slot-target')));
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.tap(find.byKey(const Key('practice-check')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(grader.lastGlyph, 'мама');
    expect(find.text('мама'), findsWidgets, reason: 'shown once checked');
    expect(slot.width, greaterThan(slot.height));
    expect(tester.takeException(), isNull);
  });

  group('rounds', () {
    test('after a round the page offers another round, and practice goes on', () async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
      final p = PracticeController(s, config: const learning.PacingConfig(roundCardsAdult: 5));
      expect(p.planned, 5);
      for (var i = 0; i < 5; i++) {
        expect(p.card, isNotNull);
        p.recordForTest(p.plannerCard!, legible: true);
      }
      expect(p.card, isNull);
      expect(p.roundEnd, isNotNull);
      expect(p.roundEnd!.cards, 5);
      p.anotherRound();
      expect(p.roundEnd, isNull);
      expect(p.card, isNotNull);
      expect(p.done, 0);
    });

    testWidgets('the round-end page has a box to tick for another round', (tester) async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
      final vms = await pumpReal(tester, phone, s);
      final p = vms.practice as PracticeController;
      for (var i = 0; i < p.roundCards; i++) {
        p.recordForTest(p.plannerCard!, legible: true);
      }
      await tester.pump();
      expect(find.byKey(const Key('round-end')), findsOneWidget);
      expect(find.textContaining('nothing due'), findsNothing);
      await tester.tap(find.byKey(const Key('another-round-box')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('slot-target')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
