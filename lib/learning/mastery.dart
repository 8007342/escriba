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
    this.attempts = 0,
    this.legibleAttempts = 0,
  });

  static const initial = MasteryProgress();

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
  final int attempts;
  final int legibleAttempts;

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
    int? attempts,
    int? legibleAttempts,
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
        attempts: attempts ?? this.attempts,
        legibleAttempts: legibleAttempts ?? this.legibleAttempts,
      );

  /// Level of the next card in session [sessionId]: an item still learning
  /// from an earlier session restarts its ladder at trace (acquisition
  /// happens within one session), matching what [stepMastery] will do.
  Assistance levelForSession(String sessionId) =>
      state == MasteryState.learning &&
              ladderSession != sessionId &&
              level != Assistance.demo
          ? Assistance.trace
          : level;

  /// Resets the rung counters and moves to [level].
  MasteryProgress _rung(Assistance level) => copyWith(
      level: level, traces: 0, copies: 0, coverWriteCompares: 0);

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
        'attempts': attempts,
        'legibleAttempts': legibleAttempts,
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
      attempts: n('attempts'),
      legibleAttempts: n('legibleAttempts'),
    );
  }
}

/// Replays an item's attempt history through the state machine.
MasteryProgress replayMastery(Iterable<AttemptRecord> history,
    {PacingConfig config = const PacingConfig(),
    MasteryProgress from = MasteryProgress.initial}) {
  var p = from;
  for (final r in history) {
    p = stepMastery(p, r, config: config);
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
///   3 illegible recalls within 7 days → copy (takes precedence).
MasteryProgress stepMastery(MasteryProgress p, AttemptRecord r,
    {PacingConfig config = const PacingConfig()}) {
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
    p = p
        ._rung(p.level == Assistance.demo ? Assistance.demo : Assistance.trace)
        .copyWith(
            ladderSession: r.sessionId,
            recalls: 0,
            interleavedRecalls: 0,
            consecutiveRecallFails: 0);
  }

  final atLevel = r.level == p.level;
  switch (r.level) {
    case Assistance.demo:
      if (atLevel) p = p._rung(Assistance.trace);
    case Assistance.trace:
      if (atLevel && r.legible) {
        final t = p.traces + 1;
        p = t >= config.tracesToAdvance
            ? p._rung(Assistance.copy)
            : p.copyWith(traces: t);
      }
    case Assistance.copy:
      if (atLevel && r.legible) {
        final c = p.copies + 1;
        p = c >= config.copiesToAdvance
            ? p._rung(Assistance.coverWriteCompare)
            : p.copyWith(copies: c);
      }
    case Assistance.coverWriteCompare:
      if (atLevel && r.legible) {
        final c = p.coverWriteCompares + 1;
        p = c >= config.coverWriteComparesToAdvance
            ? p._rung(Assistance.recall)
            : p.copyWith(coverWriteCompares: c);
      }
    case Assistance.recall:
      p = _stepRecall(p, r, atLevel, config);
    case Assistance.free:
      break;
  }
  return p;
}

MasteryProgress _stepRecall(
    MasteryProgress p, AttemptRecord r, bool atLevel, PacingConfig config) {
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
  );

  // Acquisition.
  if (p.state == MasteryState.learning) {
    if (!atLevel) return p;
    final recalls = p.recalls + 1;
    final interleaved = p.interleavedRecalls +
        ((r.gap ?? 0) >= config.interleaveMinGap ? 1 : 0);
    p = p.copyWith(recalls: recalls, interleavedRecalls: interleaved);
    if (recalls >= config.recallsToAcquire &&
        interleaved >= config.interleavedRecallsToAcquire) {
      p = p.copyWith(state: MasteryState.acquired, acquiredAt: r.at);
    } else {
      return p;
    }
  }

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

  // Fluency (needs the FSRS interval after this attempt).
  if (p.state == MasteryState.mastered || p.state == MasteryState.fluent) {
    final interval = r.intervalDays;
    if (interval != null) {
      final fluentNow = p.lastRecallRatios.length >= config.fluentRecallWindow &&
          median(p.lastRecallRatios) <= config.fluentTimeRatio &&
          interval >= config.fluentMinIntervalDays;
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
