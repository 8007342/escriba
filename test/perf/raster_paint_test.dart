import 'package:escriba/notebook_ui/raster_paint.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Counting extends CustomPainter {
  _Counting(this.tone);
  final int tone;
  static int paints = 0;
  @override
  void paint(Canvas canvas, Size size) {
    paints++;
    canvas.drawRect(Offset.zero & size, Paint()..color = Color(0xFF000000 | tone));
  }

  @override
  bool shouldRepaint(_Counting old) => old.tone != tone;
}

Widget _host(double w, int tone) => Directionality(
  textDirection: TextDirection.ltr,
  child: Center(
    child: SizedBox(
      width: w,
      height: 100,
      child: RasterizedPaint(painter: _Counting(tone)),
    ),
  ),
);

void main() {
  testWidgets('a static painter is rasterised once, again only on change', (tester) async {
    _Counting.paints = 0;
    await tester.pumpWidget(_host(200, 1));
    expect(_Counting.paints, 1);
    await tester.pumpWidget(_host(200, 1)); // a new but equal painter
    expect(_Counting.paints, 1);
    await tester.pumpWidget(_host(300, 1)); // new size
    expect(_Counting.paints, 2);
    await tester.pumpWidget(_host(300, 2)); // painter says repaint
    expect(_Counting.paints, 3);
    expect(tester.getSize(find.byType(RawImage)), const Size(300, 100));
  });
}
