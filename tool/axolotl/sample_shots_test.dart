// Moments of `AxolotlSample` with different settings.
//   flutter test --no-pub --update-goldens tool/axolotl/sample_shots_test.dart
import 'package:escriba/app/view_models.dart' show InkColor, PenSettings, PenTip;
import 'package:escriba/axolotl/axolotl_sample.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadUiFonts;

void main() {
  setUpAll(loadUiFonts);
  testWidgets('sample', (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(960, 260);
    addTearDown(t.view.reset);
    const all = [
      AxolotlSettings(),
      AxolotlSettings(strokeSpeed: 1 / 0.55, boxSide: 120, pen: PenSettings(color: InkColor.turquoise, tip: PenTip.brush)),
      AxolotlSettings(strokeSpeed: 1 / 1.7, boxSide: 160, autoAdvance: false, pen: PenSettings(leftHanded: true, tip: PenTip.round)),
    ];
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: NotebookPalette.paper,
          child: Row(children: [for (final s in all) Expanded(child: AxolotlSample(settings: s))]),
        ),
      ),
    );
    await t.pump();
    var now = 0;
    for (final ms in [1500, 3000, 4600, 6400, 6900, 10000]) {
      await t.pump(Duration(milliseconds: ms - now));
      now = ms;
      await expectLater(find.byType(Row), matchesGoldenFile('../../docs/ux/axolotl/sample-$ms.png'));
    }
    expect(t.binding.hasScheduledFrame, isFalse);
  });
}
