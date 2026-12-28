# Design: Find your level

Measurements and sources: `docs/research/level-and-pace/README.md`. The rules below were prototyped as a patch on `lib/learning` (`docs/research/level-and-pace/prototype-lib.patch`, switches in `Proto`) and measured with simulated learners. The patch is research code: read it for the logic, write the real edits as described here.

## What is there today

| Piece | Where | Today |
|---|---|---|
| Gate flag of a recall | `ItemState.record`, `probe \|\| progress.state.isAcquiredOrBetter` | A probe answer counts in the recall-accuracy gate |
| Accuracy gate | `SessionPlanner._gatesOpen`, `recentRecallAccuracy` | Last 20 gated recalls of letters, closed under 85% once 8 exist |
| Zone window | `SessionPlanner.recordOutcome`, `_zpdWindow` | Every recall, probes included |
| Word and θ | `ScriptProficiency.update(word: true)` | δ moves; θ moves at `Elo.wordLetterWeight` 0.5 |
| First card of a new script | `PracticeController._start` | Self-report `never` for everyone; trace of the first letter |
| Probe result | `SessionPlanner._credit` | Every letter of the groups at or below the level is placed |
| Batch | `_batch`, `_batchCap`, `_maybeRollBatch`, `_carriedLearning` | A new batch opens when the last is acquired whole and nothing carried is left |
| Review of a letter | `_nextRegular`, `ItemState.softCredit` | Due letters first, alone; a legible word refreshes a letter only if it is already due |
| Word verdict | `WordGrader._fromLetters` | Computes a verdict per letter, returns one `Assessment` for the word |
| Second hand | `_HandPath._room`, `SessionPlanner._wantWord` | Up to 30% of the cards; words keep their own share |
| Session limit | `PacingConfig.maxSessionCards` 80, `PracticeController._advance` | The planner ends; the round ends with it |

## D1. What counts as evidence

1. **A probe answer is not a review.** A recall on a card with purpose `placement` or `probeFirst` is stored without the gate flag, legible or not. Only a recall of an item that was acquired before the attempt carries it.
   - `ItemState.record` loses its parameter `probe`; `rec.withGate(true)` is set when `progress.state.isAcquiredOrBetter` alone. Its two callers, `SessionPlanner.recordOutcome` and `_HandPath.letter`, stop passing it.
   - Stored attempts keep their flag. Old probe failures leave the 20-recall window as new recalls come in. No migration.
2. **A failed probe does not enter the zone window.** In `recordOutcome`, skip `_zpdWindow.add` when the card is a probe and the answer is not legible. A legible probe answer still enters it: writing a letter from memory before it is taught is the best sign of cruising.
3. **A word moves the word estimate only.** `ScriptProficiency.update(word: true)` changes `wordOffset` and `attempts` and leaves `theta`. `Elo.wordLetterWeight` is removed. Letters get their evidence from the verdict per letter (D4).
4. Probe answers keep moving θ, as today (probe K for the gallop, the ordinary K elsewhere).

Measured: this alone takes the simulated quick beginner with one script from 16.6 to 30.6 letters after 300 cards.

## D2. A new script asks first

**When.** In the `SessionPlanner` constructor, after the loop that starts probes for `needsProbe`, for each active script:

```
config.accelerates(profile)                      // adults
&& prof.placedAt == null && prof.attempts == 0
&& no letter of the script has an item state
→ _startProbe(script, start: 0)
```

This holds for the self-report `never`, which `PracticeController._start` writes for everyone today, and for no report. `little` and `fluent` start where they start today. Children are not probed (`startsGuided`).

**"I don't know this one" is an answer.** `AttemptOutcome` gets `bool skipped` (default false). `PracticeController` sets it when the learner leaves a probe card with that button. `PlacementProbe.record(score, {bool skipped = false})`: a skipped card is never tested again with the position's second item. A beginner therefore sees one probe card per script, taps once, and the next card is the trace of the first letter.

**In the middle of a script.** Two letters in a row written legibly from memory before they are acquired start a probe above them: `_startProbe(script, start: g + 1, lo: g)`, with `g` the teaching group of the second one. This is today's silent placement (`_silentStreak`, `PacingConfig.silentProbeAfter` 2) with two changes: it no longer needs `prof.silent`, and a passed claim ("I know this", `_recordClaim`) counts like a legible probe-first card. It runs at most once per script per session, and only while `g` is above `prof.placedLevel`. One miss resets the streak. Not simulated.

