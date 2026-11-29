import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/grading/grading.dart' show RefGlyphLoader;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:flutter/widgets.dart' hide Baseline;
import 'package:flutter_test/flutter_test.dart';

import '../grading/ref_loader_test.dart' show SpaFallbackBundle;
import '../helpers.dart' show loadUiFonts;
import 'app_helpers.dart';

const ipad = Size(1366, 1024);

/// The real reference loader over a bundle that behaves like the release
/// web build behind a static server (missing paths answer index.html).
RefGlyphLoader webLoader() => RefGlyphLoader(bundle: SpaFallbackBundle());

/// Pumps a few frames (demo loading, animations) and fails on any
/// exception the framework caught.
Future<void> settle(WidgetTester tester, String what) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
    await tester.pump(const Duration(milliseconds: 100));
    final e = tester.takeException();
    expect(e, isNull, reason: '$what threw $e');
  }
}

void main() {
  late Catalog cat;
  setUpAll(() async {
    await loadUiFonts();
    cat = await testCatalog();
  });

  for (final script in DefaultSelection.targetScripts) {
    testWidgets('the first card of $script (pinned) shows without exceptions', (tester) async {
      final s = await testServices(refFinder: webLoader().find, profile: calibratedProfile());
      final vms = await pumpReal(tester, ipad, s);
      final p = vms.practice as PracticeController;
      p.pin(script);
      await settle(tester, script);
      expect(p.plannerCard, isNotNull, reason: '$script has a first card');
      expect(p.plannerCard!.script, script);
      expect(find.byKey(const Key('target-glyph')), findsOneWidget);
      if (script == 'hans' || script == 'hant') {
        // The Han first card is the basic stroke 横: named, demoed, graded
        // against its stroke reference.
        expect(p.plannerCard!.itemId, '$script.stroke-h');
        expect(p.card!.target.glyph, '㇐');
        expect(p.card!.target.name, script == 'hans' ? '横 (héng)' : '橫 (héng)');
        expect(p.card!.target.exampleMeaning, 'horizontal');
        expect(p.demo, isNotNull, reason: 'the stroke demo plays from its reference');
        expect(p.demo!.strokes, hasLength(1));
      }
      expect(find.byKey(Key(script == 'arab' || script == 'hebr' ? 'slot-target-rtl' : 'slot-target')), findsOneWidget);
    });
  }

  testWidgets('a fresh session with the seven default targets introduces four scripts in turn', (tester) async {
    final s = await testServices(refFinder: webLoader().find, profile: calibratedProfile());
    final vms = await pumpReal(tester, ipad, s);
    final p = vms.practice as PracticeController;
    final scripts = <String>[];
    for (var i = 0; i < 8; i++) {
      scripts.add(p.plannerCard!.script);
      p.next();
      await settle(tester, 'card $i');
    }
    expect(scripts.take(4).toSet(), hasLength(4), reason: '$scripts');
    expect(scripts.toSet(), hasLength(4), reason: 'the adult limit admits 4 scripts: $scripts');
  });

  testWidgets('the first three items of every pack show without exceptions', (tester) async {
    final s = await testServices(refFinder: webLoader().find, profile: calibratedProfile());
    final vms = await pumpReal(tester, ipad, s);
    final p = vms.practice as PracticeController;
    for (final pack in cat.packs) {
      final script = cat.scripts.where((x) => x.packIds.contains(pack.id)).firstOrNull;
      if (script == null) continue;
      for (final item in cat.itemsForPack(pack.id).take(3)) {
        for (final level in [learning.Assistance.demo, learning.Assistance.trace, learning.Assistance.free]) {
          p.present(learning.Card(itemId: item.id, script: script.id, assistance: level, isNew: true, isReview: false));
          await settle(tester, '${pack.id}:${item.id} ${level.name}');
          expect(p.card, isNotNull, reason: '${item.id} has a card');
          expect(p.card!.target.glyph, item.glyph);
          expect(p.card!.target.name, isNotEmpty);
        }
      }
    }
  });
}
