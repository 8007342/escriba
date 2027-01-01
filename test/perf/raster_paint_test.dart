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
  child: Center(child: SizedBox(width: w, height: 100, child: RasterizedPaint(painter: _Counting(tone)))),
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

  testWidgets('the same painter at the same size in two places is rasterised once', (tester) async {
    _Counting.paints = 0;
    final painter = _Counting(3);
    Widget both(List<Key> keys) => Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(children: [for (final k in keys) SizedBox(key: k, width: 50, height: 50, child: RasterizedPaint(painter: painter))]),
    );
    await tester.pumpWidget(both(const [Key('a')]));
    await tester.pumpWidget(both(const [Key('a'), Key('b')]));
    expect(_Counting.paints, 1);
    // The first goes, the second still has its picture; a third takes it over.
    await tester.pumpWidget(both(const [Key('b')]));
    await tester.pumpWidget(both(const [Key('c')]));
    expect(_Counting.paints, 1);
    expect(tester.takeException(), isNull);
  });
}
