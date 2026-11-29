import 'package:escriba/ink/input/capability_probe.dart';
import 'package:escriba/ink/model.dart';
import 'package:flutter_test/flutter_test.dart';

List<InkSample> _stream(int n, int dtMicros, {double? Function(int i)? p, double? tilt}) => [
      for (var i = 0; i < n; i++)
        InkSample(x: i.toDouble(), y: 0, tMicros: 1000 + i * dtMicros, pressure: p?.call(i), tilt: tilt),
    ];

void main() {
  test('estimates 240 Hz and 60 Hz from inter-sample intervals', () {
    expect(CapabilityProbe.estimateSampleRateHz([_stream(50, 4167)]), closeTo(240, 0.1));
    expect(CapabilityProbe.estimateSampleRateHz([_stream(20, 16667)]), closeTo(60, 0.01));
  });

  test('sample rate is robust to jitter, duplicates and gaps between strokes', () {
    final jittery = [
      for (var i = 0; i < 40; i++)
        InkSample(x: 0, y: 0, tMicros: i * 8333 + (i.isEven ? 300 : -300)),
    ];
    final dup = [const InkSample(x: 0, y: 0, tMicros: 5), const InkSample(x: 0, y: 0, tMicros: 5)];
    final rate = CapabilityProbe.estimateSampleRateHz([jittery, dup, _stream(3, 8333)]);
    expect(rate, closeTo(120, 6));
  });

  test('too few samples gives 0 (unknown)', () {
    expect(CapabilityProbe.estimateSampleRateHz([_stream(2, 4000)]), 0);
  });

  test('pressure varies only when the range exceeds epsilon', () {
    final caps = CapabilityProbe.measure([
      InkStroke(InkPointerKind.pen, samples: _stream(10, 4167, p: (i) => i / 10)),
    ]);
    expect(caps.hasPressure, isTrue);
    expect(caps.pressureVaries, isTrue);

    final flat = CapabilityProbe.measure([
      InkStroke(InkPointerKind.touch, samples: _stream(10, 16667, p: (_) => .5)),
    ]);
    expect(flat.hasPressure, isTrue);
    expect(flat.pressureVaries, isFalse);
    expect(flat.hasCoalesced, isFalse);
  });

  test('tilt, hover and coalesced detection', () {
    final pen = CapabilityProbe.measure([
      InkStroke(InkPointerKind.pen,
          samples: _stream(10, 4167, tilt: .4), hoverBefore: _stream(3, 4167)),
    ], devicePixelRatio: 2, renderer: 'canvaskit');
    expect(pen.hasTilt, isTrue);
    expect(pen.hasHover, isTrue);
    expect(pen.hasCoalesced, isTrue);
    expect(pen.devicePixelRatio, 2);
    expect(pen.renderer, 'canvaskit');

    final mouse = CapabilityProbe.measure([
      InkStroke(InkPointerKind.mouse, samples: _stream(10, 16667, tilt: 0)),
    ]);
    expect(mouse.hasTilt, isFalse, reason: 'tilt 0 everywhere is not tilt support');
    expect(mouse.hasHover, isFalse);
    expect(CapabilityProbe.measure(const [], hoverSeen: true).hasHover, isTrue);
  });
}
