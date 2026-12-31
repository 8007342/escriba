// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders the writing page into docs/ux: a copy card and a memory card on
// three screens, a checked card, and the left-handed page.
//   flutter test --update-goldens tool/ux_shots/practice_page_shots_test.dart
// --dart-define=CARD_SHOTS=<folder> renders many more cards there instead, to look at.
import 'dart:io';

import 'package:escriba/app/app.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/card/word_art.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;

const screens = {
  'tablet-landscape': Size(1180, 820),
  'tablet-portrait': Size(820, 1180),
  'phone-portrait': Size(390, 844),
};

void main() {
  const define = String.fromEnvironment('CARD_SHOTS');
  const extra = define == '' ? null : define;
  setUpAll(() async {
    await loadUiFonts();
    // The browser brings its own emoji: --dart-define=EMOJI_FONT=<file.ttf>,
    // here in the place of a fallback font these cards do not need.
    const emoji = String.fromEnvironment('EMOJI_FONT');
    if (emoji != '') {
      final bytes = File(emoji).readAsBytesSync();
      await (FontLoader('NotoSansTelugu')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    await loadScriptFonts();
    await testCatalog();
    WordArt.library = ScribbleLibrary.parse(
      art: File('assets/scribbles/art.json').readAsStringSync(),
      templates: File('assets/scribbles/templates.json').readAsStringSync(),
      lines: File('assets/scribbles/art.bin').readAsBytesSync(),
    );
  });

  void shot(String name, String script, String text, learning.Assistance level,
      {bool word = false, bool left = false, bool check = false, bool legible = true, learning.CardFacet facet = learning.CardFacet.form, String? reads, Map<String, Size> on = screens}) {
    for (final MapEntry(key: screen, value: size) in on.entries) {
      testWidgets('$screen $name', (tester) async {
        final s = await testServices(
          grader: FakeGrader(legible: legible, beauty: 0.6, feedbackKeys: legible ? ['grading.baseline'] : ['grading.shape']),
          profile: calibratedProfile(targets: [script]),
        );
        final p = (await pumpReal(tester, size, s)).practice as PracticeController..setAutoAdvance(false);
        if (left) p.setPen(const PenSettings(leftHanded: true));
        final id = word
            ? s.wordsFor(script).firstWhere((w) => w.text == text || text.isEmpty).item.id
            : s.itemsFor(script).firstWhere((i) => s.catalog.item(i.id)!.glyph == text).id;
        p.present(learning.Card(
          itemId: id, script: script, assistance: level, isNew: false, isReview: false, isWord: word, facet: facet, reads: reads,
        ));
        await tester.pump(const Duration(milliseconds: 400));
        if (check) {
          final slot = find.byKey(const Key('slot-target')).evaluate().isEmpty ? const Key('slot-target-rtl') : const Key('slot-target');
          await writeStroke(tester, strokeIn(tester, slot), start: Duration.zero, ms: 100);
          await p.submitAttempt();
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }
        expect(tester.takeException(), isNull);
        await expectLater(find.byType(EscribaApp), matchesGoldenFile('${extra ?? '../../docs/ux'}/$screen-$name.png'));
        await tester.pumpWidget(const SizedBox());
        s.dispose();
      });
    }
  }

  const copy = learning.Assistance.copy, recall = learning.Assistance.recall;
  shot('card-copy', 'arab', 'بيت', copy, word: true);
  shot('card-memory', 'cyrl', 'мама', recall, word: true);
  shot('card-checked', 'cyrl', 'ж', copy, check: true);
  shot('card-left-hand', 'cyrl', 'мама', copy, word: true, left: true, on: {'tablet-landscape': screens['tablet-landscape']!});
  final two = {'tablet-landscape': screens['tablet-landscape']!, 'phone-portrait': screens['phone-portrait']!};
  shot('kind-copy', 'cyrl', 'р', copy, on: two);
  shot('kind-sound', 'jpan', 'お', recall, on: two);
  shot('kind-name', 'hebr', 'ס', recall, on: two);
  shot('kind-meaning', 'grek', 'γάτα', recall, word: true, on: two);
  shot('kind-ear', 'arab', 'بيت', recall, word: true, facet: learning.CardFacet.dictation, on: two);
  shot('kind-missing', 'cyrl', 'к', recall, facet: learning.CardFacet.meaningToWrite, on: two);
  if (extra == null) return;
  shot('x-latin', 'latn-fr', 'b', recall);
  shot('x-han', 'hans', '人', copy);
  shot('x-kana', 'jpan', 'あ', recall);
  shot('x-deva', 'deva', 'क', copy);
  shot('x-hebrew', 'hebr', 'ש', copy, check: true, legible: false);
  shot('x-arab-letter', 'arab', 'ج', recall);
  shot('x-long', 'latn-en', '', copy, word: true);
  shot('x-left-portrait', 'arab', 'بيت', recall, word: true, left: true);
}
