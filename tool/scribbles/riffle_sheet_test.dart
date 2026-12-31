// Moments of the riffle, to look at by eye:
//   flutter test --no-pub tool/scribbles/riffle_sheet_test.dart --update-goldens
import 'package:escriba/notebook/page_riffle.dart';
import 'package:escriba/notebook/paper_painter.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final (name, left, page) in const [
    ('landscape', Rect.fromLTWH(30, 30, 524, 700), Rect.fromLTWH(554, 30, 524, 700)),
    ('portrait', null, Rect.fromLTWH(80, 30, 600, 900)),
  ]) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = left == null ? const Size(760, 960) : const Size(1108, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      Widget sheet(Color c) => ColoredBox(color: c);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: ColoredBox(
            color: const Color(0xFF8A5A33),
            child: Stack(
              children: [
                if (left != null) Positioned.fromRect(rect: left, child: const CustomPaint(painter: PaperPainter(side: PageSide.left, marginX: 60))),
                Positioned.fromRect(rect: page, child: sheet(const Color(0xFFFFF2A0))),
                Positioned.fill(child: PageRiffle(page: page, left: left, leaving: sheet(const Color(0xFFD3ECFB)), onDone: () {})),
              ],
            ),
          ),
        ),
      );
      var at = 0;
      for (final ms in const [120, 480, 620, 980]) {
        await tester.pump(Duration(milliseconds: ms - at));
        at = ms;
        await expectLater(find.byType(Stack).first, matchesGoldenFile('../../build/scribbles/riffle-$name-$ms.png'));
      }
    });
  }
}
