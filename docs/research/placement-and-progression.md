# Escriba: placement, fast progression and a never-empty Practice tab

What changed since (asking first, presumed letters, reviews in words): `docs/research/level-and-pace/README.md`.

Status: research + proposal (2026-11-29). No production code or spec is changed here.
Labels: **[E]** published evidence (cited), **[E~]** evidence from a neighbouring field or a secondary source,
**[P]** our proposal (numbers are starting values to tune on real data).

Field report that started this:

> "Once I passed all the exercises for the first few letters the Practice tab stopped, and there was no
> more progress, and no more activities to follow up."
> "Even if a user wipes their saved progress we should be able to tell by their proficiency in the earlier
> lessons … and quickly move them onto words and sentences … Anonymous users might jump in, play a few words
> and learn a few characters; we'll want to find their level quickly."

---

## 1. Diagnosis: why Practice ran dry

Repro: `test/learning/practice_stall_test.dart` (two tests, skipped by default; run with
`flutter test --run-skipped test/learning/practice_stall_test.dart`). Both fail on `integration` @ c12ba43.

### 1.1 Root cause: a session ends the moment its 4 new items are acquired, and nothing starts another

1. **Per-session new-item cap.** `PacingConfig.newItemsAdult = 4` (`lib/learning/pacing_config.dart:146`),
   enforced in `SessionPlanner._gatesOpen` (`lib/learning/session_planner.dart:296`) against `_introduced`,
   which belongs to one planner instance (`session_planner.dart:135`). Spec: mastery-pacing `spec.md:45`
   ("at most 4 new items for adult profiles").
2. **Acquired items are not due for days.** The FSRS wrapper has no learning steps
   (`lib/learning/scheduling.dart:315-325`), so an item acquired in the session gets its first review days
   later; `ItemState.isDue` (`lib/learning/item_state.dart:35`) is false for the rest of the day.
3. **Empty candidate list ⇒ session over.** After the 4th item is acquired, `_candidates` finds no review, no
   learning item, and removes every fresh item because the gate is closed
   (`session_planner.dart:339-341`). `_nextRegular` returns null (`session_planner.dart:407-408`) and `next()`
   sets `_ended` (`session_planner.dart:232-236`). For a perfect learner that is **40 cards** (4 items × 10
   ladder rungs), well before the 80-card cap (`pacing_config.dart:154`). With the 7 default targets the 4
   slots go to 4 different scripts (one letter each), so the learner has seen "the first few letters".
4. **The UI never starts a new session.** `PracticeController._start()` runs only from the constructor, on a
   services signature change (targets, known languages, baseline present) or `pin()`
   (`lib/app/practice_controller.dart:62-67, 94, 101-109, 120-124, 131-158`). When `next()` returns null,
   `_show(null)` just logs "session finished" (`practice_controller.dart:188-190`) and the page shows a dead
   end: "nothing due today: well done!" with no action (`lib/notebook/pages/practice_page.dart:37-40`). Only
   a reload, a target change or a pin creates a planner with fresh `_introduced`.

Test 1 (`a perfect learner is not left without cards after four letters`) shows it: `introducedCount == 4`,
fewer than 80 cards, `isFinished == true` with 26 of 30 letters never shown.

### 1.2 Second cause: the 85% recall gate can deadlock until reviews fall due

`_gatesOpen` also requires `recentRecallAccuracy ≥ 0.85` over the last 20 recalls
(`session_planner.dart:300-302`, `lib/learning/stats.dart:7-18`, `pacing_config.dart:148-149`). The window
includes the **acquisition** recalls of the ladder, where first recalls are the hardest. One shaky first
recall per letter gives 4 failed of 16 = 75% and new items are blocked. Only recall attempts can raise the
figure, and with nothing due and nothing learning no recall cards are issued, so even a reload gives an
empty session until the first FSRS reviews come due days later. Test 2 (`one shaky first recall per letter
locks new letters until reviews fall due`) shows `p2.next() == null` an hour later. The "no due reviews"
rule (`session_planner.dart:340`, `hasReviews`) is a further block: any single due review hides every new
item until the backlog is cleared, which is fine, but combined with the session cap it lengthens the stall.

