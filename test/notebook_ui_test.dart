import 'dart:math' as math;

import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers.dart';

Widget _harness(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: const MediaQueryData(size: Size(800, 600)),
    child: RulesScope(
      metrics: const RuleMetrics(),
      child: Center(child: child),
    ),
  ),
);

class _Box extends StatefulWidget {
  const _Box();
  @override
  State<_Box> createState() => _BoxState();
}

class _BoxState extends State<_Box> {
  bool value = false;
  @override
  Widget build(BuildContext context) =>
      InkCheckbox(key: const Key('box'), size: 40, value: value, onChanged: (v) => setState(() => value = v));
}

class _Cross extends StatefulWidget {
  const _Cross();
  @override
  State<_Cross> createState() => _CrossState();
}

class _CrossState extends State<_Cross> {
  bool crossed = false;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 300,
    height: 32,
    child: CrossOutItem(
      key: const Key('item'),
      crossedOut: crossed,
      onChanged: (v) => setState(() => crossed = v),
      child: const Text('gardening', style: TextStyle(fontSize: 20)),
    ),
  );
}

bool _boxValue(WidgetTester t) => t.state<_BoxState>(find.byType(_Box)).value;
bool _crossed(WidgetTester t) => t.state<_CrossState>(find.byType(_Cross)).crossed;

void main() {
  setUpAll(loadUiFonts);

  group('mark geometry', () {
    const box = Rect.fromLTWH(0, 0, 40, 40);
    test('a short mark is a tap', () {
      expect(classifyBoxMark(const [Offset(20, 20), Offset(21, 21)], box), MarkKind.tap);
    });
    test('a check mark inside the box is a tick', () {
      expect(classifyBoxMark(const [Offset(6, 20), Offset(14, 32), Offset(36, 4)], box), MarkKind.tick);
    });
    test('zig-zag over the box is a scribble', () {
      final pts = [for (var i = 0; i < 10; i++) Offset(i.isEven ? 4 : 36, 4.0 + i * 3.5)];
      expect(classifyBoxMark(pts, box), MarkKind.scribble);
    });
    test('a mark far away from the box is ignored', () {
      expect(classifyBoxMark(const [Offset(100, 100), Offset(160, 130)], box), MarkKind.none);
    });
    test('a horizontal line through a row is a strike', () {
      const row = Rect.fromLTWH(0, 0, 300, 32);
      expect(classifyLineMark(const [Offset(5, 18), Offset(120, 16), Offset(260, 14)], row), MarkKind.strike);
      expect(classifyLineMark(const [Offset(5, 2), Offset(30, 30)], row), MarkKind.none);
    });
    test('a loop around a word is a circle', () {
      const word = Rect.fromLTWH(20, 10, 60, 20);
      final pts = <Offset>[
        for (var i = 0; i <= 40; i++) Offset(50 + 40 * math.cos(i / 40 * 6.6), 20 + 18 * math.sin(i / 40 * 6.6)),
      ];
      expect(classifyCircleMark(pts, word), MarkKind.circle);
    });
    test('stable seeds do not change between runs', () {
      expect(stableSeed('Practice'), stableSeed('Practice'));
      expect(stableSeed('Practice'), isNot(stableSeed('Settings')));
    });
  });

  testWidgets('InkCheckbox toggles by tap', (tester) async {
    await tester.pumpWidget(_harness(const _Box()));
    await tester.tap(find.byKey(const Key('box')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_boxValue(tester), isTrue);
    await tester.tap(find.byKey(const Key('box')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_boxValue(tester), isFalse);
  });

  testWidgets('InkCheckbox ticks with a drawn ✓ and unticks with a scribble', (tester) async {
    await tester.pumpWidget(_harness(const _Box()));
    final r = tester.getRect(find.byKey(const Key('box')));
    await drawStroke(tester, [
      r.topLeft + const Offset(6, 20),
      r.topLeft + const Offset(10, 26),
      r.topLeft + const Offset(15, 33),
      r.topLeft + const Offset(26, 18),
      r.topLeft + const Offset(37, 4),
    ], kind: PointerDeviceKind.stylus);
    expect(_boxValue(tester), isTrue);

    // A second tick on a ticked box keeps it ticked.
    await drawStroke(tester, [
      r.topLeft + const Offset(8, 20),
      r.topLeft + const Offset(15, 32),
      r.topLeft + const Offset(36, 6),
    ]);
    expect(_boxValue(tester), isTrue);

    await drawStroke(tester, [for (var i = 0; i < 10; i++) r.topLeft + Offset(i.isEven ? 4 : 36, 4.0 + i * 3.5)]);
    expect(_boxValue(tester), isFalse);
  });

  testWidgets('CrossOutItem crosses out by a drawn line and restores by tap', (tester) async {
    await tester.pumpWidget(_harness(const _Cross()));
    final r = tester.getRect(find.byKey(const Key('item')));
    await tester.dragFrom(r.centerLeft + const Offset(4, 0), Offset(r.width - 10, -3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_crossed(tester), isTrue);
    await tester.tap(find.text('gardening'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_crossed(tester), isFalse);
  });

  testWidgets('a vertical drag over a CrossOutItem does not cross it out', (tester) async {
    await tester.pumpWidget(_harness(const _Cross()));
    final r = tester.getRect(find.byKey(const Key('item')));
    await tester.dragFrom(r.center, const Offset(0, 60));
    await tester.pump(const Duration(milliseconds: 400));
    expect(_crossed(tester), isFalse);
  });

  testWidgets('HandText sits on the rules', (tester) async {
    await tester.pumpWidget(
      _harness(
        const SizedBox(
          width: 300,
          child: RuledSheet(child: Column(children: [HandText('one'), HandText('two')])),
        ),
      ),
    );
    final a = tester.getRect(find.byType(HandText).first);
    final b = tester.getRect(find.byType(HandText).last);
    expect(a.height % 32, 0);
    expect(b.top - a.top, a.height);
  });
}
