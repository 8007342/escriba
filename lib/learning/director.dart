/// The order of cards inside a round: a short climb, a hard card or two, and
/// relief for as long as the learner needs it (practice-director). After the
/// "AI Director" of Left 4 Dead: one number says how pressed the player is,
/// and it decides when to build up and when to let go. The director never
/// decides what is due, new or learned.
library;

import 'dart:math' as math;

/// Every number of the director.
class DirectorConfig {
  const DirectorConfig({
    this.miss = 0.40,
    this.slow = 0.15,
    this.hesitation = 0.05,
    this.retryMiss = 0.10,
    this.cleanFactor = 0.60,
    this.tenseFrom = 0.30,
    this.strainedFrom = 0.60,
    this.opening = 2,
    this.closing = 1,
    this.build = 5,
    this.buildFrom = 0.90,
    this.buildAgainFrom = 0.87,
    this.buildStep = 0.03,
    this.buildTo = 0.78,
    this.bandWidth = 0.06,
    this.hardFrom = 0.60,
    this.hardTo = 0.75,
    this.easyFrom = 0.90,
    this.reliefFrom = 0.95,
    this.reliefMax = 4,
    this.notHardAbove = 0.85,
  });

  /// What an answer adds to the strain; a clean one multiplies it by
  /// [cleanFactor].
  final double miss, slow, hesitation, retryMiss, cleanFactor;

  /// Under [tenseFrom] the learner is calm.
  final double tenseFrom, strainedFrom;

  /// Easy cards at both ends of a round.
  final int opening, closing;

  /// Cards of a climb, and the chance of success they aim at.
  final int build;
  final double buildFrom, buildAgainFrom, buildStep, buildTo, bandWidth;

  /// Chance of success of a hard card; nothing written from memory is asked
  /// below [hardFrom].
  final double hardFrom, hardTo;

  final double easyFrom, reliefFrom;
  final int reliefMax;

  /// Two calm waves without a card at or under this: the learner could take
  /// more.
  final double notHardAbove;
}

enum DirectorPhase { opening, build, peak, relief, closing }

/// How an attempt went, as far as strain goes.
enum DirectorSignal { miss, slow, hesitated, clean, retryMiss }

/// The chance of success the next card should have.
class Band {
  const Band(this.phase, this.lo, this.hi, this.target, {this.allowNew = false});

  final DirectorPhase phase;
  final double lo, hi, target;
  final bool allowNew;

  bool holds(double p) => p >= lo - 1e-9 && p <= hi + 1e-9;

  @override
  String toString() => '${phase.name} $lo..$hi (${target.toStringAsFixed(2)})';
}

class Director {
  Director([this.config = const DirectorConfig()]);

  final DirectorConfig config;

  double _strain = 0;
  int _cards = 30;
  int _issued = 0;
  DirectorPhase _phase = DirectorPhase.build;
  int _inPhase = 0;
  int _reliefMin = 0;
  double _from = 0.90;
  bool _gentle = false;
  bool _peakClean = false;
  int _easyWaves = 0;
  bool _waveHadHard = false;

  /// 0 to 1: how pressed the learner seems. Never shown.
  double get strain => _strain;
  bool get calm => _strain < config.tenseFrom;
  bool get strained => _strain >= config.strainedFrom;

  /// The rest of the round has no hard cards.
  bool get gentle => _gentle;

  /// Nothing that could be asked is hard for this learner any more.
  bool get wantsMore => _easyWaves >= 2;

  /// Cards left before the closing ones.
  int get left => math.max(0, _cards - config.closing - _issued);

  void startRound(int cards) {
    _cards = cards;
    _issued = 0;
    _strain /= 2;
    _gentle = false;
    _to(DirectorPhase.build, from: config.buildFrom);
  }

  void _to(DirectorPhase p, {double? from, int min = 0}) {
    _phase = p;
    _inPhase = 0;
    _reliefMin = min;
    if (from != null) {
      _from = from;
      _waveHadHard = false;
    }
  }

  /// Something more was given: two easy waves are needed again.
  void gaveMore() => _easyWaves = 0;

  /// The band of the next card. [warm]: a learner in full flow needs no easy
  /// card at the end of the round.
  Band want({bool warm = false}) {
    final c = config;
    final short = _cards < c.opening + c.closing + 2;
    if (!short && _issued < c.opening) return Band(DirectorPhase.opening, c.easyFrom, 1, 0.93);
    if (!short && !warm && _issued >= _cards - c.closing) {
      final last = _issued >= _cards - 1;
      return Band(DirectorPhase.closing, last ? c.reliefFrom : c.easyFrom, 1, last ? 0.98 : 0.93);
    }
    if (_phase == DirectorPhase.peak && _inPhase > 0 && !(_inPhase == 1 && _peakClean && calm)) {
      if (calm) {
        _easyWaves = _waveHadHard ? 0 : _easyWaves + 1;
        _to(DirectorPhase.build, from: c.buildAgainFrom);
      } else {
        _to(DirectorPhase.relief, min: strained ? 2 : 1);
      }
    }
    if (strained && _phase != DirectorPhase.relief) _to(DirectorPhase.relief, min: _gentle ? 1 : 2);
    if (_phase == DirectorPhase.relief && _inPhase >= _reliefMin && (calm || _inPhase >= c.reliefMax)) {
      if (!calm) _gentle = true;
      _to(DirectorPhase.build, from: c.buildFrom);
    }
    if (_phase == DirectorPhase.build && _inPhase >= c.build) {
      if (_gentle) {
        _to(DirectorPhase.build, from: c.buildFrom);
      } else if (calm) {
        _to(DirectorPhase.peak);
      }
    }
    switch (_phase) {
      case DirectorPhase.relief:
        return Band(DirectorPhase.relief, c.reliefFrom, 1, 0.98);
      case DirectorPhase.peak:
        return Band(DirectorPhase.peak, c.hardFrom, c.hardTo, c.hardFrom, allowNew: true);
      case DirectorPhase.build || DirectorPhase.opening || DirectorPhase.closing:
        var target = math.max(c.buildTo, _from - c.buildStep * _inPhase);
        if (_gentle || !calm) target = math.max(target, c.buildFrom);
        return Band(DirectorPhase.build, math.max(c.hardFrom, target - c.bandWidth), target + c.bandWidth, target,
            allowNew: true);
    }
  }

  /// A card was shown, with chance [p] of success; [directed]: it was picked
  /// for the band last asked for.
  void issued(double p, {bool directed = true}) {
    if (directed && _issued >= config.opening && _issued < _cards - config.closing) _inPhase++;
    _issued++;
    if (p <= config.notHardAbove) _waveHadHard = true;
  }

  /// The card shown last went back unanswered.
  void released({bool directed = true}) {
    _issued = math.max(0, _issued - 1);
    if (directed) _inPhase = math.max(0, _inPhase - 1);
  }

  void observe(DirectorSignal s) {
    final c = config;
    _peakClean = s == DirectorSignal.clean;
    _strain = switch (s) {
      DirectorSignal.miss => _strain + c.miss,
      DirectorSignal.slow => _strain + c.slow,
      DirectorSignal.hesitated => _strain + c.hesitation,
      DirectorSignal.retryMiss => _strain + c.retryMiss,
      DirectorSignal.clean => _strain * c.cleanFactor,
    }.clamp(0.0, 1.0);
    if (s == DirectorSignal.miss) _easyWaves = 0;
  }
}
