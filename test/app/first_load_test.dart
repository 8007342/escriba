// "The first time a character loads it is missing or a question mark; it
// shows on the second round": a new word, a probe-first letter or a
// placement probe is written from memory first (recall), so its model is
// hidden on the first card and shown from the fallback level on. These
// tests pin down that such a card reads as a question (pencilled "?",
// "from memory", the sound and meaning, and a way out), and that glyphs
// painted before their font arrives are drawn again once it does.
import 'dart:io';

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/ink/ink_controller.dart';
import 'package:escriba/ink/render/ink_painters.dart';
import 'package:escriba/ink/writing_canvas.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/services.dart';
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

  for (final (label, size) in [('tablet', ipad), ('phone', phone)]) {
    testWidgets('a new word written from memory reads as a question, with a way out ($label)', (tester) async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
      final vms = await pumpReal(tester, size, s);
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
      expect(p.card!.isProbe, isFalse, reason: 'a word card, not a probe');
      expect(find.byKey(const Key('recall-mark')), findsOneWidget, reason: 'a pencilled "?"');
      if (size == ipad) {
        expect(find.byKey(const Key('recall-prompt')), findsOneWidget);
      } else {
        expect(find.textContaining('from memory'), findsWidgets);
      }
      expect(find.textContaining('mother'), findsWidgets, reason: 'its meaning is the prompt');
      expect(find.textContaining('write it from memory'), findsOneWidget, reason: 'the slot label says so');
      expect(find.byKey(const Key('practice-dont-know')), findsNothing);
      expect(find.byKey(const Key('practice-next')), findsNothing);
      await tester.tap(find.byKey(const Key('practice-clear-trace')));
      await tester.pump();
      expect(tester.widget<WritingCanvas>(find.byType(WritingCanvas)).traceGlyph, 'мама');
      await tester.tap(find.byKey(const Key('practice-clear-blank')));
      await tester.pump();
      expect(tester.widget<WritingCanvas>(find.byType(WritingCanvas)).traceGlyph, isNull);
      expect(p.plannerCard!.itemId, mama.item.id);
      expect(p.done, 0);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('a card that shows its model never shows the recall "?"', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
    final vms = await pumpReal(tester, ipad, s);
    final p = vms.practice as PracticeController;
    for (final level in [learning.Assistance.demo, learning.Assistance.trace, learning.Assistance.copy]) {
      final item = s.catalog.itemsForScript('cyrl').first;
      p.present(learning.Card(itemId: item.id, script: 'cyrl', assistance: level, isNew: true, isReview: false));
      await tester.pump();
      expect(find.byKey(const Key('recall-mark')), findsNothing, reason: level.name);
      expect(find.byKey(const Key('practice-dont-know')), findsNothing, reason: level.name);
      expect(find.text(item.glyph), findsWidgets, reason: '${level.name} shows ${item.glyph}');
    }
  });

  testWidgets('a trace glyph painted before its font loaded is painted again when the font arrives', (tester) async {
    final ink = InkController();
    addTearDown(ink.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: 300,
          height: 200,
          child: WritingCanvas(
            controller: ink,
            traceGlyph: 'ب',
            glyphDirection: TextDirection.rtl,
            glyphStyle: const TextStyle(fontFamily: 'LateAmiri', fontSize: 80),
          ),
        ),
      ),
    );
    final painter = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((c) => c.painter)
        .whereType<GuidePainter>()
        .single;
    var repaints = 0;
    painter.addListener(() => repaints++);

    // The font arrives after the first frame (as a slow web font would).
    await tester.runAsync(() async {
      final bytes = File('assets/fonts/script/Amiri-Regular.ttf').readAsBytesSync();
      await (FontLoader('LateAmiri')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    });
    await tester.pump();
    expect(repaints, greaterThan(0), reason: 'the guide layer repaints on a font change');
  });
}