### 1.3 Third cause: there is no path to words or sentences in Practice

`learningItemsFor` (`lib/app/adapters.dart:43-74`) turns only catalog glyph items (letters, kana, characters,
strokes) into `LearningItem`s. Content tiers (`lib/learning/unlocks.dart:8-41, 77-103`) are evaluated only
for the Progress page (`lib/app/real_view_models.dart:291-300`); no planner candidate is a word. The data
exists: every letter has example words (`assets/content/*.json`, `examples[].text`) and
`assets/content/domains.json` has 22 domains / 220 words with per-language spellings and letter counts, plus
`shortWords`. So "words unlocked" is shown but never practised.

### 1.4 Aggravating: no fast path for proficient learners

Every new item costs demo + 2 traces + 2 copies + 2 cover-write-compares + 3 recalls = 10 cards
(`pacing_config.dart:155-158`, `lib/learning/mastery.dart:256-285`), whatever the learner already knows. An
item still learning at the end of a session restarts at trace in the next one
(`mastery.dart:134-139, 244-253`). A learner who already writes Cyrillic pays ~330 cards to reach words.
Pedagogy §3.6 already proposed adaptive batch growth (+1 per batch at ≥ 95% first-try accuracy, max 6); it
was not implemented.

---

## 2. What the research says

### 2.1 Adaptive testing finds a level in few items **[E]**

