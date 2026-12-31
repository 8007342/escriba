import 'package:escriba/notebook_ui/theme.dart';
import 'package:escriba/scribbles/hints.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/scribble_controller.dart' show ScribbleController, ScribbleKeys, ScribbleHints, ScribbleSource;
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
      for (final s in loadShippedSentences(lang)) {
        expect(notesFor(s, ScribbleHints.off, ['en', 'fr']), isEmpty);
        final few = notesFor(s, ScribbleHints.few, ['en', 'fr']);
        expect(few.length, lessThanOrEqualTo(3));
        expect(few.every((n) => n.kind == NoteKind.word), isTrue);
        final lots = notesFor(s, ScribbleHints.lots, ['en', 'fr']).map((n) => n.kind).toList();
        expect(lots.last, NoteKind.gloss, reason: s.id);
        expect(lots, contains(NoteKind.related), reason: s.id);
      }
    }
    final en = loadShippedSentences('en').firstWhere((s) => s.related != null);
    expect(notesFor(en, ScribbleHints.few, ['en']), isEmpty);
    expect(notesFor(en, ScribbleHints.lots, ['en']).map((n) => n.kind), [NoteKind.related]);
  });

  test('they keep to their rules, and what it all means has a place', () {
    const m = RuleMetrics(lineSpacing: 35);
    for (final lang in scribbleLangs) {
      for (final s in loadShippedSentences(lang)) {
        for (final (width, most) in [(260.0, 6), (620.0, 5)]) {
          final sheet = NotesSheet(notesFor(s, ScribbleHints.lots, ['en']), width: width, m: m, most: most);
          expect(sheet.rules, inInclusiveRange(1, most), reason: s.id);
          if (lang != 'en') expect(sheet.notes.last.kind, NoteKind.gloss, reason: s.id);
        }
      }
    }
  });

  testWidgets('on the facing page, or above the scribble', (tester) async {
    for (final size in [ipad, portrait, phone]) {
      for (final id in ['es.weather.6', 'es.home.5']) {
        ScribbleController.source = FileScribbles(only: (ScribbleSentence s) => s.id == id);
        final s = await testServices(
          profile: calibratedProfile(targets: ['latn-es']).copyWith(settings: {ScribbleKeys.hints: 'lots'}),
        );
        final vms = await pumpReal(tester, size, s);
        await tester.pump(const Duration(milliseconds: 50));
        await toScribble(tester);
        final notes = tester.getRect(find.byKey(const Key('scribble-notes')));
        final sheet = tester.getRect(find.byKey(const Key('scribble-sheet')));
        final box = tester.getRect(find.byKey(const Key('slot-scribble')));
        expect(notes.deflate(NotesPainter.around).overlaps(sheet), isFalse);
        if (size == ipad) {
          expect(notes.right, lessThan(sheet.left));
        } else {
          expect(notes.bottom, lessThan(box.top + NotesPainter.around));
        }
        scribblesOf(vms).hints = ScribbleHints.off;
        await tester.pump();
        await tester.pump();
        expect(find.byKey(const Key('scribble-notes')), findsNothing);
        await closeApp(tester, s);
      }
    }
  });
}
