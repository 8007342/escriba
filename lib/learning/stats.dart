import 'assistance.dart';
import 'item_state.dart';
import 'models.dart';

/// Legible share of the most recent [window] review and probe recalls
/// across [states] (records flagged [AttemptRecord.gate]; acquisition-
/// ladder recalls are left out); null while fewer than [minRecalls] are
/// in.
double? recentRecallAccuracy(Iterable<ItemState> states,
    {int window = 20, int minRecalls = 1}) {
  final recalls = [
    for (final s in states)
      for (final r in s.recent)
        if (r.level == Assistance.recall && r.gate) r
  ]..sort((a, b) => a.at.compareTo(b.at));
  if (recalls.isEmpty || recalls.length < minRecalls) return null;
  final last = recalls.length <= window
      ? recalls
      : recalls.sublist(recalls.length - window);
  return last.where((r) => r.legible).length / last.length;
}

/// Recent target-script writing speed in letters per minute, from the last
/// [window] legible recalls of single-glyph items in [scriptItems] (each
/// recall counts as one letter). Null when there are none yet.
double? recentLettersPerMinute(
    Iterable<LearningItem> scriptItems, Map<String, ItemState> states,
    {int window = 20}) {
  final keys = {for (final i in scriptItems) i.stateKey};
  final recalls = [
    for (final k in keys)
      for (final r in states[k]?.recent ?? const <AttemptRecord>[])
        if (r.level == Assistance.recall && r.legible) r
  ]..sort((a, b) => a.at.compareTo(b.at));
  if (recalls.isEmpty) return null;
  final last = recalls.length <= window
      ? recalls
      : recalls.sublist(recalls.length - window);
  final seconds =
      last.fold<double>(0, (a, r) => a + r.duration.inMicroseconds / 1e6);
  if (seconds <= 0) return null;
  return 60 * last.length / seconds;
}
