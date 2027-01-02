/// The stroke-order demo of a card or a scribble.
library;

import 'dart:ui' show Offset, TextDirection;

import '../content/model.dart' as content;
import '../grading/grading_core.dart';
import '../learning/learning.dart' as learning;
import 'adapters.dart';
import 'demo_fit.dart';
import 'script_info.dart';
import 'services.dart';
import 'view_models.dart';
import 'word_strokes.dart';

/// Loads the demo of [c] and hands it to [show]: at once as the data has it,
/// then again fitted to the model font. [show] is not called when there is no
/// data, nor once [isCurrent] says the card is gone.
///
/// What is shown is the letter of [item], or [word], or any other [text].
///
/// `judged` is the data the grader and the automatic check may use: null for
/// what is only shown.
Future<void> loadDemo(
  AppServices s,
  learning.Card c, {
  content.Item? item,
  WordEntry? word,
  String? text,
  required bool Function() isCurrent,
  required void Function(StrokeDemoView demo, {RefGlyph? judged}) show,
}) async {
  final info = ScriptInfo.of(c.script);
  // The stroke data draws the first hand.
  if (info.refSets.isEmpty || c.hand != null) return;
  if (item == null) {
    final t = word?.text ?? text;
    if (t != null) await _loadWordDemo(s, t, info, isCurrent, show);
    return;
  }
  final glyph = item.glyph;
  final ref = await s.refs(glyph, info.refSets);
  if (ref == null || !isCurrent()) return;
  final strokes = _medians(ref);
  final beta = ref.thinEvidence || info.betaStrokes.contains(glyph);
  final judged = info.demoOnly ? null : ref;
  show(StrokeDemoView(glyph: glyph, strokes: strokes, cellSpace: ref.isCellSpace, beta: beta, charStarts: const [0]), judged: judged);
  // Onto the letter as the model font draws it. (The sets that are only
  // shown were drawn on that font.)
  if (info.demoOnly || ref.isCellSpace) return;
  final ink = await s.modelInk(glyph, s.modelStyle(c.script, hand: c.hand).fontFamily);
  if (ink == null || !isCurrent()) return;
  show(StrokeDemoView(glyph: glyph, strokes: fitStrokes(strokes, ink), beta: beta, charStarts: const [0]), judged: judged);
}

List<List<Offset>> _medians(RefGlyph ref) => [
  for (final st in ref.strokes) [for (final p in st.median) Offset(p.x, p.y)],
];

/// A word: from a file of its own where letters join (Arabic, Devanagari; of
/// several words each has one), from its letters where they stand apart. One
/// letter without strokes and
/// the word has no demo: half a word misleads. The demo is only shown: the
/// word grader looks up by itself what it may judge.
Future<void> _loadWordDemo(
  AppServices s,
  String text,
  ScriptInfo info,
  bool Function() isCurrent,
  void Function(StrokeDemoView demo, {RefGlyph? judged}) show,
) async {
  bool thin(RefGlyph ref, String g) => ref.thinEvidence || g.split('').any(info.betaStrokes.contains);
  if (info.joinedWords) {
    final words = text.split(' ')..removeWhere((w) => w.isEmpty);
    final found = await Future.wait([for (final w in words) s.refs(w, [...info.wordRefSets, ...info.refSets])]);
    if (words.isEmpty || found.contains(null) || !isCurrent()) return;
    final refs = [for (final r in found) r!];
    final beta = [for (final (i, w) in words.indexed) thin(refs[i], w)].contains(true);
    if (words.length == 1) {
      show(StrokeDemoView(glyph: text, strokes: _medians(refs.single), beta: beta, charStarts: refs.single.parts));
      return;
    }
    final (:strokes, :starts) = composeWord(
      text,
      [for (final r in refs) _medians(r)],
      font: info.demoFont ?? s.modelStyle(info.id).fontFamily,
      direction: info.id == 'arab' ? TextDirection.rtl : TextDirection.ltr,
      whole: true,
    );
    show(StrokeDemoView(
      glyph: text,
      strokes: strokes,
      beta: beta,
      charStarts: [
        for (final (i, r) in refs.indexed)
          for (final p in r.parts) starts[i] + p,
      ],
    ));
    return;
  }
  final chars = [
    for (final r in text.runes)
      if (r != 0x20) String.fromCharCode(r),
  ];
  final sets = [...info.wordRefSets, ...info.refSets];
  final refs = await Future.wait([for (final g in chars) s.refs(g, sets)]);
  if (chars.isEmpty || refs.contains(null) || !isCurrent()) return;
  // The strokes of the show-only sets lie on one font.
  final font = info.demoFont ?? s.modelStyle(info.id).fontFamily;
  final letters = <List<List<Offset>>>[];
  for (final (i, g) in chars.indexed) {
    final ref = refs[i]!;
    var own = _medians(ref);
    if (ref.isCellSpace) {
      own = cellToEm(own, font);
    } else if (!info.demoOnly) {
      final ink = await s.modelInk(g, font);
      if (!isCurrent()) return;
      if (ink != null) own = fitStrokes(own, ink);
    }
    letters.add(own);
  }
  final (:strokes, :starts) = composeWord(text, letters, font: font, direction: info.id == 'hebr' ? TextDirection.rtl : TextDirection.ltr);
  show(StrokeDemoView(glyph: text, strokes: strokes, charStarts: starts, beta: [for (final (i, g) in chars.indexed) thin(refs[i]!, g)].contains(true)));
}
