# Design: Pace, variety and either hand

R = `docs/research/flow-and-rewards/README.md`; L = `docs/research/latin-recognition/README.md`. Numbers from R are starting values and live in `PacingConfig`.

## D1. Layout

This change puts two things on the page, both inside rows that `nf-practice-page` already defines, on every screen:

| Thing | Where | Size |
|---|---|---|
| The hand tag (print ⇄ cursive) | title line, far end (right for a right hand) | as today: text at least 14 px, tap area 44 px |
| The "known, untidy" verdict | notes strip | amber wavy tick 0.4 of the box's height at the box's top corner, like the ✓; the note in amber on the yellow swash |

Nothing else is drawn. The fire belongs to `nf-ink-and-bling`.

## D2. The first 40 Chinese characters

Order, for Simplified and Traditional alike (`docs/research/flow-and-rewards/chinese-first-40.tsv`):

人 大 天 口 日 · 月 明 我 女 好 · 你 中 国 一 本 · 木 林 山 水 火 · 小 心 手 目 看 · 见 不 有 上 下 · 门 车 生 学 十 · 来 电 字 家 三

- The other 27 taught characters follow in their present order. The 21 basic strokes stay where they are.
- Teaching groups are redrawn as the eight groups of five above (`hans.g1` … `hans.g8`, `hant.g1` … `hant.g8`), because placement tests by group; the first group replaces `hans.starter`.
- Traditional keeps 國 at position 13 and 學 at 34.
- **`_easiestFirst` would undo this.** It re-sorts the next five candidates and counts fewer strokes as easier. For a script with square cells (`ScriptInfo.cjk`) its window is 2 instead of 5 and the stroke count is left out of the evidence it sorts by (`LetterEvidence.strokes = 0` for this sort only). Words a learner already understands may still pull one character forward by one place.
- Effect (R §3, measured): mean strokes of the first 13 go from 3.0 to 4.8; 你好 is reachable at character 11; seven everyday words open within 13 characters.
- Learners who already started keep their states; the order only changes what comes next.
- Three look-alike pairs are listed in both decks (土 上, 见 月, 来 星): the new order brought them into the grader's wrong-letter test, which accepted one for the other. 见 written for 月 can still pass.

## D3. Intake

Adult profiles. Children keep today's numbers for all of D3.

| # | Rule | Today | New |
|---|---|---|---|
| 1 | Letters being learned at once (`newItemsAdult`, growing to `batchMaxAdult`) | 4 to 8 | 5 to 8 |
| 2 | New items per session (`sessionNewItemsAdult`, ceiling) | 12 to 24 | 24 to 32 |
| 3 | Recall accuracy gate over 20 (`recallAccuracyGate`) | 0.85 | 0.75 |
| 4 | Word share while characters are left to meet (`wordShare*` capped by new `wordShareMeeting`) | up to 0.5 | at most 0.25 |
| 5 | **Met frees a place.** A place in "learning now" frees after one legible recall (credit `blank` or `flash`) at least 3 cards after the item's model was last seen. The item is then `met`; it is acquired by the existing rules, and reviews go on | place frees at acquisition | new `metAfterCards = 3` |
| 6 | At most 12 items met but not acquired; when reached, no new item opens (`metNotAcquiredMax = 12`) | – | new |
| 7 | Stroke order "not judged" counts like "right" for the jump from trace to recall. A wrong order gets its correction note and costs no rung. A known letter that slips is copied once, then asked again | not judged = no jump; two copies and two cover-writes | changed in `stepMastery` |
| 8 | Rule 7 is only for a learner whose recent recalls are right at least 85% of the time (`shortLadderAccuracy`). Anyone else takes every rung | - | new |
| 9 | A met letter is asked again after 6 other cards, and each further time in the same day waits 3 cards more (`metGap`, `gapGrowth`). The easy cards at both ends of a round go to the letters asked least that day | 3 cards, always the surest letter | new |
| 10 | A word that needed its model twice rests for the session, and its due letters are asked alone (`wordHelpsBeforeRest`) | - | new |

