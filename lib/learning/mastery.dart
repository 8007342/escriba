import 'assistance.dart';
import 'models.dart';
import 'pacing_config.dart';

/// Per-learner mastery state of an item (mastery-pacing spec).
enum MasteryState {
  newItem('new'),
  learning('learning'),
  acquired('acquired'),
  mastered('mastered'),
  fluent('fluent');

  const MasteryState(this.jsonName);
  final String jsonName;

  bool get isAcquiredOrBetter => index >= MasteryState.acquired.index;

  static MasteryState fromJson(String v) =>
      MasteryState.values.firstWhere((s) => s.jsonName == v,
          orElse: () => throw ArgumentError('Unknown mastery state: $v'));
}

/// One calendar day's qualifying recall toward mastery.
class MasteryDay {
  const MasteryDay(this.day, this.timeRatio);

  /// Calendar day (UTC midnight of the attempt's local y/m/d).
  final DateTime day;
  final double timeRatio;

  Map<String, dynamic> toJson() =>
      {'day': _dayString(day), 'ratio': timeRatio};
  factory MasteryDay.fromJson(Map<String, dynamic> j) => MasteryDay(
      DateTime.parse('${j['day']}T00:00:00Z'), (j['ratio'] as num).toDouble());
}

/// The fold accumulator of the mastery state machine. Everything the rules
/// need is in here, so `replay(history)` and incremental [step]s agree and
/// old attempts can be discarded without changing the result.
class MasteryProgress {
  const MasteryProgress({
    this.state = MasteryState.newItem,
    this.level = Assistance.demo,
    this.ladderSession,
    this.traces = 0,
    this.copies = 0,
    this.coverWriteCompares = 0,
    this.recalls = 0,
    this.interleavedRecalls = 0,
    this.consecutiveRecallFails = 0,
    this.recentFailures = const [],
    this.acquiredAt,
    this.masteredAt,
    this.masteryRun = const [],
    this.lastRecallRatios = const [],
    this.lastRecallSmoothness = const [],
    this.attempts = 0,
    this.legibleAttempts = 0,
    this.rungFails = 0,
    this.fastTrack = false,
    this.fallback = Assistance.demo,
    this.placed = false,
  });

  static const initial = MasteryProgress();

  /// A new item introduced probe-first (mastery-pacing "Accelerated
  /// acquisition"): it starts at recall and is acquired after
  /// [PacingConfig.fastTrackRecalls] legible recalls; the first failure
  /// sends it to [fallback] (demo for letters, copy for words) and the
  /// normal ladder.
  static MasteryProgress probeFirst({Assistance fallback = Assistance.demo}) =>
      MasteryProgress(level: Assistance.recall, fastTrack: true, fallback: fallback);

  /// A new word: written from its sound and meaning first (its letters are
  /// acquired); a failure falls back to copying it.
  static const wordStart = MasteryProgress(
      level: Assistance.recall, fastTrack: true, fallback: Assistance.copy);

  final MasteryState state;

  /// Assistance level of the item's next card.
  final Assistance level;

  /// Session in which the current (pre-acquisition) ladder run happens.
  final String? ladderSession;

  /// Legible attempts at the current rung (reset on each rung change).
  final int traces;
  final int copies;
  final int coverWriteCompares;

  /// Legible recalls in [ladderSession] before acquisition.
  final int recalls;
  final int interleavedRecalls;
  final int consecutiveRecallFails;

  /// Times of illegible recalls in the last drop-to-copy window.
  final List<DateTime> recentFailures;
  final DateTime? acquiredAt;
  final DateTime? masteredAt;

  /// Qualifying recall days since acquisition (most recent last, ≤ N kept).
  final List<MasteryDay> masteryRun;

  /// Time ratios of the most recent legible recalls (most recent last).
  final List<double> lastRecallRatios;

  /// Kinematic smoothness scores (`0..1`) of recent legible recalls.
  final List<double> lastRecallSmoothness;
  final int attempts;
  final int legibleAttempts;

  /// Illegible attempts at the current rung (reset on each rung change):
  /// a rung skip needs a first-try pass.
  final int rungFails;

