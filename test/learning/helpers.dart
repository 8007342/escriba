import 'package:escriba/learning/learning.dart';

const config = PacingConfig();

/// For tests of what comes after the first question: the script opens with
/// the first letter's trace, as for someone who has said "I don't know".
const guided = PacingConfig(asksNewScripts: false, silentProbeAfter: 1000);

ReviewScheduler testScheduler() => ReviewScheduler(enableFuzzing: false);

AttemptRecord rec(
  Assistance level,
  DateTime at, {
  bool legible = true,
  double shape = 0.95,
  bool? order,
  double ratio = 1.0,
  String session = 's1',
  int? gap = 3,
  double? intervalDays,
}) {
  const expected = Duration(seconds: 2);
  return AttemptRecord(
    level: level,
    legible: legible,
    shapeScore: shape,
    orderCorrect: order,
    duration: Duration(microseconds: (expected.inMicroseconds * ratio).round()),
    at: at,
    sessionId: session,
    gap: gap,
    expected: expected,
    intervalDays: intervalDays,
  );
}

/// The full acquisition ladder in one session, recalls interleaved.
List<AttemptRecord> ladder(DateTime start, {String session = 's1'}) {
  var t = start;
  AttemptRecord next(Assistance l) {
    t = t.add(const Duration(minutes: 1));
    return rec(l, t, session: session);
  }

  return [
    next(Assistance.demo),
    next(Assistance.trace),
    next(Assistance.trace),
    next(Assistance.copy),
    next(Assistance.copy),
    next(Assistance.coverWriteCompare),
    next(Assistance.coverWriteCompare),
    next(Assistance.recall),
    next(Assistance.recall),
    next(Assistance.recall),
  ];
}

ItemState applyAll(ItemState s, Iterable<AttemptRecord> rs,
    {ReviewScheduler? scheduler}) {
  final sch = scheduler ?? testScheduler();
  for (final r in rs) {
    s = s.record(r, scheduler: sch);
  }
  return s;
}

/// An item state acquired at [at] (card due a few days later).
ItemState acquiredState(String key, DateTime at) =>
    applyAll(ItemState(key: key), ladder(at, session: 'old-$key'));

LearningItem item(String id, String script,
        {int order = 0,
        int strokes = 2,
        String? group,
        String? sharedId,
        String? variantOf}) =>
    LearningItem(
        id: id,
        script: script,
        strokeCount: strokes,
        order: order,
        teachingGroup: group,
        sharedId: sharedId,
        variantOf: variantOf);

const baseline = Baseline(lettersPerMinute: 60, secondsPerStroke: 0.5);

/// A mutable test clock.
class Clock {
  Clock(this.t);
  DateTime t;
  DateTime now() => t;
  void advance(Duration d) => t = t.add(d);
}

/// Runs up to [n] cards through [planner], answering each with
/// [legible] (default: always legible) at expected speed.
List<Card> simulate(SessionPlanner planner, Clock clock, int n,
    {bool Function(Card card, int index)? legible}) {
  final out = <Card>[];
  for (var i = 0; i < n; i++) {
    final c = planner.next();
    if (c == null) break;
    out.add(c);
    clock.advance(const Duration(seconds: 20));
    planner.recordOutcome(AttemptOutcome(
      itemId: c.itemId,
      script: c.script,
      level: c.assistance,
      legible: legible?.call(c, i) ?? true,
      shapeScore: 0.9,
      duration: const Duration(milliseconds: 1500),
      at: clock.t,
    ));
  }
  return out;
}

int maxConsecutiveSameScript(List<Card> cards) {
  var best = 0, run = 0;
  String? prev;
  for (final c in cards) {
    run = c.script == prev ? run + 1 : 1;
    prev = c.script;
    if (run > best) best = run;
  }
  return best;
}

/// [st] with its review due at [due].
ItemState dueIn(ItemState st, DateTime due) {
  final j = Map<String, dynamic>.from(st.toJson());
  j['card'] = {...j['card'] as Map, 'due': due.toUtc().toIso8601String()};
  return ItemState.fromJson(j);
}
