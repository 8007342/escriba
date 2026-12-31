/// The stroke-order demo of a card (owned by `nf-strokes`).
library;

import 'dart:ui' show Offset;

import '../content/model.dart' as content;
import '../grading/grading_core.dart';
import '../learning/learning.dart' as learning;
import 'adapters.dart';
import 'demo_fit.dart';
import 'script_info.dart';
import 'services.dart';
import 'view_models.dart';

/// Loads the demo of [c] and hands it to [show]: at once as the data has it,
/// then again fitted to the model font. [show] is not called when there is no
/// data, nor once [isCurrent] says the card is gone.
///
/// `judged` is the data the grader and the automatic check may use: null for
/// what is only shown.
Future<void> loadDemo(
  AppServices s,
  learning.Card c, {
  content.Item? item,
  WordEntry? word,
  required bool Function() isCurrent,
  required void Function(StrokeDemoView demo, {RefGlyph? judged}) show,
}) async {
  final info = ScriptInfo.of(c.script);
  final text = item?.glyph ?? (info.demoOnly ? word?.text : null);
  if (text == null) return;
  // The stroke data draws the first hand.
  if (info.refSets.isEmpty || c.hand != null) return;
  final ref = await s.refs(text, info.refSets);
  if (ref == null || !isCurrent()) return;
  final strokes = [
    for (final st in ref.strokes) [for (final p in st.median) Offset(p.x, p.y)],
  ];
  final beta = ref.thinEvidence || info.betaStrokes.contains(text);
  final judged = info.demoOnly ? null : ref;
  show(StrokeDemoView(glyph: text, strokes: strokes, cellSpace: ref.isCellSpace, beta: beta), judged: judged);
  // Onto the letter as the model font draws it. (The sets that are only
  // shown were drawn on that font.)
  if (info.demoOnly || ref.isCellSpace) return;
  final ink = await s.modelInk(text, s.modelStyle(c.script, hand: c.hand).fontFamily);
  if (ink == null || !isCurrent()) return;
  show(StrokeDemoView(glyph: text, strokes: fitStrokes(strokes, ink), beta: beta), judged: judged);
}