  /// Probe-first introduction in progress (see [probeFirst]).
  final bool fastTrack;

  /// Where a failed fast-track recall goes.
  final Assistance fallback;

  /// Acquired by placement and not yet verified by a review: a lapse on
  /// that first review drops it to cover-write-compare at once.
  final bool placed;

  MasteryProgress copyWith({
    MasteryState? state,
    Assistance? level,
    String? ladderSession,
    int? traces,
    int? copies,
    int? coverWriteCompares,
    int? recalls,
    int? interleavedRecalls,
    int? consecutiveRecallFails,
    List<DateTime>? recentFailures,
    DateTime? acquiredAt,
    DateTime? masteredAt,
    List<MasteryDay>? masteryRun,
    List<double>? lastRecallRatios,
    List<double>? lastRecallSmoothness,
    int? attempts,
    int? legibleAttempts,
    int? rungFails,
    bool? fastTrack,
    Assistance? fallback,
    bool? placed,
  }) =>
      MasteryProgress(
        state: state ?? this.state,
        level: level ?? this.level,
        ladderSession: ladderSession ?? this.ladderSession,
        traces: traces ?? this.traces,
        copies: copies ?? this.copies,
        coverWriteCompares: coverWriteCompares ?? this.coverWriteCompares,
        recalls: recalls ?? this.recalls,
        interleavedRecalls: interleavedRecalls ?? this.interleavedRecalls,
        consecutiveRecallFails:
            consecutiveRecallFails ?? this.consecutiveRecallFails,
        recentFailures: recentFailures ?? this.recentFailures,
        acquiredAt: acquiredAt ?? this.acquiredAt,
        masteredAt: masteredAt ?? this.masteredAt,
        masteryRun: masteryRun ?? this.masteryRun,
        lastRecallRatios: lastRecallRatios ?? this.lastRecallRatios,
        lastRecallSmoothness: lastRecallSmoothness ?? this.lastRecallSmoothness,
        attempts: attempts ?? this.attempts,
        legibleAttempts: legibleAttempts ?? this.legibleAttempts,
        rungFails: rungFails ?? this.rungFails,
        fastTrack: fastTrack ?? this.fastTrack,
        fallback: fallback ?? this.fallback,
        placed: placed ?? this.placed,
      );

  /// Level of the next card in session [sessionId]: an item still learning
  /// from an earlier session resumes one rung below the one it reached
  /// (trace at the lowest, or trace when its last attempt at that rung
  /// failed); the demo is not repeated and recall counts restart, matching
  /// what [stepMastery] will do. A fast-track item stays at recall.
  Assistance levelForSession(String sessionId) =>
      state == MasteryState.learning && ladderSession != sessionId
          ? _resumeLevel
          : level;

  Assistance get _resumeLevel {
    if (level == Assistance.demo || fastTrack) return level;
    if (rungFails > 0) return Assistance.trace;
    return switch (level) {
      Assistance.recall => Assistance.coverWriteCompare,
      Assistance.coverWriteCompare => Assistance.copy,
      _ => Assistance.trace,
    };
  }

  /// The next card asks for it from memory, and one miss brings the model
  /// back.
  MasteryProgress straightToRecall() =>
      _rung(Assistance.recall).copyWith(fastTrack: true, fallback: Assistance.trace);

  /// Resets the rung counters and moves to [level].
  MasteryProgress _rung(Assistance level) => copyWith(
      level: level, traces: 0, copies: 0, coverWriteCompares: 0, rungFails: 0);

