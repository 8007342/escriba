/// The letters an attempt at a single letter is weighed against.
library;

import '../content/catalog.dart';
import '../content/model.dart';
import '../grading/hands.dart';

/// How many letters [competitorsOf] gives.
const maxCompetitors = 24;

/// The script's letters a learner may write instead of [item]: up to
/// [maxCompetitors] single glyphs of the same kind family nearest to it in
/// teaching order (the ones met before it first).
List<String> competitorsOf(Catalog catalog, String script, Item item) {
  final items = catalog.itemsForScript(script), place = items.indexOf(item);
  final all = [
    for (final (i, it) in items.indexed)
      if (it.glyph.runes.length == 1 && it.glyph != item.glyph && it.kind == item.kind) (i, it.glyph),
  ];
  int far((int, String) a) => (a.$1 - place).abs();
  all.sort((a, b) => far(a) != far(b) ? far(a) - far(b) : a.$1 - b.$1);
  return [for (final (_, g) in all.take(maxCompetitors)) g];
}

/// The letters easily taken for [item], in [hand] when it is asked in one.
List<String> confusablesOf(Catalog catalog, Item item, String? hand) => hand != null
    ? handGrading[hand]!.lookalikesOf(item.glyph)
    : [
        for (final x in catalog.confusablesOf(item)) x.glyph,
        ?catalog.falseFriendOf(item)?.glyph,
      ];
