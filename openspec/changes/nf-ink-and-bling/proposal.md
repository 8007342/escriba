# Proposal: Ink drops, praise and shine

## Why

The owner loves how the wide pen's ink flows and wants more colours, closer together, each drawn as a drop. Excellent calligraphy deserves a moment: when the grey model and the red strokes are wiped and only the learner's writing is left, skilled work should shine, in a few styles, rarely enough to stay special. A passing word and a "woah!" must look clearly different, praise must say what a teacher of that script would notice, and there are no badges (brief: `plan/notebook-flow.md`, "Rewards", "Ink", "Bling"). Research: `docs/research/flow-and-rewards/README.md` (R) §4 and §5, `effects.tsv`, `praise-notes.tsv`.

## What changes

- Sixteen inks instead of six, drawn as drops in one close row. The strokes themselves are not touched.
- Three verdict levels on every card: passes, good, woah.
- Praise: one short handwritten note in the language being learned, about one measured feature.
- Ten effects on the learner's ink, one at a time.
- One shared backoff for every effect and for lighting the fire: a gap that starts at 3 cards each practice day and doubles after every effect.
- An extremely subtle fire around the box at very high speed. Not for children.
- A thermometer on the Progress page for each quality of the hand, from the best 10 attempts. It only rises.
- A setting, "shine", on by default.

## What this replaces in other changes

`calligraphy-pens` "The learner's pen" (the list of inks); the "excellent" rule of `design-learning-runtime` practice-session "Feedback tones". `practice-modes` "No pressure devices" stands in full. See design.md, "Replaces".

## Out of scope

Badges, streaks, points, countdowns, lists of effects seen: none exist. Sounds for effects. Changing any brush.

## Capabilities

### New capabilities
- `ink-colours`: the inks and their drops.
- `rewards`: levels, praise, effects, backoff, fire, thermometer.

## Impact

`lib/ink/render/pen.dart` (`InkColor`), `lib/notebook/pages/pen_page.dart` (ink rows), new `lib/learning/reward_backoff.dart`, `lib/app/rewards.dart`, `lib/notebook/pages/card/bling_layer.dart`, `fire_layer.dart`, `praise_note.dart`, `lib/notebook/pages/progress/thermometer.dart`, `lib/notebook/pages/settings/shine.dart`, `assets/content/praise.json`. Two new settings.