  Map<String, dynamic> toJson() => {
        'state': state.jsonName,
        'level': level.toJson(),
        if (ladderSession != null) 'ladderSession': ladderSession,
        'traces': traces,
        'copies': copies,
        'cwc': coverWriteCompares,
        'recalls': recalls,
        'interleavedRecalls': interleavedRecalls,
        'consecutiveRecallFails': consecutiveRecallFails,
        'recentFailures':
            recentFailures.map((d) => d.toIso8601String()).toList(),
        if (acquiredAt != null) 'acquiredAt': acquiredAt!.toIso8601String(),
        if (masteredAt != null) 'masteredAt': masteredAt!.toIso8601String(),
        'masteryRun': masteryRun.map((d) => d.toJson()).toList(),
        'lastRecallRatios': lastRecallRatios,
        if (lastRecallSmoothness.isNotEmpty) 'lastRecallSmoothness': lastRecallSmoothness,
        'attempts': attempts,
        'legibleAttempts': legibleAttempts,
        if (rungFails > 0) 'rungFails': rungFails,
        if (fastTrack) 'fastTrack': true,
        if (fastTrack) 'fallback': fallback.toJson(),
        if (placed) 'placed': true,
      };

  factory MasteryProgress.fromJson(Map<String, dynamic> j) {
    DateTime? date(Object? v) => v == null ? null : DateTime.parse(v as String);
    int n(String k) => (j[k] as num?)?.toInt() ?? 0;
    return MasteryProgress(
      state: MasteryState.fromJson(j['state'] as String),
      level: Assistance.fromJson(j['level'] as String),
      ladderSession: j['ladderSession'] as String?,
      traces: n('traces'),
      copies: n('copies'),
      coverWriteCompares: n('cwc'),
      recalls: n('recalls'),
      interleavedRecalls: n('interleavedRecalls'),
      consecutiveRecallFails: n('consecutiveRecallFails'),
      recentFailures: [
        for (final v in (j['recentFailures'] as List? ?? const []))
          DateTime.parse(v as String)
      ],
      acquiredAt: date(j['acquiredAt']),
      masteredAt: date(j['masteredAt']),
      masteryRun: [
        for (final v in (j['masteryRun'] as List? ?? const []))
          MasteryDay.fromJson(Map<String, dynamic>.from(v as Map))
      ],
      lastRecallRatios: [
        for (final v in (j['lastRecallRatios'] as List? ?? const []))
          (v as num).toDouble()
      ],
      lastRecallSmoothness: [
        for (final v in (j['lastRecallSmoothness'] as List? ?? const []))
          (v as num).toDouble()
      ],
      attempts: n('attempts'),
      legibleAttempts: n('legibleAttempts'),
      rungFails: n('rungFails'),
      fastTrack: j['fastTrack'] as bool? ?? false,
      fallback: j['fallback'] == null
          ? Assistance.demo
          : Assistance.fromJson(j['fallback'] as String),
      placed: j['placed'] as bool? ?? false,
    );
  }
}

/// Replays an item's attempt history through the state machine.
MasteryProgress replayMastery(Iterable<AttemptRecord> history,
    {PacingConfig config = const PacingConfig(),
    MasteryProgress from = MasteryProgress.initial,
    int rungSkip = 0,
    bool quick = false}) {
  var p = from;
  for (final r in history) {
    p = stepMastery(p, r, config: config, rungSkip: rungSkip, quick: quick);
  }
  return p;
}

