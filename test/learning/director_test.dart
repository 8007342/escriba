import 'package:escriba/learning/learning.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows a card inside the band asked for, and answers it.
Band _card(Director d, [DirectorSignal s = DirectorSignal.clean, double? p]) {
  final b = d.want();
  d.issued(p ?? b.target);
  d.observe(s);
  return b;
}

void main() {
  test('strain: two misses strain, one makes tense, clean answers calm', () {
    final d = Director()..startRound(30);
    d.observe(DirectorSignal.miss);
    expect(d.strain, closeTo(0.40, 1e-9));
    expect((d.calm, d.strained), (false, false));
    d.observe(DirectorSignal.miss);
    expect(d.strained, isTrue);
    d.observe(DirectorSignal.clean);
    d.observe(DirectorSignal.clean);
    expect(d.calm, isTrue, reason: '0.8 -> 0.48 -> 0.288');
    final slow = Director()..startRound(30);
    slow.observe(DirectorSignal.slow);
    slow.observe(DirectorSignal.slow);
    expect(slow.calm, isFalse);
    // Never above 1; half of it goes into the next round.
    for (var i = 0; i < 5; i++) {
      d.observe(DirectorSignal.miss);
    }
    expect(d.strain, 1);
    d.startRound(30);
    expect(d.strain, 0.5);
  });

  test('a clean round: two easy cards, climbs with hard cards at the top, an easy card to end', () {
    final d = Director()..startRound(30);
    final bands = [for (var i = 0; i < 30; i++) _card(d)];
    expect([for (final b in bands.take(2)) b.phase], everyElement(DirectorPhase.opening));
    expect([for (final b in bands.skip(2).take(5)) b.target.toStringAsFixed(2)], ['0.90', '0.87', '0.84', '0.81', '0.78']);
    expect([for (final b in bands.skip(7).take(2)) b.phase], everyElement(DirectorPhase.peak));
    expect(bands[9].phase, DirectorPhase.build);
    expect(bands[9].target, closeTo(0.87, 1e-9));
    expect([for (final b in bands.skip(28)) b.phase], [isNot(DirectorPhase.closing), DirectorPhase.closing]);
    expect(bands.last.lo, 0.95);
    expect([for (final b in bands) if (b.phase == DirectorPhase.relief) b], isEmpty);
  });

  test('two misses bring relief for two cards or more, and the climb starts over', () {
    final d = Director()..startRound(30);
    _card(d);
    _card(d);
    _card(d, DirectorSignal.miss);
    _card(d, DirectorSignal.miss);
    expect(_card(d).phase, DirectorPhase.relief);
    expect(_card(d).phase, DirectorPhase.relief);
    final next = _card(d);
    expect(next.phase, DirectorPhase.build);
    expect(next.target, 0.90);
  });

  test('a hard card missed is followed by an easy one', () {
    final d = Director()..startRound(30);
    for (var i = 0; i < 7; i++) {
      _card(d);
    }
    expect(_card(d, DirectorSignal.miss).phase, DirectorPhase.peak);
    expect(_card(d).phase, DirectorPhase.relief);
  });

  test('relief without calm: the rest of the round stays gentle, the next one does not', () {
    final d = Director()..startRound(30);
    for (var i = 0; i < 8; i++) {
      _card(d, DirectorSignal.miss);
    }
    expect(d.gentle, isTrue);
    for (var i = 8; i < 28; i++) {
      final b = _card(d);
      expect(b.phase, isNot(DirectorPhase.peak));
      expect(b.target, greaterThanOrEqualTo(0.90));
    }
    d.startRound(30);
    expect(d.gentle, isFalse);
  });

  test('two calm waves without a hard card: wants more, until a miss', () {
    final d = Director()..startRound(30);
    for (var i = 0; i < 20; i++) {
      _card(d, DirectorSignal.clean, 0.96);
    }
    expect(d.wantsMore, isTrue);
    d.observe(DirectorSignal.miss);
    expect(d.wantsMore, isFalse);
  });

  test('a card given back leaves the wave where it was', () {
    final d = Director()..startRound(30);
    _card(d);
    _card(d);
    final b = d.want();
    d.issued(0.9);
    d.released();
    expect(d.want().target, b.target);
  });

  test('a round of ten has all its parts; a very short one no easy ends', () {
    final d = Director()..startRound(10);
    final phases = [for (var i = 0; i < 10; i++) _card(d).phase];
    expect(phases.where((p) => p == DirectorPhase.opening), hasLength(2));
    expect(phases.where((p) => p == DirectorPhase.closing), hasLength(1));
    d.startRound(4);
    expect(d.want().phase, DirectorPhase.build);
  });
}
