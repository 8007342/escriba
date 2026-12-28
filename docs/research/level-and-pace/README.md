# Finding a learner's level fast, and pacing each learner

Status: research, measurements and a proposal (2026-12-28). No file under `lib/` is changed here.
The proposal is the OpenSpec change `openspec/changes/find-your-level`.
This note extends `docs/research/placement-and-progression.md` (2026-11-29); what that note already
covers (adaptive testing, Elo, the 85% rule, the never-empty queue) is not repeated.

Labels: **[M]** measured here with simulated learners, **[E]** published evidence, **[J]** our judgement.

**Every learner in this note is simulated.** The numbers compare planner rules with each other on the real
decks. They do not say how many cards a real person needs.

## 1. What the owner reported

- Progress lives on one device. On a new device they start from zero and want to be back at their level fast.
- Not everybody starts from zero. Fast learners, people who know the script and people who need more time
  should be told apart, and the fast ones moved faster.
- Every round opens with letters again, and progress feels slow.
- With one language selected, progress seems slower than with several.

## 2. The simulation

`test/learning/level_and_pace_sim.dart` (the learners; its three test files hold the tables and the limits):

```
flutter test --no-pub -j 2 test/learning/level_and_pace_tables_test.dart
```

It drives the real `SessionPlanner` on the real decks, as the app does: rounds of 30 cards, two rounds a
day, a new planner each day or when one ends. Five seeds per row; cards are capped at 900 (15 days).

| Simulated learner | Knows beforehand | One assisted card makes a letter recallable | Time vs expected | Good answer refused |
|---|---|---|---|---|
| complete beginner | nothing | 40% | 1.35× | 7% |
| quick beginner | nothing | 70% | 1.0× | 4% |
| slow learner | nothing | 22% | 2.0× | 14% |
| half-knower | the first half of each script | 50% | 1.1× | 6% |
| patchy knower | two letters of every three | 50% | 1.1× | 6% |
| returning expert | everything | n/a | 0.8× | 6% |

"Good answer refused" stands for slips and for the grader's false negatives together. A letter learned
today is forgotten overnight with a chance of 5% to 25%, by learner. Scripts: Russian alone (33 letters,
238 words), and Russian, Arabic and Hebrew together (106 letters).

Columns used below: **@300** letters acquired after 300 cards. **All** cards until every letter of
Russian is acquired. **Placed** cards until 90% of the letters known beforehand are credited. **Wrong**
letters credited that the learner did not know. **Flat** longest run of cards without a new letter while
letters were left. **Run** longest row of letter-alone cards a day opened with. The full tables are in
`baseline.txt` (today) and `proposal.txt` (prototype); the header is explained in the test file.

## 3. Today's numbers **[M]**

| Simulated learner | Scripts | @300 (Russian) | @300 (all) | All | Placed | Flat | Words in first 300 |
|---|---|---|---|---|---|---|---|
| complete beginner | 1 | 17.0 | 17.0 | over 900 | | 333 | 56% |
| complete beginner | 3 | 6.8 | 20.2 | over 900 | | 167 | 42% |
| quick beginner | 1 | 14.0 | 14.0 | over 900 | | 339 | 69% |
| quick beginner | 3 | 8.8 | 25.8 | over 900 | | 106 | 31% |
| slow learner | 1 | 11.6 | 11.6 | over 900 | | 348 | 27% |
| half-knower | 1 | 21.0 | 21.0 | over 900 | 88 | 575 | 70% |
| patchy knower | 1 | 18.0 | 18.0 | 744 | 678 | 262 | 69% |
| returning expert | 1 | 33.0 | 33.0 | 164 | 154 | 33 | 70% |
| returning expert | 3 | 20.2 | 58.0 | 508 | 480 | 38 | 46% |

The owner's two observations show up:

- **One script is slower than three.** The quick beginner has 14.0 letters after 300 cards with one
  script and 25.8 with three (54%).
- **Progress stalls.** With one script every simulated beginner meets a stretch of more than 330 cards
  without a single new letter, and the quick beginner does not finish 33 letters in 900 cards.

The app asks nobody what they know (`askPlacement` is never set outside tests), so the **returning expert
starts at a trace of the first letter** and needs 154 cards for one script, 480 for three.

