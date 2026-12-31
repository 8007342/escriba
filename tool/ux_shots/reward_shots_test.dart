// Renders the levels on a card, the drops, the thermometer and "shine" into
// docs/ux/nf/:
//   flutter test --no-pub tool/ux_shots/reward_shots_test.dart --update-goldens
import 'package:escriba/app/app.dart';
import 'package:escriba/app/rewards.dart';
import 'package:escriba/grading/grading_core.dart' show FeedbackKeys;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/app/app_helpers.dart';
import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts, openTab;

const sizes = {'ipad-landscape': Size(1180, 820), 'ipad-portrait': Size(820, 1180), 'phone': Size(390, 844)};

void main() {
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
    await Rewards.loadPraise();
  });

  Future<void> snap(String name) =>
      expectLater(find.byType(EscribaApp), matchesGoldenFile('../../docs/ux/nf/$name.png'));

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final (level, even) in [('pass', 0.6), ('good', 0.92), ('woah', 0.97)]) {
      testWidgets('$level $name', (tester) async {
        final grader = FakeGrader(even: even, feedbackKeys: [if (level == 'good') FeedbackKeys.slant]);
        final s = await testServices(grader: grader, profile: calibratedProfile(targets: ['arab']));
        await s.setSetting('autoAdvance', false);
        await pumpReal(tester, size, s);
        await writeStroke(tester, strokeIn(tester, const Key('slot-target-rtl')), start: Duration.zero);
        await tester.tap(find.byKey(const Key('practice-check')));
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await snap('level-$level-$name');
        s.dispose();
      });
    }
    testWidgets('pages $name', (tester) async {
      final s = await testServices(grader: FakeGrader(), profile: calibratedProfile(targets: ['cyrl']));
      await s.setSetting(RewardKeys.thermo, {
        'cyrl': {
          'baseline': [.97, .95], 'size': [.91], 'aspect': [.8], 'slant': [.88], 'fluency': [.7], 'smoothness': [.6],
          'match': [.93], 'order': [1.0],
        },
        'avg': {
          'cyrl': {
            for (final k in handQualities)
              if (k != 'width') k: [.8, 5],
          },
        },
      });
      await pumpReal(tester, size, s);
      await openTab(tester, 'progress');
      await tester.ensureVisible(find.text('my hand, at its best'));
      await tester.pump(const Duration(milliseconds: 300));
      await snap('thermometer-$name');
      await openTab(tester, 'settings');
      await snap('shine-$name');
      await openTab(tester, 'practice');
      await openTab(tester, 'practice-pen');
      await tester.ensureVisible(find.byKey(const Key('pen-ink-blossom')));
      await tester.pump(const Duration(milliseconds: 500));
      await snap('ink-drops-$name');
      s.dispose();
    });
  }
}