## D3. Only what was written is credited

`SessionPlanner._credit(script, probe)` sets `placedAt` and `placedLevel` as today and places **only** the letters that were written legibly from memory during the probe (the items of the positions passed). It places nothing else. A letter asked in the probe and not written keeps its ordinary state.

**Presumed letters** are derived, not stored:

```
presumed(script) = letters i of script with
    !i.unfamiliar
    && no item state for i.stateKey
    && group(i) <= prof.placedLevel
    && !prof.dropped.contains(group(i))
    && !isSetAside(i.stateKey)
```

**Stored.** `ScriptProficiency` gets `Set<int> dropped` (JSON key `dropped`, a list of group indexes, written only when not empty; absent reads as empty). `version` stays 1. A record stored before this change has a state for every letter at or below its `placedLevel`, so it has no presumed letters and behaves as before.

`_probeFirst(item)` keeps its rules for letters above the level.

## D4. Presumed letters are confirmed in words

**The verdict per letter.** `Assessment` gets `List<bool>? letters`: for a word, whether each character was legible, set by `WordGrader._fromLetters` from the list it already has (cell words and line words). It is null when the word was judged as a whole line. No verdict changes. `attemptOutcome` in `lib/app/adapters.dart` passes it on as `AttemptOutcome.letters` when its length equals the word's `components` length.

In the planner, the verdict of a word is:

```
verdict(k) = every occurrence of letter k in the word is legible     // letters != null
           = true for every letter                                   // letters == null, word legible
           = unknown                                                 // letters == null, word not legible
```

**The next card.** `SessionPlanner.next` asks `_nextSweep()` right after `_nextPlacement()`. For each active script that is allowed a card (`_scriptAllowed`) and has no probe running:

1. Let `P` be the presumed letters not yet missed in a word this session.
2. Among the script's words of at most 7 letters, not asked as a sweep word this session, whose letters are all in `P` or acquired, take the one with the highest `10 × (letters in P) − length`. It needs at least 2 letters in `P`. Issue it at recall with purpose `placement`, `isWord: true`, not new.
3. If there is no such word and fewer letters are being learned than the window holds (D5), issue the first presumed letter that was not asked in the last 2 cards, at recall, purpose `probeFirst`, not new.

Sweep cards do not count as new letters, do not enter the batch, the session accuracy or the gate (they are probes), and have "I don't know this one".

**The answer to a sweep word.** For each presumed letter in it:

- verdict true: `ItemState.placed(key, at, score: attemptScore(legible: true, timeRatio: the word's))`, and θ is updated with score 1 (weight 1, ordinary K).
- verdict false: θ is updated with score 0; the letter is asked alone (step 3 above) and counts one miss for its group.
- verdict unknown: nothing is credited, nothing counts as a miss, and the letters stay presumed.

The word itself is recorded as any word attempt.

**The answer to a presumed letter alone.** Legible: placed, as a passed claim is today (`_recordClaim`). Not legible or skipped: one miss for its group, and the letter starts its ordinary ladder at trace on the fast track (`MasteryProgress.probeFirst(fallback: Assistance.trace)`), as a failed probe-first letter does today.

**Two misses end a group.** When two presumed letters of one teaching group have been missed (in words or alone, counted per session), the group's index is added to `prof.dropped`. Its remaining letters are presumed no longer and come the ordinary way.

**What a wrong presumption costs.** At most two refused answers per teaching group, none of them a failed review, and no credit to take back. A good answer the grader refuses costs one more card.

**Existing safeguards stay.** A placed letter has its first review within `placedMaxDueDays` 2; a lapse there drops it to cover-write-compare (`MasteryProgress.placed`); two lapses in a group lower θ by `Elo.lapsePenalty`.

**Second hand.** Sweep cards are asked in the first hand. A letter placed there may start in the second hand the same day, as placed letters do today (`_HandPath._ready`).

**Arabic.** A letter written legibly in a joined form inside a word places the letter. Joined forms stay tracked through the words (`_wordStart`, `joinedForms`). No card loses its model or its stroke guidance.