/// Applies one attempt to [p]. Pure.
///
/// Rules (mastery-pacing spec, pedagogy §3.5/§3.7):
/// - **Ladder** (before acquisition, within one session): demo → trace after
///   the demo; trace → copy after 2 legible traces; copy → cover-write-compare
///   after 2 legible copies; → recall after 2 legible cover-write-compares;
///   acquired after 3 legible recalls, at least 2 interleaved (≥ 2 cards on
///   other items since the item's previous attempt). Starting a new session
///   before acquisition restarts the ladder at trace (the demo is not
///   repeated). Attempts at a level other than the current one do not move
///   the ladder; recall-level attempts still count for failures/mastery.
/// - **Mastered**: legible recalls on 3 different calendar days, at or after
///   acquisition, each with shape ≥ 0.85 and correct stroke order (when
///   known), median time ≤ 1.5× expected, the last day ≥ 3 days after the
///   acquisition day. An illegible recall restarts the day run.
/// - **Fluent**: mastered, median of the last 3 legible recall time ratios
///   ≤ 1.2, and the FSRS interval after the attempt ≥ 21 days. A fluent item
///   whose interval falls below 21 days (a lapse) returns to mastered.
/// - **Drop back**: 2 consecutive illegible recalls → cover-write-compare;
///   3 illegible recalls within 7 days → copy (takes precedence). A placed
///   item (acquired by the placement probe) drops to cover-write-compare on
///   its first lapse.
/// - **Accelerated acquisition** (mastery-pacing): with [rungSkip] > 0, a
///   first-try trace or copy with shape ≥ 0.9 within 1.2× expected moves
///   up [rungSkip] rungs at once (adults 2: trace → cover-write-
///   compare, copy → recall; children 1: after one attempt). A fast-track item (introduced
///   probe-first) is acquired after 2 legible recalls, 1 interleaved; its
///   first failure sends it to its fallback rung. A ladder resumed in a
///   later session starts one rung below the one reached.
/// - **Quick** items (words, single strokes): one legible trace, then one
///   copy, then recall; [PacingConfig.quickRecallsToAcquire] legible recalls,
///   1 interleaved, acquire them; an adult's fast-track recalls count across
///   sessions when the gap between them is known.
/// - **Relapse** ([adult]): an acquired item that fell back is copied once,
///   then asked from memory again.
/// - **Stroke order** ([adult]): an order nobody judged counts
///   like a right one for the jump from trace to recall, and a wrong one gets
///   its note but costs no rung.
/// - **Cruising** adults: any item is acquired after
///   [PacingConfig.cruisingRecallsToAcquire] legible recalls,
///   [PacingConfig.cruisingInterleavedRecalls] of them interleaved.
MasteryProgress stepMastery(MasteryProgress p, AttemptRecord r,
    {PacingConfig config = const PacingConfig(), int rungSkip = 0, bool quick = false, bool cruising = false, bool adult = false}) {
  if (r.level == Assistance.free) {
    return p.copyWith(
        attempts: p.attempts + 1,
        legibleAttempts: p.legibleAttempts + (r.legible ? 1 : 0));
  }
  p = p.copyWith(
      attempts: p.attempts + (r.level == Assistance.demo ? 0 : 1),
      legibleAttempts: p.legibleAttempts +
          (r.level != Assistance.demo && r.legible ? 1 : 0));

  // Introduction and session restarts of the pre-acquisition ladder.
  if (p.state == MasteryState.newItem) {
    p = p.copyWith(state: MasteryState.learning, ladderSession: r.sessionId);
  } else if (p.state == MasteryState.learning &&
      p.ladderSession != r.sessionId) {
    // A word may rest until the next day between its two recalls: then the
    // gap is known although the session is new.
    final goesOn = adult && quick && p.fastTrack && r.gap != null;
    p = p._rung(p._resumeLevel).copyWith(
        ladderSession: r.sessionId,
        recalls: goesOn ? p.recalls : 0,
        interleavedRecalls: goesOn ? p.interleavedRecalls : 0,
        consecutiveRecallFails: 0);
  }

  final atLevel = r.level == p.level;
  final skip = rungSkip > 0 &&
      atLevel &&
      r.legible &&
      p.rungFails == 0 &&
      r.shapeScore >= config.rungSkipShape &&
      r.timeRatio <= config.rungSkipTimeRatio;
  Assistance up(Assistance from) {
    const ladder = [
      Assistance.trace,
      Assistance.copy,
      Assistance.coverWriteCompare,
      Assistance.recall,
    ];
    final i = ladder.indexOf(from) + rungSkip;
    return ladder[i.clamp(0, ladder.length - 1)];
  }

  if (atLevel && !r.legible && r.level != Assistance.demo &&
      r.level != Assistance.recall) {
    p = p.copyWith(rungFails: p.rungFails + 1);
  }
  switch (r.level) {
    case Assistance.demo:
      if (atLevel) p = p._rung(Assistance.trace);
    case Assistance.trace:
      // A confident start or verified stroke sequence earns a memory
      // challenge. The trace itself never counts as an unaided recall.
      final promptStart = r.initiationLatencyMs != null &&
          r.initiationLatencyMs! >= 0 && r.initiationLatencyMs! < 800;
      if (atLevel && rungSkip > 0 && p.state == MasteryState.learning &&
          p.traces == 0 && p.rungFails == 0 && r.legible &&
          (r.orderCorrect == true || r.orderCorrect == null && (adult || promptStart && skip))) {
        p = p._rung(Assistance.recall).copyWith(
            fastTrack: true, fallback: Assistance.trace);
      } else if (skip && p.traces == 0 && (adult || r.orderCorrect != false)) {
        p = p._rung(up(Assistance.trace));
      } else if (atLevel && r.legible) {
        final t = p.traces + 1;
        p = t >= (quick ? 1 : config.tracesToAdvance)
            ? p._rung(Assistance.copy)
            : p.copyWith(traces: t);
      }
    case Assistance.copy:
      if (skip && p.copies == 0) {
        p = p._rung(up(Assistance.copy));
      } else if (atLevel && r.legible) {
        final c = p.copies + 1;
        final again = adult && p.state.isAcquiredOrBetter;
        p = c >= (quick || again ? 1 : config.copiesToAdvance)
            ? p._rung(quick || again ? Assistance.recall : Assistance.coverWriteCompare)
            : p.copyWith(copies: c);
      }
    case Assistance.coverWriteCompare:
      if (atLevel && r.legible) {
        final c = p.coverWriteCompares + 1;
        p = c >= (adult && p.state.isAcquiredOrBetter ? 1 : config.coverWriteComparesToAdvance)
            ? p._rung(Assistance.recall)
            : p.copyWith(coverWriteCompares: c);
      }
    case Assistance.recall:
      p = _stepRecall(p, r, atLevel, config, quick, cruising);
    case Assistance.free:
      break;
  }
  return p;
}