When the placement question is asked (it exists, switched off), the expert is placed in 2 cards. But the
probe credits whole teaching groups: the half-knower gets 4 letters they do not know, and the patchy
knower gets all 33 letters in 3 cards, 11 of them wrong.

## 4. Why: the causes, measured **[M]**

The planner was instrumented in a copy (`prototype-lib.patch`) to count, for each card it picks, why no new
letter may come. Quick beginner, one script: new letters were open on 3% of the picks. The recall-accuracy
gate was closed on 89% of them.

### 4.1 A loop between "I don't know", words and the accuracy gate

1. A legible word raises the letter estimate θ at half weight (`ScriptProficiency.update`, `Elo.wordLetterWeight`).
   Words are rated as hard as the last letters (b 1.6 to 3.1), though they hold only letters the learner
   has acquired. After about 15 words θ says the learner probably writes the next letters.
2. So the next new letters come **probe-first**: write it from memory, or tap "I don't know this one".
   A beginner taps.
3. That tap is stored as a failed recall with the gate flag (`ItemState.record`, `probe || acquired`).
   Four such answers among the last 20 gated recalls close the 85% gate (`_gatesOpen`).
4. With the gate closed the queue is never empty, because words fill it. Only recalls of letters refresh
   the gate window, and letters come due days later. The session is words only until then.

This is the main cause of slow progress, and it hits one script harder: words open after three acquired
letters per script, which one script reaches at card 28 and three scripts at card 60.

| Change, quick beginner, one script | @300 | All | Flat |
|---|---|---|---|
| today | 16.6 | over 900 | 425 |
| "I don't know" is not a failed review (F1) | 30.6 | 320 | 60 |
| words do not move θ (F2) | 19.8 | over 900 | 281 |
| F1 and F2 | 29.8 | 320 | 58 |

