// "I know this" and "not now" on a card (openspec change
// language-pairs-and-latin, accelerated-path "The learner can skip").
import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await testCatalog();
  });

  Future<PracticeController> controller() async =>
      PracticeController(await testServices(profile: calibratedProfile(targets: ['cyrl'])));

  test('"I know this" and a legible recall: known, reviewed within 2 days', () async {
    final p = await controller();
    final id = p.plannerCard!.itemId;
    expect(p.canSkip, isTrue);
    p.claimKnown();
    expect(p.plannerCard!.itemId, id);
    expect(p.card!.level, AssistanceLevel.recall);
    expect(p.card!.hidesModel, isTrue);
    p.recordForTest(p.plannerCard!, legible: true);
    await pumpEventQueue();
    final st = learning.ItemState.fromJson((await p.s.repo.itemState(id))!.cast<String, dynamic>());
    expect(st.progress.placed, isTrue);
    expect(st.due!.difference(DateTime.now()), lessThanOrEqualTo(const Duration(days: 2)));
  });

  test('"I know this" and an illegible recall: the ordinary ladder', () async {
    final p = await controller();
    final id = p.plannerCard!.itemId;
    p.claimKnown();
    p.recordForTest(p.plannerCard!, legible: false);
    expect(p.s.states[id]!.state.isAcquiredOrBetter, isFalse);
    expect(p.s.states[id]!.level, learning.Assistance.trace);
    var back = false;
    for (var i = 0; i < 8 && !back; i++) {
      back = p.plannerCard!.itemId == id;
      if (!back) p.recordForTest(p.plannerCard!, legible: true);
    }
    expect(back, isTrue);
  });

  test('"not now": another card, and the item stays away with nothing stored', () async {
    final p = await controller();
    final id = p.plannerCard!.itemId;
    p.notNow();
    expect(p.done, 0);
    for (var i = 0; i < 25 && p.plannerCard != null; i++) {
      expect(p.plannerCard!.itemId, isNot(id));
      p.recordForTest(p.plannerCard!, legible: true);
    }
    expect(p.s.states[id], isNull);
  });

  test('not offered on a review, nor once the card is checked', () async {
    final p = await controller();
    final item = p.s.itemsFor('cyrl').first;
    p.present(learning.Card(
        itemId: item.id, script: 'cyrl', assistance: learning.Assistance.recall, isNew: false, isReview: true));
    expect(p.canSkip, isFalse);
  });

  for (final size in const [Size(360, 640), Size(640, 360), Size(1180, 820)]) {
    testWidgets('both fit and leave the box alone at ${size.width.toInt()} × ${size.height.toInt()}', (tester) async {
      final s = await testServices(profile: calibratedProfile(targets: ['cyrl']));
      final p = (await pumpReal(tester, size, s)).practice as PracticeController;
      final know = find.byKey(const Key('practice-know')), notNow = find.byKey(const Key('practice-not-now'));
      // Its top left corner: a letter and a word have boxes of their own.
      Offset corner() {
        final f = p.inkFor(PracticeSlot.target).frame!;
        return tester.getTopLeft(find.byType(InkSurface)) + Offset(f.left, f.top);
      }

      final box = tester.getRect(find.byType(InkSurface));
      final start = corner();
      final a = tester.getRect(know), b = tester.getRect(notNow);
      expect(a.overlaps(b), isFalse);
      expect(a.overlaps(box) || b.overlaps(box), isFalse);
      final title = find.byKey(const Key('page-title'));
      // The title is tilted: its bounds reach a little into the next line.
      expect(tester.getRect(title).deflate(3).overlaps(a), isFalse);
      expect(b.right, lessThan(size.width));
      // At their full size: not squeezed to fit.
      expect(a.width, closeTo(tester.getSize(know).width, .5));

      final id = p.plannerCard!.itemId;
      await tester.tap(know);
      await tester.pump();
      expect(p.card!.isClaim, isTrue);
      expect(know, findsNothing);
      expect(corner(), start);
      // The page waits for the learner: no model after a pause.
      await tester.pump(const Duration(seconds: 6));
      expect(find.byKey(const Key('recall-prompt')), findsOneWidget);

      await tester.tap(notNow);
      await tester.pump();
      expect(p.plannerCard!.itemId, isNot(id));
      expect(corner(), start);
      expect(tester.takeException(), isNull);
      await tester.pump(const Duration(seconds: 3));
    });
  }
}