MasteryProgress _stepRecall(
    MasteryProgress p, AttemptRecord r, bool atLevel, PacingConfig config, bool quick, bool cruising) {
  if (p.fastTrack && p.state == MasteryState.learning && atLevel) {
    if (!r.legible) {
      // "I don't know" or illegible: back to the ordinary ladder.
      return p._rung(p.fallback).copyWith(
          fastTrack: false, recalls: 0, interleavedRecalls: 0);
    }
    final recalls = p.recalls + 1;
    final interleaved = p.interleavedRecalls +
        ((r.gap ?? 0) >= config.interleaveMinGap ? 1 : 0);
    p = p.copyWith(
        recalls: recalls,
        interleavedRecalls: interleaved,
        lastRecallRatios: _keepLast(
            [...p.lastRecallRatios, r.timeRatio], config.fluentRecallWindow));
    if (recalls < config.fastTrackRecalls ||
        interleaved < config.fastTrackInterleaved) {
      return p;
    }
    p = p.copyWith(
        state: MasteryState.acquired, acquiredAt: r.at, fastTrack: false);
    return _afterLegibleRecall(p, r, config);
  }
  if (p.placed && p.state.isAcquiredOrBetter) {
    p = p.copyWith(placed: false);
    if (!r.legible) {
      return p._rung(Assistance.coverWriteCompare).copyWith(
          masteryRun: const [],
          recentFailures: [...p.recentFailures, r.at],
          consecutiveRecallFails: 0);
    }
  }
  if (!r.legible) {
    final cutoff = r.at.subtract(config.dropToCopyWindow);
    final failures = [
      ...p.recentFailures.where((d) => d.isAfter(cutoff)),
      r.at,
    ];
    final consecutive = p.consecutiveRecallFails + 1;
    p = p.copyWith(
        consecutiveRecallFails: consecutive,
        recentFailures: failures,
        masteryRun: const []);
    if (p.state == MasteryState.fluent) {
      p = p.copyWith(state: MasteryState.mastered);
    }
    if (failures.length >= config.dropToCopyFails) {
      // Clear the window so the drop is not re-triggered by the same failures.
      p = p
          ._rung(Assistance.copy)
          .copyWith(recentFailures: const [], consecutiveRecallFails: 0);
    } else if (consecutive >= config.dropBackConsecutiveFails) {
      p = p
          ._rung(Assistance.coverWriteCompare)
          .copyWith(consecutiveRecallFails: 0);
    }
    return p;
  }

  p = p.copyWith(
    consecutiveRecallFails: 0,
    lastRecallRatios: _keepLast(
        [...p.lastRecallRatios, r.timeRatio], config.fluentRecallWindow),
    lastRecallSmoothness: r.smoothness == null
        ? p.lastRecallSmoothness
        : _keepLast([...p.lastRecallSmoothness, r.smoothness!], config.fluentRecallWindow),
  );

  // Acquisition.
  if (p.state == MasteryState.learning) {
    if (!atLevel) return p;
    final recalls = p.recalls + 1;
    final interleaved = p.interleavedRecalls +
        ((r.gap ?? 0) >= config.interleaveMinGap ? 1 : 0);
    p = p.copyWith(recalls: recalls, interleavedRecalls: interleaved);
    final (need, apart) = cruising
        ? (config.cruisingRecallsToAcquire, config.cruisingInterleavedRecalls)
        : quick
        ? (config.quickRecallsToAcquire, 1)
        : (config.recallsToAcquire, config.interleavedRecallsToAcquire);
    if (recalls >= need && interleaved >= apart) {
      p = p.copyWith(state: MasteryState.acquired, acquiredAt: r.at);
    } else {
      return p;
    }
  }
  return _afterLegibleRecall(p, r, config);
}

