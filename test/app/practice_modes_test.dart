// The practice modes on the top notes and in Quick Settings: they narrow
// what comes next, and lose nothing (practice-modes).
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/practice_variety.dart';
import 'package:escriba/app/services.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:escriba/storage/storage.dart' show AgeBand;
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'app_helpers.dart';

const _notes = [
  'practice-quick', 'practice-mode-mix', 'practice-mode-letters', 'practice-mode-words', 'practice-mode-review',
  'tab-practice-start', 'tab-practice-sofar', 'tab-practice-now',
];

/// A learner who knows the first [n] letters of [targets]; [due]: reviews wait.
Future<AppServices> _learner({List<String> targets = const ['cyrl', 'arab'], int n = 8, bool due = false}) async {
  final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: targets));
  final at = s.clock().subtract(Duration(days: due ? 30 : 0, hours: 1));
  for (final t in targets) {
    for (final i in s.itemsFor(t).take(n)) {
      await s.saveState(learning.ItemState.placed(i.stateKey, at, score: 0.9, scheduler: learning.ReviewScheduler(enableFuzzing: false)));
    }
  }
  return s;
}

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  for (final size in const [Size(390, 844), Size(844, 390), Size(800, 1280), Size(1280, 800), Size(1280, 720)]) {
    testWidgets('the notes fit, stand apart and cover nothing to tap at $size', (tester) async {
      final s = await _learner();
      await pumpReal(tester, size, s);
      final rects = {for (final id in _notes) id: tester.getRect(find.byKey(Key(id)))};
      final tall = size.width < size.height;
      for (final e in rects.entries) {
        final r = e.value;
        expect(r.left >= 0 && r.top >= 0 && r.right <= size.width && r.bottom <= size.height, isTrue, reason: '${e.key} $r');
        expect(r.width, greaterThanOrEqualTo(44), reason: e.key);
        expect(r.height, greaterThanOrEqualTo(tall ? 43.9 : 23), reason: e.key);
        for (final o in rects.entries) {
          if (o.key != e.key) expect(r.overlaps(o.value), isFalse, reason: '${e.key} and ${o.key}');
        }
      }
      final tappable = find.byWidgetPredicate((w) => w is ScribbleButton || w is MarkArea || w is DogEar);
      expect(tappable, findsWidgets);
      for (final el in tappable.evaluate()) {
        var r = tester.getRect(find.byWidget(el.widget));
        // Only what shows: a long page scrolls under its edge.
        final view = find.ancestor(of: find.byWidget(el.widget), matching: find.byType(SingleChildScrollView));
        for (final v in view.evaluate()) {
          r = r.intersect(tester.getRect(find.byWidget(v.widget)));
        }
        if (r.width <= 0 || r.height <= 0) continue;
        for (final e in rects.entries) {
          expect(r.overlaps(e.value), isFalse, reason: '${e.key} ${e.value} covers ${el.widget.key ?? el.widget} $r');
        }
      }
      s.dispose();
    });
  }

  testWidgets('a mode replaces an untouched card, and nothing is recorded', (tester) async {
    final s = await _learner();
    final before = {for (final e in s.states.entries) e.key: '${e.value.toJson()}'};
    final pc = (await pumpReal(tester, const Size(390, 844), s)).practice as PracticeController;
    pc.setMode(PracticeMode.letters);
    await tester.pump();
    expect(pc.plannerCard!.isWord, isFalse);
    await tester.tap(find.byKey(const Key('practice-mode-words')));
    await tester.pumpAndSettle();
    expect(pc.plannerCard!.isWord, isTrue);
    expect(pc.done, 0);
    expect(pc.runSettings.cards, 0);
    expect({for (final e in s.states.entries) e.key: '${e.value.toJson()}'}, before);
    expect(s.practiceFocus.mode, PracticeMode.words);
    // And back again: a letter is not a word, everything is.
    await tester.tap(find.byKey(const Key('practice-mode-letters')));
    await tester.pumpAndSettle();
    expect(pc.plannerCard!.isWord, isFalse);
    final open = pc.plannerCard;
    await tester.tap(find.byKey(const Key('practice-mode-mix')));
    await tester.pumpAndSettle();
    expect(pc.plannerCard, same(open));
    s.dispose();
  });

  testWidgets('a card with ink stays; the next one follows the mode', (tester) async {
    final s = await _learner(targets: ['cyrl']);
    final pc = (await pumpReal(tester, const Size(1280, 720), s)).practice as PracticeController;
    pc.setMode(PracticeMode.letters);
    await tester.pump();
    final open = pc.plannerCard!;
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.tap(find.byKey(const Key('practice-mode-words')));
    await tester.pump();
    expect(pc.plannerCard, same(open));
    expect(pc.inkFor(PracticeSlot.target).inkStrokes, hasLength(1));
    pc.recordForTest(open, legible: true);
    await tester.pump();
    expect(pc.plannerCard!.isWord, isTrue);
    await tester.pump(const Duration(seconds: 10));
    s.dispose();
  });

  testWidgets('a quick review is ten cards, then the mode before it', (tester) async {
    final s = await _learner(due: true);
    final pc = (await pumpReal(tester, const Size(390, 844), s)).practice as PracticeController;
    pc.setMode(PracticeMode.letters);
    pc.recordForTest(pc.plannerCard!, legible: true);
    await tester.pump();
    await tester.tap(find.byKey(const Key('practice-mode-review')));
    await tester.pumpAndSettle();
    expect((pc.done, pc.planned), (0, 10));
    expect(s.practiceFocus.mode, PracticeMode.letters, reason: 'a review is not what the next start opens with');
    for (var i = 0; i < 10; i++) {
      expect(pc.plannerCard!.isNew, isFalse);
      pc.recordForTest(pc.plannerCard!, legible: true);
      await tester.pump();
    }
    expect(find.byKey(const Key('round-end')), findsOneWidget);
    expect(pc.runSettings.cards, 11, reason: 'the run keeps every card');
    await tester.tap(find.byKey(const Key('another-round-box')));
    await tester.pumpAndSettle();
    expect(pc.focus.mode, PracticeMode.letters);
    expect(pc.planned, 30);
    s.dispose();
  });

  testWidgets('a beginner: words and review say what they wait for', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['cyrl']));
    final pc = (await pumpReal(tester, const Size(390, 844), s)).practice as PracticeController;
    final open = pc.plannerCard;
    expect(pc.focus.closed.keys, {PracticeMode.words, PracticeMode.review});
    await tester.tap(find.byKey(const Key('practice-mode-words')));
    await tester.pumpAndSettle();
    expect(pc.plannerCard, same(open));
    expect(pc.focus.mode, PracticeMode.mix);
    expect(find.text('words: after three letters'), findsOneWidget);
    expect(find.text('review: nothing learned yet'), findsOneWidget);
    expect(tester.takeException(), isNull);
    s.dispose();
  });

  testWidgets('quick settings: one language and back, without the Languages page', (tester) async {
    final s = await _learner(targets: ['cyrl', 'arab', 'hebr']);
    final pc = (await pumpReal(tester, const Size(390, 844), s)).practice as PracticeController;
    await tester.tap(find.byKey(const Key('practice-quick')));
    await tester.pumpAndSettle();
    for (final id in ['quick-scope-all', 'quick-scope-arab', 'quick-mode-words', 'quick-mode-mix']) {
      final r = tester.getRect(find.byKey(Key(id)));
      expect(r.height > 43.9 && r.width > 43.9, isTrue, reason: '$id $r');
    }
    await tester.tap(find.byKey(const Key('quick-scope-arab')));
    await tester.pumpAndSettle();
    expect(pc.plannerCard!.script, 'arab');
    expect(s.targets, ['cyrl', 'arab', 'hebr'], reason: 'the selection itself is untouched');
    pc.toggleLanguage('hebr');
    expect(pc.focus.line, startsWith('everything · '));
    expect([for (final l in pc.focus.languages) if (l.on) l.id], ['arab', 'hebr']);
    pc.toggleLanguage('cyrl');
    expect(pc.focus.allLanguages, isTrue, reason: 'all three circled is all');
    // It is there again after a restart.
    pc.toggleLanguage('arab');
    await tester.tap(find.byKey(const Key('quick-mode-words')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-settings-sheet')), findsNothing);
    final again = await testServices(repo: s.repo);
    expect(again.practiceFocus, const learning.PracticeFocus(mode: PracticeMode.words, scripts: {'arab'}));
    s.dispose();
    again.dispose();
  });

  testWidgets('the round end says what the focus left out', (tester) async {
    final s = await _learner(due: true);
    final pc = (await pumpReal(tester, const Size(390, 844), s)).practice as PracticeController;
    pc.toggleLanguage('arab');
    for (var i = 0; i < 30; i++) {
      pc.recordForTest(pc.plannerCard!, legible: true);
      await tester.pump();
    }
    expect(pc.roundEnd!.waiting.single, matches(RegExp(r'^\d+ reviews in Cyrillic$')));
    expect(find.byKey(const Key('round-waiting')), findsOneWidget);
    expect(pc.roundEnd!.learnedGlyphs, hasLength(pc.roundEnd!.learned));
    expect(tester.takeException(), isNull);
    s.dispose();
  });

  testWidgets('a child has no modes', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['cyrl']).copyWith(ageBand: AgeBand.child));
    await pumpReal(tester, const Size(390, 844), s);
    expect(find.byKey(const Key('practice-mode-mix')), findsNothing);
    expect(find.byKey(const Key('practice-quick')), findsOneWidget);
    await tester.tap(find.byKey(const Key('practice-quick')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quick-mode-mix')), findsNothing);
    s.dispose();
  });

  testWidgets('practice before a review is due is marked on the stored attempt', (tester) async {
    final s = await _learner(targets: ['cyrl'], n: 8);
    final pc = (await pumpReal(tester, const Size(1280, 720), s)).practice as PracticeController;
    pc.setMode(PracticeMode.review);
    await tester.pump();
    expect(pc.plannerCard!.isReview, isFalse);
    final key = pc.plannerCard!.itemId;
    final due = s.states[key]!.due;
    await writeStroke(tester, strokeIn(tester, const Key('slot-target')), start: Duration.zero);
    await tester.runAsync(pc.submitAttempt);
    await tester.pump(const Duration(seconds: 2));
    final stored = await s.repo.attempts();
    expect(stored.single.meta['early'], isTrue);
    expect(s.states[key]!.due, due);
    await tester.pump(const Duration(seconds: 5));
    s.dispose();
  });

  test('across languages: a word with the same meaning', () async {
    final s = await testServices(profile: calibratedProfile(targets: const ['cyrl', 'jpan']));
    final source = s.wordsFor('cyrl').firstWhere((w) => w.text == 'мама');
    final card = learning.Card(
      itemId: source.item.id, script: 'cyrl', isWord: true,
      purpose: learning.CardPurpose.word, assistance: learning.Assistance.trace,
      isNew: true, isReview: false);
    final result = pickRelated(s, const ['cyrl', 'jpan'], card, source, {});
    expect(result!.script, 'jpan');
    expect(s.wordEntry(result.itemId)!.meanings['en'], source.meanings['en']);
    expect(pickRelated(s, const ['cyrl'], card, source, {}), isNull);
  });
}
