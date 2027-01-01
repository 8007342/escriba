import '../content/model.dart' show Example, Item;
import '../learning/learning.dart' as learning;
import 'adapters.dart';
import 'services.dart';

/// "Across languages": a word of another script in [scripts] that means the
/// same as [source], or null.
learning.Card? pickRelated(
  AppServices s,
  List<String> scripts,
  learning.Card current,
  WordEntry? source,
  Set<String> seen,
) {
  if (source == null) return null;
  final start = scripts.indexOf(current.script) + 1;
  learning.Card? fallback;
  for (final script in [...scripts.skip(start), ...scripts.take(start)]) {
    if (script == current.script) continue;
    for (final word in s.wordsFor(script).where((w) => _related(source, w))) {
      final item = word.item;
      if (item.id == current.itemId || seen.contains(item.id)) continue;
      final state = s.knownStates[item.stateKey]?.state ?? learning.MasteryState.newItem;
      final card = learning.Card(
        itemId: item.id,
        script: script,
        isWord: true,
        purpose: learning.CardPurpose.word,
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

/// The example word on the card of [item] when it was written [times] times
/// before: each meeting shows the next one.
Example? exampleAt(Item item, String iso, int times) {
  final own = item.examplesFor(iso);
  final l = own.isEmpty ? item.examples : own;
  return l.isEmpty ? null : l[times % l.length];
}
