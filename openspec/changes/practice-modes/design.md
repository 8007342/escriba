# Design: Practice modes and a director

Sources and how each was read: `docs/research/practice-modes/research.md` (cited below as R§n). Every number here is a starting value in `DirectorConfig` or `PracticeFocus`; the simulation `docs/research/practice-modes/director_sim.lua` uses the same numbers, and D15 says which ones a test holds.

A rule marked **[J]** is judgement: no source gives the number. A rule marked **[E]** rests on a source; the research note says for each whether it was read in full (Valve's slides, the Anki manual, the `fsrs` code) or as an abstract only (every journal article: the publishers could not be reached from the forge).

## What is there today

Read from the code on 2026-12-28. The Local Experts' index could not be reached (embedding endpoint down), so this comes from the files.

- `NotebookState._edgeTabs` (`lib/notebook/notebook.dart`): in Practice the top edge has `quick` (purple, opens the sheet), `start` and `so far`; the bottom edge has one blank note and `now`. At 390×844 each is about 50×20 px on the desk plus 10 px under the page, and only that is tappable.
- `QuickSettingsSheet`: "+ letter", "+ word", "across languages" (`PracticeMix`, one requested card through `SessionPlanner.nextRequested`), then `mix` and one circle per script (`pinScript`, shown with two or more scripts), then size, audio and flow.
- `PracticeController.pin` calls `_start()`: a new `SessionPlanner`, round 1, an empty tally. The per-session new-item count starts again.
- `PracticePreferences` (`scripts`, `kinds`: letters, words, reviews, new) is stored under the prefs key `practicePreferences` and only weights the planner (`preferredScriptTurns`, `preferredWordShare`, `preferredReviewShare`). It is set on the "so far" page.
- `SessionPlanner.next` issues, in this order: placement probes, second-hand cards, group test-out probes, look-alike pairs (`_nextContrast`), speed strips (`_nextBurst`), then `_nextRegular` (due, learning, new, words, early reviews, by script rotation). Look-alike pairs and strips are issued as soon as they exist.
- Signals the planner gets per attempt (`AttemptOutcome`): legible, shape score, duration (so time ÷ expected time), first-stroke latency, the level actually used (a revealed model turns a recall into a trace). The controller also knows: a retry (`_detector.retry`), a hint (`revealHint`), "I can't read it" (`cannotRead`), "not now" (`notNow`). "I don't know this one" is specified in `practice-session` and has no code yet.
- A rolling 10-card zone (`zpdZone`: accelerate above 92% and quick, support below 78%) opens the accelerated path. A session that falls under 70% with two failed letters stops new items and ends on a closing run of 5 easy cards.
- `SessionPlanner.chanceOf(item)` is the Elo chance of an unaided legible attempt. `ReviewScheduler.retrievability` is the FSRS chance of recalling an acquired item now.
- Every recall of an acquired item feeds FSRS (`ItemState.record`), due or not. With less than a day since the last review `fsrs` 2.0.1 uses `_shortTermStability`: stability × max(1, e^(w17·(G−3+w18)) · S^−w19). With the default weights a Good on an item of stability 1 day gives ×1.29, and an Easy on stability 10 days gives ×1.96 (R§6).
- Only the first attempt on a card counts; a retry is stored and changes nothing.

## D1. One focus instead of three controls

A **focus** is what the learner wants to practise now. It has two parts:

| Part | Values | Default |
|---|---|---|
| **mode** | `mix`, `letters`, `words`, `review` | `mix` |
| **languages** | all the languages selected on the Languages page, or some of them | all |

- The focus never changes the Languages selection, and the Languages selection never clears a focus (a language taken off the Languages page drops out of the focus's set; if the set becomes empty it means all).
- The focus replaces `PracticePreferences`, `PracticeMix.character`, `PracticeMix.word` and the pin. `PracticeMix.translate` ("across languages") stays: it asks for one related word in another language and is not a mode.
- A focus only narrows which cards are **admitted**. Which admitted card comes next is decided by the planner's rules and the director (D8). So a focus can never open a gate, raise a cap or skip a ladder rung.

**Why four modes, and these.** Choice raises intrinsic motivation, most with 2 to 4 options, and less for adults than for children (R§5.4) **[E]**. Writing from memory is what the evidence for learning supports best, for letters and for words (R§2.1, R§2.2) **[E]**, and a short review is spaced retrieval in its plainest form. What learners say they like is a poor guide: they rate rereading and massed practice above what teaches them more (R§2.8) **[E]**. So the modes differ in what is written, not in how hard the learner has to think. Copying, timed writing, dictation only and look-alikes only are weaker, riskier or without direct evidence as whole modes (R§2.4 to R§2.7); the planner already mixes them in, and the director now places them (D9). That "review" is what a learner with two minutes wants is **[J]**.

**Rejected:** keeping the weights and adding modes (two systems that answer the same question); a single sticker that cycles through modes (the current mode is not visible before the tap, and a wrong tap costs three more); a mode per exercise type (eight stickers do not fit 336 px, and R§5.4 finds the gain from choice at 2 to 4 options).

## D2. Modes: what each admits

"Kind" is the card's own field: a word card is `Card.isWord`, anything else is a letter card (second-hand letters, look-alike pairs and speed strips included).

| Mode | Label | Admits | Round | Stored |
|---|---|---|---|---|
| `mix` | mix | every card, as today | 30 | yes |
| `letters` | letters | letter cards: due reviews, letters being learned, new letters when find-your-level's gates allow, early cards of letters | 30 | yes |
| `words` | words | word cards: due reviews, words being learned, new words spelled with acquired letters, words to read in a second hand, early cards of words | 30 | yes |
| `review` | review | reviews of letters and words: due ones, then early cards of the weakest acquired items. Nothing new and no ladder card | 10 | no |

Rules that hold in every mode:

1. **Placement probes** (find-your-level's) come first in `mix`, `letters` and `words`, as today. In `review` they wait.
2. **Catch-up.** In `letters` and `words`, a due review of the other kind in the focus's languages that has been due for 24 hours or more is admitted too, most overdue first, as long as catch-up cards stay at or under 1 in 5 of the cards issued in the mode this session. A letter that is due is also refreshed, as today, when a word that contains it is recalled (`softCredit`). So neither mode can hold reviews back for more than a day, and neither becomes mostly something else. **[J]** for 24 h and 1 in 5.
3. **Languages outside the focus get no cards**, as with a language that is deselected today. The round-end page says what waits there (D10). This is deliberate: a learner who circled Arabic and is given Cyrillic goes back to deselecting.
4. **A mode with nothing to give** is not offered: its sticker and circle are drawn in pencil grey and do nothing but show the reason (D11). `words` needs one focus language with a word available (3 acquired letters, as today). `review` needs one acquired item in the focus's languages. If a mode runs dry in the middle of a round (every admitted item set aside), the round ends with its summary and the focus goes back to `mix`.
5. **Leaving.** Tapping another mode sticker or circle. `mix` is always there. `review` leaves by itself at the end of its round: the mode before it comes back.
6. **Children.** A child profile has no mode stickers and no "practise:" row; its focus is `mix` and all languages.

`review` in detail: a round of 10 cards (**[J]**: about two minutes at the adult pace of 40 to 80 attempts in 10 to 15 minutes, `pedagogy.md` §3). Due reviews come first. When fewer than 10 are due the rest are early cards, weakest first (`_extraCandidates`), which cannot raise a schedule (D5). Tapping `review` starts the round at once; the round in progress ends without a summary and its cards stay in the run's tally.

## D3. Languages of a focus

- The "languages:" row of Quick Settings lists `all` and each language selected on the Languages page, by the names the Languages page uses. Several can be circled. Circling `all` clears the set. Circling the last circled language again also means all.
- With one language selected on the Languages page the row shows that language and, in pencil, "more on the languages page", which turns to Languages.
- The planner's active scripts become: the focus's languages that are still selected, in target order; none left means all targets.
- The rotation rule (at most two cards in a row per script while another has a card) is unchanged.

## D4. Switching loses nothing

A switch of mode or languages changes `SessionPlanner.focus`, a field, the way `preferences` is changed today. It never builds a new planner. So the session's new-item count, its batch, the items set aside, the director's strain, the run and its tally all continue.

What happens to the open card:

| The open card | On a switch |
|---|---|
| has a recorded first attempt | stays until "next"; the new focus applies from the next card |
| has ink, or is being checked | stays; the learner finishes it or clears it; the new focus applies from the next card |
| is untouched (no stroke since it was shown), and the new focus admits it | stays |
| is untouched and the new focus does not admit it | is **released**: put back with no grade, no failure count and no set-aside; a new item gives its batch place back and is not counted as introduced. The first card of the new focus is shown at once |

`release` is a new planner call. Today moving on from an unanswered card counts as a failure toward set-aside (`_failed` in `next`); a switch must not do that.

Rounds: a switch between `mix`, `letters` and `words` keeps the round and its count. Entering `review` starts a round of 10. Leaving `review` before its end makes the round an ordinary one (30) with its count kept.

The Languages page still restarts the run when the selection changes, as today.

## D5. Early cards leave the schedule alone

An **early card** is a recall of an acquired item whose FSRS card is not due at the time of the attempt. Early cards come from `review` (after the due ones), from the never-empty queue, from stretch cards (D9) and from relief (D8).

| First attempt on an early card | FSRS card | Session |
|---|---|---|
| legible | unchanged: same stability, difficulty, due date, last review | nothing more |
| illegible, first miss of this item in the session | unchanged | the item comes back once, as a **recheck**, after at least 3 other cards |
| recheck legible | unchanged | nothing more |
| recheck illegible | rated Again at the time of the recheck, as a due review would be | the usual relearning step |
| session ends before the recheck | unchanged | nothing |

- The same rule holds for a facet card (`dictation`, `meaningToWrite`, `reading`) judged by its own due date. A facet that has no card yet gets one from its first legible attempt: that creates a schedule, it does not raise one.
- Everything else `ItemState.record` does is as today: the attempt is kept in `recent`, counts for the recall-accuracy gate, and steps the mastery ladder. Whether early cards should count toward mastery is find-your-level's to decide; this change only protects the FSRS card.
- A due review is never an early card, in any mode. Its grade and interval are what they are today.

**Why two misses.** A relief card is chosen because the learner nearly always writes it. If one slip, or one wrong refusal by the grader, on such a card counted as a lapse, relief would cost well-known items their intervals. Anki keeps study outside the schedule from moving intervals for the same reason (R§6). **[J]** for the recheck after 3 cards.

**Rejected:** letting FSRS handle early reviews. Past one day it does so well (the gain shrinks as retrievability nears 1), but inside one day it does not (R§6), and extra practice is mostly inside one day.

## D6. Success chance of a card

The director needs one number per candidate card: the chance `p` that the first attempt is legible. find-your-level owns the estimate. This change needs only the call `SessionPlanner.successChance(Card) → double` and uses this definition until that change gives a better one:

| Card | `p` |
|---|---|
| recall of an acquired item | FSRS retrievability of the card asked (the facet's when it has one), minus 0.2 per recent failure, kept within 0.50 to 0.99 |
| recall of an item not acquired (probe-first, a claimed item, a new word, a ladder recall) | the Elo chance `chanceOf(item)`, kept within 0.05 to 0.95 |
| cover-write-compare | 0.88 **[J]** |
| copy | 0.93 **[J]** |
| trace | 0.97 **[J]** |
| demo | not graded; counts as 1 and never as relief |
| first card of a new item, whatever its level | at most 0.85: a new letter is never relief **[J]** |

The three constants for cards with the model shown are to be replaced by the learner's own legible share at each level (last 50 attempts, with the constant as a prior worth 10 attempts). Task 6.4 measures how well `p` is calibrated on stored attempts.

## D7. Strain

Strain is a number from 0 to 1 that the director keeps for the session. It is the app's guess at how hard the last cards felt. It is never shown and never stored.

It changes after the first attempt on a graded card, and on retries:

| What happened | Strain |
|---|---|
| illegible first attempt | + 0.40 |
| "I don't know this one", "I can't read it" | + 0.40 |
| legible, but slower than 1.5× the expected time (`hardTimeRatio`), or with the model or a hint revealed | + 0.15 |
| legible in time, but the first stroke came later than both 3 s and 2× the median first-stroke latency of the learner's last 20 legible cards of that kind | + 0.05 |
| legible, in time, no hint, no hesitation ("clean") | × 0.60 |
| an illegible retry on the same card (first two only) | + 0.10 each |
| "not now", "I know this", a switch, a placement probe, a demo, an attempt with a pause over 10 s or over 6× the expected time (`speedOutlierRatio`: the learner was away) | no change from time; a miss still counts |

Kept within 0 to 1. At the start of each later round of a session strain is halved (the learner paused at the summary).

Three bands:

| Strain | Name | Reached by |
|---|---|---|
| under 0.30 | calm | one clean card after one miss (0.40 → 0.24); two clean cards after two misses (0.80 → 0.48 → 0.29) |
| 0.30 to under 0.60 | tense | one miss; two slow cards |
| 0.60 and over | strained | two misses in a row; two misses in three cards (0.40 → 0.24 → 0.64) |

All of D7 is **[J]**. The shape is Valve's (a single number per player, raised by what just happened to them, decaying when nothing presses: R§4.1), and Valve calls its own estimate crude. The numbers were chosen so that the three "reached by" rows hold, and were then checked in the simulation (R§7).

## D8. The director: waves inside a round

The director does not pick cards. It gives the planner a **band** of success chance and a target inside it. Among the admitted, ready cards inside the band, today's order decides (script rotation; due before learning before new before words before early). Closeness to the target decides only between cards of one kind and script, so due reviews are no longer strictly "most overdue first" inside a round.

A round is: an opening, waves, a closing.

| Phase | Cards | Band (target) | Also |
|---|---|---|---|
| **Opening** | the first 2 of a round | 0.90 to 1 (0.93) | never a new item, never a look-alike pair or a strip |
| **Build** | 5 | target 0.90, 0.87, 0.84, 0.81, 0.78; band target ± 0.06, never under 0.60 | new items allowed (when find-your-level's gates allow) |
| **Peak** | 1, and a 2nd when the 1st was clean and strain is calm | 0.60 to 0.75 (the lowest in the band) | else a stretch card (D9); else a build card |
| **Relief** | see below | 0.95 to 1, or the model shown (0.98) | never a new item |
| **Closing** | the last 2 of a round | 0.90 to 1; the last card 0.95 to 1 or the model shown | never a new item, a peak or a stretch card |

After the peak:

| Strain after the peak | Next |
|---|---|
| calm | no relief. The next wave's build starts at 0.87 instead of 0.90 |
| tense | relief until calm: at least 1 card, at most 4 |
| strained | relief until calm: at least 2 cards, at most 4 |

At any card of a build:

| Strain | Next card |
|---|---|
| calm | the wave as planned |
| tense | target at least 0.90; no peak until calm |
| strained | relief now: at least 2 cards, at most 4; then a new wave from 0.90 |

Further rules:

1. **A way to succeed always exists.** When no admitted card is in the relief band, the director takes, in this order: a trace or copy card of an item being learned (not its first card); an early card of the acquired item with the highest retrievability not written in the last 8 cards, from the focus's languages whatever the mode; the item last written legibly in this session, at copy. Relief cards are never announced as easy.
2. **A gentle round.** If relief reaches 4 cards and strain is still not calm, the rest of the round has no peak and no target under 0.90. The planner's own stop-new rule and closing run (`practice-session` "Session shape") are untouched and can still end the session.
3. **No card with a hidden model under 0.60**, unless it is a placement probe or the only admitted card. 0.60 is the planner's existing bar for asking a new item from memory (`probeFirstChance`).
4. **Due reviews are never pushed out of the round.** When the due reviews admitted are as many as the cards left before the closing, only due reviews are candidates, nearest the target first. Relief may still interrupt (a relief card is at most 4 in a row).
5. **Empty band.** In a build, the admitted card nearest the target at or over 0.60. In an opening or closing, rule 1.
6. A short round (`review`, 10 cards) uses the same rules: 2 opening, one wave, 2 closing.
7. A build that goes past its 5 cards because strain is not calm keeps the tense rule (target at least 0.90) until calm, then asks its peak.
8. A child profile has no director: `DirectorConfig.directs(profile)` is false and `next()` is today's.

### Why these numbers

- **Mean about 0.85, never a long stretch under 0.75.** The only derived optimum, the "85% rule", holds for a model learner trained by gradient descent on two-way choices (R§3.1), and is used here as a centre, not a law. FSRS reviews are scheduled at 0.90 (R§6). In large experiments with a learning game, easier versions kept players longer in almost every case, and the versions that kept them longest taught the slowest; moderate difficulty was the most motivating only when players chose it themselves (R§3.2). Harder retrieval teaches more per success, but only when it succeeds (R§3.3). So ease keeps a learner writing and difficulty teaches: mostly 0.80 to 0.90, short dips to 0.60 to 0.75, never under 0.60, and the learner chooses the mode. R§3 says which of these were read in full and which as abstracts.
- **Open and close easy.** People prefer, and choose again, a hard study session or test that starts or ends on easier items (R§3.4) **[E]**. This buys the wish to come back, not learning: in one study the session without the easy tail tested better. So the opening and the closing are 2 cards each, 4 of 30, and no more **[J]**.
- **Relief follows strain, not the clock.** Valve's director, once intensity has peaked, switches to the minimal population and waits "until it decays out of peak range" before the relax period of 30 to 45 seconds begins (R§4.1) **[E]**. Here relief lasts until strain is calm, and an expert who passes the peak calm gets none.
- **The build is a ramp.** That is ours. Valve's Build Up is the full threat population, unchanged, until intensity crosses the threshold (R§4.1). A ramp is used here because cards, unlike zombies, come with an estimated chance each **[J]**.
- **One or two hard cards, not a sustained peak.** D12 says where the analogy with a shooter stops.
- 5 build cards, ± 0.06, the 0.03 step, the minimum and maximum of relief: **[J]**, tuned in the simulation.

### What the simulation says (R§7)

4000 simulated rounds of 30 cards per learner. "None" picks at random among ordinary and hard cards: it stands for no director, not for today's planner.

| Simulated learner | Director | Legible first attempts | Longest run of misses: mean, 95th percentile | Rounds with 3 or more misses in a row | Cards with true chance ≤ 0.85 |
|---|---|---|---|---|---|
| struggling, estimate 0.10 too high | none | 65.8% | 2.85, 5 | 56.0% | 89.6% |
| | on | 81.1% | 1.51, 2 | 3.6% | 62.7% |
| struggling, estimate 0.20 too high | none | 60.7% | 3.26, 6 | 70.5% | 100% |
| | on | 77.6% | 1.79, 3 | 11.8% | 65.0% |
| middle, estimate right | none | 78.6% | 1.94, 3 | 19.4% | 67.6% |
| | on | 85.7% | 1.24, 2 | 0.8% | 40.1% |
| expert, estimate 0.05 too low | none | 91.2% | 1.15, 2 | 1.9% | 18.1% |
| | on | 89.8% | 1.08, 2 | 0.2% | 29.2% |
| expert, nothing hard left | none | 96.8% | 0.64, 1 | 0.1% | 0% |
| | on | 94.8% | 0.86, 2 | 0.1% | 0% |

These are properties of the rules on made-up learners. They say nothing about a real person's learning.

## D9. Hard cards for an expert

When a peak has no admitted card between 0.60 and 0.75, the director asks for a **stretch card**, the first of these that exists and that the mode admits:

1. a look-alike pair of two acquired letters (today's contrast cards; the pair takes both peak places);
2. an acquired word in a facet not yet asked or due first: from its meaning, or by ear when the voice is on;
3. the longest new word the learner's letters can spell;
4. a new item asked from memory (probe-first), when find-your-level's gates allow a new item now;
5. a speed strip for an item that is accurate but slow (today's burst).

Look-alike pairs and speed strips are issued only as stretch cards when the director is on; `next()` no longer puts them ahead of ordinary cards. Stretch cards of acquired items are early cards (D5).

**The signal for find-your-level.** After two waves in a row in which strain stayed calm and the peak found no card at or under 0.85, `Director.wantsMore` is true until the next miss. It means "this learner has nothing hard left in what is admitted". What to do with it (open a batch, raise a cap) is find-your-level's decision. This change does not read it.

## D10. Motivation that fits the notebook

| Shown | When | Why |
|---|---|---|
| A small pencilled star in the margin and, in pencil, "that was a hard one" | a peak or stretch card written legibly at the first attempt | Positive feedback raises intrinsic motivation, and in the classic study a reward that was not expected did not lower it (R§5.1) **[E]**. The star is not announced beforehand and cannot be collected |
| "hard ones: 3 of 4" on the "so far" page | the run has had a peak or stretch card | the same, as a tally of this run. Not a score: it is not kept between runs **[J]** |
| The letters learned this round, written out, with a highlighter stroke | round end, when any | visible competence (R§5.1, `pedagogy.md` §6.2) |
| In pencil, "also waiting: 14 reviews in Cyrillic, Hebrew" and, when the focus held any back, "9 letter reviews waiting" | round end, when there are any | says what the focus left out, as a fact. No "you are behind", no count of days |
| The round's tally "12 / 30" (or "3 / 10") | always, as today | progress toward a near goal speeds people up (R§5.5) **[E]**. The count is true: no head start is invented |

Not built, and why:

- **No points, levels, badges or leaderboards.** In one experiment points, levels and a leaderboard raised how much people did and left intrinsic motivation and felt competence unchanged; a semester-long classroom comparison (two classes, not randomised) found less motivation and satisfaction over time with badges and a leaderboard; rewards that are expected for taking part or finishing lower intrinsic motivation (R§5.1, R§5.2) **[E]**. There are no accounts to compare anyway.
- **No streak.** Showing an unbroken streak raises engagement and showing a broken one lowers it, more so when people blame themselves for the break (R§5.3) **[E]**. A learner who practises when they feel like it would mostly see the broken kind. The Progress page keeps "days practised", which can only go up.
- **No countdown, timer bar or "speed mode".** Speed is measured quietly, as today, and never fails an attempt.
- **No reminders, no notifications, no sounds for success or failure** beyond the letter's own sound.
- **Relief is silent.** Nothing on a relief card says it is easy.
- After a miss the existing feedback tones apply. The director adds nothing to them.

## D11. Layout, labels, tap areas

### Stickers

Top edge (page `layout.pages.last`), left to right: `quick`, `mix`, `letters`, `words`, `review`. Bottom edge (page `layout.pages.first`), left to right, in page order: `start`, `so far`, `now`. The blank bottom note `b1` is not drawn in Practice. Outside Practice nothing changes.

With `W` the page width, `stick` as today (`_edgeTabs`), and `n` stickers in a row:

- gap `g` = 8 when `W` < 480, else 12;
- width `lw` = (`W` − 16 − (`n` − 1)·`g`) ÷ `n`, at most 84, with `n` = 5 for both rows so both edges use one width;
- top row: right-aligned, its right end 8 px inside the page's right edge;
- bottom row: starts 0.20·`W` from the page's left edge (clear of the left dog-ear, at most 67 px wide);
- label size: max(10, 0.62·`stick`), as today; the label is scaled down to fit, as today;
- the active sticker (the mode in force; the open run page; `quick` while the sheet is open) sticks out by `stick`, the others by 0.82·`stick`, as today;
- a mode that is not offered (D2 rule 4) is drawn at 45% opacity with its label in pencil grey.

| Screen | Page width | `stick` | `lw` | Row width (5) | Label size |
|---|---|---|---|---|---|
| phone portrait 390×844 | 336.6 | 19.6 | 57.7 | 320.6 | 12.2 |
| small landscape 844×390 | 377.2 (right page) | 17.0 | 65.8 | 361.2 | 10.5 |
| tablet portrait 800×1280 | 710.8 | 33.4 | 84 | 468 | 20.7 |
| tablet landscape 1280×800 | 569.6 (right page) | 30.6 | 84 | 468 | 19.0 |

**Tap areas.** Each sticker gets an invisible tap area as wide as the sticker and 44 px tall, starting at the sticker's outer end and reaching into the page: 24.4 px into the page on the phone, 27 px in small landscape, 10.6 and 13.4 px on the tablet. On the phone that is 57.7×44 px with 8 px between areas. The areas are a layer above the pages and below the Quick Settings sheet, so the open sheet covers the part inside the page and the part on the desk still closes it. The top of a Practice page is its title row and the bottom its page number, so nothing tappable is expected under these areas; this was read from the screenshots, not from every page state, and task 3.3 tests it.

Colours (existing palette): `quick` purple, `mix` blue, `letters` yellow, `words` lime, `review` pink; `start` lime, `so far` pink, `now` yellow, as today.

| Sticker | Key and semantics identifier | Accessibility label | State |
|---|---|---|---|
| quick | `practice-quick` | "quick settings" | selected while the sheet is open |
| mix | `practice-mode-mix` | "practise everything" | selected when in force |
| letters | `practice-mode-letters` | "practise letters only" | selected when in force |
| words | `practice-mode-words` | "practise words only"; not offered: "words, they open after three letters" | selected; disabled when not offered |
| review | `practice-mode-review` | "quick review, ten cards"; not offered: "review, nothing learned yet" | selected; disabled when not offered |
| start | `tab-practice-start` | "start of this run" | selected when open |
| so far | `tab-practice-sofar` | "this run so far" | selected when open |
| now | `tab-practice-now` | "back to the card" | selected when open |

Each is a semantic button. A switch of mode is announced once ("words only", "everything", "letters only", "quick review") through `SemanticsService.announce`. Tapping the mode in force does nothing.

Tapping a mode sticker while a run page ("start", "so far") is open also turns to "now". Tapping one while the Quick Settings sheet is open closes the sheet.

### Quick Settings sheet

The first rows under the heading "Quick picks":

```
practise:   (mix)  letters  words  review
languages:  (all)  Arabic  Hebrew  Russian  …
            across languages
```

- "practise:" is a row of `Circled` choices, keys `quick-mode-mix`, `quick-mode-letters`, `quick-mode-words`, `quick-mode-review`; labels as the stickers'; a mode not offered is pencil grey with its reason after it in pencil ("opens after three letters", "nothing learned yet"). Choosing one closes the sheet, as "+ word" did.
- "languages:" is a wrapping row of `Circled` choices, keys `quick-scope-all` and `quick-scope-<script id>`, labels "all languages" and "only <name>" (or "<name>, on" in a set of several). Choosing one keeps the sheet open, as the pin did. The row is shown with one language too (D3).
- "across languages" stays as it is (`quick-mix-translate`), on its own row, when a related word exists.
- A rule is 24 to 60 px tall (`RuleMetrics.forPage`: 35 px on the phone, 24 px in small landscape), so a choice on one rule is not 44 px tall today. The rows "practise:" and "languages:" therefore take as many rules as 44 px needs (2 on the phone and in small landscape, 1 from a rule of 44 px up), with each choice centred in a tap area at least 44 px tall and as wide as its label plus 12 px, at least 44 px. The older rows of the sheet are not changed by this change. Task 3.6 tests the new ones.
- The rows for size, audio and flow are unchanged. The sheet's height rule is unchanged (62% of the page, at least 260 px); the two new rows replace two old ones.

### Run pages

- "start": the line `run-scripts` reads "practising: words · Arabic, Hebrew" (mode, then languages, "all languages" when all). The pin wording goes.
- "so far": the "more" circles and their two pencil lines go. A first line `run-focus` reads as on "start". `run-hard` reads "hard ones: 3 of 4" when there were any.

### Practice page

- Feedback with `hardOne`: a pencilled five-point star in the margin beside the verdict, and the pencil line "that was a hard one" under the existing feedback lines. With reduced motion it is drawn at once; otherwise it is drawn in 300 ms, once, and adds no idle frames.
- Round end: the lines of D10.

## D12. Where the analogy with Left 4 Dead stops

What Valve's material says is in R§4.1, quoted from Michael Booth's two 2009 slide decks. What is taken from it: estimate each player's intensity crudely from what just happened to them; let it decay only when nothing is pressing; build until it crosses a threshold; then hold back the major threats until it has fallen. What is not taken, or is different:

0. **Valve says its algorithm "adjusts pacing, not difficulty": "Amplitude (difficulty) is not changed, frequency (pacing) is".** This director does change difficulty from card to card: it picks which of the admitted cards comes now by its chance of success. It is nearer to ordering by difficulty with a pacing rule on top than to Valve's director. What it shares with Valve's is that the content is fixed elsewhere (what is due, new or mastered) and only the order responds to the learner.

1. **Arousal is not error.** Valve's intensity rises when a survivor is injured, incapacitated, pulled off a ledge, or kills an Infected nearby. A learner's strain here rises mostly from misses. A fright in a game costs nothing; a run of misses costs belief in one's ability, and the learner is alone with it. So peaks are 1 or 2 cards and have a floor (0.60), and Valve's "Sustain Peak" (the full population for 3 to 5 more seconds) has no counterpart.
2. **Players come for the peaks. Learners do not come for the misses.** Valve's stated goal is to "maximize drama (player excitement/intensity)". Here the peak exists because harder retrieval teaches more and because an expert is bored without it (R§3.3, R§3.2), and it is skipped whenever strain is not calm.
3. **Relief in the game is a thinner world; here it is still practice.** Valve's Relax has no mobs and no new Special Infected, though bosses are not affected and Specials already there may attack. A relief card is a real card the learner nearly always writes. D5 makes sure it cannot distort a schedule.
4. **Time against cards.** Valve's phases are in seconds and distance travelled. A learner sets the pace of the cards, so the phases here are counted in cards.
5. **Unpredictability is a goal for replay in a game** ("structured unpredictability"). Here the schedule must stay predictable, so the only randomness is FSRS's own fuzz.
6. Valve published a design and no measurement of its effect on players; the decks say "Survivor Intensity estimation is crude, yet the resulting pacing works" (R§4.2). Studies of adaptive difficulty in games are few and could be read only as abstracts (R§4.3). The director is therefore held to simulated bars (D15) and to the learner's own attempts, not to a claim that Valve's pacing is proven.

## D13. What is stored

| Key | Shape | Notes |
|---|---|---|
| prefs `practiceFocus` (new) | `{"v": 1, "mode": "mix" \| "letters" \| "words", "scripts": ["arab", …]}` | Missing or unreadable: `mix`, all. An unknown mode: `mix`. `review` is never written. Script ids no longer selected are ignored when read and kept in the record |
| prefs `practicePreferences` | as today | No longer read or written. Left in place: nothing is deleted or migrated, since "more words" does not mean "words only" |
| item states, proficiency, profile | as today | Unchanged. No version bump |
| stored attempt `meta` | two optional keys: `"early": true`, `"phase": "opening" \| "build" \| "peak" \| "stretch" \| "relief" \| "closing"` | For the calibration measure (task 6.4). Attempts without them load as today |

Strain, the director's phase, the recheck list and `wantsMore` live in the planner and end with the session.

## D14. Changes per file and function

**`lib/learning/practice_preferences.dart`** (renamed `practice_focus.dart`; `learning.dart` exports it)
- `enum PracticeMode { mix, letters, words, review }` with `jsonName`.
- `class PracticeFocus { mode, scripts }`: `admits(Card)`, `withMode`, `withScript(id, on)`, `allScripts()`, `toJson` (never `review`), tolerant `fromJson`. `CardKind` and `PracticePreferences` are removed.

**`lib/learning/director.dart`** (new, pure Dart, no Flutter)
- `class DirectorConfig`: every number of D7 to D9; `directs(LearnerProfile)`.
- `enum DirectorPhase { opening, build, peak, relief, closing }`.
- `class Band { lo, hi, target, allowNew, stretch }`.
- `class Director`: `startRound(int cards)`, `Band want(int dueAdmitted)`, `issued(DirectorPhase)`, `observe(DirectorSignal)` with `miss, gaveUp, slow, hinted, hesitated, clean, retryMiss`, `double strain`, `DirectorPhase phase`, `bool gentle`, `bool wantsMore`.

**`lib/learning/session_planner.dart`**
- Constructor: `preferences` becomes `PracticeFocus focus`; `pinnedScript` is removed. Shared-form owners, `_carriedLearning` and placement probes are set up for all targets, since the focus can change.
- `_activeScripts`: the focus's languages among the targets, else the targets. `_rotation`: the active scripts (the extra turns go).
- `_candidates`, `_wordCandidates`, `_extraCandidates`: filter by `focus.admits`; add catch-up candidates (D2 rule 2) with a counter `_catchUp`.
- `_batchCap`, `_wantWord`, `_wantExtraReviews`, `_best`: the preference branches go. `_wantWord` is false in `letters` and true in `words`.
- `next()`: with a director, look-alike pairs and strips leave the chain; `_nextRegular` takes the band from `Director.want`, filters, and falls back as D8 rules 1 and 5 say. New: `_nextRecheck`, `_nextRelief`, `_nextStretch`.
- `startRound(int cards)`; `release()`; `successChance(Card)`; `noteRetry({required bool legible})`; `noteHint()`; `Director? get director`.
- `recordOutcome`: works out `early` from the state before the attempt, applies D5 (`_rechecks`), and sends the director its signal. Placement cards send none.
- `_nextFacetFor`: unchanged; an early card passes `schedule: false` per FSRS card as D5 says.

**`lib/learning/item_state.dart`**
- `ItemState.record(..., bool schedule = true)`: when false, `card` and an existing facet card are not reviewed; a missing facet card is still created by a legible attempt. Nothing else changes.

**`lib/learning/pacing_config.dart`**
- Remove `preferredScriptTurns`, `preferredWordShare`, `preferredReviewShare`. Nothing else: this file is also changed by find-your-level, so the director's numbers live in `DirectorConfig`.

**`lib/app/services.dart`**
- `PrefKeys.practiceFocus`; `PracticeFocus practiceFocus`; `savePracticeFocus`; read in `load`. `practicePreferences` and `savePracticePreferences` are removed; the stored key is left alone.

**`lib/app/practice_controller.dart`**
- `_pinned`, `pin`, `pinScript`, `moreOfScript`, `moreOfKind`, `_setPreferences` are removed. `_runScripts` reads the focus.
- `setMode(PracticeMode)`, `toggleLanguage(String)`, `allLanguages()`: update the planner's focus, save it (not `review`), apply D4 to the open card (`_untouched`: no stroke and no check since `_show`), set the round length, announce.
- `roundCards`: 10 while the round is a review round.
- `_newPlanner`: passes `focus`; calls `startRound`. `anotherRound`: `startRound`; after a review round the mode before it returns.
- The record path: `planner.noteRetry` for a retry; `planner.noteHint` from `revealHint`; `meta['early']`, `meta['phase']`; `AttemptFeedbackView.hardOne`.
- `_mixCandidate`, `canMix`, `mixNext`: `translate` only.
- `runSettings`, `runOverview`: the focus line, the hard-ones tally, no `more`.
- `RoundEndView`: `learnedGlyphs`, `waiting` (the notes of D10).

**`lib/app/practice_variety.dart`**: `pickMix` keeps the `translate` branch only.

**`lib/app/view_models.dart`, `mock_view_models.dart`**
- `PracticeMix { translate }`. `FocusView { mode, languages: [FocusLanguageView(id, name, scriptCode, on)], offered: {mode: reason or null} }`. `PracticeViewModel`: `FocusView get focus`, `setMode`, `toggleLanguage`, `allLanguages`; `pinScript`, `moreOfScript`, `moreOfKind` go. `QuickSettingsView.pinnedScriptId` and `.scripts` go. `RunTallyView.more` goes. `AttemptFeedbackView.hardOne`. `RunOverviewView.hard`, `.hardPassed`, `.focus`.

**`lib/app/section.dart`**: `PracticeLeaf.start` and `.overview` get `top: false`. Their order and ids are unchanged.

**`lib/notebook_ui/marker_tab.dart`**: `MarkerTab` takes `semanticLabel`, `enabled` (false: pencil grey, 45% opacity, semantics disabled) and no longer handles its own tap when `hitExtent` is given by the notebook (the notebook's tap layer does).

**`lib/notebook/notebook.dart`**
- `_edgeTabs`: the geometry of D11; five top stickers, three bottom ones; listens to the practice view model for the mode in force and what is offered.
- `_edgeTabHits` (new): the 44 px tap layer, placed after `_pages` and before `_quickSettingsOverlay` in the stack.
- `_onMode(PracticeMode)`: closes the sheet, turns to "now", calls `setMode`.

**`lib/notebook/pages/quick_settings_sheet.dart`**: the rows of D11 replace the mix buttons and the pin row.

**`lib/notebook/pages/run_pages.dart`**: D11 "Run pages"; `_TallyRow` loses `more`.

**`lib/notebook/pages/practice_page.dart`**: the star and its line; the round-end lines.

Not touched: `lib/grading/`, `lib/ink/`, stroke demos and guidance, `lib/learning/mastery.dart`, `placement.dart`, `proficiency.dart`, `scheduling.dart`, `hand_path.dart` (second-hand cards pass through `focus.admits` like any other).

## D15. Acceptance tests

Planner and director (`test/learning/`):

1. `practice_focus_test.dart` (replaces `practice_preferences_test.dart`):
   - `letters` over 60 cards with words available: no word card except catch-up; `words`: no letter card except catch-up.
   - Catch-up: with 10 letter reviews due for 2 days, `words` issues them at no more than 1 card in 5, most overdue first, and all 10 within 60 cards; with letter reviews due for 2 hours, none.
   - `review`: no card with `isNew`, none below recall; due ones before early ones; with 3 due, 7 early cards follow.
   - Languages: a focus of Arabic among Arabic, Cyrillic, Hebrew issues only Arabic; back to all, Cyrillic's due reviews come at once.
   - A focus never raises the count of new items: 200 cards with a switch every 5 cards introduce no more new items than 200 cards of `mix` (same seed).
   - `release`: the item's state, `_failRun`, set-aside and introduced count are as before the card was issued.
   - Stored: `{"mode":"words","scripts":["arab"]}` round-trips; `review` is saved as the mode before it; a missing key, `{}`, an unknown mode and a `practicePreferences` record all give `mix`, all.
2. `early_cards_test.dart`:
   - A legible early recall leaves `card` equal field by field, 10 times in a row on one day and across 5 days.
   - One early miss changes nothing and queues a recheck after at least 3 cards; a legible recheck changes nothing; an illegible recheck gives the card that a due Again at that time gives.
   - A due review written in any mode gives the same card as today (golden values from `scheduling_test.dart`).
   - A first attempt in a new facet creates that facet card and leaves the main card.
3. `director_test.dart` (the `Director` alone):
   - Strain: the three "reached by" rows of D7; the outlier rule; halving at a new round.
   - A scripted round of 30 clean cards: 2 opening, then build targets 0.90, 0.87, 0.84, 0.81, 0.78, 2 peaks, the next build from 0.87, 2 closing.
   - Two misses in a build: relief on the next card, at least 2; 4 relief cards without calm: gentle for the rest of the round.
   - `wantsMore` after two calm waves with no card at or under 0.85; cleared by a miss.
4. `director_sim_test.dart` (the real planner, simulated learners; the `Learner` model of `level_and_pace_sim_test.dart` moved to `test/learning/helpers.dart`; fixed seed; 200 rounds of 30 cards per learner on the Arabic and Cyrillic decks, after 300 warm-up cards so that the estimate has settled; printed as a table, like the Lua run):

   | Simulated learner | Bar with the director on | And against the director off |
   |---|---|---|
   | struggling (known 0, slow learner, slip 0.15) | legible first attempts ≥ 75%; rounds with 3 or more misses in a row ≤ 10%; no round with 5 in a row; after 2 misses in a row the next card has the model shown or `p` ≥ 0.95 in every case | longest run of misses, mean: lower by at least 1/3 |
   | middle | legible first attempts 82% to 90%; rounds with 3 or more in a row ≤ 3% | not lower |
   | expert (known 0.9, quick, slip 0.03) | legible first attempts 86% to 95%; cards with `p` ≤ 0.85, or stretch cards, ≥ 20% of cards while any exists; never more than 5 cards in a row with `p` > 0.95 while a harder admitted card exists | share of such cards: higher |
   | every learner | each round's first 2 and last 2 cards are not new and have `p` ≥ 0.90 (or the model shown); every due review admitted at a round's start is issued in that round when they number 26 or fewer; the count of new items equals the run with the director off, ± 1 | |

   The bars are looser than the Lua table on purpose: the real planner has fewer cards to choose from than the simulation's pool. If a bar fails, change the rule or the number in the design first, then the test.

App (`test/app/`):

5. `practice_modes_test.dart` (replaces the mode parts of `practice_mix_test.dart`):
   - At 390×844, 844×390, 800×1280 and 1280×800: the eight stickers are on screen, none overlaps another, each tap area is at least 44×44, and no tap area covers a tappable widget of the page.
   - Tapping `practice-mode-words` on an untouched letter card shows a word card; the tally and the round count are unchanged; nothing was saved to any item state.
   - Tapping it on a card with ink keeps the card and its ink; the next card is a word.
   - `review` shows "0 / 10"; after 10 cards the summary; "another round" returns to the mode before.
   - With no acquired letter, `practice-mode-words` and `practice-mode-review` are disabled, with their labels.
   - Quick Settings: circling "only Arabic" keeps the Languages selection (`s.targets`) unchanged and the planner the same object; restart of the app restores the focus.
   - Semantics: the labels and selected states of D11; one announcement per switch.
   - A child profile: no mode stickers, no "practise:" row.
6. `practice_nav_test.dart`, `practice_wiring_test.dart`, `first_cards_test.dart`, `group2_fluid_flow_test.dart`, `view_models_test.dart`, `test/perf/idle_frames_test.dart`: updated for the moved stickers and the removed controls; idle frames stay at zero with the star drawn.
7. `feedback_presentation_test.dart`: `hardOne` draws the star and the line; a relief card draws nothing extra.

Screens: new captures for `docs/ux/` of Practice and the sheet at the four sizes.

## D16. Order of building, and later

First release, in this order (each step leaves the app working):

1. Early cards and the schedule (D5). It protects today's early reviews too.
2. The focus in the planner and in storage (D1 to D4), behind the old controls.
3. Stickers, the Quick Settings rows, the run pages (D11); the old controls go.
4. The director (D6 to D9) behind `DirectorConfig.on`, off until the simulated bars pass.
5. The star, the round-end lines (D10).

Later, each needing its own short design:

- `tricky`: 10 cards of look-alike pairs and the weakest items, from Quick Settings only. Look-alikes asked side by side are told apart better (R§2.6), but a whole mode needs more pairs per script than the packs list today.
- `by ear`: dictation only. Needs the voice, and words with audio in every pack. No direct evidence was found for or against it (R§2.7).
- A calm copy page: free copying of a text, never graded into a schedule. Copying asks less of memory than writing from memory (R§2.4), so it is for pleasure and for the hand, not for the schedule.
- "Best of this round": the learner's own best attempt shown at round end, and the first attempt at the same letter beside it.
- A personal-best pace line on the Progress page. No clock on the card.
- The measured `p` (D6) replacing the three constants.

## Interfaces with find-your-level

| This change needs | From find-your-level |
|---|---|
| `successChance(Card)` | the estimate; D6 is the fallback |
| "may a new item be introduced now?" | its gates, as `_gatesOpen` and `_freshRoom` are today |
| nothing else | placement cards pass through untouched and send the director no signal |

| This change gives | To find-your-level |
|---|---|
| `Director.wantsMore` | evidence that nothing admitted is hard for this learner |
| `ItemState.record(schedule: false)` | early cards that do not move FSRS; whether they count toward mastery is its choice |
| `PracticeFocus.admits` | the set of cards a limit or gate should count within |

Both changes edit `session_planner.dart` and `pacing_config.dart`. This one removes three fields from `PacingConfig` and adds none.

## Risks and open points

- **The estimate may be poor.** The director is only as good as `p`. Strain corrects an estimate that is too high (the simulation's struggling learners), but an estimate that is too low makes rounds too easy with no signal except `wantsMore`. Task 6.4 measures calibration on the learner's own attempts.
- **Too few cards to choose from.** A beginner with 4 letters has no band to speak of. The director then changes little, and D8 rule 1 still holds. The simulated bars are for learners with at least 20 items.
- **Reordering due reviews** inside a round is assumed harmless (same day). Rule 4 keeps them inside the round.
- **Moving `start` and `so far` to the bottom** changes a habit and every screenshot. If the user prefers them on top, six stickers of 50 px fit the phone only without `mix`, and then leaving a mode means tapping it again.
- **Languages outside a focus can wait a long time.** By choice (D2 rule 3). The round-end note is the only guard.
- **One user.** Nothing here is measured on people. The numbers are starting values.

## D16. As built: what the real planner changed (2026-12-28)

The Lua run (R§7) picked from an unlimited pool. In the real planner on the Arabic and Cyrillic decks (`test/learning/director_sim_test.dart`, simulated learners, 6 seeds of 50 counted rounds each) the first version did worse than no director for the two weaker learners. What was changed, and is now the rule where it differs from D7 to D9:

1. **Slow means slow for this learner** (D7): more than 1.5 times both the expected time and the median of their last 20 legible answers. A slow hand otherwise never became calm, and got relief without end.
2. **The estimate follows the learner**: the chance of an unaided card is multiplied by a running hit rate (0.75 to 1.05), and a word is no surer than its letters together.
3. **What is due, and the last steps of a letter being learned, are always allowed in a build while calm.** Holding them for the peak cost new letters.
4. **Relief shows the model** when the hit rate is under 0.95: from memory, such a learner slips on letters they know as well. A due review is never spent on this. Relief is also given in a gentle round.
5. **One closing card, not two.** Two cost about a fifth of the words learned.
6. **Stretch order**: look-alike pair, longest new word, then (only with nothing left to learn) a known word asked another way, then a speed strip.
7. Only relief may leave the chosen mode, and only while strained.
8. "that was a hard one" needs a look-alike pair or a chance of 0.85 or less: a long word that is easy for an expert is not called hard. It is an ordinary excellent note, not an extra star.

| Simulated learner | Director | Legible first attempts | Rounds with 3 or more misses in a row | Hard card right after two misses | Hard cards | New letters | Items acquired |
|---|---|---|---|---|---|---|---|
| struggling | off | 83.7% | 8.7% | 71 of 190 | 25.4% | 182 | 395 |
| | on | 85.0% | 4.0% | 6 of 173 | 31.2% | 186 | 356 |
| middle | off | 89.6% | 3.0% | 39 of 102 | 17.5% | 252 | 1305 |
| | on | 90.1% | 2.3% | 0 of 97 | 24.0% | 241 | 1258 |
| expert | off | 94.7% | 0.7% | 7 of 25 | 3.1% | 395 | 489 |
| | on | 91.4% | 1.3% | 1 of 47 | 21.7% | 390 | 453 |

**Together with `find-your-level`** (the build that ships; same test, same seeds). Letters now refill one by one and are reviewed in words, which already smooths much, so the director adds less evenness and costs only the struggling learner:

| Simulated learner | Director | Legible first attempts | Rounds with 3 or more misses in a row | Hard card right after two misses | Hard cards | New letters | Items acquired |
|---|---|---|---|---|---|---|---|
| struggling | off | 85.2% | 5.3% | 73 of 164 | 29.2% | 253 | 394 |
| | on | 85.6% | 4.3% | 2 of 156 | 31.8% | 242 | 326 |
| middle | off | 90.8% | 2.3% | 48 of 76 | 17.8% | 390 | 530 |
| | on | 90.0% | 1.7% | 1 of 93 | 34.3% | 390 | 530 |
| expert | off | 95.2% | 0.3% | 5 of 17 | 0.0% | 35 | 391 |
| | on | 91.4% | 0.3% | 1 of 32 | 20.5% | 36 | 531 |

The struggling learner acquires 17% fewer items for the relief; shorter relief cost more still. The test holds it to at least 78% of what the plain order gives, the other two to 95%.

The first table: the gain is real but much smaller than the Lua run suggested, since the planner already backs off after misses; the price is 4% to 10% fewer items acquired in the same number of cards. The bars of D15.4 were replaced by the ones in the test. All of this is about made-up learners.
