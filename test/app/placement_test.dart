import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/learning/learning.dart' as learning;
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

  test('fresh learners begin guided Japanese without self-report', () async {
    final s = await testServices(profile: calibratedProfile(), placed: false);
    final p = PracticeController(s);
    expect(p.placement, isNull);
    expect(p.plannerCard!.script, 'jpan');
    expect(p.plannerCard!.assistance, learning.Assistance.trace);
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
        expect(find.byKey(const Key('practice-dont-know')), findsNothing);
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
      while (p.plannerCard != null && !(p.plannerCard!.isWord && !p.plannerCard!.isProbe) && n < 12) {
        n++;
        final c = p.plannerCard!;
        p.recordForTest(c, legible: true);
      }
      expect(p.plannerCard?.isWord, isTrue, reason: 'words after $n cards');
      expect(n, lessThanOrEqualTo(10));
      await pumpEventQueue();
      expect(s.proficiency['cyrl']!.placedAt, isNotNull, reason: 'stored');
      expect(s.states.values.where((x) => x.progress.placed), isNotEmpty, reason: 'placed letters stored');
      expect(p.card!.isWord, isTrue);
      expect(p.card!.target.glyph.runes.length, greaterThan(1));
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
