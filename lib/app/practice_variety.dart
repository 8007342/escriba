import '../learning/learning.dart' as learning;
import 'adapters.dart';
import 'services.dart';
import 'view_models.dart';

/// One requested card. Keep script pins and the learner's existing progress.
learning.Card? pickMix(
  AppServices s,
  PracticeMix mix,
  List<String> scripts,
  learning.Card current,
  WordEntry? source,
  Set<String> seen,
) {
  final start = scripts.indexOf(current.script) + 1;
  learning.Card? fallback;
  for (final script in [...scripts.skip(start), ...scripts.take(start)]) {
    if (mix == PracticeMix.translate && (source == null || script == current.script)) continue;
    final word = mix != PracticeMix.character;
    final candidates = word
        ? s.wordsFor(script).where((w) => mix != PracticeMix.translate || _related(source!, w)).map((w) => w.item)
        : s.itemsFor(script);
    for (final item in candidates) {
      if (item.id == current.itemId || seen.contains(item.id)) continue;
      final state = s.states[item.stateKey]?.state ?? learning.MasteryState.newItem;
      if (state.isAcquiredOrBetter && mix != PracticeMix.translate) continue;
      final card = learning.Card(
        itemId: item.id,
        script: script,
        isWord: word,
        purpose: word ? learning.CardPurpose.word : learning.CardPurpose.ladder,
        assistance: learning.Assistance.trace,
        isNew: state == learning.MasteryState.newItem,
        isReview: false,
      );
      if (card.isNew) return card;
      fallback ??= card;
    }
  }
  return fallback;
}

bool _related(WordEntry a, WordEntry b) {
  if (a.cognateGroup != null && a.cognateGroup == b.cognateGroup) return true;
  for (final entry in a.meanings.entries) {
    final gloss = entry.value.trim().toLowerCase();
    if (gloss.isNotEmpty && gloss == b.meanings[entry.key]?.trim().toLowerCase()) return true;
  }
  return false;
}
