import 'package:escriba/notebook/pages/scribble_page.dart';
import 'package:escriba/scribbles/compose.dart' hide ScribblePage;
import 'package:escriba/scribbles/compose.dart' as paper show ScribblePage;
import 'package:escriba/scribbles/hints.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/notes_layout.dart';
import 'package:escriba/scribbles/pictures.dart';
import 'package:escriba/scribbles/scribble_controller.dart' show ScribbleController, ScribbleKeys, ScribbleHints, ScribbleSource;
import 'package:escriba/scribbles/spec.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_app.dart';
import 'scribble_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });
  tearDown(() => ScribbleController.source = const ScribbleSource());

  test('the language of the notes', () {
    expect(noteLanguage('es', ['es', 'fr', 'en']), 'fr');
    expect(noteLanguage('ja', ['de', 'es-MX']), 'es');
    expect(noteLanguage('ja', ['de']), 'en');
    expect(noteLanguage('en', ['en', 'de']), isNull);
    expect(noteLanguage('en', ['en', 'fr']), 'fr');
  });

  test('how much each level tells', () {
    for (final lang in scribbleLangs) {
      var mistakes = 0, all = 0;
      for (final s in loadShippedSentences(lang)) {
        expect(notesFor(s, ScribbleHints.off, ['en', 'fr']), isEmpty);
        final few = notesFor(s, ScribbleHints.low, ['en', 'fr'], seed: 5);
        expect(few.length, lessThanOrEqualTo(3));
        expect(few.every((n) => n.kind == NoteKind.word || n.kind == NoteKind.mistake), isTrue);
        all++;
        if (few.any((n) => n.kind == NoteKind.mistake)) mistakes++;
        final lots = notesFor(s, ScribbleHints.full, ['en', 'fr'], seed: 5).map((n) => n.kind);
        expect(lots.toSet().difference({NoteKind.word, NoteKind.mistake, NoteKind.related}), isEmpty, reason: 'no translation before the answer');
        expect(lots.length, greaterThanOrEqualTo(few.length));
      }
      // Korean is spelt nearly as it sounds, and its font is a subset. Many
      // further gaps in Japanese are short words in kana.
      expect(mistakes / all, greaterThan(const {'ko': 0.25, 'ja': 0.45}[lang] ?? 0.5), reason: lang);
    }
    final en = loadShippedSentences('en').firstWhere((s) => s.words.any((w) => w.text == 'friend'), orElse: () => loadShippedSentences('en').first);
    expect(notesFor(en, ScribbleHints.low, ['en']).every((n) => n.meaning == null), isTrue);
  });

  test('no note shows the answer, at no level', () {
    for (final lang in scribbleLangs) {
      for (final s in withSteps(loadShippedSentences(lang), const ['en'])) {
        final [before, after] = s.text.split('{}');
        // A letter: the word it completes.
        final word = s.isLetter
            ? '${RegExp(r'[\p{L}\p{M}]*$', unicode: true).stringMatch(before)}${s.answer}${RegExp(r'^[\p{L}\p{M}]*', unicode: true).stringMatch(after)}'
            : s.answer;
        final whole = RegExp(lang == 'ja' ? RegExp.escape(word) : '(?<![\\p{L}\\p{M}])${RegExp.escape(word)}(?![\\p{L}\\p{M}])', unicode: true, caseSensitive: false);
        for (final level in ScribbleHints.values) {
          for (final understood in [['en'], ['es'], ['fr', 'es']]) {
            for (final n in notesFor(s, level, understood, seed: s.number)) {
              for (final t in [n.text, ?n.meaning, ?n.wrong]) {
                expect(t, isNot(s.isLetter && word.runes.length < 2 ? s.full : matches(whole)), reason: '${s.id} ${n.kind}: $t');
              }
              if (n.wrong case final w?) expect(w, isNot(n.text));
            }
          }
        }
      }
    }
  });

  test('with help the words have their meaning over them; a trick is named, not told', () {
    for (final lang in scribbleLangs) {
      final all = withSteps(loadShippedSentences(lang), const ['fr']);
      final help = loadShippedHelp(lang, lang == 'fr' ? 'en' : 'fr');
      for (final s in all) {
        final h = help[s.number];
        if (h == null || h.keys.isEmpty) continue;
        final (:low, :more) = notesOf(s, const ['fr', 'en'], help: h);
        expect([...low, ...more].any((n) => n.kind == NoteKind.word), isFalse, reason: s.id);
        final tips = [for (final n in more) if (n.kind == NoteKind.tip) n.text];
        expect(tips, [?tipOf(h.note?.sort)]);
        if (h.note?.sort == NoteSort.pun && lang == 'en') {
          expect(tips.single.toLowerCase().split(RegExp('[^a-z]+')), isNot(contains(s.answer.toLowerCase())), reason: s.id);
        }
      }
    }
  });

  test('scattered on free paper, in the same places again', () {
    final library = loadShippedLibrary();
    var asked = 0, placed = 0;
    final angles = <double>{};
    for (final lang in scribbleLangs) {
      final all = loadShippedSentences(lang);
      for (var i = 0; i < all.length; i += 9) {
        final s = all[i];
        for (final name in ['portrait', 'phone']) {
          final base = testPage(name);
          final page = paper.ScribblePage(base.size, margin: base.margin, leastBox: base.leastBox, rail: base.rail, keepOut: base.keepOut, spare: 0.12);
          final spec = compose(s, library, page, i);
          final notes = notesFor(s, ScribbleHints.low, ['en', 'fr'], seed: i);
          final area = Rect.fromLTRB(page.margin, 0, page.size.width - 6, page.size.height - 6);
          final taken = [spec.reading, ?spec.buttons, for (final p in spec.parts) if (p is! SpecDrawing || !p.adornment) p.place];
          final doodles = [for (final d in spec.drawings) if (d.adornment) d];
          ({List<PlacedNote> notes, Set<SpecPart> gone}) put() =>
              placeNotes(notes, area: area, size: name == 'phone' ? 15 : 22, seed: i, taken: taken, doodles: doodles);
          final a = put(), b = put();
          expect([for (final n in a.notes) n.place.toJson()], [for (final n in b.notes) n.place.toJson()]);
          asked += notes.length;
          placed += a.notes.length;
          for (final (k, n) in a.notes.indexed) {
            angles.add((n.place.angle * 100).roundToDouble());
            expect(area.contains(n.place.bounds.topLeft) && area.contains(n.place.bounds.bottomRight), isTrue);
            for (final t in [...taken, for (final d in doodles) if (!a.gone.contains(d)) d.place, for (final o in a.notes.take(k)) o.place]) {
              expect(n.place.hits(t), isFalse, reason: '${s.id} $name');
            }
          }
        }
      }
    }
    // Nearly all of them find a place.
    expect(placed / asked, greaterThan(0.9));
    expect(angles.length, greaterThan(20));
  });

  test('a picture of the word asked for stands among others, or not at all', () {
    final library = loadShippedLibrary();
    for (final lang in scribbleLangs) {
      final all = loadShippedSentences(lang).where((s) => !s.isLetter).toList();
      final with_ = [for (final s in all) if (picturesOf(s, library).isNotEmpty) s];
      var shown = 0;
      for (final s in with_) {
        final base = testPage('portrait');
        final page = paper.ScribblePage(base.size, margin: base.margin, leastBox: base.leastBox, rail: base.rail, keepOut: base.keepOut, pictures: true, spare: 0.12);
        final spec = compose(s, library, page, s.number);
        final hints = spec.drawings.where((d) => d.hint).toList();
        expect(hints.length, lessThanOrEqualTo(1));
        if (hints.isNotEmpty) {
          shown++;
          expect(spec.drawings.length, greaterThan(1), reason: s.id);
          expect(picturesOf(s, library).map((a) => a.id), contains(hints.single.id));
        }
        expect(compose(s, library, base, s.number).drawings.any((d) => d.hint), isFalse);
      }
      // ignore: avoid_print
      print('$lang: a picture exists for ${with_.length} of ${all.length} words asked for, and found a place for $shown');
      expect(shown / with_.length, greaterThan(0.5), reason: lang);
    }
  });

  testWidgets('around the scribble, and on the left page', (tester) async {
    for (final size in [ipad, portrait, phone]) {
      for (final id in ['es.weather.6', 'es.home.5']) {
        ScribbleController.source = FileScribbles(only: (ScribbleSentence s) => s.id == id);
        final s = await testServices(
          profile: calibratedProfile(targets: ['latn-es']).copyWith(settings: {ScribbleKeys.hints: 'lots'}),
        );
        final vms = await pumpReal(tester, size, s);
        await tester.pump(const Duration(milliseconds: 50));
        await toScribble(tester);
        expect(find.byKey(const Key('scribble-notes')), size == ipad ? findsNWidgets(2) : findsOneWidget);
        // The verdict keeps the top two rules.
        final page = tester.getRect(find.byKey(const Key('scribble-notes')).last);
        final sheet = tester.getRect(find.byKey(const Key('scribble-sheet')));
        expect(page.top, sheet.top);
        expect(sheet.top - tester.getRect(find.byType(ScribblePage).last).top, greaterThan(40));
        scribblesOf(vms).hints = ScribbleHints.off;
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('scribble-notes')), findsNothing);
        await closeApp(tester, s);
      }
    }
  });
}
