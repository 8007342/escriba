# Proposal: Pace, variety and either hand

## Why

The first Chinese characters are 一 二 三 十: too simple, and more variety must come long before mastery, because not mastering a character usually means its proportions, not that it is unknown. A fast learner is not kept in flow: the Director hears trouble but not speed. And a learner who already writes cursive must wait for eight print letters before cursive is even accepted (brief: `plan/notebook-flow.md`, "Pace and variety", "Languages", "Rewards: Flow"). Research: `docs/research/flow-and-rewards/README.md` (R) §1 and §3, `docs/research/latin-recognition/README.md` (L) §6 and §7.

## What changes

- A new order for the first 40 Chinese characters, in both scripts, and the planner no longer re-sorts it by stroke count.
- New characters come sooner: a character that was met frees its place; larger batches and sessions; a lower accuracy gate; fewer words while characters are left to meet.
- A third answer, "known, untidy", that is neither a pass nor a forgotten item. It ships only if the wrong-letter tests pass.
- Mastery of shape no longer decides what is asked.
- Heat: quick clean writing shortens what lies between cards and brings harder cards.
- Print or cursive counts fully on any card from the first one, for adults and children. Latin gets a cursive hand.
- What the planner does with an answer that used a hint.

## What this replaces in other changes

Requirements of `writing-hands`, `hand-grading`, `language-pairs-and-latin`, `design-learning-runtime` (mastery-pacing) and `practice-modes` (practice-director), listed by name in design.md, "Replaces".

## Out of scope

More Chinese characters than the packs hold. How Latin ink is judged (`nf-latin-letters`, `nf-latin-words`). The fire around the box (`nf-ink-and-bling`), which only draws what this change computes.

## Capabilities

### New capabilities
- `intake-pace`: the Chinese order, intake rules, known-untidy, helped answers, heat.
- `either-hand`: both hands from the first card.

## Impact

`lib/learning/pacing_config.dart`, `session_planner.dart`, `hand_path.dart`, `mastery.dart`, `director.dart`, `item_state.dart`, new `lib/learning/heat.dart`, `lib/learning/untidy.dart`; `assets/content/hans.json`, `hant.json`; `lib/app/script_info.dart` (entry `latn`); three cursive model fonts for Latin.
