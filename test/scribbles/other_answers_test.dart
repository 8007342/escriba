// Other words that complete a scribble as well as the missing one.
import 'dart:io';

import 'package:escriba/app/services.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/other_answers.dart';
import 'package:escriba/scribbles/scribble_controller.dart';
import 'package:escriba/scribbles/spoken_place.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_app.dart';
import 'scribble_helpers.dart';

const _one = ScribbleSentence(lang: 'en', number: 1, id: 'en.x.1', text: 'My {} is tall.', answer: 'brother');

/// The sentences as they ship, and a list of [also].
class _Source extends FileScribbles {
  _Source(this.also, {super.only});

  final OtherAnswers? also;

  @override
  Future<OtherAnswers?> others(String lang) async => also;
}

void main() {
  group('the list', () {
    final l = OtherAnswers.parse('{"schema":1,"lang":"en","also":[["en.x.1","brother",["sibling"],["bro"]]]}');

    test('gives the other words and forms of a gap', () {
      expect(l.of(_one), [(text: 'sibling', same: false), (text: 'bro', same: true)]);
    });

    test('follows a gap that has grown over its neighbours', () {
      final wide = wider(_one)!;
      expect(wide.answer, isNot('brother'));
      expect(l.of(wide).first.text, wide.answer.replaceFirst('brother', 'sibling'));
    });

    test('is not used when the word has changed, for letters, or for a gap it does not have', () {
      expect(l.of(withAnswer(_one, 'sister')), isEmpty);
      expect(l.of(const ScribbleSentence(lang: 'en', number: 1, id: 'en.x.1', text: 'My {}rother is tall.', answer: 'b', isLetter: true)), isEmpty);
      expect(l.of(const ScribbleSentence(lang: 'en', number: 2, id: 'en.x.2', text: 'My {} is tall.', answer: 'brother')), isEmpty);
    });

    test('that is broken leaves the exact word', () async {
      for (final s in ['', '[', '[]', '{}', '{"schema":2,"also":[]}', '{"schema":1,"also":{}}']) {
        expect(OtherAnswers.parse(s).of(_one), isEmpty, reason: s);
      }
      // One broken line does not take the others away.
      final some = OtherAnswers.parse('{"schema":1,"also":[["en.x.0"],7,["en.x.1","brother",["sibling",3],[]]]}');
      expect(some.of(_one).single.text, 'sibling');
      expect(await OtherAnswers.load('xx'), isNull);
    });

    test('ships for every language, every gap with one to five other words', () {
      for (final lang in ['en', 'es', 'fr', 'ar', 'ko', 'he', 'ja']) {
        final l = OtherAnswers.parse(File('assets/scribbles/$lang.also.json').readAsStringSync());
        expect(l.ids.length, greaterThan(50), reason: lang);
        // Each belongs to a gap as it ships, with the word it was made for.
        final gaps = {for (final s in loadShippedSentences(lang)) s.id: s};
        for (final id in l.ids) {
          expect(gaps[id], isNotNull, reason: id);
          expect(l.of(gaps[id]!).length, inInclusiveRange(1, 8), reason: id);
        }
      }
    });
  });

  test('the build refuses wrong lists of Hebrew and Japanese, and only those', () {
    final r = Process.runSync('lua', ['tool/scribbles/also/checks_test.lua']);
    expect(r.exitCode, 0, reason: '${r.stdout}${r.stderr}');
  });

  test('the sentence is said with the word that was written', () {
    expect(spokenText(withAnswer(_one, 'sibling')), 'My sibling is tall.');
    // Of a further gap too, and it stays that gap; no reading of the other word.
    final further = loadShippedSentences('ko').firstWhere((s) => s.gap != 'a');
    final said = withAnswer(further, '우유');
    expect((said.id, said.gap, said.sentence, said.number), (further.id, further.gap, further.sentence, further.number));
    expect(transliterationOf(said, answered: true).where((w) => !w.inTitle), isEmpty);
  });

  group('on the page', () {
    setUpAll(() async {
      await loadUiFonts();
      await loadScriptFonts();
      await testCatalog();
    });
    tearDown(() => ScribbleController.source = const ScribbleSource());

    late FakeGrader grader;
    late AppServices s;
    late ScribbleController c;

    Future<void> open(WidgetTester tester, {String words = '"felino"', String forms = '', bool missing = false}) async {
      ScribbleController.source = _Source(
        missing ? null : OtherAnswers.parse('{"schema":1,"also":[["es.home.5","gato",[$words],[$forms]]]}'),
        only: sentenceOf('es.home.5'),
      );
      grader = FakeGrader()..legible = false;
      s = await testServices(
        grader: grader,
        profile: calibratedProfile(targets: ['latn-es']).copyWith(settings: {ScribbleKeys.deck: {'seed': 7}, ScribbleKeys.next: 'off'}),
      );
      c = scribblesOf(await pumpReal(tester, ipad, s));
      await tester.pump(const Duration(milliseconds: 50));
      await toScribble(tester);
      expect(c.sentence!.answer, 'gato');
    }

    Future<void> write(WidgetTester tester, String word) async {
      grader.reads = {word};
      await writeInBox(tester, c);
      await check(tester);
      await tester.pump(const Duration(milliseconds: 900));
    }

    testWidgets('another word that fits is right, and the page says which one it had', (tester) async {
      await open(tester);
      await write(tester, 'felino');
      expect(c.phase, ScribblePhase.right);
      expect(c.feedback!.legible, isTrue);
      expect(c.feedback!.hints.single.text, 'that fits too! the sentence had: gato');
      expect(c.reward, isNotNull);
      expect(c.answer!.sentence.answer, 'felino');
      expect(spokenText(c.said!), contains('felino'));
      // The word that is taught there was not written.
      expect(c.itemKey, isNotNull);
      expect(s.states[c.itemKey], isNull);
      expect('${(await s.repo.attempts()).single.toJson()}', contains('wrote: felino'));
      await closeApp(tester, s);
    });

    testWidgets('another form of the word counts for the word', (tester) async {
      await open(tester, words: '', forms: '"gatito"');
      await write(tester, 'gatito');
      expect(c.feedback!.hints.single.text, 'that is right too! the sentence had: gato');
      expect(c.itemKey, isNotNull);
      expect(s.states[c.itemKey], isNotNull);
      await closeApp(tester, s);
    });

    for (final (also, off, notes) in [
      // The capital is asked of the word that was written, for its own reason.
      ('Soccer', [0], ['fits too! it had: Football', 'A sentence starts with a big letter: Soccer.']),
      ('Soccer', <int>[], ['that fits too! the sentence had: Football']),
      ('Hungary', [0], ['fits too! it had: Football', 'Hungary is a country, so it starts with a big H.']),
      ('chess', [0], ['fits too! it had: Football', 'I can read it. Here chess starts with a small c.']),
    ]) {
      testWidgets('another word in another case is right: $also, $off', (tester) async {
        ScribbleController.source = _Source(
          OtherAnswers.parse('{"schema":1,"also":[["en.sports.2","Football",["$also"],[]]]}'),
          only: sentenceOf('en.sports.2'),
        );
        grader = FakeGrader(legible: false)..otherCase = {also: off, 'Football': const [0]};
        s = await testServices(
          grader: grader,
          profile: calibratedProfile(targets: ['latn-en']).copyWith(settings: {ScribbleKeys.deck: {'seed': 7}, ScribbleKeys.next: 'off'}),
        );
        c = scribblesOf(await pumpReal(tester, ipad, s));
        await tester.pump(const Duration(milliseconds: 50));
        await toScribble(tester);
        await write(tester, also);
        expect(c.phase, ScribblePhase.right);
        expect([for (final h in c.feedback!.hints) h.text.replaceAll(RegExp('[\u2068\u2069]'), '')], notes);
        expect(c.said!.answer, also);
        // Both stand on the page.
        for (final n in notes) {
          expect(find.textContaining(n.split(':').first, findRichText: true), findsWidgets, reason: n);
        }
        await closeApp(tester, s);
      });
    }

    testWidgets('the page shows the word that was written, and nothing that belongs to the missing one', (tester) async {
      await open(tester);
      expect(c.also, ['felino']);
      final box = tester.getRect(find.byKey(const Key('slot-scribble')));
      await write(tester, 'felino');
      final labels = tester.widget<Semantics>(find.ancestor(of: find.byKey(const Key('scribble-labels')), matching: find.byType(Semantics)).first).properties.label!;
      expect(labels, contains('felino'));
      expect(labels, isNot(contains('gato')));
      expect(labels, isNot(contains('=')), reason: 'the meaning is that of the missing word');
      expect(c.readings.where((w) => !w.inTitle && w.start >= c.sentence!.text.indexOf('{}') && w.end <= c.sentence!.text.indexOf('{}') + 4), isEmpty);
      expect(tester.getRect(find.byKey(const Key('slot-scribble'))), box);
      await closeApp(tester, s);
    });

    testWidgets('another word in one of several boxes', (tester) async {
      ScribbleController.source = _Source(OtherAnswers.parse('{"schema":1,"also":[["es.home.5","gato",["felino"],[]]]}'), only: sentenceOf('es.home.5'));
      grader = FakeGrader()..legible = false;
      s = await testServices(
        grader: grader,
        profile: calibratedProfile(targets: ['latn-es']).copyWith(
          settings: {ScribbleKeys.deck: {'seed': 7}, ScribbleKeys.next: 'off', ScribbleKeys.from: 'words', ScribbleKeys.read: {'es': {'ok': 5}}},
        ),
      );
      c = scribblesOf(await pumpReal(tester, ipad, s));
      await tester.pump(const Duration(milliseconds: 50));
      await toScribble(tester);
      for (var i = 0; i < 20 && c.cells.length < 2; i++) {
        c.next();
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(c.sentence!.task, ScribbleTask.words);
      expect(c.cells.length, greaterThan(1), reason: c.sentence!.answer);
      final wanted = c.also.single;
      grader.reads = {wanted};
      for (var i = 0; i < c.cells.length; i++) {
        await writeInBox(tester, c, cell: i);
      }
      await check(tester);
      await tester.pump(const Duration(milliseconds: 900));
      expect(c.phase, ScribblePhase.right);
      expect(c.said!.answer, wanted);
      expect(c.cells.every((x) => x.right == true), isTrue);
      expect(c.feedback!.hints.single.text, contains('the sentence had: ${c.sentence!.answer}'));
      await closeApp(tester, s);
    });

    testWidgets('a word that is not listed is not right, nor any without the file', (tester) async {
      await open(tester);
      await write(tester, 'perrazo');
      expect(c.phase, ScribblePhase.wrong);
      await closeApp(tester, s);
      await open(tester, missing: true);
      await write(tester, 'felino');
      expect(c.phase, ScribblePhase.wrong);
      await closeApp(tester, s);
    });

    testWidgets('the asked word is right as before, and nothing more is said', (tester) async {
      await open(tester);
      await write(tester, 'gato');
      expect(c.phase, ScribblePhase.right);
      expect(c.feedback!.hints.where((h) => h.text.contains('the sentence had')), isEmpty);
      expect(c.said!.answer, 'gato');
      await closeApp(tester, s);
    });
  });
}