(Run before the word model of the simulation was refined; today's row is 14.0 in the final table.)

### 4.2 The batch must be acquired whole

A batch of 4 new letters opens only when every letter of the last batch is acquired and every letter
carried from an earlier session is too (`_gatesOpen`, `_maybeRollBatch`). One stubborn letter holds three
free places. Counting letters *being learned now* instead (a window that refills as soon as one is
acquired) took the complete beginner from 492 to 398 cards for all letters, and the longest stretch
without a new letter from 136 to 55 cards.

### 4.3 Placement credits groups, not letters

See section 3: wrong credit of 4 and 11 letters when the probe runs.

### 4.4 Reviews come first, one letter at a time

Due reviews are served before anything else until they are 70% of the session (`_nextRegular`). A word
only refreshes a letter that is already due (`ItemState.softCredit`), and by then the letter has been
asked alone. After a placement every placed letter is due within two days, so a day opens with a row of
10 or more letters alone (column Run in `baseline.txt`).

### 4.5 A second hand takes its cards from the letters

With Russian cursive on, 24% of the cards are in the second hand. Words keep their share, so the first
hand's new letters pay. Once 4.1 is fixed this becomes visible: 16.8 letters after 300 cards with the
second hand, 31.2 without.

### 4.6 A planner ends at 80 cards, in the middle of a round

`maxSessionCards` is 80 and a round is 30 cards. The third round of a sitting ends after 20 cards and the
next planner starts over (batch of 4, ladders one rung down). With four rounds a day, 8 or 9 rounds of 30
ended early. Raising the cap to 240 removed the short rounds but not the stall (still over 900 cards).

## 5. What the literature adds

Sources were opened on 2026-12-28. Most publishers are blocked from this machine, so "abstract" means the
abstract was read in the OpenAlex or Semantic Scholar record for the DOI, not on the publisher's page.

| Source | Read | What it supports |
|---|---|---|
| Koedinger, Carvalho, Liu, McLaughlin (2023), *An astonishing regularity in student learning rate*, PNAS 120(13). https://doi.org/10.1073/pnas.2221311120 | abstract | Across 27 datasets learners differ mostly in what they know at the start (about 55% to 75% first-try accuracy), and very little in how much each practice opportunity adds (about 2.5 points). **Placement matters more than a per-learner pace.** |
| Murre, Dros (2015), *Replication and analysis of Ebbinghaus' forgetting curve*, PLoS ONE 10(7). https://doi.org/10.1371/journal.pone.0120644 | abstract | Savings: relearning takes less time than first learning. |
| MacLeod (1988), *Forgotten but not gone*, JEP:LMC 14(2). https://doi.org/10.1037/0278-7393.14.2.195 | abstract | Items neither recalled nor recognised after 1 to 10 weeks were still relearned better than new ones. A returning learner is not a beginner even for what they miss. |
| Krakauer, Ghez, Ghilardi (2005), J. Neurosci. 25(2). https://doi.org/10.1523/JNEUROSCI.4218-04.2005 | abstract | Savings in a motor task a day later. |
| Richland, Kornell, Kao (2009), JEP:Applied 15(3). https://doi.org/10.1037/a0016496 | abstract | A test before teaching beat extra study, even counting only the items failed on that test. |
| Kornell, Hays, Bjork (2009), JEP:LMC 35(4). https://doi.org/10.1037/a0015729 | abstract | A failed attempt to retrieve, followed by the answer, beat reading alone. Asking first costs a beginner little. |
| Pan, Carpenter (2023), Educ. Psychol. Rev. 35(4). https://doi.org/10.1007/s10648-023-09814-5 | abstract | Review: pretesting often helps when the answer follows; the size varies. |
| Kalyuga, Ayres, Chandler, Sweller (2003), *The expertise reversal effect*, Educ. Psychologist 38(1). https://doi.org/10.1207/S15326985EP3801_4 | abstract | Guidance that helps novices can hold back people who know. Tracing a known letter is such guidance. |
| Mettler, Massey, Kellman (2016), JEP:General 145(7). https://doi.org/10.1037/xge0000170 | abstract | Scheduling from response time and accuracy beat fixed schedules. Speed is a usable signal beside accuracy. |
| Maris, van der Maas (2012), Psychometrika 77(4). https://doi.org/10.1007/s11336-012-9288-y | abstract | A scoring rule with time and accuracy has a sound model behind it. Escriba's `attemptScore` is of this kind. |
| Baker, Corbett, Aleven (2008), ITS 2008, LNCS 5091. https://doi.org/10.1007/978-3-540-69132-7_44 | metadata only | Slips and guesses are estimated per action. One refused answer is weak evidence. |
| Duolingo half-life regression data, https://github.com/duolingo/halflife-regression | read | Practice records are kept per lexeme, not per exercise: credit goes to the parts of what was practised. |
| FSRS, *The Algorithm*, https://github.com/open-spaced-repetition/awesome-fsrs/wiki/The-Algorithm | read | A successful review never lowers stability, and an early one at high recall adds little. Reviewing a letter inside a word cannot harm its schedule. |
| Shea, Morgan (1979), JEP:HLM 5(2). https://doi.org/10.1037/0278-7393.5.2.179 | abstract | Mixed order of motor tasks: better retention than blocked. |
| Ste-Marie, Clark, Findlay, Latimer (2004), J. Motor Behavior 36(1). https://doi.org/10.3200/JMBR.36.1.115-126 | abstract | The same for handwritten letters, in children. |
| Wiley, Rapp (2021), Psychological Science 32(7). https://doi.org/10.1177/0956797621993111 | abstract | Adults learning new letters by hand learned faster and generalised more than by typing or looking. |
| QR code capacity, https://en.wikipedia.org/wiki/QR_code | read (pointer) | Version 40, level L: 2,953 bytes. |
| MDN: `<a download>` https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/a , `navigator.share()` https://developer.mozilla.org/en-US/docs/Web/API/Navigator/share , `showSaveFilePicker()` https://developer.mozilla.org/en-US/docs/Web/API/Window/showSaveFilePicker | read | A file download works everywhere; sharing a file and the save picker have limited availability. |

Not reachable: the Duolingo Birdbrain post, Kelly et al. (2015) on "N correct in a row", Klinkenberg et al.
(2011) beyond metadata, Corbett and Anderson (1995) (publisher error), Settles et al. (2020) beyond the
abstract. Nothing was found that compares letters learned inside words with letters learned alone for
adult learners of a second script, and nothing on dead bands in adaptive practice.

**Only our judgement [J]:** that a first-try legible recall of a letter never taught here means prior
knowledge (an inference from savings and from Koedinger et al.); that writing a letter inside a word is
as good a review as writing it alone; every threshold in the proposal.

## 6. Answers

### 6.1 Placement

**Ask by doing, then confirm in words, and credit only what was written.**

1. A script with no progress opens, for an adult, with the placement probe that exists: one letter to
   write from memory, with "I don't know this one" beside it. A beginner taps once and is taught as
   today (one card; "I don't know" is not tested again). Passing moves the probe on over the teaching
   groups as today (at most 8 cards).
2. The probe no longer credits groups. The letter written is placed. The other letters at or below the
   level found are **presumed**.
3. Presumed letters are confirmed by **words**: the word that holds the most presumed letters, written
   from memory. The word grader already judges each letter (`WordGrader._fromLetters`); the verdict per
   letter is passed on. Every presumed letter written legibly is placed. The simulated returning expert has
   all 33 Russian letters after 20 cards, the probe included.
4. A presumed letter missed in a word is asked once alone. Legible: placed (one refused answer by the
   grader costs one card). Missed again: taught the ordinary way, starting with a trace.
5. Two presumed letters missed in one teaching group: the rest of that group is presumed no longer.
   Nothing has to be undone, because nothing was credited unseen.
6. The existing safeguards stay: a placed letter is reviewed within two days, a lapse on that review
   drops it to cover-write-compare, two lapses in a group lower θ.

| Simulated learner, one script | Placed today | Placed with the prototype | Wrong credit |
|---|---|---|---|
| returning expert, not asked | 154 cards | 12 cards (all 33 letters in 20) | 0 |
| returning expert, three scripts | 480 | 25 (106 letters in 300 cards; today 58) | 0 |
| half-knower | 88 | 8 | 0 |
| patchy knower | 678 | 162 | 0 (today, when asked: 11) |
| Hebrew, Hangul expert | 218, 496 | 18, 56 (Arabic: 13) | 0 |

- **Latin look-alikes [J].** Russian а о к м т е are written by anyone who writes Latin. Such a beginner
  should pass the first probe and get them through two or three words instead of tracing each. This is
  not in the tables: the simulated beginners know no letter at all.
- **Self-report.** Not needed. The question page stays available; "I can write it" then presumes every
  letter at once (13 cards for all 33).
- **A returning learner on a new device** differs from a new one only in what they know, and that is
  what the probe finds. What is lost for good is the review history: placed letters start with a short
  interval and earn their long ones again. Section 6.5 has the option that keeps the history.
- **Second hand.** A letter placed in the first hand may start in the second hand the same day (already
  so for placed letters). Letters of the same shape need one recall there, as today.
- **Arabic.** A letter written legibly in a joined form inside a word places the letter. The joined forms
  themselves stay tracked through words as today, and stroke guidance is untouched: a knower who wants
  it still gets the model on any card.

### 6.2 Pace signals

What tells the three learners apart, and what the app does with it:

| Learner | Signal | Observations | What follows |
|---|---|---|---|
| Knows the script | First-try legible recall of letters never taught here (probe, sweep words) | 1 per letter; 2 misses end a group | Placement (6.1) |
| Learns fast | A batch acquired with every first try legible, at 1.2× the expected time or less (exists) | one batch | The window grows by one, up to 8; the session limit by 4, up to 24 (exists). New: the window refills as soon as a letter is acquired |
| Needs more time | A drop-back; three failures of one letter; session accuracy under 70% (all exist) | 1 to 5 cards | The window shrinks by one, down to 3; the letter is set aside for the day; no new letters |

Changes proposed: "I don't know" on a probe is no longer counted against the learner (4.1), and the
window refills letter by letter (4.2). That is what moved the simulated quick beginner from 14.0 to 31.2
letters in 300 cards.

**A separate pace level per learner was built and measured, and is not proposed.** It kept the last 8
first recalls after teaching and the last 8 first reviews on a later day, and switched a learner to a
gentle path (no jump to recall after one good trace, window of 3) at 2 of 8 or fewer. In the simulation
it cost the complete beginner a third of their progress (all letters in 615 cards instead of 398) and
took the slow learner's failures only from 25% to 23%. Koedinger et al. point the same way: learners
differ in where they start far more than in rate. Keeping the window size between sessions was also
tried; the difference was inside the noise of five seeds.

- **Writing time against the learner's own baseline** stays what it is: it opens shortcuts (rung skip,
  cruising) and never counts against anyone. A slow writer is not a slow learner.
