import 'dart:math' as math;

import 'package:escriba/audio/riffle_sound.dart';
import 'package:escriba/audio/speech_native.dart';
import 'package:escriba/audio/speech_service.dart';
import 'package:escriba/notebook/page_riffle.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const right = Rect.fromLTWH(400, 0, 400, 560), left = Rect.fromLTWH(0, 0, 400, 560);

  /// Shows a riffle over a page that counts its taps; removes it when done.
  Future<({List<int> taps, List<int> done})> show(WidgetTester tester, {bool still = false, Rect? l = left, RiffleTiming? timing}) async {
    final taps = <int>[], done = <int>[];
    var on = true;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: StatefulBuilder(
            builder: (context, set) => Stack(
              children: [
                Positioned.fill(child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => taps.add(1))),
                if (on)
                  Positioned.fill(
                    child: PageRiffle(
                      page: right,
                      left: l,
                      timing: timing,
                      leaving: const ColoredBox(key: Key('old'), color: Color(0xFFFFFFFF)),
                      onDone: () {
                        done.add(1);
                        set(() => on = false);
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return (taps: taps, done: done);
  }

  testWidgets('runs once, takes the taps, and leaves nothing running', (tester) async {
    for (final l in [left, null]) {
      final r = await show(tester, l: l);
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
      await tester.tapAt(const Offset(600, 300));
      expect(r.taps, isEmpty);
      await tester.pump(const Duration(milliseconds: 610));
      await tester.pump();
      expect(r.done, hasLength(1));
      expect(find.byType(PageRiffle), findsNothing);
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.tapAt(const Offset(600, 300));
      expect(r.taps, hasLength(1));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('the short one is over sooner', (tester) async {
    final r = await show(tester, timing: RiffleTiming.next);
    await tester.pump(const Duration(milliseconds: 440));
    expect(r.done, isEmpty);
    await tester.pump(const Duration(milliseconds: 20));
    expect(r.done, hasLength(1));
  });

  testWidgets('with reduced motion the old page fades', (tester) async {
    final r = await show(tester, still: true);
    expect(find.byType(FadeTransition), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 160));
    await tester.pump();
    expect(r.done, hasLength(1));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  test('every leaf lifts after the one before and lands in time', () {
    for (final t in [RiffleTiming.landscape, RiffleTiming.single, RiffleTiming.next]) {
      final s = [for (var i = 0; i < t.leaves; i++) t.start(i)];
      expect(s.first, 0);
      for (var i = 1; i < s.length; i++) {
        expect(s[i], greaterThan(s[i - 1]));
      }
      expect(s.last + t.leafSeconds, closeTo(t.length.inMicroseconds / 1e6, 1e-9));
    }
    final s = [for (var i = 0; i < 12; i++) RiffleTiming.landscape.start(i)];
    expect(s[1] - s[0], greaterThan(3 * (s[6] - s[5])), reason: 'a flurry in the middle');
  });

  test('the sound: a brush for each leaf, -14 dBFS at most, the same each time', () {
    const t = RiffleTiming.landscape;
    final a = riffleSamples(t), b = riffleSamples(t);
    expect(a, b);
    final peak = a.map((v) => v.abs()).reduce(math.max);
    expect(20 * math.log(peak) / math.ln10, closeTo(-14, 0.05));
    double energy(double from, double to) {
      var e = 0.0;
      for (var i = (from * 44100).round(); i < (to * 44100).round() && i < a.length; i++) {
        e += a[i] * a[i];
      }
      return e;
    }

    for (final i in [0, 1, 11]) {
      expect(energy(t.start(i), t.start(i) + 0.05), greaterThan(0.01), reason: 'leaf $i');
    }
    expect(energy(t.start(0) + 0.085, t.start(1)), 0, reason: 'quiet between two slow leaves');
  });

  test('without a browser, or muted, it is silent and harmless', () {
    final SpeechService speech = createPlatformSpeechService();
    RiffleSound(speech)
      ..play(RiffleTiming.next)
      ..play(RiffleTiming.next, muted: true, gesture: false);
  });
}