Measured: simulated returning expert, one script, 90% credited after 12 cards (today 154) and all 33 letters after 20; three scripts 25 (today 480); half-knower 8 (today 88); no wrong credit. Hebrew 18, Arabic 13, Hangul 56.

## D5. New letters refill one by one

For adults (`config.accelerates(profile)`); children keep today's batches.

```
learningNow = letters of the active scripts, first hand, not set aside, that are
              in state learning, or introduced this session and not acquired
room        = min(_batchCap − learningNow, sessionNewItems − introduced)
```

- `_freshRoom()` returns `max(0, room)`.
- `_gatesOpen()`: the check on `_carriedLearning` and the check `_batch.length >= _batchCap` are replaced by `learningNow >= _batchCap → closed`. The stop-new rule, the session limit, the accuracy gate and "no new letters while reviews are due" stay.
- `_maybeRollBatch()`: when `_batchSize` letters of `_batch` are acquired, they are taken out of `_batch` and the size adapts from their first tries and time ratios exactly as today (+1 at 95% first tries, past 6 only when quick; −1 after a drop-back; a clean and quick set raises `sessionNewItems`).
- `plannedCards` uses the same `room`.

Limits are unchanged: window 4, 3 to 8; 12 new letters a session, up to 24.

Measured on top of D1 to D4: simulated complete beginner, all 33 letters in 398 cards instead of 492; longest stretch without a new letter 55 cards instead of 136.

## D6. Due letters are reviewed in words

`SessionPlanner._nextRegular` asks `_reviewWord()` first, after `_maybeRollBatch()`.

**Choice.** For each script in rotation order that is allowed a card:

```
due   = letters acquired, due now, not set aside, not marked "alone" this session
words = the script's words, not set aside, not asked in the last 4 cards,
        every letter acquired, and the word's next card is a recall
pick  = the word with the highest 10 × (letters in due) − length (+1 if the word was written before);
        it needs at least 1 letter in due
```

The card is an ordinary word card in the first hand (purpose `word`; `isReview` when the word itself is due). It counts as a word card.

**Answer.** For each letter of the word that was due:

- verdict true (D4): the letter is reviewed. `ItemState.record` with a recall record: legible, the word's shape score, duration = the letter's expected time × the word's time ratio, gap 3, this session. FSRS grades it by the usual mapping and the mastery day run counts it.
- verdict false or unknown: nothing is recorded for the letter. It is marked "alone" for the session and asked alone as the due review it is. Only that answer can be a lapse.

This replaces the call to `ItemState.softCredit` for first-hand letters in `recordOutcome`. `_HandPath._credit` keeps using `softCredit`.

Letters that no such word holds are asked alone, as today. Letters not due are not touched, so nothing is reviewed early.

Measured: simulated expert after placement, reviews of a letter alone fall from 13% of the first 300 cards to 0%, and the longest row of letters a day opens with from 10 to 0.

## D7. A second hand takes its cards from the words

`SessionPlanner._wantWord(script)` compares `_wordCards + _handLetterCards` with the target, where `_handLetterCards` counts the letter cards issued in a second hand (`card.hand != null && !card.isWord`, counted in `_issue`). The second hand's own share (`handShare`, `_room`) is unchanged.

Measured with Russian cursive on: simulated quick beginner, 31.0 first-hand letters after 300 cards instead of 16.8 (without a second hand: 31.2).

## D8. A round goes on across the session limit

`SessionPlanner` gets `bool get endedAtLimit` (true when `next()` returned null because `_issued.length >= config.maxSessionCards`). In `PracticeController._advance`, when `p.next()` is null and `p.endedAtLimit`, call `_persist(p)`, `_newPlanner()` and take the first card of the new planner; the round ends only when that is null too. A round that ends in a closing run ends as today.

Measured: with four rounds a day, 8 to 9 of 30 simulated rounds stop after 20 cards today.

## D9. Constants

All in `PacingConfig`.

| Name | Value | Meaning |
|---|---|---|
| `sweepMinLetters` | 2 | Presumed letters a sweep word must hold |
| `sweepWordMaxLetters` | 7 | Longest sweep word |
| `sweepAloneGap` | 2 | Cards before a presumed letter is asked alone again |
| `presumedMissesToDrop` | 2 | Misses in one teaching group that end its presumption |
| `reviewWordGap` | 4 | Cards before the same word reviews letters again |
| `silentProbeAfter` | 2 (exists) | Letters in a row written before being taught that start a probe |