- **Flapping** is avoided by the rules there are: the window moves one step per batch, and the cruising
  zone needs 6 recalls in its window.
- **Slowing down kindly [J]:** fewer letters at once, never fewer kinds of card; no label, no message;
  an item that keeps failing rests until tomorrow and the next one comes. For the simulated slow learner
  the proposal changes nothing (11.6 letters at 300 cards before and after) and a third of their rounds
  still end early in a closing run. That is an open point, shared with the change `practice-modes`.

### 6.3 Why one language was slower

Section 4.1, then 4.2 and 4.5. After the fixes one script reaches 84% of the letters three scripts reach
together in 300 cards (quick beginner: 31.2 against 37.0; today 54%). The rest is the word share: one
script gets its words at card 32 and three scripts at card 73, and words take 45% to 48% of the cards
with one script against 22% to 32% with three. Capping words at a third while letters are left was tried
and moved little; it is left to `practice-modes`.

### 6.4 Round openings

A due letter is reviewed inside a word when a word holds it:

- Among the words whose letters are all acquired and which are written from memory, take the one with
  the most due letters (ties: the shorter).
- Each due letter in it that is written legibly is reviewed with its own schedule. A letter not legible
  is asked alone next; only that answer can count as a lapse.
- Letters no word holds are asked alone as today.

