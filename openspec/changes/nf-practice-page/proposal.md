# Proposal: The practice page, rebuilt around the hand

## Why

The owner writes with an Apple Pencil on an iPad and the palm presses what lies under the writing box: "check", "next", the hint text and the stickers on the bottom edge. What to write is said in a different place and style on each kind of card. The paper's blue rules run through the box and fight with its guidelines (brief: `plan/notebook-flow.md`, "Cards", "Paper lines", "Bottom stickers").

## What changes

- One highlighted **spot** above the box says what to write, on every card: the exact letter or word on a copy card, the clue on a memory card.
- Cards get a **theme** (a letter, a word, a sound, a name, a meaning, a picture, a first letter, a reading) with one sharpie title style.
- The controls become three quiet icons in a **rail beside the box** (right for a right hand, left for a left hand): check or next, eraser, the hint eye. Nothing to tap or read lies under the palm.
- Under the box is the **lift hint**: one pencil line found by lifting the hand.
- The run's stickers leave the bottom edge and become smaller **tags at the lower end of the tab edge**.
- The **paper rules** become lighter everywhere and vanish in and around every writing box; the box shows its own guidelines per script.
- This change also owns the **seams** every other `nf-*` change builds on, and the build plan (design.md, "Build plan").

## What this replaces in other changes

Listed by requirement name in design.md, "Replaces".

## Out of scope

The timed hint sequence, wiping and credit (`nf-hint-breathing`); effects, praise and ink colours (`nf-ink-and-bling`); Scribbles pages (`nf-scribbles`); what is asked and when (`nf-pace-and-hands`).

## Capabilities

### New capabilities
- `practice-card`: the spot, themes, the rail, the lift hint, the notes strip, both hands, three screens.
- `edge-tags`: the run's tags on the tab edge.
- `paper-rules`: the lighter rules, the clearing around boxes, the guidelines inside.

## Impact

`lib/notebook/pages/practice_page.dart`, `lib/notebook/notebook.dart`, `lib/notebook_ui/ruled.dart`, `lib/notebook_ui/theme.dart`, `lib/ink/render/ink_painters.dart`, `lib/notebook/pages/pen_page.dart`, new files under `lib/notebook/pages/card/` and `lib/notebook/`. Screenshots in `docs/ux/` are retaken. No stored data changes.
