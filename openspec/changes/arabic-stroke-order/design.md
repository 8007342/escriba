# Design: Arabic stroke order

## What the prototype showed

Can pen paths be derived from the model font (Amiri) alone? A prototype thinned every glyph to its centreline, took each connected piece from its rightmost end to its leftmost, along the smoothest route that covers everything once, then added the dots right to left.

![Automatic tracing: red is the start of a stroke, blue its end, green dots are pen-downs](../../../docs/research/arabic-stroke-order/automatic-tracing.png)

- **The geometry is good.** Paths lie on the letters, and 424 of 506 pieces in the 244 practice words were traced.
- **The order is not.** ب ت ث د ر س ش ل ن ي come out right. ا is drawn from the bottom up, ج ح خ ع غ م ف ق و run backwards, ط starts with its stem, and small closed loops (م ف in words) are lost.
- 78 of 244 words had a piece that could not be traced at all.

A shape does not say where the pen started. So a person decides the order once per letter form, and software does the drawing.

## D1. Templates per letter form, fitted to the font

Each form is a short hand-written recipe in the letter's own box: an ordered list of strokes, each a few waypoints with a direction, and flags for dots and marks.

```
jim.isolated   body:  top-left → top-right → sweep down-left → bowl → tail right
               dot:   1, inside the bowl
```

The build tool snaps the waypoints to the glyph's centreline and follows it between them, so the demo sits exactly on the grey model (as `tool/refs/hangul.lua` does for Hangul). 32 letters have about 110 forms, and the shape families cut the work: ب ت ث, ج ح خ, س ش, ص ض, ط ظ, ع غ and ف ق share bodies and differ only in dots. That leaves about 18 bodies.

**Rejected:** tracing alone (wrong order, above); recording a writer's strokes only (needs several consenting writers and does not sit on the model); training a model (no redistributable stroke data, and it would hide mistakes).

## D2. Words are composed at build time

A shaper (HarfBuzz, through the Rust `rustybuzz` crate) gives every glyph of a word with its position, ligatures included. The tool places each form's template on its glyph and joins body strokes across connections, giving one stroke per connected piece. Amiri's stacked ligatures (لم, بي, محمد) need templates of their own; the tool lists the ones the word list uses.

A word that cannot be composed cleanly (a waypoint farther than 0.06 em from the centreline, or model ink left uncovered) ships without a demo and is listed in the build report. It keeps shape grading.

## D3. The order taught

1. Connected pieces from right to left.
2. Within a piece, one continuous stroke through all its letters.
3. Late strokes: the stem of ط ظ and the bar of ك.
4. Dots, then hamza and other marks, right to left.

Schools differ on whether dots follow each piece or the whole word. Both are accepted; the demo shows them after the whole word.

## D4. Order never fails an attempt

Legibility stays with shape and dots. For Arabic:

- Extra pen lifts inside a piece are fine: learners lift between letters (`mayMerge` on every join).
- Dots count as late strokes at any point after their own letter's body.
- Only three faults are noted, each on a legible attempt and at most one at a time: a piece written left to right, a stroke run backwards, a dot before its body.
- `orderCorrect` stays null for mastery until the release gate below is met, so a wrong reference cannot slow anyone down.

## D5. Completion

With references, automatic checking could use stroke matching as for Han. It stays on the present shape-and-dots estimate until lifts and joins are proven: matching expects one stroke per piece, and learners rarely write that way at first.

## Risks

| Risk | Answer |
|---|---|
| A wrong order is taught | Nothing ships before a person who writes Arabic approves its sheet; approval is recorded per form in the data |
| Hints nag fluent writers | One note at most, only at trace and copy levels |
| The font changes with ":latest" | Amiri is bundled in the repository; the build report fails when templates no longer fit |

## Open questions

1. Who approves the forms: you, or a teacher or friend who writes Arabic?
2. Dots after the whole word (proposed for the demo), or after each connected piece?