Simulated expert after placement: letter-alone reviews fall from 13% of the first 300 cards to 0%, and a
day no longer opens on a row of 10 letters (0). Beginners' days still open with the letters they are in
the middle of learning; those are lessons, not reviews.

### 6.5 Carrying progress between devices (option, not in the build)

| Way | Cost | Privacy | Limit |
|---|---|---|---|
| **A file.** Settings already export everything as JSON (`AppServices.exportJson`). Missing: an import that reads the file into the repository | Small: one button, a file input, version check, replace or merge | The file goes where the learner puts it; nothing leaves the device otherwise | The learner must move a file |
| **A QR code or a typed code** | Medium: a compact summary and a scanner (camera permission) | Shown on one screen, read by the other | 2,953 bytes at most: enough for a state and a due date per letter of one or two scripts, not for the history |
| Sign-in and a server | Large | Needs an account and storage | Out of scope |

The file is the only one worth building, and it restores the review history too. With placement as in
6.1 a learner without the file is back at their level in 12 to 60 cards per script.

## 7. Tried and dropped **[M]**

| Idea | Result in the simulation |
|---|---|
| A pace level per learner (gentle, steady, quick) | No gain for the slow learner, a loss for the complete beginner (6.2) |
| Keep the window size between sessions | Inside the noise |
| One ladder session per sitting instead of per planner | Inside the noise |
| Words at most a third of the cards while letters are left | Inside the noise |
| Session cap of 240 cards instead of 80 | No short rounds, slightly fewer letters; the stall stays |

## 8. Risks and what the simulation cannot say

- The simulated learners have one constant learning rate each and no fatigue. Real answers decide the
  thresholds; they are all in `PacingConfig`.
- Removing the loop of 4.1 lets more new letters through. The other brakes stay (window, session limit,
  stop-new rule, accuracy of real reviews). The simulated beginners' share of refused answers did not
  rise (13% to 24% of the first 300 cards before, 12% to 19% after). The knowers' share rose, because
  they are now asked for letters they do not know: half-knower 10% to 13% with one script, 7% to 18%
  with three. This is the change to watch first on real use.
- Words as probes depend on the word grader telling letters apart. Where it judges a line as a whole and
  the word is not legible, no letter is credited and none is blamed.
- Japanese (262 items in three packs): the level the probe finds can be far too high, because a short
  hiragana word passes the word position. The two-misses rule then takes the groups away one by one
  (failures 14% of the first 300 cards, against 7% today). A probe position per pack would be better.
- The patchy knower is placed in 162 cards, not 12: after two misses a group is no longer presumed and
  its other letters are asked one at a time.

## 9. Files

- `README.md`: this note.
- `baseline.txt`, `proposal.txt`: the two tables, same rows.
- `prototype-lib.patch`: the prototype, as a patch on `lib/learning` at commit 0e811e6. Research code with
  switches (`Proto`); the change describes the real edits. The switches `pace`, `keepBatch`,
  `sameSitting` and `lettersFirst` are the ideas of section 7.
- `prototype-sim.patch`: what the simulation needs to drive the prototype (per-letter verdicts, "I don't
  know", the counters, the ablation table).
- `test/learning/level_and_pace_sim_test.dart`: the simulation. Its group `find-your-level` holds the
  acceptance numbers and is skipped until the change is built.