/// Mastery and fluency bookkeeping after a legible recall of an acquired
/// (or just-acquired) item.
MasteryProgress _afterLegibleRecall(
    MasteryProgress p, AttemptRecord r, PacingConfig config) {
  // Mastery day run (the acquiring recall itself may count).
  final qualifies = r.shapeScore >= config.masteryShapeScore &&
      r.orderCorrect != false;
  if (qualifies && p.acquiredAt != null) {
    final day = calendarDay(r.at);
    final run = [...p.masteryRun];
    if (run.isNotEmpty && run.last.day == day) {
      run[run.length - 1] = MasteryDay(day, r.timeRatio);
    } else {
      run.add(MasteryDay(day, r.timeRatio));
    }
    p = p.copyWith(masteryRun: _keepLast(run, config.masteryDays));
  }

  if (p.state == MasteryState.acquired &&
      p.masteryRun.length >= config.masteryDays) {
    final last = p.masteryRun.last.day;
    final sinceAcq = last.difference(calendarDay(p.acquiredAt!)).inDays;
    final med = median(p.masteryRun.map((d) => d.timeRatio));
    if (sinceAcq >= config.masteryMinDaysAfterAcquisition &&
        med <= config.masteryTimeRatio) {
      p = p.copyWith(state: MasteryState.mastered, masteredAt: r.at);
    }
  }

  // Fluency (needs the FSRS interval after this attempt, plus kinematic
  // smoothness stability when telemetry is present).
  if (p.state == MasteryState.mastered || p.state == MasteryState.fluent) {
    final interval = r.intervalDays;
    if (interval != null) {
      final smoothOk = p.lastRecallSmoothness.isEmpty || median(p.lastRecallSmoothness) >= 0.65;
      final fluentNow = p.lastRecallRatios.length >= config.fluentRecallWindow &&
          median(p.lastRecallRatios) <= config.fluentTimeRatio &&
          interval >= config.fluentMinIntervalDays &&
          smoothOk;
      p = p.copyWith(
          state: fluentNow ? MasteryState.fluent : MasteryState.mastered);
    }
  }
  return p;
}

List<T> _keepLast<T>(List<T> l, int n) =>
    l.length <= n ? l : l.sublist(l.length - n);

/// Calendar day of [t] in its own time zone, as a UTC-midnight DateTime.
DateTime calendarDay(DateTime t) => DateTime.utc(t.year, t.month, t.day);

String _dayString(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}'
    '-${d.day.toString().padLeft(2, '0')}';

double median(Iterable<double> values) {
  final l = values.toList()..sort();
  if (l.isEmpty) return double.nan;
  final m = l.length ~/ 2;
  return l.length.isOdd ? l[m] : (l[m - 1] + l[m]) / 2;
}