- CAT picks the next item from the current ability estimate; difficulty "fluctuates based on how the
  examinee has performed on previous items" (Duolingo English Test, 2PL IRT scoring) —
  [DET short whitepaper](https://s3.amazonaws.com/duolingo-papers/other/DET_ShortPaper.pdf),
  [DET scoring 2024](https://duolingo-papers.s3.amazonaws.com/reports/Duolingo_whitepaper_test_scoring_2024_v1.pdf).
- Duolingo's in-app placement test is adaptive, scores each answer right/wrong (partial credit was later
  explored), draws from several course sections, gets harder after correct answers, is designed for ~20
  questions and ends early after a run of misses —
  [Duolingo blog: partial credit placement](https://blog.duolingo.com/partial-credit-improvements-to-duolingos-placement-test/),
  [placement test (community wiki)](https://duolingo.fandom.com/wiki/Placement_test) [E~].
- Common stopping rule: SE(θ) < 0.30 (reliability ≈ 0.9); 0.25 and 0.30 both work in Rasch CATs —
  [JEEHP 2024](https://www.jeehp.org/journal/view.php?doi=10.3352%2Fjeehp.2024.21.18),
  [Stopping rules, nonuniform banks](https://pmc.ncbi.nlm.nih.gov/articles/PMC7518406/).
  Consequence (Rasch arithmetic): one binary item carries at most 0.25 Fisher information, so SE ≥ 2/√n.
  **10 items cannot get below SE ≈ 0.63 logits.** A 5–10-card probe therefore gives a coarse placement
  (± about one teaching group), which practice must keep refining. That is the right trade for a 1-minute
  probe; it is not a test.
- Information peaks at P(correct) = 0.5, so the probe should aim near 50% success, while practice aims higher
  (§2.4). A 1-up/1-down staircase targets 50%; transformed staircases track other points: 2-down/1-up
  70.7%, 3-down/1-up 79.4%, 4-down/1-up 84.1% (Levitt 1971) —
  [Levitt, Transformed up-down methods](http://bdml.stanford.edu/twiki/pub/Haptics/DetectionThreshold/psychoacoustics.pdf).

### 2.2 Elo for learners: fast, simple, local **[E]**

- Pelánek: Elo treats an answer as a match between learner skill θ and item difficulty b,
  P = σ(θ − b), both updated after every answer; it suits adaptive practice and low-stakes settings
  and performs close to more complex models —
  [Pelánek 2016, Computers & Education](https://www.fi.muni.cz/~xpelanek/publications/CAE-elo.pdf),
  [ScienceDirect](https://www.sciencedirect.com/science/article/abs/pii/S036013151630080X).
- Step size with an uncertainty function K(n) = α/(1 + βn), n = attempts; grid-searched α = 1, β = 0.05
  (adaptive practice of geography facts) or β = 0.06 (prior-knowledge paper); Elo estimates correlate > 0.99
  with joint estimation —
  [Papoušek et al., EDM 2014](https://www.fi.muni.cz/~xpelanek/publications/EDM14-adaptive-facts.pdf),
  [Nižnan et al., prior knowledge](https://www.fi.muni.cz/~xpelanek/publications/prior-knowledge.pdf),
  [Pelánek, time decay & Elo, EDM 2014](https://educationaldatamining.org/EDM2014/uploads/procs2014/long%20papers/21_EDM-2014-Full.pdf).
  The same line of work separates *prior* knowledge (global skill, for placement) from *current*
  knowledge of an item (PFA-style update) —
  [Pelánek et al., Elo-based learner modeling for the adaptive practice of facts](https://link.springer.com/article/10.1007/S11257-016-9185-7),
  [multivariate Elo](https://arxiv.org/html/1910.12581.pdf).
- Response time: Maths Garden scores each answer from correctness *and* time (high-speed-high-stakes);
  times are log-normal, so use log time; adding times speeds up convergence, but for correct answers their
  information is limited and wrong answers carry more —
  [CAE-elo](https://www.fi.muni.cz/~xpelanek/publications/CAE-elo.pdf),
  [Leveraging response times (UMUAI 2023)](https://link.springer.com/article/10.1007/s11257-023-09386-7),
  [Pelánek, response times & wrong answers](https://www.fi.muni.cz/~xpelanek/publications/las18-observational-data.pdf).
  Speed is "not a clean proficiency indicator" alone —
  [ACM TOCE 2022](https://dl.acm.org/doi/10.1145/3511886).
- Duolingo's Birdbrain: a logistic IRT-like model of learner ability × exercise difficulty, one SGD step per
  exercise; surprising results move estimates most; lessons are built at "Goldilocks" difficulty —
  [IEEE Spectrum](https://spectrum.ieee.org/duolingo) [E~].
- Half-life regression (Settles & Meeder 2016) models per-item memory for scheduling —
  [ACL 2016](https://aclanthology.org/anthology-files/pdf/P/P16/P16-1174.pdf). Escriba already has FSRS for
  this job; the lesson is the split: **one model for memory (when), another for ability (what next).**

### 2.3 Mastery criteria and knowledge tracing **[E]**

- BKT (Corbett & Anderson 1995): P(L0), P(T), guess, slip; mastery at P(L) ≥ 0.95 is the near-universal
  convention, 0.98 may predict later performance better —
  [Baker, BKT threshold](https://learninganalytics.upenn.edu/ryanbaker/edm25_short_bkt%20threshold_CR_final.pdf),
  [ERIC: how much mastery is enough](https://files.eric.ed.gov/fulltext/ED675652.pdf).
- Pelánek & Řihák: N-consecutive-correct ≈ EMA with α = 0.5 and threshold 1 − 0.5^N; the best N performs
  nearly as well as optimal BKT; criteria matter less than the data they get —
  [Experimental analysis of mastery criteria](https://www.fi.muni.cz/~xpelanek/publications/mastery-detection.pdf),
  [Analysis and design of mastery criteria](https://www.fi.muni.cz/~xpelanek/publications/nrhm-mastery.pdf),
  [Doroudi, hidden models of heuristics](https://link.springer.com/chapter/10.1007/978-3-030-52240-7_16).
  With a high P(L0) from placement, BKT reaches 0.95 after 1–2 correct answers; this is the formal reason a
  confident first recall may skip most of the ladder.

### 2.4 Difficulty balance **[E]/[E~]**

- "85% rule": for gradient-descent learners the optimal training error is ≈ 15.9% —
  [Wilson et al. 2019, Nat. Commun.](https://www.nature.com/articles/s41467-019-12552-4) (models and
  perceptual learning; extrapolation to handwriting is [E~]).
- Adaptive practice systems target ~75% success "in order to not frustrate learners"; a controlled study
  found ~65% target workable; harder practice can help learning but cut engagement —
  [Papoušek EDM 2014](https://www.fi.muni.cz/~xpelanek/publications/EDM14-adaptive-facts.pdf),
  [Impact of adaptive behaviour on motivation, AIED 2015](https://www.fi.muni.cz/~xpelanek/publications/aied15.pdf),
  [Impact of question difficulty on engagement and learning](https://www.fi.muni.cz/~xpelanek/publications/its-target-difficulty.pdf),
  [Should learners control difficulty?](https://www.fi.muni.cz/~xpelanek/publications/difficulty-adjustment.pdf).
- Drill ratio: incremental rehearsal intersperses ~10% unknown among ~90% known; interspersal beats
  all-unknown drill, and works when ≥ 50% is known —
  [Burns, drill ratio analysis](https://www.researchgate.net/publication/283134883_Empirical_analysis_of_drill_ratio_research_Refining_the_instructional_level_for_drill_tasks),
  [Incremental rehearsal (NCII)](https://charts.intensiveintervention.org/intervention/ToolView/?id=4fd5396d32448442).
  Escriba's ≥ 70% review share and 85% recall gate already sit in this band; the bug is what happens when
  the band cannot be filled, not the band itself.

### 2.5 Skip-ahead and scaffolding fade **[E]/[E~]**

- Expertise reversal: guidance that helps novices becomes redundant or harmful for more knowledgeable
  learners; assess expertise first; adaptive fading beats fixed fading —
  [Kalyuga, expertise reversal](https://www.researchgate.net/publication/225767816_Expertise_Reversal_Effect_and_Its_Implications_for_Learner-Tailored_Instruction),
  [special issue intro](https://link.springer.com/article/10.1007/s11251-009-9102-0).
  For Escriba: trace and copy are worked examples; a learner who writes the letter from memory should not
  be made to trace it.
- Khan Academy: learners may jump to a quiz/unit test when they know the material; mastery levels
  Familiar 50 → Proficient 80 → Mastered 100 move on quiz/test results; Course Challenge accelerates
  mastery; missing questions in practice never costs points —
  [Khan: mastery changes 2018](https://support.khanacademy.org/hc/en-us/community/posts/360023249611-Update-Mastery-Mechanics-Changes-September-2018),
  [Unit mastery](https://support.khanacademy.org/hc/en-us/community/posts/115001845151-Update-May-2018-New-Unit-Mastery-beta-testing).
  Learners repeatedly ask for an "I don't know" button on tests —
  [Khan forum](https://support.khanacademy.org/hc/en-us/community/posts/360076063931-Need-a-skip-question-or-I-don-t-know-on-Mastery-Challenges-and-unit-tests) [E~].
- Duolingo "Jump here?": a no-hints test over the skipped units lets a learner skip ahead —
  [community wiki](https://duolingo-fandom-com.translate.goog/wiki/Jump_here?%3F_x_tr_sl=en&_x_tr_hl=es&_x_tr_pto=tc&_x_tr_tl=es) [E~].

### 2.6 Words early, from known letters **[E]**

- Phonics programmes put words in front of the learner after the first handful of letters; decodable text
  uses only letter-sounds already taught; by the end of Letters and Sounds Phase Two (≈ 19 letters), 26
  high-frequency words are decodable —
  [Letters and Sounds](https://assets.publishing.service.gov.uk/media/5a7aa7b6e5274a34770e630c/Letters_and_Sounds_-_DFES-00281-2007.pdf),
  [WWC foundational reading guide](https://ies.ed.gov/ncee/wwc/Docs/practiceGuide/wwc_foundationalreading_040717.pdf),
  [Decodable text](https://en.wikipedia.org/wiki/Decodable_text).
  This argues for "words from acquired letters" as soon as 3–4 letters are acquired, not only after 80% of
  the first group.

### 2.7 What apps show when nothing is due **[E~]**

- Anki: Custom Study "increase today's new card limit" and "Review ahead" (not for repeated use); with
  learn-ahead 0 it shows the congratulations screen — the dead end we want to avoid —
  [Anki filtered decks](https://docs.ankiweb.net/filtered-decks.html), [AnkiDroid manual](https://docs.ankidroid.org/).
- Duolingo Practice Hub: daily refreshed targeted practice, mistakes review (≤ 10 questions); personalized
  practice inside each unit —
  [Duolingo practice hub guide](https://blog.duolingo.com/guide-to-duolingo-practice-hub/),
  [Ways to practice](https://blog.duolingo.com/ways-to-practice-in-duolingo).
- Memrise Speed Review: timed review of learned words, 6 s default —
  [Memrise product news](https://www.memrise.com/blog/product-news-oct21).

---

## 3. Proposed design **[P]**

Principles: Practice is never empty while content remains; placement costs at most ~1 minute per script and
zero cards for scripts the learner says they never wrote; speed only ever *helps* (pedagogy §3.5 "speed is
never a reason to fail").

### 3.1 Proficiency model: per-script Elo alongside FSRS

| Model | Granularity | Answers | Drives |
|---|---|---|---|
| FSRS (existing) | per item | when will this item be forgotten | review due dates, retrievability |
| Elo θ (new) | per script, with a tier offset | how far along the teaching order is this learner | placement, which new items, scaffolding level, probes, unlock gates |

- **Item difficulty prior** b_i from content (no server, so no population calibration): put every item on one
  position scale per script, letters → words → phrases → sentences: `b_i = −2.0 + 6.0 · pos_i`,
  `pos_i ∈ [0,1]` = rank in teaching order (letters take pos 0–0.6, short words 0.6–0.75, words 0.75–0.85,
  phrases/sentences 0.85–1.0). Adjust: +0.3 per stroke above the script median (Han), −1.0 for Cyrillic
  letters that look and sound like Latin (А, К, М, О, Т, Е), +0.5 for false friends (Р, Н, В, С, У, Х).
  Item b_i also gets a slow local update (K_item = 0.1) so items this learner finds hard drift up.
- **Score** of one graded attempt, s ∈ [0,1]: illegible → 0; legible → `s = 1.0` if time ratio ≤ 1.2,
  linear to `0.7` at ratio 2.5, floor `0.6` (the floor keeps "slow but right" a clear pass). Time ratio is
  against the novelty-adjusted expected time the planner already computes. Assisted levels discount the
  evidence: recall/probe weight 1.0, cover-write-compare 0.5, copy 0.25, trace 0.1, demo 0.
- **Update:** `P = σ(θ_s − b_i)`, `θ_s ← θ_s + w · K(n) · (s − P)`, `K(n) = 1.0 / (1 + 0.05·n)`
  (Pelánek α = 1, β = 0.05), n = graded attempts in the script, floor K = 0.15 so θ keeps moving.
  During a placement probe use `K = 1.2` fixed (we want fast, large moves; SE is reported separately as
  `1/√Σ P(1−P)` over probe items).
- **Tier offsets:** `θ_s,tier = θ_s + δ_tier`, δ starting at 0, updated only by attempts on that tier
  (K = 0.3). Lets a learner who knows letters but writes words slowly be placed right on both.
- **Coexistence rule:** for an item with an FSRS card, use FSRS retrievability R for "will they get it";
  for an item without a card, use Elo P. Elo never schedules reviews; FSRS never decides placement.
  Placed items (§3.3) get a card initialised from P.
- Storage: one small record per script (`θ`, `n`, tier δs, `placedAt`, `probeVersion`) next to item states.

### 3.2 Placement probe (per script, 3–8 cards)

**Step 0 — self-report, one screen, zero cards.** For each target script: "never written it" /
"a little" / "I can write it". Priors: θ0 = −2.5 / −0.5 / +2.0. "Never" skips the probe entirely and starts
the ladder at group 1 (most anonymous learners, so they lose no time). No answer (anonymous jump-in):
θ0 = −1.5 and probe only if the first two practice cards in that script are legible first-time recalls (§3.4).

**Step 1 — galloping search over teaching groups, then binary search.** Probe positions are the teaching
groups in order, then word tiers (`shortWords`, then domain words, then a short phrase). Each probe card is a
recall card: shows the sound/transliteration and meaning (words), no model, with a large
**"I don't know this one"** button (counts s = 0 and takes 1 s). Item per position: the most typical item of
the group (lowest b in the group, skipping Latin look-alikes, which inflate Cyrillic placement).

```
lo = −1 (known-passed), hi = None
g = start group from θ0 (never-probe: 0; "a little": group 1; "I can write it": first word tier)
loop (max 8 cards):
    card at position g; score s
    pass  = s ≥ 0.7 (legible, ratio ≤ 2.5)
    if pass: lo = g; g = (hi is None) ? min(2·g + 1, last) : ⌈(lo+hi)/2⌉
    else:    hi = g; g = ⌊(lo+hi)/2⌋
    confirm: a borderline pass (0.6 ≤ s < 0.7) or a first fail is re-tested with a second item of the same
             group before moving (two-item groups, majority wins)
    stop when hi − lo ≤ 1, or 2 consecutive fails at lo+1 (beginner), or 8 cards, or SE ≤ 0.7
level = lo  (last passed position)
```

Russian has 6 letter groups + 3 word positions = 9 positions: log₂ 9 ≈ 3.2, so 4–6 cards typical, 8 worst.
Han/kanji: positions are frequency bands of 8–10 characters (stage groups), same algorithm; for Han the
stroke groups count as one position (a learner who writes 人 knows the strokes). Kana: rows; probe rows あ,
か, さ, な, は, ま … and stop at the first failing row.

**Speed in placement.** A pass needs legibility; speed decides *how much* is credited (below). Speed is
judged against the learner's own Latin baseline × novelty factor (already in `expectedTime`), so slow
writers are not under-placed.

**Credit after the probe:**
- groups < level, and the passed group itself: items become **acquired (placed)** — state `acquired`,
  provenance `placed`, FSRS card created as if the first review was rated Good when the group's probe score
  was ≥ 0.85, Hard otherwise, but with the due date clamped to **≤ 2 days** so every placed item is verified
  by a real review soon ("trust but verify"). A placed item that lapses on that first review drops to
  cover-write-compare (not demo) and its group's credit is re-checked: 2 lapses in one group ⇒ θ_s −= 0.7.
- tier unlocks follow θ: words become available when level ≥ the first word position *or* the usual gate.
- the planner's first new items are the first unplaced group (level + 1), with the probed failing item first.

Re-probe on demand from the Progress page ("test out of this group" / "find my level again"), at most once
per script per day.

### 3.3 Accelerated advancement (inside practice)

1. **Probe-first introduction.** When a new item has Elo P ≥ 0.6 (or it is in a group after a placed group),
   present it first as a recall probe with "I don't know". Legible and ratio ≤ 2.0 ⇒ skip demo/trace/copy/
   cover-write-compare; the item needs **1 more interleaved recall** (gap ≥ 1) to be acquired (2 recalls
   instead of 3, BKT with high L0 reaches 0.95 after ~2 correct). Fail/"don't know" ⇒ normal ladder from demo
   (cost: one card).
2. **Rung skipping.** At trace or copy, a first-try attempt with shape ≥ 0.9 and ratio ≤ 1.2 jumps **two
   rungs** (trace → cover-write-compare, copy → recall). Otherwise the current counts stand. Children:
   skip one rung only.
3. **Learning items carried over** to a new session restart at the rung they reached minus one (not at
   trace) when their last attempt was legible (`mastery.dart:244-253` today resets to trace).
4. **Group credit ("test out of the rest").** When 4 of the first 5 items of a teaching group were acquired
   with first-try recall accuracy ≥ 90%, offer the remaining items of the group as recall probes in one run;
   each legible one is acquired (placed). Same rule at script level once θ_s exceeds the next group's mean
   b by ≥ 1.0 logit.
5. **Adaptive batch size.** Batch = 4 (adult) as now, +1 after a batch acquired with ≥ 95% first-try
   accuracy, max 6; −1 (min 3) after a batch that triggered drop-backs (pedagogy §3.6). Batches chain
   **within** a session: when the current batch is acquired and the gates hold, the next batch opens; session
   cap on new items: adult 12, child 4. (Spec change: mastery-pacing "New-item limits" says "per session".)
6. **Rolling difficulty control.** Over the last 10 graded cards: > 90% legible with median ratio ≤ 1.3 ⇒
   "accelerate" (open the next batch now, prefer probe-first, prefer word cards); 70–90% ⇒ steady;
   < 70% ⇒ existing stop-new + closing run. Target band 75–90%, centre ~85% (Wilson; Papoušek 75%; drill
   ratio 90% known). Scaffolding per item follows a 3-down/1-up rule (3 confident passes ⇒ one level less
   help; 1 fail ⇒ one level more), which tracks ≈ 79% success (Levitt).

### 3.4 Never-empty Practice queue

`SessionPlanner.next()` returns null only at the card cap or when the script has no content at all. The
controller starts a new round automatically, and the end-of-round page shows "another round" instead of
"nothing due today". Priority, recomputed per card (existing interleaving and ≥ 70% review share kept):

1. **Due reviews**, most overdue first (existing).
2. **Learning items** on their ladder (existing).
3. **New items / next batch** when gates hold (§3.3.5). Gates: previous batch acquired; recent recall
   accuracy ≥ 85% computed over **review and probe recalls only** (acquisition recalls excluded) with a
   minimum of 8 recalls before it can block; no overdue reviews.
4. **Words from acquired letters** (decodable words): `domains.json` words and item example words whose
   letters are all acquired-or-better, shortest first; available once ≥ 3 letters of the script are
   acquired (pedagogy §2.6), regardless of the 80% first-group gate. Han: two-character words of acquired
   characters; kana: words of acquired rows. Words feed Elo (word tier) and credit their letters as recall
   evidence (weight 0.5 each, no FSRS step).
5. **Early reviews / consolidation** of the weakest acquired items: lowest FSRS retrievability, items with
   recent failures, confusable pairs as contrast sets. These are recall cards; they feed FSRS (FSRS accepts
   early reviews; the stability gain is small) and the recall-accuracy window, so **a closed gate reopens by
   practising** instead of waiting days.
6. **Preview of the next group** when the gate is closed for accuracy reasons: demo + trace only of the
   next item, marked "sneak peek" (not counted as introduced, no ladder progress beyond trace).
7. **Speed drills**: "write it 3× quickly" on acquired items with median ratio > 1.5 (free level, no FSRS,
   no grade penalty; pedagogy §3.7).
8. **Other targets** when pinned to a script with nothing above: suggest unpinning.

Each round is 20–40 cards (adult; child 10–15). After a round: "another round" (default focus) or stop.

### 3.5 Fresh, wiped or anonymous profiles

- **Wipe/erase** (`learner-profile` "Export and reset"): all item states and θ go; on the next Practice visit
  the self-report screen and per-script probes run as for a new learner. A learner who wrote Russian
  yesterday answers "I can write it", gets ~5 probe cards and lands on words. Cost bound: 8 cards × number of
  scripts they claim; scripts marked "never" cost 0.
- **Anonymous jump-in, no onboarding:** start practice immediately with θ0 = −1.5. *Silent placement:* the
  first introduction in each script is probe-first (§3.3.1). Two legible first-time recalls in a row in a
  script ⇒ launch the gallop from group 1 inline (cards look like normal recall cards); one "don't know" ⇒
  stay at the ladder. So a beginner sees ordinary lessons, a proficient visitor is at words within ~6 cards.
- **Calibration** (`practice_controller.dart:131-141`) still runs first: the Latin baseline is what makes
  speed comparable. Keep it at 6 letters; the probe reuses it.
- Children: no self-report step (parent setting instead), probe max 5 cards, confirm every pass with a second
  item.

### 3.6 Parameter table

| Parameter | Value | Basis |
|---|---|---|
| Self-report priors θ0 | −2.5 / −0.5 / +2.0; anonymous −1.5 | [P] |
| Item difficulty prior | b = −2 + 6·pos; strokes +0.3/extra; Latin look-alike −1.0; false friend +0.5 | [P] |
| Elo K(n) | 1/(1+0.05n), floor 0.15; probe K = 1.2; tier δ K = 0.3; item K = 0.1 | Pelánek [E] + [P] |
| Score s | 0 illegible; 1.0 ≤ 1.2× expected → 0.7 at 2.5×; floor 0.6 | [P], time per Pelánek [E~] |
| Evidence weight by level | recall/probe 1.0, CWC 0.5, copy 0.25, trace 0.1, demo 0 | [P] |
| Probe pass | s ≥ 0.7; borderline 0.6–0.7 re-tested | [P] |
| Probe length | 3–8 cards/script (child ≤ 5); stop at bracket ≤ 1, 2 fails at bottom, SE ≤ 0.7 | CAT [E], SE bound [E] |
| Placed items | acquired (placed), Good if probe s ≥ 0.85 else Hard, due ≤ 2 days | [P] |
| Probe-first threshold | Elo P ≥ 0.6; acquire after 1 more interleaved recall | BKT [E] + [P] |
| Rung skip | first try, shape ≥ 0.9 and ratio ≤ 1.2 ⇒ +2 rungs (child +1) | expertise reversal [E] + [P] |
| Group test-out | 4 of first 5 acquired at ≥ 90% first-try ⇒ probe the rest | Khan/Duolingo [E~] + [P] |
| Batch size | adult 4 (3–6 adaptive), child 2 (2–3); chained; per session ≤ 12 / 4 | pedagogy §3.6 + [P] |
| Recall gate | ≥ 85% over last 20 review/probe recalls, min 8 before blocking | pedagogy [E] + [P] |
| Target band | 75–90% legible over 10 cards, centre 85% | Wilson, Papoušek, Burns [E] |
| Scaffolding staircase | 3-down/1-up (~79%) | Levitt [E] |
| Words available | ≥ 3 acquired letters, decodable words only | phonics [E] |
| Round size | adult 20–40 cards, child 10–15; auto next round | pedagogy §3.6 + [P] |

### 3.7 What has to change (for an OpenSpec change, not done here)

- mastery-pacing: "New-item limits" (per batch, chained, adaptive; recall gate over review recalls only),
  new "Placement" and "Accelerated acquisition" requirements, "Content unlocks" (words at 3 acquired letters
  or by placement).
- practice-session: "Never-empty queue" requirement with the priority list; rounds instead of a terminal
  "nothing due".
- content-ladder: word and sentence items as planner candidates (from `domains.json` and examples).
- learner-profile: per-script proficiency record; erase also clears it; re-placement after erase.
- Code: `SessionPlanner` (candidates, gates, rounds), `PracticeController` (restart rounds, probe flow),
  `practice_page.dart` end-of-round view, `adapters.dart` (word items), new `proficiency.dart` (Elo).
- Tests: un-skip `test/learning/practice_stall_test.dart`; add probe simulations (simulated learners with
  true level L place within ±1 group in ≤ 8 cards in ≥ 90% of runs; a total beginner spends ≤ 2 probe cards).

## 4. Open questions / what to measure

- Probe accuracy against later performance: share of placed items that lapse on their first review
  (target < 15%; above that, raise the pass threshold to s ≥ 0.8).
- Time-to-first-word for beginners and for proficient learners (target: proficient ≤ 2 min).
- Whether self-report is honest enough; if "I can write it" placements lapse > 30%, start the gallop lower.
- The ±0.6-logit floor of a 10-item probe means placement is a starting point; check that θ converges within
  2 rounds of practice.
