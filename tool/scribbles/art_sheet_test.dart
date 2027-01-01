// Every small drawing as the app paints it, and with a grid over those with a
// face (ART=main: the other drawings):
//   flutter test --no-pub tool/scribbles/art_sheet_test.dart --update-goldens
import 'package:escriba/scribbles/painter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadUiFonts;
import '../../test/scribbles/scribble_helpers.dart';
import 'figures_test.dart' show sheet;

void main() {
  setUpAll(loadUiFonts);
  const main = String.fromEnvironment('ART') == 'main';
  const only = String.fromEnvironment('ONLY');
  final library = loadShippedLibrary();
  final all = [
    for (final a in main ? library.art : library.accents)
      if (only.isEmpty || only.split(',').contains(a.id)) a,
  ];
  const per = 160;
  for (var from = 0; from < all.length; from += per) {
    testWidgets('art $from', (tester) async {
      await sheet(tester, '${only.isNotEmpty ? 'only' : main ? 'main' : 'accents'}-${from ~/ per + 1}', only.isNotEmpty ? 9 : 16, only.isNotEmpty ? const Size(184, 210) : const Size(104, 122), [
        for (final a in all.skip(from).take(per))
          (a.id, (canvas) {
            final side = only.isNotEmpty ? 172.0 : 92.0, w = a.aspect >= 1 ? side : side * a.aspect;
            canvas.save();
            canvas.translate(side / 2 + 6, side / 2 + 4);
            if (only.isNotEmpty) {
              final pen = Paint()..color = const Color(0x55C62828);
              for (var i = 1; i < 10; i++) {
                final x = (i / 10 - 0.5) * w, y = (i / 10 - 0.5) * w / a.aspect;
                canvas.drawLine(Offset(x, -w / a.aspect / 2), Offset(x, w / a.aspect / 2), pen..strokeWidth = i == 5 ? 1.2 : 0.5);
                canvas.drawLine(Offset(-w / 2, y), Offset(w / 2, y), pen);
              }
            }
            paintArt(canvas, library, a.id, w, const Color(0xFF2F4FA8), pen: 1.5);
            canvas.restore();
          }),
      ]);
    });
  }
}
