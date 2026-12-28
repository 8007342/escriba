# Proposal: Find your level

## Why

Progress is stored on one device. A learner who opens Escriba on a second device, or who already writes a script, starts at a trace of the first letter. A learner who starts from zero stalls. Measured with simulated learners on the real decks (`docs/research/level-and-pace/README.md`, `test/learning/level_and_pace_sim_test.dart`):

- A simulated learner who writes Russian needs 154 cards before 90% of the letters are credited, and 480 cards with three scripts. The app asks nobody what they know.
- When the placement question is asked (it exists, switched off), whole teaching groups are credited. A simulated learner who knows two letters of every three gets all 33, 11 of them wrong.
- A simulated quick beginner with one script has 14 letters after 300 cards and does not finish 33 in 900. With three scripts they have 26. Every simulated beginner meets more than 330 cards in a row without a new letter.
- The cause is a loop. Words raise the estimate of the letters. New letters are then asked from memory first. "I don't know this one" is stored as a failed review. Four of those close the 85% accuracy gate, and words fill the queue until letters come due days later. New letters were allowed on 3% of the cards.
- A batch of new letters opens only when the whole last batch is acquired, so one stubborn letter holds three free places.
- Reviews of letters come first and alone. After a placement a day opens with ten letters in a row.
- A second hand takes a quarter of the cards, and takes them from the new letters, not from the words.

## What changes

- **"I don't know" costs nothing.** An answer to a question that finds out what the learner knows is not a failed review. It no longer closes the gate for new letters, and no longer pulls the session into its support zone.
- **Words say nothing about letters not learned yet.** A word moves the word estimate only.
- **A new script asks first.** For an adult, a script with no progress opens with the placement probe: write this letter from memory, or tap "I don't know this one". One tap for a beginner, who is then taught as today.
- **Only what was written is credited.** The probe places the letters it saw. The other letters up to the level found are presumed, and confirmed inside words: each presumed letter written legibly in a word is placed. A letter missed in a word is asked once alone. Two misses in a teaching group end the presumption for that group. Nothing is credited unseen, so nothing has to be undone.
- **Two letters known before they are taught start the probe.** "I know this" and letters asked from memory count, at any point, so a learner in the middle of a script can jump too.
- **New letters refill one by one.** The app counts the letters being learned now. A place is free as soon as one is acquired.
- **Due letters are reviewed in words.** A word that holds due letters reviews each of them; a letter not legible there is asked alone. Letters no word holds are asked alone as today.
- **A second hand takes its cards from the words.**
- **A round is not cut short by the 80-card limit.**

In the simulation, with a prototype of these rules: the learner who writes Russian is placed in 12 cards (three scripts: 25) with no wrong credit; the quick beginner has 31 letters after 300 cards with one script and finishes 33 in 284; one script reaches 84% of what three reach together (today 54%); days no longer open on a row of letters to review.

## Not in this change

- **A pace level per learner.** It was prototyped and measured (gentle, steady, quick, from the last 8 first recalls and the last 8 next-day reviews). It gained nothing for the simulated slow learner and cost the simulated complete beginner a third of their progress. The window that grows and shrinks, the set-aside rule and the stop-new rule stay as they are.
- **Carrying progress between devices.** The export exists; an import of that file is described in the research note as an option.
- **Modes, challenge kinds and the order of cards inside a round.** They belong to the change `practice-modes`.
- **The children's path.** Children start guided, keep whole batches and are never probed, as today.
- **The grader.** No verdict changes. The word grader passes on the verdict per letter that it already computes. Arabic stroke guidance is untouched.

## What this replaces in other changes

| Change, capability | Requirement | What happens to it |
|---|---|---|
| `design-learning-runtime`, `mastery-pacing` | "Placement": the groups at or below the level found are acquired | Replaced by "Only what was written is credited" |
| `design-learning-runtime`, `mastery-pacing` | "Placement": a learner who gave no report starts on the ladder | Replaced by "A new script asks first" for adults |
| `design-learning-runtime`, `mastery-pacing` | "New-item limits": a batch opens when the previous one is acquired and nothing is carried over | Replaced by "New letters refill one by one" for adults |
| `design-learning-runtime`, `mastery-pacing` | "Proficiency estimate": a word credits the letters at half weight | Replaced by "Words say nothing about letters not learned yet" |
| `design-learning-runtime`, `practice-session` | "Session shape": due reviews first | Extended by "Due letters are reviewed in words" |
| `writing-hands`, `writing-hands` | "The second hand never holds up the first" | Extended by "A second hand takes its cards from the words" |
| `practice-modes` | The director orders cards inside a round | Unchanged. This change decides which letters are open and how a review is asked; see `design.md`, "Next to practice-modes" |

## Capabilities

### New capabilities
- `level-and-pace`: what counts as evidence, placement by doing, presumed letters confirmed in words, the window of letters being learned, reviews inside words, the second hand's share, rounds across the session limit.

## Impact

- **Code:** `lib/learning/` (`models.dart`, `proficiency.dart`, `placement.dart`, `pacing_config.dart`, `session_planner.dart`, `item_state.dart`), `lib/grading/` (`assessment.dart`, `word_grader.dart`: one new field, no verdict changes), `lib/app/adapters.dart`, `lib/app/practice_controller.dart`.
- **Stored data:** one optional key in the proficiency record (`dropped`). Existing progress loads unchanged.
- **Tests:** `test/learning/level_and_pace_sim_test.dart` (group `find-your-level`, skipped until built), new unit tests named in `tasks.md`; `test/app/placement_test.dart` and `test/learning/session_planner_test.dart` have cases that state today's rules and change with them.
