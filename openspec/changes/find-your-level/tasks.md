# Tasks

Groups 1 to 8 in this order. Each task is small, lands on its own `work/<slug>` branch, leaves the app working and names the test that proves it. Heavy runs (`flutter test`, builds) go through the host queue. The logic of groups 1 to 6 exists as a prototype in `docs/research/level-and-pace/prototype-lib.patch`; read it, then write the real edits as `design.md` says (no `Proto` switches, children excluded where the design says so).

The simulation is `test/learning/level_and_pace_sim_test.dart`. Its group `find-your-level` is skipped; tasks 8.x switch it on. Run it after every group and compare with `docs/research/level-and-pace/proposal.txt`.

## 0. Before building

- [x] 0.1 Baseline with simulated learners, one script and three. `docs/research/level-and-pace/baseline.txt`
- [x] 0.2 Prototype and its numbers. `docs/research/level-and-pace/proposal.txt`, `prototype-lib.patch`
- [ ] 0.3 The owner answers the two questions at the end of `design.md` (the first card of a new script; the import)

## 1. What counts as evidence (D1)

- [x] 1.1 `ItemState.record`: remove the parameter `probe`; the gate flag is set for recalls of items acquired before the attempt only. Update `SessionPlanner.recordOutcome` and `_HandPath.letter`. Test: `test/learning/session_planner_test.dart`: four "I don't know" answers on probe-first cards after ten acquired letters leave `recentRecallAccuracy` unchanged and a new letter is issued next
- [x] 1.2 `SessionPlanner.recordOutcome`: a probe answer that is not legible does not enter `_zpdWindow`. Test: same file: six legible recalls then three failed probe-first cards, `zpdZone` is what it was before the three
- [x] 1.3 `ScriptProficiency.update(word: true)` leaves `theta`; remove `Elo.wordLetterWeight`. Test: `test/learning/mastery_test.dart` or a new `proficiency_test.dart`: twenty legible word attempts change `wordOffset` and not `theta`
- [x] 1.4 Simulation, today's table: quick beginner with Russian alone has at least 24 letters after 300 cards (prototype of this group alone: about 30; today 14)

## 2. The verdict per letter (D4, first part)

- [x] 2.1 `Assessment.letters` (`List<bool>?`), set in `WordGrader._fromLetters` for cell words and line words; null when the line was judged whole. No verdict changes. Test: `test/grading/word_cells_test.dart` and `word_line_test.dart`: a word with one wrong letter has `letters` false at that index and true elsewhere, and `legible` is what it was
- [x] 2.2 `AttemptOutcome.letters` and `AttemptOutcome.skipped`; `attemptOutcome` in `lib/app/adapters.dart` passes `letters` when its length equals the word's `components` length. `PracticeController` sets `skipped` for "I don't know this one". Test: `test/app/practice_wiring_test.dart`: a graded word reaches the planner with its letter verdicts; the skip button records `skipped`
- [x] 2.3 The existing grading harnesses give the same numbers as before (`test/grading/variant_harness_test.dart`, `word_harness.dart`)

## 3. Placement by doing (D2, D3, D4)

- [x] 3.1 `PlacementProbe.record(score, {bool skipped})`: a skipped card is not tested again. Test: new cases in `test/learning/session_planner_test.dart` (group "placement"): a skip at position 0 ends the probe after one card with level −1
- [x] 3.2 `ScriptProficiency.dropped` (`Set<int>`, JSON key `dropped`, optional). Test: a record without the key loads with an empty set; a record with `[2, 4]` round-trips; `version` is 1
- [x] 3.3 `SessionPlanner._credit`: place only the letters written legibly from memory during the probe; set `placedAt` and `placedLevel`. Test: after a probe that passes positions 0, 1 and 3, exactly the letters written have a state
- [x] 3.4 `_presumed(script)` as in D3, and `_nextSweep()` after `_nextPlacement()` in `next()`: the word choice, then letters alone while fewer letters are learning than the window holds. Constants `sweepMinLetters`, `sweepWordMaxLetters`, `sweepAloneGap` in `PacingConfig`. Test: with к о ш а presumed and the word кошка available, the next card is that word at recall with purpose `placement`
- [x] 3.5 The answer to a sweep word and to a presumed letter alone, as in D4: place, ask alone, or start the ladder; θ per letter. Test: verdicts `[true, true, false, true, true]` on кошка place к о а and ask ш alone; ш legible alone is placed; ш missed alone is at trace on the fast track with no FSRS card
- [x] 3.6 Two misses in a group add it to `dropped` (`presumedMissesToDrop`). Test: after two misses in group 3 no letter of group 3 is issued as presumed, also in a planner built from the stored record
- [x] 3.7 Sweep cards are not new letters, are not graded for session accuracy and carry no gate flag. Test: nine sweep words leave `introducedCount` and `sessionAccuracy` unchanged
- [x] 3.8 A new script asks first: the constructor starts a probe at position 0 for adults as in D2. Test: `test/app/placement_test.dart`: an adult's first card of a fresh script is a placement recall; a child's is a trace; the case "fresh learners begin guided Japanese without self-report" is rewritten for the skip (one probe card, then the trace)
- [x] 3.9 Two letters known before they are taught start a probe (D2, "In the middle of a script"): passed claims count, `prof.silent` is not needed, once per script per session, only above `placedLevel`. Test: two passed claims in group 2 start a probe at group 3; a miss between them does not
- [x] 3.10 A profile placed before this change: no presumed letters, every state as stored. Test: `test/storage/` round trip of a stored profile with `placedLevel` 3, then a planner: `_nextSweep()` gives nothing

