import 'dart:convert';
import 'dart:typed_data';

import 'package:escriba/ink/codec.dart';
import 'package:escriba/ink/model.dart';
import 'package:flutter_test/flutter_test.dart';

InkSample _s(double x, double y, int t, {double? p, double? tilt, double? az, int buttons = 0}) =>
    InkSample(x: x, y: y, tMicros: t, pressure: p, tilt: tilt, azimuth: az, buttons: buttons);

Attempt _attempt(List<InkStroke> strokes) => Attempt(
      id: 'a1',
      itemId: 'hans:永',
      script: 'hans',
      styleId: 'kaishu',
      assistance: Assistance.coverWriteCompare,
      presentedAt: DateTime.utc(2026, 11, 28, 10),
      originAt: DateTime.utc(2026, 11, 28, 10, 0, 2),
      frame: const LessonFrame(left: 10, top: 20, width: 200, height: 200, baselineY: 170, unit: 50),
      caps: const DeviceCaps(sampleRateHz: 240, hasPressure: true, pressureVaries: true, hasHover: true),
      strokes: strokes,
      undoLog: const [UndoEvent(UndoAction.undo, 900000, 1)],
    );

void _expectStrokesEqual(List<InkStroke> a, List<InkStroke> b) {
  expect(a.length, b.length);
  for (var i = 0; i < a.length; i++) {
    expect(a[i].kind, b[i].kind);
    expect(a[i].cancelled, b[i].cancelled);
    expect(a[i].samples, b[i].samples);
    expect(a[i].hoverBefore, b[i].hoverBefore);
  }
}

void main() {
  final strokes = [
    InkStroke(InkPointerKind.pen,
        hoverBefore: [_s(1, 1, 100, tilt: 0.5, az: 1.25), _s(2, 2, 4200, tilt: 0.5)],
        samples: [
          _s(3.5, 4.25, 8300, p: 0.25, tilt: 0.5, az: 1.25),
          _s(10, 12, 12467, p: 0.75, tilt: 0.25),
          _s(11, 13, 16634, p: 0.5, buttons: 32),
        ]),
    InkStroke(InkPointerKind.touch, cancelled: true, samples: [_s(50, 60, 20000000), _s(51, 61, 20000001)]),
    InkStroke(InkPointerKind.mouse, samples: [_s(0, 0, 25000000)]),
    InkStroke(InkPointerKind.eraser),
  ];

  test('strokes round-trip through Float32List + Int32List', () {
    final packed = InkCodec.packStrokes(strokes);
    expect(packed.samples, isA<Float32List>());
    expect(packed.offsets, [0, 5, 7, 8, 8]);
    expect(packed.meta['channels'], ['x', 'y', 't', 'p', 'tilt', 'azimuth', 'buttons']);
    expect(packed.samples[3].isNaN, isTrue, reason: 'hover pressure absent → NaN');
    _expectStrokesEqual(InkCodec.unpackStrokes(packed), strokes);
  });

  test('stride is 4 (x,y,t,p) when no optional channel is present', () {
    final plain = [InkStroke(InkPointerKind.touch, samples: [_s(1, 2, 3), _s(4, 5, 6, p: .5)])];
    final packed = InkCodec.packStrokes(plain);
    expect(packed.meta['stride'], 4);
    expect(packed.samples.length, 8);
    _expectStrokesEqual(InkCodec.unpackStrokes(packed), plain);
  });

  test('long attempts keep microsecond timestamps exact', () {
    final late = [InkStroke(InkPointerKind.pen, samples: [_s(0, 0, 600000001), _s(1, 1, 600004168)])];
    final back = InkCodec.unpackStrokes(InkCodec.packStrokes(late));
    expect(back.single.samples.map((s) => s.tMicros), [600000001, 600004168]);
  });

  test('positions are rounded to float32', () {
    final s = [InkStroke(InkPointerKind.pen, samples: [_s(0.1, 0.2, 0)])];
    final back = InkCodec.unpackStrokes(InkCodec.packStrokes(s)).single.samples.single;
    expect(back.x, closeTo(0.1, 1e-6));
    expect(back.x, Float32List.fromList([0.1])[0]);
  });

  test('attempt round-trips through packed form and JSON export', () {
    final a = _attempt(strokes);
    final packed = InkCodec.encodeAttempt(a);
    // The meta map must survive JSON (storage keeps it as JSON).
    final meta = jsonDecode(jsonEncode(packed.meta)) as Map<String, Object?>;
    final b = InkCodec.decodeAttempt(PackedInk(samples: packed.samples, offsets: packed.offsets, meta: meta));
    for (final x in [b, InkCodec.attemptFromJson(jsonDecode(jsonEncode(InkCodec.attemptToJson(a))) as Map<String, Object?>)]) {
      expect(x.id, a.id);
      expect(x.itemId, a.itemId);
      expect(x.script, a.script);
      expect(x.styleId, a.styleId);
      expect(x.assistance, a.assistance);
      expect(x.presentedAt, a.presentedAt);
      expect(x.originAt, a.originAt);
      expect(x.frame, a.frame);
      expect(x.caps, a.caps);
      expect(x.undoLog, a.undoLog);
      _expectStrokesEqual(x.strokes, a.strokes);
    }
  });

  test('timing metrics are computable from the record', () {
    final a = _attempt([
      InkStroke(InkPointerKind.pen, samples: [_s(0, 0, 1000000), _s(1, 1, 1500000)]),
      InkStroke(InkPointerKind.touch, cancelled: true, samples: [_s(0, 0, 1600000), _s(0, 0, 1700000)]),
      InkStroke(InkPointerKind.pen, samples: [_s(0, 0, 2000000), _s(1, 1, 2250000)]),
    ]);
    expect(a.timeToFirstInkMicros, 3000000); // 2 s origin offset + 1 s
    expect(a.durationMicros, 1250000);
    expect(a.onPaperMicros, 750000);
    expect(a.inAirMicros, 500000);
  });

  test('normalizePressure drops constant pressure and keeps varying', () {
    final flat = InkStroke(InkPointerKind.touch, samples: [_s(0, 0, 0, p: .5), _s(1, 1, 1, p: .5)])
      ..normalizePressure();
    expect(flat.samples.every((s) => s.pressure == null), isTrue);
    final varying = InkStroke(InkPointerKind.pen,
        samples: [_s(0, 0, 0), _s(1, 1, 1, p: .2), _s(1, 1, 2, p: .6), _s(2, 2, 3)])
      ..normalizePressure();
    expect(varying.samples.map((s) => s.pressure), [.2, .2, .6, .6]);
  });
}
