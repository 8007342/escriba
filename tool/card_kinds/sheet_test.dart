// ignore_for_file: invalid_use_of_visible_for_testing_member
// Every kind of card side by side, with the cases that are easy to confuse:
//   flutter test --update-goldens tool/card_kinds/sheet_test.dart
// writes docs/ux/card-kinds.png and card-kinds-grey.png (without colour).
import 'dart:io';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/card/ask_line.dart';
import 'package:escriba/notebook/pages/card/card_theme.dart';
import 'package:escriba/notebook/pages/card/spot.dart';
import 'package:escriba/notebook/pages/card/word_art.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;

const _copy = learning.Assistance.copy, _recall = learning.Assistance.recall;
const _form = learning.CardFacet.form, _ear = learning.CardFacet.dictation, _means = learning.CardFacet.meaningToWrite;

/// Track, letter or word, level, facet, the hand to read.
const cards = <(String, String, bool, learning.Assistance, learning.CardFacet, String?)>[
  ('cyrl', 'р', false, _copy, _form, null),
  ('grek', 'ρ', false, _copy, _form, null),
  ('hebr', 'ס', false, _copy, _form, null),
  ('hang', 'ㅇ', false, _copy, _form, null),
  ('arab', 'ه', false, _copy, _form, null),
  ('arab', 'بيت', true, _copy, _form, null),
  ('jpan', 'お', false, _recall, _form, null),
  ('grek', 'ο', false, _recall, _form, null),
  ('grek', 'η', false, _recall, _form, null),
  ('jpan', '木', false, _recall, _form, null),
  ('telu', 'కా', false, _recall, _form, null),
  ('hang', 'ㅏ', false, _recall, _form, null),
  ('cyrl', 'р', false, _recall, _form, null),
  ('hebr', 'ס', false, _recall, _form, null),
  ('hang', 'ㅇ', false, _recall, _form, null),
  ('hebr', 'אָ', false, _recall, _form, null),
  ('cyrl', 'сон', true, _recall, _form, null),
  ('jpan', 'パン', true, _recall, _form, null),
  ('cyrl', 'нет', true, _recall, _form, null),
  ('grek', 'γάτα', true, _recall, _form, null),
  ('arab', 'بيت', true, _recall, _ear, null),
  ('cyrl', 'р', false, _recall, _ear, null),
  ('latn-es', 'c', false, _recall, _form, null),
  ('jpan', 'ろ', false, _recall, _means, null),
  ('cyrl', 'к', false, _recall, _means, null),
  ('cyrl', 'дом', true, _recall, _form, 'cyrl-cursive'),
];

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
    WordArt.library = ScribbleLibrary.parse(
      art: File('assets/scribbles/art.json').readAsStringSync(),
      templates: File('assets/scribbles/templates.json').readAsStringSync(),
      lines: File('assets/scribbles/art.bin').readAsBytesSync(),
    );
  });

  for (final grey in [false, true]) {
    testWidgets('every kind${grey ? ', without colour' : ''}', (tester) async {
      final views = <PromptCardView>[];
      for (final (track, text, word, level, facet, reads) in cards) {
        final s = await testServices(profile: calibratedProfile(targets: [track]).copyWith(knownLanguages: const ['en']));
        final p = (await pumpReal(tester, const Size(1180, 820), s)).practice as PracticeController..setAutoAdvance(false);
        final id = word
            ? s.wordsFor(track).where((w) => w.text == text).firstOrNull?.item.id
            : s.itemsFor(track).where((i) => s.catalog.item(i.id)!.glyph == text).firstOrNull?.id;
        if (id == null) {
          debugPrint('no $text in $track');
        } else {
          p.present(learning.Card(itemId: id, script: track, assistance: level, isNew: false, isReview: false, isWord: word, facet: facet, reads: reads));
          views.add(p.card!);
        }
        await tester.pumpWidget(const SizedBox());
        s.dispose();
      }
      views.sort((a, b) => CardTheme.of(a).index - CardTheme.of(b).index);
      const m = RuleMetrics(lineSpacing: 38);
      const cell = Size(470, 190);
      tester.view
        ..physicalSize = Size(cell.width * 3 + 40, cell.height * (views.length / 3).ceil() + 20)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Widget sheet = Container(
        color: NotebookPalette.paper,
        padding: const EdgeInsets.fromLTRB(20, 10, 0, 0),
        child: Wrap(
          children: [
            for (final v in views)
              SizedBox(
                width: cell.width,
                height: cell.height,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: cell.width - 30, height: 2 * m.lineSpacing, child: AskLine(card: v)),
                    SizedBox(
                      width: cell.width - 60,
                      height: 2 * m.lineSpacing,
                      child: WriteSpot(card: v, mirrored: false, covered: false, showArt: true),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
      if (grey) {
        sheet = ColorFiltered(
          colorFilter: const ColorFilter.matrix(<double>[.2126, .7152, .0722, 0, 0, .2126, .7152, .0722, 0, 0, .2126, .7152, .0722, 0, 0, 0, 0, 0, 1, 0]),
          child: sheet,
        );
      }
      await tester.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: MediaQuery(data: const MediaQueryData(), child: RulesScope(metrics: m, child: sheet))));
      expect(tester.takeException(), isNull);
      await expectLater(find.byType(Wrap), matchesGoldenFile('../../docs/ux/card-kinds${grey ? '-grey' : ''}.png'));
    });
  }
}