## 4. New letters refill one by one (D5)

- [x] 4.1 `_learningNow`, `_freshRoom()`, `_gatesOpen()` for adults; children unchanged. Test: `test/learning/session_planner_test.dart`: three of four letters acquired and the fourth failing, three new letters are issued; with a child profile none is
- [x] 4.2 `_maybeRollBatch()` judges each `_batchSize` acquired letters. Test: `test/learning/accelerated_path_test.dart`: "clean and quick: from 4 to 7" still reaches 7 and 24; "children: as before" unchanged
- [x] 4.3 `plannedCards` uses the same room. Test: the estimate never falls below the cards issued and does not jump when a letter is acquired (Built; seen only through the simulation, no test of its own)
- [x] 4.4 Go through `test/learning/session_planner_test.dart` and `practice_stall_test.dart`: cases that state "a batch opens when the previous one is acquired" are rewritten to the window; nothing else changes

## 5. Due letters are reviewed in words (D6)

- [x] 5.1 `_reviewWord()` first in `_nextRegular()`; constant `reviewWordGap`. Test: with м о к due and молоко available, the next card is молоко at recall in the first hand; with only ъ due and no word holding it, the next card is ъ
- [x] 5.2 The answer: each due letter with a true verdict gets `ItemState.record` with a recall record as in D6; others are marked alone and asked alone. Replaces `softCredit` for first-hand letters in `recordOutcome`. Test: after молоко with к false, м and о have a later due date, к has the same card and is the next letter card; a letter due in five days is unchanged
- [x] 5.3 In the focus `letters` of `practice-modes` (if it has landed) `_reviewWord()` is skipped. Test: with that focus, due letters come alone

## 6. Second hand and the session limit (D7, D8)

- [x] 6.1 `_wantWord` counts second-hand letter cards. Test: `test/learning/hands_planner_test.dart`: over 100 cards with Russian cursive open and print letters left, word cards plus second-hand letter cards stay within the word target plus `handShare` (Built; seen only through the simulation, no test of its own)
- [x] 6.2 `SessionPlanner.endedAtLimit`; `PracticeController._advance` opens the next planner inside the round. Test: `test/app/practice_nav_test.dart`: card 81 of a sitting comes without a round end, and the round ends after 30 cards

## 7. Specs and notes

- [x] 7.1 The header comment of `SessionPlanner` describes the new selection (steps 0, 2 and 3)
- [x] 7.2 `docs/research/placement-and-progression.md`: one line at the top pointing to `docs/research/level-and-pace/README.md` for what changed

## 8. Acceptance

- [x] 8.1 In `test/learning/level_and_pace_sim_test.dart` pass `letters: letters` and `skipped:` to `AttemptOutcome` (the two lines are in `docs/research/level-and-pace/prototype-sim.patch`), remove `skip` from the group `find-your-level`. Test: the group passes with the numbers of `design.md` "Acceptance"
- [x] 8.2 Print the table again and store it as `docs/research/level-and-pace/built.txt` next to `baseline.txt` and `proposal.txt`
- [x] 8.3 The whole suite passes, the children's tests unchanged (`accelerated_path_test.dart` "children: as before", `age_band_guard_test.dart`)
- [ ] 8.4 The owner practises one script for three rounds on a fresh profile and on their own profile; their notes go to `docs/research/level-and-pace/README.md`, section 8

## Later, not in this change

- An import for the exported JSON file (research note, 6.5).
- A probe position per pack for Japanese.
- Anything for the learner who needs more time, once there are real answers to look at.
