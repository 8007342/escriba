# Proposal: The box breathes

## Why

Today a card either shows its model or hides it, and one switch (`_modelRevealed`) turns any help into "this was a trace". The owner wants every card to start blank and then offer help in steps, at a pace that fits the word and the learner, with more credit the less help was shown; the red stroke ink wiped away around the pen; and at grading nothing but the learner's ink and the correction (brief: `plan/notebook-flow.md`, "Hint timing"). Numbers: `docs/research/flow-and-rewards/README.md`, section 2.

## What changes

- A six-step sequence in the writing box: blank, a glimpse of the grey model, blank, the model fading in along the writing direction, the full model, stroke order.
- Waits from one formula: the learner's own start time, the item's state, its strokes and characters, and how often its characters came unaided. The stroke-order step backs off exponentially while an item keeps needing its model.
- The hint eye of the rail shows the step and a tap jumps to the next.
- Credit in five levels by the most help shown before the pen needed it.
- The red strokes are wiped around the pen; when the writing is complete the grey model goes too.
- Ink up to 10% outside the box is read.

## What this replaces in other changes

`reads-your-hand` "The model fades in for who waits"; the automatic demo of `arabic-stroke-order` and `print-stroke-order` cards; the "true cover" trigger of `fluid-practice-flow`. Listed in design.md, "Replaces".

## Out of scope

Where the eye sits and how it is drawn (`nf-practice-page`). Stroke data (`nf-strokes`). What the planner does with a helped answer beyond the credit handed to it (`nf-pace-and-hands`).

## Capabilities

### New capabilities
- `hint-sequence`: the steps, their waits, the eye, the race, wiping, credit, the reading margin.

## Impact

New `lib/learning/hint_timing.dart`, `lib/app/hint_sequence.dart`, `lib/app/help_credit.dart`, `lib/app/reading_margin.dart`, `lib/notebook/pages/card/breath_layer.dart`, `wipe_layer.dart`. One new number per item state (`fullShown`). `HandReader` is fed differently.