Removed: `Elo.wordLetterWeight`.

## Next to practice-modes

`practice-modes` adds a focus and a director that orders the cards of a round. The two changes meet in `SessionPlanner`:

- The director chooses among the cards the planner allows. Sweep cards and placement cards come before it, as placement cards do today.
- A review word (D6) is a word card that happens to review letters. In the focus `letters` the planner skips `_reviewWord()` and asks due letters alone.
- `practice-modes` leaves the schedule of an item alone when it is asked before it is due. D6 only touches letters that are due, so the two rules do not meet.
- If `practice-modes` removes `PracticePreferences`, the lines of D5 and D7 that read it go with it.

Whoever lands second rebases onto the first; neither change edits the other's requirements.

## Acceptance

`test/learning/level_and_pace_sim_test.dart`, group `find-your-level` (simulated learners, five seeds; today's value in brackets):

| Simulated learner | Measure | Must be | Prototype (today) |
|---|---|---|---|
| returning expert, Russian | cards until 90% of known letters are credited | ≤ 20 | 12 (154) |
| | cards until all 33 letters | ≤ 30 | 20 (164) |
| | letters credited but not known | 0 | 0 (0) |
| returning expert, three scripts | cards until all Russian letters | ≤ 45 | 30 (508) |
| | letters acquired after 300 cards, of 106 | ≥ 100 | 106 (58) |
| half-knower, Russian | cards until 90% credited | ≤ 15 | 8 (88) |
| patchy knower, asked | letters credited but not known | ≤ 1 | 0.2 (11) |
| half-knower, Japanese | rounds ended early in 300 cards | ≤ 3 | 1.4 (0.4) |
| | answers refused in the first 300 cards | ≤ 20% | 14% (7%) |
| quick beginner, Russian | letters after 300 cards | ≥ 26 | 31.2 (14.0) |
| | cards until all 33 letters | ≤ 360 | 284 (over 900) |
| | longest run of cards without a new letter | ≤ 80 | 34 (339) |
| complete beginner, Russian | letters after 300 cards | ≥ 20 | 24.2 (17.0) |
| | cards until all 33 letters | ≤ 500 | 398 (over 900) |
| quick beginner, one script against three | letters after 300 cards, ratio | ≥ 0.75 | 0.84 (0.54) |
| quick beginner, Russian with cursive | first-hand letters after 300 cards | ≥ 26 | 31.0 (12.6) |
| returning expert, asked | longest row of letters alone a day opens with | ≤ 2 | 0 (10) |
| | reviews of a letter alone in the first 300 cards | ≤ 3% | 0% (13%) |
| slow learner, Russian | letters after 300 cards | ≥ 10 | 11.6 (11.6) |
| | answers refused in the first 300 cards | ≤ 27% | 25% (23%) |

Unit tests are named with their tasks. The children's tests (`accelerated_path_test.dart` "children: as before", `age_band_guard_test.dart`) must pass unchanged.

## Risks

- **More new letters get through.** D1 removes a brake that was there by accident. The window, the session limit, the stop-new rule and the accuracy of real reviews stay. Watch the share of refused answers on real use.
- **The verdict per letter.** A word judged as a whole line and not legible gives no letter evidence; the letters are then asked alone. A wrong split by the grader can blame the wrong letter; that costs one card (the letter alone), never a lapse by itself.
- **Japanese.** The word positions of the probe are passed with a short hiragana word, so the level found can be too high; D4's two-misses rule then removes groups one by one. A probe position per pack would be better and is not designed here.
- **A learner who knows scattered letters** is placed in about 160 simulated cards, not 12.
- **The simulation** has learners with one constant learning rate and no fatigue. Every threshold is a starting value.
- **A learner who needs more time** gains nothing from this change, and a third of their simulated rounds still end early in a closing run.

## Open questions for the owner

1. The first card of a new script becomes "write this from memory, or tap I don't know this one" for adults. Today it is a trace. A beginner taps once per script. Is that the opening you want?
2. Should the import of an exported file be built (research note, 6.5)?
