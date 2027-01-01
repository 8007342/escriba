// ignore_for_file: invalid_use_of_visible_for_testing_member
// Renders the writing page into docs/ux: a copy card and a memory card on
// three screens, a checked card, and the left-handed page.
//   flutter test --update-goldens tool/ux_shots/practice_page_shots_test.dart
// --dart-define=CARD_SHOTS=<folder> renders many more cards there instead, to look at.
import 'dart:io';

import 'package:escriba/app/app.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/model.dart' show InkPointerKind, InkSample;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/card/word_art.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/model.dart' show parseSentences;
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
      {bool word = false, bool left = false, bool check = false, bool legible = true, learning.CardFacet facet = learning.CardFacet.form, String? reads, bool rubbed = false, double textSize = 1, Map<String, Size> on = screens, String? knows}) {
    for (final MapEntry(key: screen, value: size) in on.entries) {
      testWidgets('$screen $name', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textSize;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final s = await testServices(
          grader: FakeGrader(legible: legible, beauty: 0.6, feedbackKeys: legible ? ['grading.baseline'] : ['grading.shape']),
          profile: calibratedProfile(targets: [script]),
        );
        // The words of the Scribbles sentences, as the app has them.
        s.sentencesOf = (lang) async {
          final f = File('assets/scribbles/$lang.json');
          return f.existsSync() ? parseSentences(f.readAsStringSync()) : null;
        };
        await s.loadSentenceWords(script);
        for (final i in s.itemsFor(script)) {
          if (knows?.contains(s.catalog.item(i.id)!.glyph) ?? false) {
            await s.saveState(learning.ItemState.placed(i.stateKey, s.clock(), score: 0.9, scheduler: learning.ReviewScheduler(enableFuzzing: false)));
          }
        }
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
        if (rubbed) {
          final ink = p.inkFor(PracticeSlot.target), f = ink.frame!;
          void stroke(List<Offset> at, int t) {
            for (final (i, q) in at.indexed) {
              final sample = InkSample(x: f.centerX + q.dx * f.unit, y: f.baselineY + q.dy * f.unit, tMicros: t + i * 20000);
              i == 0 ? ink.beginStroke(InkPointerKind.pen, sample) : ink.addSample(sample);
            }
            ink.endStroke();
          }

          stroke(const [Offset(-0.5, -0.5), Offset(-0.45, -0.2), Offset(-0.5, 0)], 0);
          stroke(const [Offset(0.1, -0.3), Offset(0.3, -0.3), Offset(0.5, -0.3)], 500000);
          stroke([for (var i = 0; i <= 24; i++) Offset(0.15 + i * 0.012, (i ~/ 2).isEven ? -0.55 : -0.05)], 1000000);
          await tester.pump(const Duration(milliseconds: 50));
          await tester.pump(const Duration(milliseconds: 400));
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
  shot('card-left-hand', 'cyrl', 'мама', copy, word: true, left: true, on: {'tablet-landscape': screens['tablet-landscape']!, 'phone-portrait': screens['phone-portrait']!});
  shot('card-left-hand', 'arab', 'بيت', recall, word: true, left: true, on: {'tablet-portrait': screens['tablet-portrait']!});
  shot('card-left-hand-larger-text', 'cyrl', 'ж', copy, left: true, textSize: 1.35, on: {'tablet-portrait': screens['tablet-portrait']!});
  final two = {'tablet-landscape': screens['tablet-landscape']!, 'phone-portrait': screens['phone-portrait']!};
  shot('kind-copy', 'cyrl', 'р', copy, on: two);
  shot('kind-sound', 'jpan', 'お', recall, on: two);
  shot('kind-name', 'hebr', 'ס', recall, on: two);
  shot('kind-meaning', 'grek', 'γάτα', recall, word: true, on: two);
  shot('kind-ear', 'arab', 'بيت', recall, word: true, facet: learning.CardFacet.dictation, on: two);
  shot('kind-missing', 'cyrl', 'к', recall, facet: learning.CardFacet.meaningToWrite, on: two);
  shot('card-larger-text', 'arab', 'بيت', copy, word: true, textSize: 1.35);
  shot('card-rubbed-out', 'arab', 'بيت', recall, word: true, rubbed: true);
  if (extra == null) return;
  // Words of the Scribbles on the regular cards, and words with one letter not
  // known yet (the letters known: [knows]).
  for (final (script, text, level) in const [
    ('latn-es', 'uña', copy), ('latn-es', 'nopal', recall), ('latn-es', 'disfraz', recall), //
    ('hebr', 'גר', copy), ('hebr', 'להתווכח', recall), ('hebr', 'נעלה', recall), //
    ('jpan', 'かさ', copy), ('jpan', 'ひとつまみ', copy), ('jpan', 'せっかく', recall),
  ]) {
    shot('w-$script-$text', script, text, level, word: true, on: two);
  }
  shot('n-cyrl', 'cyrl', 'кот', copy, word: true, knows: 'кт', on: two);
  shot('n-hebr', 'hebr', 'יש', copy, word: true, knows: 'יאל', on: two);
  shot('x-latin', 'latn-fr', 'b', recall);
  shot('x-han', 'hans', '人', copy);
  shot('x-kana', 'jpan', 'あ', recall);
  shot('x-deva', 'deva', 'क', copy);
  shot('x-hebrew', 'hebr', 'ש', copy, check: true, legible: false);
  shot('x-arab-letter', 'arab', 'ج', recall);
  shot('x-long', 'latn-en', '', copy, word: true);
  shot('x-left-portrait', 'arab', 'بيت', recall, word: true, left: true);
}