`met` is a bool in the item's state (`ItemState.met`, absent = false; the field is added in wave 0 beside `fullShown`).

**What it must do, in the simulator of `find-your-level`** (R §3; the copy with Simplified Chinese is rebuilt in `test/learning/sim/`): after 300 cards the learner with shape 0.70 has met at least 45 characters (today 39.3; R's "all of these" 51.8, with a stronger rule 5), the learner whom the grader refuses 15% at least 30 (today 24.3), and no learner's share of failed cards is more than 2 points above today's.

**Measured** (`test/learning/sim/sessions_test.dart`; Simplified Chinese, 300 cards, 12 seeds):

| Learner | Met before | Met now | Bar | Failed before | Failed now |
|---|---|---|---|---|---|
| shape 0.70 | 41.2 | 50.3 | 45 | 6.9% | 8.3% |
| shape 0.70, refused 15% | 26.5 | 37.5 | 30 | 17.6% | 17.8% |

Whole sessions, 6 seeds, before → now (measured again after the merge of 53904e4, whose Chinese words keep simplified and traditional apart):

| Script, learner | Different in 40 cards | New in 40 | Most cards for one item in 40 | Different in ten days of 60 | Letters met | Most for one letter in a day | Most for one letter in ten days | Item back within 4 cards | Failed |
|---|---|---|---|---|---|---|---|---|---|
| Chinese, quick | 13.5 → 15.3 | 11.8 → 13.0 | 5.7 → 4.8 | 99.8 → 119.3 | 63.7 → 86.2 | 7.0 → 6.8 | 13.5 → 15.2 | 10.7 → 5.4% | 7.9 → 8.8% |
| Chinese, steady | 10.3 → 11.7 | 10.0 → 11.0 | 6.8 → 5.3 | 75.2 → 87.8 | 46.3 → 62.0 | 8.3 → 7.8 | 19.3 → 20.8 | 9.7 → 6.1% | 11.7 → 12.8% |
| Chinese, struggling | 9.0 → 10.5 | 9.0 → 10.5 | 8.3 → 6.2 | 40.2 → 45.0 | 26.2 → 33.8 | 10.2 → 7.7 | 32.2 → 32.3 | 15.2 → 12.5% | 20.1 → 22.8% |
| Arabic, quick | 13.5 → 15.7 | 11.8 → 12.8 | 5.8 → 5.5 | 150.5 → 165.2 | 32 → 32 | 7.0 → 6.3 | 12.2 → 11.2 | 3.9 → 3.2% | 6.9 → 6.9% |
| Arabic, steady | 10.5 → 12.7 | 10.2 → 11.3 | 6.3 → 5.2 | 141.2 → 114.2 | 32 → 32 | 7.8 → 6.5 | 19.0 → 18.2 | 5.2 → 4.7% | 11.2 → 12.1% |
| Arabic, struggling | 9.2 → 10.7 | 9.2 → 10.5 | 8.3 → 6.2 | 66.2 → 56.8 | 24.7 → 31.3 | 10.0 → 7.5 | 30.8 → 30.2 | 13.0 → 11.3% | 20.9 → 21.9% |
| Latin, quick | 12.3 → 13.8 | 11.8 → 12.5 | 6.0 → 4.8 | 157.8 → 163.8 | 33 → 33 | 7.2 → 7.0 | 12.7 → 13.5 | 3.6 → 3.1% | 5.8 → 6.1% |
| Latin, steady | 10.0 → 11.3 | 10.0 → 10.7 | 7.0 → 5.8 | 131.0 → 117.5 | 33 → 33 | 8.2 → 7.3 | 20.5 → 17.2 | 7.2 → 4.9% | 12.4 → 12.7% |
| Latin, struggling | 8.8 → 10.3 | 8.8 → 10.3 | 8.3 → 6.2 | 61.0 → 60.8 | 25.8 → 32.7 | 10.2 → 7.3 | 37.5 → 31.2 | 14.3 → 10.4% | 20.8 → 21.5% |

What did not get better: in Arabic and Latin a steady or struggling learner sees fewer different words in ten days, because words stay at 25% while letters are left. In Chinese the letter asked most over all ten days is asked a little more often.

Rule 8 came from `director_sim_test.dart`, two scripts at once: without it the struggling learner got 81.5% of the cards right instead of 85.8% before; with it 82.7%, and learns as many letters (365). A stretch of more than four misses came in 6 of 120 of their runs (3 before). A lower met limit, a stricter accuracy gate, fewer new letters per session and words only from acquired letters did not help.

**Mastery does not choose what is asked.** Shape ≥ 0.85 on 3 days still sets `mastered`, the Progress page, praise and corrections. No gate of D3 and no choice of the next card reads the shape score, with one exception: `stepMastery`'s rung skip.

## D4. Known, untidy

A third answer between right and not legible, for every script:

- **When:** the grader says not legible, and `match` is from 0.60 to under 0.70, `coverage` is at least 0.65, no other letter or character fits better (`confusedWith` is null and no competitor scored above the target; for a near miss `Stage0Verifier` now also notes how well the other letters fit, which does not change its verdict), the card is at recall level and the item is `met` or better. `bool knownUntidy(Assessment a, {required bool met})` in `lib/learning/untidy.dart`. The grader and its thresholds are not changed.
- **Shown:** the amber wavy tick; the note "I can read it. Now the shape:" and the correction as for a not-legible attempt (without "look at the model again", which says the same). It is not shown as correct.
- **Pace and praise:** "quick" is praised only when the letter is also well formed (match 0.85, or for a shape of the learner's own at least "good"). Praise takes the place of the pace words, so a slow answer that is praised gets "speed comes with practice" as a note.
- **Counted:** not a pass: no rung, no review credit. Not a failure either: not in the accuracy gate, not toward stopping new items, not toward dropping a rung or setting aside, and the review schedule is untouched. The item is asked again after 4 cards.
- **Gate (tasks.md 3.1).** It ships only if, on the grader's wrong-letter tests (`test/grading`, every listed confusable and every other letter of the script written in place of the target) and on the UJI letters of `nf-latin-letters` for Latin, the rule calls a wrong letter "known, untidy" in under 1% of cases, and in no case for a listed confusable pair. **Fallback:** if the gate fails for a script, the rule is off for that script (`PacingConfig.untidyScripts`), and that script keeps two answers.
- **Measured** (`flutter test --dart-define=UNTIDY_FULL=true test/grading/untidy_gate_test.dart`), wrong letters called untidy: Arabic 1 of 794 (0.13%, not a look-alike), Cyrillic 0 of 792, Hebrew 0 of 682, Greek 0 of 822, Devanagari 0 of 1074, Telugu 0 of 1092, Hangul 0 of 2856, Simplified 0 of 2112, Traditional 0 of 2112, Japanese 0 of 4880, Latin 0 of 624. Every script passes. The rule is careful more than generous: of 458 right letters written so badly that the grader refused them, it caught 41 (Hebrew none). On the UJI letters (`untidy_real_ink_test.dart`): of 1040 right letters of real people the judge refuses 50 and none is called untidy; of 4160 wrong ones none is. Latin stays in `untidyScripts`; the rule simply hardly ever applies there, because the judge of `nf-latin-letters` already accepts the untidy ones.

## D5. Helped answers

`nf-hint-breathing` hands the planner a `HelpCredit` with each first try.

| Credit | Planner |
|---|---|
| recall, not hinted | as today |
| recall, `hinted` | as a recall with evidence weight 0.8; the review rating is at most Hard |
| not `scheduled` (the model appeared, was whole, or strokes showed) | recorded at the credited level with that level's weight; the review schedule is not moved; the item is asked again after 4 cards (`helpedGap = 4`) |
| a due item that is not `scheduled` twice in one day | counted as forgotten once |

## D6. Heat

`lib/learning/heat.dart`: one number from 0 to 1 per round, never shown, never stored, 0 at the start of each round. Adults only. Updated once per first try:

| Card | Heat |
|---|---|
| legible, credit `blank`, time ≤ 0.70 of the learner's median of their last 20, pen down within half their usual start, match ≥ 0.75 | + 0.15 |
| legible, credit `blank`, time ≤ 0.85 of that median, match ≥ 0.75 | + 0.05 |
| any other legible card | × 0.85 |
| credit `fadeIn` or more | × 0.70 |
| not legible | × 0.40 |

- **Heat ≥ 0.45:** the auto-advance pause is multiplied by 0.6, never under 220 ms; the closing easy card of the round is skipped; among equal candidates a word or a new item is preferred to an extra review. The difficulty band does not change.
- **`Director.wantsMore`** is now read: when true, one new item opens outside the word share, or the next word is the longest one available.
- **"nice and quick"** needs match ≥ 0.85 as well as the time.
- `PracticeViewModel.fire` is true from heat ≥ 0.75 until it falls below 0.50 (`nf-ink-and-bling` draws it and applies the backoff).
- Speed never shortens the learner's time on a card and is never shown.

## D7. Either hand from the first card

For Cyrillic, Hebrew and Latin; adults and children.

- **Verdict.** An answer legible in either hand of the script is right, fully, on any card from the first one. Which hand was written is information: it chooses the model shown and which hand's progress the answer is recorded in. It never changes the verdict.
- **Record.** The answer is recorded for the hand written (`@<hand>` state keys, as today). For every gate that asks "does the learner know this letter" (places in learning, acquisition counts, word unlocks, `met`), a letter counts by the better of its two hands.
- **Model shown.** `profile.settings['hand.<script>']`: `"auto"` (default), `"first"` or `"second"`. With `auto` the model follows the learner: after two answers in a row in the other hand for a script, cards of that script show that hand's model, in the spot, the box and the demo. The hand tag on the title line shows the hand of the model and a tap switches it; a tap sets the setting to that hand. The tag is there from the first card of a script with two hands.
- **Opening rules go.** No count of print letters, no share limit, no "all letters acquired in that hand" for words, no retry for "the other hand".
- **Shape class** (same, near, fresh) no longer gates anything; it still orders which second-hand letters `auto` teaches first when a learner switches hands.
- **Latin gets a second hand** in `ScriptInfo` `latn`: `ScriptHand(id: 'latn-cursive', name: 'cursive', firstName: 'print', sample: 'fk', …)` with the model font by track language: English Playwrite US Modern, Spanish Playwrite ES, French Playwrite FR Moderne, every other Latin track Playwrite US Modern (all SIL OFL; fetched by `tool/fonts/playwrite.lua`, subset to the track's letters, licence files beside them, loaded only when a Latin track is learned).
- The sample is "fk", not "ab": in the American hand a and b look like print.
- A script has its second hand only once its font is loaded. A learner who had put cursive off (`hands`: `paused`) starts with `"first"`.
- **How ink in each hand is judged** is not this change: Cyrillic and Hebrew use the forms of both hands in the existing grader (`OtherHand` counts as right); Latin letters use `nf-latin-letters`; Latin and Cyrillic joined words use `nf-latin-words`, with the behaviour before it arrives defined there. That reader is not good enough yet, so this change ships its own rule. `HandGrading` has an entry `latn-cursive`, and the outline judges a joined Latin word by its worst stretch: 0.78 or more is right; 0.68 to 0.78 is **neutral**; less is not legible.
- **Neutral** (after `nf-latin-words` D5, only for the doubtful words): a pencil tilde and "compare it with the model", the model laid over the ink. No pass, no failure, no reward, nothing stored, no schedule change; writing it again counts as a first attempt; after "next" the word is not asked again in this session.
- **Measured against the live version** (`0d1eed3`), same simulated ink, the pen lifted only where the letters do not touch, words of the three languages: right words accepted 353 of 396 (89%), live 46 of 396 (12%); words with one wrong letter accepted 62 of 1980 (3.1%), live 75 of 1980 (3.8%). With 0.68 alone it was 383 and 186 (9.4%), which is why the doubtful stretch is neutral. The ink follows the school model: people's own cursive has not been measured and will be accepted less often.
- **Latin letters** are judged by `nf-latin-letters`, with the cursive model as one more form. The hand of a right letter is the form it fits, when it does not fit the one shown; a shape of the learner's own stays in the hand asked. The judge learnt from people who mostly print and refuses some letters of the school hands (r, e, x): such a letter is right when it fits the cursive model clearly better than every other letter. One the judge reads as another letter is right only as a copy of the model (0.85). On 1040 letters of 20 held-out writers and 4160 wrong targets the second hand lets no more wrong letters through (14, the same as without it). Still refused as another letter: English and French cursive j on a print card, Spanish ú and ü, French ù; French q and g are nearly the same shape.
- **Quality** is scored against the hand written (`nf-latin-letters` D6 for the case where the ink resembles neither model).

## D8. States and transitions

| Change | Duration | Reduced motion |
|---|---|---|
| The model follows the hand (spot, box, demo change font) | on the next card only, never under the pen | same |
| Hand tag tap | the spot's content cross-fades 120 ms | at once |
| Heat changes | nothing visible here | – |

## D9. Data

| What | Where | Shape |
|---|---|---|
| `met` | item state | bool |
| `hand.<script>` | `profile.settings` | "auto" \| "first" \| "second" |
| heat | memory, per round | double |
| numbers of D3 to D6 | `PacingConfig` | new fields: `wordShareMeeting`, `metAfterCards`, `metNotAcquiredMax`, `helpedGap`, `shortLadderAccuracy`, `metGap`, `gapGrowth`, `wordHelpsBeforeRest`, `handFollowsAfter`, `untidyLow`, `untidyCoverage`, `untidyScripts`, `heat*` |
| order and groups | `assets/content/hans.json`, `hant.json` | `order` of the 40 items; `teachingGroups` |

`handOpensAfter`, `handShareAfter` and `handGap` are removed from `PacingConfig`.

## D10. Files

**Owned:** `lib/learning/pacing_config.dart`, `session_planner.dart`, `hand_path.dart`, `mastery.dart`, `director.dart`, `heat.dart`, `untidy.dart`, `assets/content/hans.json`, `hant.json`, `tool/fonts/playwrite.lua`, the three fonts, `test/learning/sim/`, `test/learning/intake_test.dart`, `test/learning/chinese_order_test.dart`, `test/learning/stored_progress_test.dart`, `test/learning/untidy_test.dart`, `test/grading/untidy_gate_test.dart`, `test/app/either_hand_test.dart`.

**Touched at a seam:** `lib/app/script_info.dart` (entry `latn` only); `lib/learning/item_state.dart` (`met`, added in wave 0); `lib/app/practice_controller.dart` — only inside `record()` in `_commitAttempt` (the other-hand branch and the untidy branch) and `switchHand`; `toneFeedback` in the same file gets the untidy case (one branch); `lib/app/services.dart` (hand choice, fonts on demand); in `lib/grading` `hands.dart`, `handwriting_grader.dart`, `latin_judge.dart` (one line), `stage0.dart`, `word_grader.dart` (joined Latin words) and one line in `render/reference_renderer.dart`; `pubspec.yaml` under its comment line.

## D11. Replaces

| Change, capability | Requirement | What happens |
|---|---|---|
| `writing-hands`, writing-hands | "The second hand opens letter by letter" | Replaced by "Either hand from the first card", for children too |
| same | "Second-hand budget" | Removed |
| same | "The second hand never holds up the first" | Stands trivially: nothing waits for a hand |
| same | "Words and hands" | "only when all its letters are acquired in that hand" and "3 times out of 4" are removed. A word's model is in the hand of D7; a first trace in a joined hand becomes the hint sequence |
| same | "Switching hand before the check", "Switching hand after the check" | Stand; switching also sets `hand.<script>` |
| same | "Credit follows the hand asked" | Replaced by "The hand written gets the credit" |
| same | "The other hand is named kindly" | Removed: there is no other hand to name. No retry is offered |
| same | "Hands are mixed in review", "Shape class sets the pace", "Near and new shapes" | Replaced by "The model follows the learner's hand" |
| same | "Choosing the hands", "Progress per hand", "Progress shown per hand", "Existing progress is kept" | Stand |
| same | "Hand pace lives in the pacing configuration" | Stands; three numbers leave it |
| `writing-hands`, hand-grading | "Right, other hand or not legible" | "other hand" is no longer a third verdict: it is right. The lead of 0.05 over the best look-alike stands |
| same | "The reference follows the hand asked" | The reference for corrections and quality follows the hand written |
| same | "A hand does not weaken the gate", "Look-alikes per hand", "Shape class is measured with the grader", "Hand content is sourced" | Stand |
| same | "Order is shown, never judged, in a second hand" | Stands |
| `language-pairs-and-latin`, latin-writing | "Joined writing" | "SHALL start with frequent letter pairs" is replaced: joined writing is accepted at once; pairs are optional teaching. Legibility only, order never fails: stand |
| same | "Model hands for Latin" | Stands and is met by the Playwrite hands |
| `personal-hand`, handwriting-assessment | "Several accepted forms per letter", "Legibility ignores the personal profile" | Stand, and win where `hand-grading` said "only the forms of the hand asked" (L §7) |
| `design-learning-runtime`, mastery-pacing | "New-item limits", "Adaptive batch size", "New-item gates" | Numbers of D3 for adults; "Met frees a place" |
| same | "Mastery and fluency" | Stands as a description of the states; "Mastery does not choose what is asked" is added |
| same | "Teaching order" | Stands; the Chinese order and the `_easiestFirst` rule |
| `find-your-level`, level-and-pace | "New letters refill one by one", "The window adapts as the batch did" | Stand; the window's numbers are D3's |
| `design-learning-runtime`, practice-session | "Word share" | Capped at 25% while items are left to meet |
| `practice-modes`, practice-director | "What raises and lowers strain", "Opening and closing of a round" | Stand; heat adds the skipped closing card and a use for `wantsMore` |
| `fluid-learning-tts-and-ml`, fluid-practice-flow | "Fluency-scaled auto-advance" | Stands; × 0.6 with heat, floor 220 ms |
| `fluid-learning-tts-and-ml`, language-bridge-and-enrichment | "Early-word interleaving for Devanagari and Chinese" | Stands within the 25% cap |

## D12. Reduced motion

Nothing here moves. Heat still paces cards; the fire is off (`nf-ink-and-bling`).

## D13. Tests

1. `chinese_order_test.dart`: the first 40 items of `hans` and `hant` are the list of D2; eight groups of five; with a fresh adult learner and the real planner the first 13 new characters asked are the first 13 of the list, give or take one swap for an understood word; 你好 is offered once 你 and 好 are met.
2. `intake_test.dart`: a place frees at `met`; a 13th met-not-acquired item does not open; gate at 0.75; word share at most 0.25 while characters are left; children's numbers unchanged; "not judged" order jumps to recall; a wrong order costs no rung.
3. Simulator (`test/learning/sim/`): the three bars of D3.
4. Untidy: an attempt at match 0.65 with coverage 0.7 and no rival is neither pass nor fail, leaves every gate and the schedule untouched and returns after 4 cards; with a rival it is not legible; the gate test of D4 for every script; with a script outside `untidyScripts` there are two answers.
5. Helped answers: the four rows of D5.
6. Heat: three very quick clean cards reach 0.45 and shorten auto-advance to no less than 220 ms; five reach `fire`; one miss cools it below 0.50; a child profile has no heat; `wantsMore` opens one new item.
7. `either_hand_test.dart`: on the first card of Cyrillic, Hebrew and Latin a letter written in cursive is right and is recorded for the cursive hand; two in a row switch the model on the next card; the tag is there on card one; a child profile behaves the same; a word in the other hand is right; no "other hand" feedback exists.
8. The existing six-letters test still passes.
