import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart';
import 'app_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  testWidgets('quick stickers rotate fresh letters and respect a pin for words', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['cyrl', 'arab']));
    final vms = await pumpReal(tester, const Size(1280, 720), s);
    final pc = vms.practice as PracticeController;
    final initial = pc.plannerCard!;
    await tester.tap(find.byKey(const Key('practice-quick')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quick-mix-character')));
    await tester.pumpAndSettle();
    expect(pc.plannerCard, same(initial));
    pc.recordForTest(initial, legible: true);
    await tester.pump();
    expect(pc.plannerCard!.script, isNot(initial.script));
    expect(pc.plannerCard!.assistance, learning.Assistance.trace);
    expect(pc.cardShown, isTrue);
    pc.pinScript('cyrl');
    pc.mixNext(PracticeMix.word);
    pc.recordForTest(pc.plannerCard!, legible: true);
    await tester.pump();
    expect(pc.plannerCard!.script, 'cyrl');
    expect(pc.plannerCard!.isWord, isTrue);
    expect(pc.canMix(PracticeMix.translate), isFalse);
  });
}
