import 'package:escriba/ink/ink_controller.dart';
import 'package:escriba/ink/ink_surface.dart';
import 'package:escriba/ink/model.dart';
import 'package:escriba/ink/render/brushes.dart';
import 'package:escriba/ink/render/ink_painters.dart';
import 'package:escriba/ink/writing_canvas.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

Future<void> _frames(WidgetTester tester) async {
  await tester.pumpAndSettle();
}

Future<void> _write(
  WidgetTester tester,
  Offset at, {
  PointerDeviceKind kind = PointerDeviceKind.stylus,
  Offset delta = const Offset(40, 30),
}) async {
  final g = await tester.createGesture(kind: kind);
  await g.down(at);
  for (var i = 1; i <= 6; i++) {
    await g.moveTo(at + delta * (i / 6));
    await tester.pump(const Duration(milliseconds: 4));
  }
  await g.up();
  await tester.pump();
}

DryInkCache _dry(WidgetTester tester) => tester.state<InkSurfaceState>(find.byType(InkSurface)).dryInk;

void main() {
  testWidgets('three strokes, undo leaves two, and the undo is logged', (tester) async {
    final c = InkController();
    await tester.pumpWidget(
      _host(
        Center(
          child: SizedBox(
            width: 400,
            height: 300,
            child: InkSurface(controller: c, guide: GuideKind.ruled),
          ),
        ),
      ),
    );
    await _frames(tester);
    final origin = tester.getTopLeft(find.byType(InkSurface));
    for (var i = 0; i < 3; i++) {
      await _write(tester, origin + Offset(50.0 + i * 100, 100));
    }
    await _frames(tester);
    expect(c.inkStrokes, hasLength(3));
    expect(_dry(tester).dryStrokeCount, 3);
    expect(_dry(tester).fullRebuilds, 1, reason: 'finished strokes append to the cached picture');

    c.undo();
    await _frames(tester);
    expect(c.inkStrokes, hasLength(2));
    expect(c.undoLog.single.action, UndoAction.undo);
    expect(_dry(tester).dryStrokeCount, 2);

    c.clear();
    await _frames(tester);
    expect(c.inkStrokes, isEmpty);
    expect(c.undoLog.last.action, UndoAction.clear);
    expect(c.undoLog.last.strokesRemoved, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the surface publishes its frame and size to the controller', (tester) async {
    final c = InkController();
    await tester.pumpWidget(
      _host(
        Center(
          child: SizedBox(width: 400, height: 300, child: InkSurface(controller: c)),
        ),
      ),
    );
    await _frames(tester);
    expect(c.surfaceWidth, 400);
    expect(c.surfaceHeight, 300);
    expect(c.frame, LessonFrame.fitted(400, 300));
    final a = c.toAttempt(id: 'x', itemId: 'latn:a', script: 'latn', styleId: 'print', assistance: Assistance.free);
    expect(a.caps.surfaceWidth, 400);
  });

  testWidgets('writing inside a scrollable does not scroll the page', (tester) async {
    final c = InkController();
    final scroll = ScrollController();
    await tester.pumpWidget(
      _host(
        ListView(
          controller: scroll,
          children: [
            const SizedBox(height: 100),
            SizedBox(height: 400, child: InkSurface(controller: c)),
            const SizedBox(height: 2000),
          ],
        ),
      ),
    );
    await _frames(tester);
    final origin = tester.getTopLeft(find.byType(InkSurface));
    // A fast vertical finger stroke: exactly what a scroll view wants.
    await _write(tester, origin + const Offset(100, 50), kind: PointerDeviceKind.touch, delta: const Offset(5, 300));
    await _frames(tester);
    expect(scroll.offset, 0);
    expect(c.inkStrokes.single.samples.length, greaterThanOrEqualTo(7));
  });

  for (final guide in GuideKind.values) {
    testWidgets('guide $guide with a trace glyph renders', (tester) async {
      final c = InkController();
      await tester.pumpWidget(
        _host(
          SizedBox(
            width: 300,
            height: 300,
            child: InkSurface(
              controller: c,
              guide: guide,
              brush: const BroadNibBrush(),
              traceGlyph: guide == GuideKind.miZiGe ? '永' : 'ب',
              glyphStyle: const TextStyle(color: Color(0x22000000)),
            ),
          ),
        ),
      );
      await _frames(tester);
      await _write(tester, tester.getCenter(find.byType(InkSurface)));
      await _frames(tester);
      expect(tester.takeException(), isNull);
      expect(c.inkStrokes, hasLength(1));
    });
  }

  testWidgets('WritingCanvas keeps its const constructor and inks', (tester) async {
    await tester.pumpWidget(_host(const SizedBox(width: 300, height: 300, child: WritingCanvas())));
    await _frames(tester);
    await _write(tester, tester.getCenter(find.byType(WritingCanvas)));
    await _frames(tester);
    expect(tester.widget<InkSurface>(find.byType(InkSurface)).controller.inkStrokes, hasLength(1));
  });

  testWidgets('a disabled surface ignores input', (tester) async {
    final c = InkController();
    await tester.pumpWidget(_host(SizedBox(width: 300, height: 300, child: InkSurface(controller: c, enabled: false))));
    await _frames(tester);
    await _write(tester, tester.getCenter(find.byType(InkSurface)));
    expect(c.strokes, isEmpty);
  });
}
