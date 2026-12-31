// Renders the breathing box, step by step, into docs/ux/:
//   flutter test tool/ux_shots/hint_shots_test.dart --update-goldens
import 'package:escriba/app/app.dart';
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/ink_surface.dart' show InkSurface;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/practice_page.dart' show refEmBox;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  Future<void> shots(WidgetTester t, Size size, String name, String track, String text, String set) async {
    final s = await testServices(
      grader: FakeGrader(),
      profile: calibratedProfile(targets: [track]),
      refs: loadRefs([text], set: set),
    );
    final p = (await pumpReal(t, size, s)).practice as PracticeController;
    final word = s.wordsFor(track).where((w) => w.text == text).firstOrNull;
    final id = word?.item.id ?? s.itemsFor(track).firstWhere((i) => s.catalog.item(i.id)!.glyph == text).id;
    // ignore: invalid_use_of_visible_for_testing_member
    p.present(learning.Card(itemId: id, script: track, assistance: Assistance.copy, isNew: true, isReview: false, isWord: word != null));
    for (var i = 0; i < 10; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await t.pump(const Duration(milliseconds: 10));
    }
    Future<void> shot(String step) =>
        expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/hint-$name-$step.png'));

    p.hint.tap();
    for (var i = 0; i < 100 && p.hint.sweep < 0.55; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    await shot('sweep');
    while (!p.hint.strokes && p.hint.canTap) {
      p.hint.tap();
    }
    await t.pump();
    await t.pumpAndSettle();
    // The pen follows the first stroke.
    final surface = find.descendant(
      of: find.byWidgetPredicate((w) => w.key == const Key('slot-target') || w.key == const Key('slot-target-rtl')),
      matching: find.byType(InkSurface),
    );
    final origin = t.getTopLeft(surface), f = t.widget<InkSurface>(surface).frame!;
    final em = refEmBox(f);
    final line = [
      for (final q in p.demo!.strokes.first) origin + (p.demo!.cellSpace ? Offset(f.left + q.dx * f.width, f.top + q.dy * f.height) : em.topLeft + q * em.width),
    ];
    final g = await t.startGesture(line.first);
    for (var i = 1; i < line.length; i++) {
      for (var k = 1; k <= 4; k++) {
        await g.moveTo(Offset.lerp(line[i - 1], line[i], k / 4)!);
      }
      await t.pump(const Duration(milliseconds: 8));
    }
    await shot('wipe');
    await g.up();
    await t.pumpWidget(const SizedBox());
    s.dispose();
  }

  const tablet = Size(1180, 820), portrait = Size(820, 1180), phone = Size(390, 844);
  testWidgets('arabic word', (t) => shots(t, tablet, 'tablet-arabic', 'arab', 'زيت', 'arab'));
  testWidgets('russian letter', (t) => shots(t, portrait, 'portrait-cyrillic', 'cyrl', 'в', 'cyrl'));
  testWidgets('chinese character', (t) => shots(t, phone, 'phone-chinese', 'hans', '我', 'han'));
}
