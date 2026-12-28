# Design: Print stroke order

## D1. Same method as Arabic

The order and direction come from the research, the geometry from the model font. `print-refs` shares its drawing, thinning and centreline walk with `arabic-refs` (`tool/refs/arabic/src/lib.rs`); the Arabic output did not change by a byte.

Waypoints are placed by hand on the font in `tool/refs/print/templates.json`. A stroke is made in one of three ways:

- **walked** along the centreline: bowls, arches and retraces;
- **ruled** between its corners: uprights, headlines, diagonals. A thinned centreline dents where lines meet, and a headline must be level;
- **drawn** through its points: the knots of ग न म भ द, which the font fills in.

A letter is written only if its strokes stay on the ink and no ink is left out. This checks the position, not the order: the sheets were read letter by letter against the written rules.

![Latin](../../../docs/research/print-stroke-order/latn-1.png)
![Russian](../../../docs/research/print-stroke-order/cyrl-1.png)
![Devanagari](../../../docs/research/print-stroke-order/deva-1.png)

## D2. Ready letters that are held

| Letter | Why |
|---|---|
| a | The sources describe the one-storey a; Noto Sans draws two storeys |
| ज | One source says the first stroke moves to the left; the drawings give only the order of the parts, so the hook's direction is open |
| झ | The sources leave a gap in the headline; the font closes it |
| ए ऐ | "Short neck, slanted body" does not say which of the font's two strokes comes first |
| औ | No source says which of the two upper strokes comes first |

## D3. Stages and strokes

The Devanagari drawings show stages; one source counts pen-downs and finds fewer (म 3, द 2). Where stages run on without a lift they are one stroke in the demo: the neck and body of द, the curl and bow of ध. The order of the parts is unchanged. The headline comes last, except in ओ, where both sources add the upper stroke after it. In ऊ the two sources differ on whether the curl or the headline comes last; the demo follows the general rule, headline last.

## D4. Show only

`demoOnly` keeps the references from the grader, the estimator and the next-stroke hint. Lifts differ by 30 to 85 points between groups of writers, so a stroke count can never be a fault.

## D5. One font

The strokes fit one font. `ScriptInfo.demoFont` names it, and the demo is offered only when the card's model uses that font. English, French and Spanish are therefore learned in print unless the learner thumbs up another model; the letters shown as already known stay in the school hand (Kalam), which has no demos.

## Risks

| Risk | Answer |
|---|---|
| A wrong order is taught | Two agreeing sources per letter, recorded in the file; never graded |
| Russian evidence is mostly Latin evidence | `borrowedFrom` in each file, so these can be found and replaced |
| The direction inside a Devanagari part is often read from general rules (top to bottom, left to right) | Held where the sources conflict; a Hindi writer should review the sheets |
