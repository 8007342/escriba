import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'app_helpers.dart';

/// The writing box never moves: not when the model hides at pen-down, a hint
/// or the verdict appears, nor from one card to the next (notepad-shell spec,
/// "The writing box stays put").
void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  final surface = find.byType(InkSurface);

  /// The lesson box on screen.
  Rect box(WidgetTester tester, PracticeController pc) {
    final f = pc.inkFor(PracticeSlot.target).frame!;
    return Rect.fromLTWH(f.left, f.top, f.width, f.height).shift(tester.getTopLeft(surface));
  }

  for (final (name, size) in const [
    ('phone', Size(390, 844)),
    ('small phone', Size(360, 640)),
    ('tablet portrait', Size(800, 1280)),
    ('tablet landscape', Size(1180, 820)),
  ]) {
    testWidgets('$name: hints, hidden models, verdicts and new cards leave the box alone', (tester) async {
      final s = await testServices(
        profile: calibratedProfile(targets: const ['cyrl', 'arab']),
        grader: FakeGrader(feedbackKeys: ['grading.baseline']),
      );
      final pc = (await pumpReal(tester, size, s)).practice as PracticeController..setAutoAdvance(false);
      final letters = [
        for (final g in ['ج', 'م', 'ا']) s.itemsFor('arab').firstWhere((i) => s.catalog.item(i.id)!.glyph == g),
        s.itemsFor('cyrl').first,
      ];
      final words = [for (final w in s.wordsFor('arab').take(3)) w.item];
      final moved = <String>[];
      Rect? letterBox;
      Offset? corner;
      // The first touch says "a finger writes here"; the size follows from
      // the next card on.
      await tester.tapAt(tester.getCenter(surface));
      pc.resetInk();
      await tester.pump();
      for (final it in [...letters, ...words]) {
        final isWord = words.contains(it);
        for (final level in learning.Assistance.values) {
          pc.present(learning.Card(
            itemId: it.id,
            script: it.id.contains('cyrl') ? 'cyrl' : 'arab',
            assistance: level,
            isNew: false,
            isReview: false,
            isWord: isWord,
          ));
          await tester.pump();
          expect(tester.takeException(), isNull);
          final start = box(tester, pc);
          final where = '${it.id} ${level.name}';
          void same(String when) {
            expect(tester.takeException(), isNull, reason: '$where: $when');
            if (box(tester, pc) != start) moved.add('$where: $when $start → ${box(tester, pc)}');
          }

          // From card to card: letters share one box, words its top-left corner.
          corner ??= start.topLeft;
          if (start.topLeft != corner) moved.add('$where: corner $corner → ${start.topLeft}');
          if (!isWord) {
            letterBox ??= start;
            if (start != letterBox) moved.add('$where: box $letterBox → $start');
          }

          pc.revealHint();
          await tester.pump();
          same('hint');
          final g = await tester.startGesture(start.center);
          await tester.pump(const Duration(milliseconds: 16));
          same('pen down');
          await g.moveBy(const Offset(20, 20));
          await tester.pump(const Duration(milliseconds: 16));
          await g.up();
          await tester.pump(const Duration(milliseconds: 16));
          same('pen up');
          pc.submit();
          await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
          await tester.pump(const Duration(milliseconds: 100));
          expect(pc.feedback, isNotNull, reason: where);
          same('verdict');
          pc.resetInk();
          await tester.pump();
          same('reset');
        }
      }
      expect(moved, isEmpty);
      await tester.pumpWidget(const SizedBox());
      s.dispose();
    });
  }
}
