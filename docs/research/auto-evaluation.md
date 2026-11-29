# escriba: automatic checking, live feedback and speed as proficiency

Research report, 2026-11-29. It answers user feedback from a real stylus device:

> "after typing each letter I had to click on check, can we make that automatic after each stroke, but only grade
> when we think it's complete? Since we are trying to learn to write, speed is also important; as we write
> characters, and move on to words, and then sentences, speed should also be a factor to measure for proficiency."

Scope:
1. Detecting automatically that a glyph, word or sentence is finished.
2. Whether to give feedback per stroke or at the end of the item.
3. Speed as a proficiency measure.

The report ends with concrete algorithms and parameters (§4–§7).

Markers, as in [stylus-and-grading.md](stylus-and-grading.md):
- **[verified]**: I read the primary source or code.
- **[reported]**: from a secondary source, an abstract, a forum or a search summary.
- **[proposal]**: our own design, not evidence. Every number marked [proposal] is a starting value to tune from logged data (§7).

This is research only. No code or spec is changed by this document.

---

## 0. Where escriba is today

These points come from reading `lib/app/practice_controller.dart`, `lib/grading/*` and `lib/app/adapters.dart`.

- **Grading starts only from the check button.** The learner writes in the target slot and taps the inked "check". `submitAttempt()` then runs `s.grade(...)`, which does stage-0 raster/chamfer legibility with confusables, plus DTW and Hungarian stroke order when `RefStrokes` exist, plus quality. After that it records the outcome in the planner and FSRS and stores the attempt. `next()` advances.
- **Time is already measured correctly for auto-checking.** `writingTime()` runs from the first pen-down to the last pen-up, so any wait for a completion timer would not inflate the measured time.
- **Expected time** is `strokeCount × baseline secondsPerStroke × novelty` (1.5 falling toward 1.0). The baseline comes from calibration in a known script: letters per minute and seconds per stroke, clamped to 10–120 lpm.
- **Reference data available for completion detection:**
  - **Han (hans/hant), kana and kanji:** `strokeCount` in the content packs (88 / 88 / 105 hira / 106 kana / 51 kanji entries) and median stroke files under `assets/refs/`.
  - **Arabic, Cyrillic, Hebrew and Devanagari:** no stroke data. The stage-0 reference mask still knows the glyph's **dot count** (`ref.dots`, `dotComponents`) and its skeleton, so it knows its **connected components**.
- **Speed already counts in a few places.**
  - FSRS grade mapping: Hard means slower than 1.5× expected, Easy means within 1.0× expected.
  - Mastery needs a median time of at most 1.5× expected; fluent needs at most 1.2×.
  - Unlocks use 50% / 70% of baseline letters per minute.
  - Pedagogy rule: speed never *fails* an item ([pedagogy.md §3.5](pedagogy.md)).

  What is missing is a visible, per-tier proficiency measure that combines accuracy with speed.

---

## 1. How others decide a glyph is complete

### 1.1 hanzi-writer quiz mode: stroke count plus per-stroke matching, no timer [verified]

Source: `src/Quiz.ts` and `src/defaultOptions.ts` in [chanind/hanzi-writer](https://github.com/chanind/hanzi-writer).

- **Each pen-up is judged at once.** It is compared with the *next expected* stroke only, using `strokeMatches()` with `leniency` (default 1) and `averageDistanceThreshold` (default 350 in 1024² space).
- **Single-point strokes (taps) are ignored.** They do not count as a mistake.
- **Accept rule:** `isMatch || isForceAccepted || (isStrokeBackwards && acceptBackwardsStrokes)`. `acceptBackwardsStrokes` defaults to false.
- **On a miss:** a mistake is counted. After `showHintAfterMisses` misses on the same stroke (default **3**), the expected stroke is highlighted. `markStrokeCorrectAfterMisses` (default off) can force-accept the stroke.
- **Completion is exact:** `isComplete = currentStrokeIndex === strokes.length`. The quiz ends the moment the last reference stroke is matched; there is no idle timer. `highlightOnComplete` defaults to true.

**Takeaway.** When stroke data exists, completion is a *count* event, not a *time* event. The price is that hanzi-writer forces canonical order: a wrong stroke is rejected and never drawn. escriba grades order *leniently* (accepted alternative orders, warnings before the fluent stage), so it cannot reject strokes as they come. It can still use "all expected reference strokes are now covered" as its completion signal.

### 1.2 Skritter: per-stroke grading as you write [reported]

- **Marketing and reviews:** grading is real-time, per stroke, with instant correction of stroke order ([Play listing](https://play.google.com/store/apps/details?id=com.inkren.skritter.chinese&hl=en_US), [review](https://hanziexpress.com/learn/skritter-alternative)).
- **Settings:** there is a stroke-order strictness setting, and a "rawest squigs" mode with *no hints and no automatic grading*. That confirms automatic grading is the default and manual self-grading is the fallback.
- **Forum reports:** strokes that are not recognised can block the grading buttons until the character is complete ([forum](https://legacy.skritter.com/forum/topic?id=32367981)).
- No public description of the algorithm was found.

### 1.3 Handwriting input methods (Google, MyScript, Apple): pen-up idle timers [verified / reported]

- **Google patent WO2012159243A1, "User interface for handwriting inputs"** [verified, read the claims]. After pen-up, the UI waits for a timeout before it enters the recognition state. The claims say the timeout is "less than one second or is 0.75 seconds". Input *outside the writing panel* or a command key moves to recognition **immediately** ([patent](https://patents.google.com/patent/WO2012159243A1)).
- **Google patent US8116569B2** [reported]. The timer starts at pen-lift and resets whenever inking resumes ([patent](https://patents.google.com/patent/US8116569?oq=word+too+long+finish+input+handwriting)).
- **Google patent US20150169950A1, "Partial overlap and delayed stroke input recognition"** [verified]. It covers:
  - delayed strokes (the i dot, the t cross, a later correction), linked to an earlier partial letter when they fall inside its bounding box or start near its endpoints;
  - a 4 s example retention period, which may instead depend on "the user's typical writing speed";
  - word end detected from a break in input or a change in input location.

  ([patent](https://patents.google.com/patent/US20150169950A1/en))
- **Older pen-UI patents** [reported]. They describe prior-art pen-up timeouts of **2–5 s**, and the trade-off that a longer wait gives better accuracy but slower response ([US6493464B1](https://patents.google.com/patent/US6493464B1/en)).
- **MyScript iinkJS default configuration** [verified] ([DefaultConfiguration.js](https://myscript.github.io/iinkJS/docs/configuration_DefaultConfiguration.js.html)):
  - `triggers.exportContent: 'POINTER_UP'`: recognise on every pen-up, incrementally.
  - Alternative `'QUIET_PERIOD'` with `triggerDelay: 2000` ms.
  - On-demand export is also offered ([example](https://github.com/MyScript/iinkJS/blob/master/examples/non-version-specific/on_demand_exports.html)).

  This is the "recognise after every stroke, commit after a quiet period" pattern the user asked for.
- **Apple Scribble and the Chinese handwriting keyboard** [reported, anecdotal]. Users complain that complex characters get "converted" partway through. The suggested workaround is to keep the Pencil on the glass during pauses ([Apple Community](https://discussions.apple.com/thread/252322597)). This is the failure mode we must avoid: **a fixed sub-second timer fires early on complex glyphs and on slow beginners.**

### 1.4 Delayed strokes in Arabic and elsewhere [reported]

- **Arabic online recognition** treats dots and short marks as *delayed strokes*, typically written after the body of the word part. Systems either drop them during preprocessing or project them back onto the body. They are counted among the hardest parts of Arabic online recognition ([Biadsy et al. thesis](https://academiccommons.columbia.edu/doi/10.7916/D8RR26MR/download), [AOHR survey](https://www.researchgate.net/publication/318069211_Arabic_Online_Handwriting_Recognition_AOHR_A_survey)).
- **Our pedagogy already requires that delayed dots are not an order error** (spec: "Arabic delayed dots").
- **Consequence for detection:** an Arabic body without its dots is *expected* mid-attempt, so it must never be judged complete.

### 1.5 Pause lengths inside fluent handwriting [reported]

- **Kandel and colleagues (digitizer, adults):** inter-letter intervals of about **90 ms within simple syllables and up to ~155 ms** at complex or syllable boundaries ([Kandel, Álvarez & Vallée](https://wp.ull.es/calvarez/wp-content/uploads/sites/161/2023/09/Kandel-Alvarez-Valee_JEP.pdf), [Kandel & Spinelli 2010](https://www.gipsa-lab.grenoble-inp.fr/~sonia.kandel/Publications/Kandel%20&%20Spinelli%202010%20M&C.pdf)).
- **IMU-pen study:** pen-up time is about 32% of writing time in adults and 37% in children ([arXiv 2609.31666](https://arxiv.org/pdf/2609.31666)).
- **Tablet vs paper:** adults show longer in-air time on a tablet than on paper ([Gerth et al. 2016](https://pmc.ncbi.nlm.nih.gov/articles/PMC5018499/)).
- **No norm was found for novices writing an unfamiliar script.** Their pauses include looking at the model, recalling the next stroke and planning, which are far longer than fluent inter-letter intervals. **This is the reason to adapt the timeout to the learner's own measured inter-stroke gaps (§4.3), not to fix it.**

### 1.6 Word segmentation [reported]

- Online word segmentation relies mainly on **spatial gaps** (horizontal pen travel at lift-off, gap clustering), not on time.
- Thresholds trade over-segmentation against under-segmentation, and the context of the gap matters ([Word extraction from on-line text lines](https://www.researchgate.net/publication/224649390_Word_Extraction_from_On-Line_Handwritten_Text_Lines)).
- One older patent puts the word-break distance at about **0.5 × letter height**.
- **For escriba:** a word or sentence is written on a known ruled line against a known reference text, so we can use *how much of the expected extent is covered* instead of guessing segmentation.

---

## 2. Live per-stroke feedback or end-of-item feedback?

### 2.1 Evidence

- **Guidance hypothesis** [reported] ([Salmoni, Schmidt & Walter 1984](https://en.cognitivepsychology.com/Psychological_Knowledge_of_Results); [Winstein & Schmidt 1990](https://www.krigolsonteaching.com/uploads/4/3/8/4/43848243/reduced_frequency_of_kr_1990_winstein_schmidt.pdf)).
  - Frequent or concurrent augmented feedback improves performance *during practice* but can impair *retention* once it is removed, because learners come to depend on it.
  - Reduced, faded feedback (50%, fading) matched 100% feedback in acquisition and was better at a no-feedback retention test.
- **Handwriting-specific study, Portier & van Galen (1992)** [reported, from the abstract] ([ScienceDirect](https://www.sciencedirect.com/science/article/abs/pii/0167945792900165)). In *Human Movement Science* 11, 563–592, "Immediate vs. postponed visual feedback in practising a handwriting task": immediate feedback pushed learners toward an *on-line* (stroke-by-stroke) programming strategy, visible as longer movement times and more dysfluency, with "significant disadvantages of immediate feedback" at the performance level. Processing extra visual information mid-movement slows the writer.
- **Concurrent feedback depends on the task** [reported] ([Sigrist et al. 2013 review, Psychon. Bull. Rev. 20:21–53](https://link.springer.com/article/10.3758/s13423-012-0333-8); [Sigrist et al. 2013, J. Motor Behavior](https://www.researchgate.net/publication/256450314_Terminal_Feedback_Outperforms_Concurrent_Visual_Auditory_and_Haptic_Feedback_in_Learning_a_Complex_Rowing-Type_Task)).
  - Frequent and concurrent feedback hurts *simple* task learning but can help *complex* tasks early on.
  - Self-controlled *terminal* feedback worked best in the complex rowing study.
  - Concurrent feedback led learners to correct task-irrelevant errors.
- **Bandwidth feedback** [reported] ([Sherwood 1988](https://pubmed.ncbi.nlm.nih.gov/3399331/)). Giving feedback only when the error exceeds a tolerance band gave more consistent movement at transfer. Inside the band, silence already tells the learner "acceptable".
- **Self-controlled feedback** [reported] ([Chiviacowsky & Wulf 2002](https://www.researchgate.net/publication/10979896_Self-Controlled_Feedback_Does_it_Enhance_Learning_Because_Performers_Get_Feedback_When_They_Need_It)). Learners who chose when to get feedback learned better, and they asked for it mostly after *good* trials.
- **Faded feedback on tablets** [reported] ([kindergarten study](https://www.researchgate.net/publication/339236171_Can_tablet_apps_support_the_learning_of_handwriting_An_investigation_of_learning_outcomes_in_kindergarten_classroom)). In tablet letter learning, adults with faded feedback were more consistent at retention, while young children did worse when feedback was faded. The guidance effect differs by age.
- **Supplementary feedback in handwriting** [reported] ([Danna & Velay 2015](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC4335466/)). This review is supportive of real-time supplementary feedback, auditory feedback especially, but mostly for rehabilitation and dysgraphia, not for retention in typical learners.

### 2.2 Implication [proposal]

**Detect after every stroke, but stay silent while the learner writes.** Per-stroke analysis drives the *completion detector*. It is not a channel for feedback.

Allowed per-stroke cues, faded by assistance level:

| Level | During writing | After the item |
|---|---|---|
| demo / trace | Han and kana only: a *bandwidth* stroke-order cue. A gentle highlight of the expected stroke after **2** consecutive misassigned strokes (hanzi-writer uses 3). No red flashes for small shape errors. | Full feedback (≤ 2 hints, overlay, pace) |
| copy | Nothing | Full feedback |
| cover-write-compare | Nothing | Full feedback plus the reveal |
| recall | Nothing | Verdict plus ≤ 2 hints. The overlay only on fail or on request. |
| fluent (S6) | Nothing | Summary after a set of 5 items (already in pedagogy §2.7) |
| words / sentences | Nothing, per word or per line | At the end of the word or line; per-word marks shown together at the end |

- **Children:** keep per-stroke trace cues one level longer (copy as well), following the faded-feedback result above.
- **Self-control:** offer a "show me" hint the learner can pull at any time. Pulling it marks the attempt as assisted.

---

## 3. Speed as a proficiency measure

### 3.1 Evidence

- **Automaticity predicts composition** [reported].
  - Handwriting automaticity is usually measured as **correctly formed letters written in a short timed task**: Berninger's alphabet task over 15 s, DASH over 60 s. It strongly predicts composition quality in developing writers: about 25% of variance in children, about 16% in adolescents ([Berninger, PAL](https://inspe.univ-poitiers.fr/wp-content/uploads/sites/513/2020/05/BerningerRichardsAbbottCONF.pdf), [Frontiers review](https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2022.841573/full)).
  - One 2024 study found handwriting automaticity did *not* predict paper-composing fluency in its sample ([Computers and Composition 72](https://researchsystem.canberra.edu.au/ws/portalfiles/portal/93838520/1-s2.0-S8755461524000240-main.pdf)). The link is strong but not universal.
- **Fluency is legibility plus speed** [reported].
  - Fluency is commonly defined as legibility combined with speed.
  - Chinese handwriting speed tests count **characters written correctly per minute**, copying "as quickly and neatly as possible" for 5 min (Chow et al. 2003, cited in [USU thesis](https://digitalcommons.usu.edu/cgi/viewcontent.cgi?article=1041&context=etd2023)).
  - For L2 Chinese learners, stroke-order accuracy correlated positively with writing speed ([ResearchGate](https://www.researchgate.net/publication/391434026_The_Relationship_between_Stroke_Order_and_the_Writing_Speed_of_Chinese_Characters_Among_Chinese_Second_Language_Learners)).
  - L2 essay handwriting ran at about **28 characters/min** against 36 when typing ([Assessing Writing](https://www.sciencedirect.com/science/article/abs/pii/S1075293524000424)).
- **Speed norms** [reported].
  - Children's copying: about 17–21 lpm in grade 1, 45–50 in grade 3 and about 112–118 in grade 8 ([Graham et al. 1998](https://www.montgomeryschoolsmd.org/siteassets/district/departments/hiat/resources/handwriting_speeds.pdf), already in pedagogy.md).
  - Undergraduates averaged **76.5 lpm** (range 50–95) ([Connelly et al.](https://www.researchgate.net/publication/233140483_The_slow_handwriting_of_undergraduate_students_constrains_overall_performance_in_exam_essays)).
  - Adults aged 60–69 averaged about 113 lpm, falling to about 67 at 90–99 ([Burger 2011](https://onlinelibrary.wiley.com/doi/10.1111/j.1440-1630.2011.00955.x)).
  - DASH 17+ and DASH-2 give copy-best and copy-fast norms for ages 17–25 ([DASH-2](https://www.pearsonclinical.com.au/store/auassessments/en/Store/Professional-Assessments/Academic-Learning/Detailed-Assessment-of-Speed-of-Handwriting/p/P100010042.html), [DASH 17+](https://www.researchgate.net/publication/227021086_Handwriting_Difficulties_and_Their_Assessment_in_Young_Adults_with_DCD_Extension_of_the_DASH_for_17-to_25-Year-Olds)).
  - Norms vary widely by task and population, which supports using **the learner's own known-script baseline** rather than absolute norms (current design).
- **Speed-accuracy trade-off** [reported].
  - In first graders, speed and legibility go together at first and become independent later ([Early handwriting development, Frontiers 2024](https://pmc.ncbi.nlm.nih.gov/articles/PMC11752449/)).
  - In 10–12-year-olds the inverse correlation is modest, r = −0.27, "partial, not absolute" ([PubMed 42111580](https://pubmed.ncbi.nlm.nih.gov/42111580/)).
  - Some university samples show no association.
  - Instruction that stresses speed raised speed and lowered legibility ([handwriting style and speed](https://www.researchgate.net/publication/240538622_The_Relationship_Between_Handwriting_Style_and_Speed_and_Legibility)).
  - **Takeaway:** a combined score must not reward speed bought with lost legibility.
- **Combining speed and accuracy** [reported].
  - The **rate correct score** (Woltz & Was 2006) is *correct responses per unit time*: correct items divided by the summed time ([Vandierendonck, J. Cognition](https://journalofcognition.org/articles/10.5334/joc.6)). It is exactly the "correct letters per minute" automaticity measure above.
  - The **balanced integration score** (Liesefeld & Janczyk 2019) is z(accuracy) − z(speed). It attenuates speed-accuracy trade-offs better, but it needs a reference population or session to standardise against ([Springer](https://link.springer.com/article/10.3758/s13428-018-1076-x), [BIS code](https://github.com/Liesefeld/BIS)).
  - Within-learner use is possible by standardising against the learner's own history.

### 3.2 Implication [proposal]

- Keep the pedagogy rule that **speed never fails an item**, and that the legibility gate comes first.
- Add a per-tier **fluency** measure built on correct units per minute, normalised by the learner's own baseline. Its weight in the shown proficiency grows with the tier (§6).

---

## 4. Proposed completion detector [proposal]

### 4.1 Principle

On every pen-up in a slot, run the cheap analysis below (stage-0 alone is under 10 ms; [stylus-and-grading.md §4.2](stylus-and-grading.md)). It yields a completeness estimate. That estimate picks **how long to wait** before committing. It never decides to commit at once, except when the pen moves on to another slot or line.

Committing means running today's `submitAttempt()` path unchanged. The grader and its verdicts do not change.

### 4.2 State machine

```
            pen-down                   pen-up (analyse → choose wait W)
  EMPTY ───────────────▶ WRITING ─────────────────────────────▶ PENDING(W)
    ▲                      ▲  │ undo/erase (ink left)              │ │ │
    │ erase-all            │  └──────────────▶ PENDING(W_undo) ◀───┘ │ │ pen-down / hover-in
    │                      └────────────────────────────────────────┘ │ (cancel timer)
    │                                                                  │ timer W expires
    │                                                                  │ OR tick tapped
    │                                                                  │ OR pen-down in another slot/line
    │                                                                  ▼
    │                                                             COMMITTED (grade, show verdict)
    │            pen-down in same slot within grace G (verdict not yet stored)  │
    │   ◀───── reopen: hide verdict, back to WRITING, reopen counter++ ◀────────┤
    │                                                                  │ G expires or next/advance
    │                                                                  ▼
    └──────────────────────────── next card ◀──────────────────── RECORDED (planner, FSRS, IndexedDB)
```

- **Timer:** one timer per slot. It runs only in PENDING and is cancelled by any pen-down in the slot. Where the device reports stylus hover, it is also cancelled by a **hover inside the slot** (§4.6).
- **Ending the grace period:** the verdict is *shown* at COMMITTED, but recording is deferred until the grace window G expires or the learner advances. A reopen therefore leaves no bogus attempt in FSRS or the mastery history. The reopen itself is logged.
- **Time stays honest:** the measured writing time stays first pen-down to last pen-up (`writingTime`). The wait W is never counted.

### 4.3 Adaptive base gap

Per learner, per script, and per assistance group (A = demo/trace/copy, where the learner looks at a model; B = cover/recall), keep a robust estimate of the **inter-stroke gap inside an attempt**:

- `g` = the time from one stroke's pen-up to the next stroke's pen-down within the same slot. Exclude the latency before the first stroke, and exclude gaps after an undo.
- Use the **EWMA of log(g)** with α = 0.1, plus a running p90 over the last 40 gaps (clamp each g to [50 ms, 8 s] before updating).
- Base gap `ĝ = clamp(p90, 250 ms, 2500 ms)`.
- **Cold start:** adults ĝ = 600 ms in group B and 900 ms in group A; children × 1.5.
- **Seeding:** the 10 calibration letters give a known-script p90. Seed the target script with that value × the novelty factor (1.5).

### 4.4 Choosing the wait W

On each pen-up, compute the completeness class from §4.5. Then use the table below.

| Class | Meaning | Wait W |
|---|---|---|
| **COMPLETE** | Every expected piece is present and matches | `W_short = clamp(0.8·ĝ, 300, 900) ms` |
| **PLAUSIBLE** | Matches the target, but more ink could legitimately follow (a superset confusable exists, or the count is at the upper end) | `W_idle = clamp(2.0·ĝ, 900, 2500) ms` |
| **INCOMPLETE** | Known missing pieces (strokes, dots, headline, coverage) | `W_stall = clamp(5·ĝ, 3000, 8000) ms`. Then grade anyway. If still incomplete, the feedback includes "looks unfinished: missing stroke / dot". |
| **OVERFULL** | More strokes than expected, or extra ink above the scribble threshold | `W_idle` (the learner may be correcting) |
| after an **undo** | Any class | `max(W_class, 1200 ms)`: the learner is about to rewrite |

- A **user multiplier** `m ∈ {0.7 quick, 1.0 normal, 1.5 patient}` scales every W. It is set in Settings and defaults to normal; children default to patient.
- **Pen-down in a different slot or line** commits immediately, as in Google's "input outside the panel" rule. When the learner starts the target glyph, the known-script slot is committed (it is a warm-up, and so far only timed).

### 4.5 Completeness per script

**(a) Scripts with stroke data: Han, kanji, kana** (`strokeCount` n and `RefStrokes`).

On each pen-up, run the existing Hungarian/DTW assignment incrementally over the strokes written so far. The cost is O(k·n) with n ≤ 30.

- **COMPLETE:** both hold:
  - every reference stroke is assigned to a learner stroke that passes the hanzi-writer match, or is covered by a `mayMerge` merge;
  - k ≥ n − (number of merges actually used).

  This is hanzi-writer's exact completion event, made tolerant of order.
- **INCOMPLETE:** k < n − (maximum mergeable strokes), or some reference stroke is uncovered.
- **OVERFULL:** k > n.
- **PLAUSIBLE:** everything else, for instance count reached but one stroke failing its match. The learner may redo it.
- **Kana with dakuten or handakuten:** が is か plus 2 strokes, ぱ is は plus a circle. When the target is が, k = 3 and か-like ink is INCOMPLETE. When the target is か and a confusable が exists, the class is COMPLETE, because a learner writing か does not add marks. A wrongly added dakuten arrives within W_short or reopens within G.

**(b) Scripts without stroke data: Arabic, Cyrillic, Hebrew, Devanagari, Latin.**

Run stage-0 against the target on each pen-up. It returns `match`, `coverage`, `extraInk`, `dotsMatch` and the dot count. Also compute two lower bounds from the reference skeleton, cached with the mask:

- `C_ref`: the number of connected non-dot components. Each needs at least one stroke, because a learner cannot draw two disconnected pieces in one stroke.
- `D_ref = ref.dots`.

| Condition | Class |
|---|---|
| strokes_without_dots < C_ref, or coverage < 0.5·minCoverage | INCOMPLETE |
| attempt dots < D_ref (ب body before its dot, ت with one of two dots, ё without its dots, i before its dot) | **INCOMPLETE** (never COMPLETE). This is the key rule against grading too early. |
| Devanagari: the reference has a shirorekha (headline) but coverage of the top band of the box < 0.6 | INCOMPLETE (the headline is often written last) |
| `match ≥ matchThreshold`, coverage ≥ minCoverage, dots == D_ref, extraInk ≤ maxExtraInk, and **no confusable is a superset** of the target (more dots or more components, e.g. ب→ت/ث, г→ґ, ו→ז none, ש without dot) | COMPLETE |
| As above, but some confusable is a superset (target ب, confusables ت ث ن ي) | PLAUSIBLE |
| dots > D_ref, or extraInk > maxExtraInk | OVERFULL |
| otherwise (shape not yet matching, but not provably missing parts) | PLAUSIBLE when match ≥ 0.6·matchThreshold, else INCOMPLETE |

Notes:
- For a superset confusable such as ب → ت, PLAUSIBLE rather than COMPLETE costs only about 1 s. It protects against the case where the learner meant ت's pattern and the dot is still coming.
- Hebrew block letters have few dots (none unless niqqud). Their confusables (ב/כ, ד/ר, ו/ז, ה/ח/ת) are equal-component pairs, so they classify COMPLETE once matched.
- Cyrillic й, ё and щ get their extra marks counted as dots or extra components by the same rules.

**(c) Words** (when the content ladder reaches words).

Render the reference word in the lesson frame, as stage-0 does for a glyph. Track the ink's extent along the writing direction (RTL for Arabic and Hebrew) as a fraction of the reference word's extent.

- **INCOMPLETE:** extent < 0.85, or attempt dots < reference dots (Arabic delayed dots: the whole skeleton first, then dots, is normal). For Devanagari, also when the headline coverage over the word is < 0.6.
- **COMPLETE:** extent ≥ 0.9, word-level stage-0 match ≥ threshold, and dots equal.
- Otherwise PLAUSIBLE.

Waits are the table values × 1.25. Inside a word, between-letter pen-ups never commit, because the extent rule keeps the word INCOMPLETE.

**(d) Sentences and lines.**

- Each word is detected as in (c) and committed **silently** in the background (graded, nothing shown).
- The sentence commits when all of these hold:
  - the last word is COMPLETE;
  - W_idle × 1.5 has passed;
  - or the pen starts the next line.
- Feedback for the whole line is shown at the end (§2.2).
- If the learner stalls mid-sentence for W_stall × 2, show a non-judging nudge ("keep going, or tap ✓ when done"), not a verdict.

### 4.6 Hover as an "I'm still writing" signal

- Stylus hover is reported on many pens (Pointer Events; see [stylus-and-grading.md §2.2](stylus-and-grading.md)).
- While the pen hovers inside the slot's box, extended by 0.5 unit, the timer is held.
- When hover leaves or ends, the wait restarts at `min(remaining, W_short)`.
- Devices without hover simply rely on the timers. This needs testing on hardware: some pens report hover only within a few mm.

### 4.7 Undo and erase

- **Undo or partial erase before commit:** cancel the timer, re-run the classifier on the remaining ink, wait `max(W, 1200 ms)`. The attempt clock keeps running: undo time is part of writing time. Count undos in the attempt metadata as a fluency signal.
- **Erase-all before commit:** go back to EMPTY and restart the attempt clock (`startAttempt`). The erased ink is kept in the stored attempt as `discardedStrokes` for analysis. It is not graded.
- **Undo during the grace window G:** same as a reopen. The verdict is hidden and nothing is recorded.
- **Undo or erase after RECORDED:** this starts a **retry** on the same card. It is stored as a separate attempt flagged `retry: true`. Only the first attempt feeds FSRS and mastery, which keeps the data honest. Retries feed the practice counters only.
- **Grace window G** = `clamp(1.5·ĝ, 1000, 2000) ms`.

### 4.8 Manual fallback: keep the hand-drawn check tick

- **The ink check tick stays visible** on the card in auto mode. Tapping it commits immediately, from any state with ink. It is the escape hatch when detection is too slow (a long W_stall) or the learner wants feedback now. This matches the self-controlled-feedback evidence (§2.1).
- **While PENDING,** the tick draws a thin pencil arc that fills over W. It shows a check is coming without a spinner, keeps the notebook look, and repaints only while pending (the zero-idle-frame rule holds once committed).
- **Settings → "Check automatically"** defaults to on. With it off, the current manual flow returns. The multiplier m sits next to it.
- **Calibration** keeps its explicit "next". Calibration letters are familiar, so auto-commit could be used there too, but the baseline must not depend on the detector's timing.

### 4.9 Instrumentation (needed to tune)

Log in each attempt's meta:
- `commitReason` ∈ {complete, idle, stall, manual, slotChange, lineChange};
- `class` at commit;
- `W` used;
- `ĝ`;
- `reopened` (count);
- `undos`;
- `hoverAvailable`.

Targets:
- **premature-commit rate** < 2% (reopens + undo-within-G + commits where a later stroke arrived within 2 s);
- **manual-tap-while-pending rate** < 10% (above that, the waits are too long);
- **median verdict latency** (last pen-up → verdict) < 700 ms for COMPLETE items.

**Offline replay:** stored attempts already keep every stroke with `downT` and `upT`. A Dart test can replay them stroke by stroke through the detector and count how often it would have committed before the final stroke. This tunes the parameters without new user data.

---

## 5. Parameter summary [proposal]

| Parameter | Default | Notes |
|---|---|---|
| ĝ cold start, adults | 600 ms (recall/cover), 900 ms (trace/copy) | × 1.5 for children; seeded from calibration × novelty |
| ĝ clamp | 250–2500 ms | p90 of the last 40 in-attempt gaps, per script × level group |
| W_short (COMPLETE) | clamp(0.8·ĝ, 300, 900) ms | hanzi-writer commits at 0 ms; we keep ≥ 300 ms so the last stroke is seen landing |
| W_idle (PLAUSIBLE/OVERFULL) | clamp(2.0·ĝ, 900, 2500) ms | Google IME 0.75 s; MyScript quiet period 2 s |
| W_stall (INCOMPLETE) | clamp(5·ĝ, 3000, 8000) ms | then grade with an "unfinished?" hint |
| W after undo | ≥ 1200 ms | |
| Word / sentence multipliers | × 1.25 / × 1.5 (end of line) | |
| Grace G | clamp(1.5·ĝ, 1000, 2000) ms | verdict shown, not yet recorded |
| User multiplier m | 0.7 / 1.0 / 1.5 | children default 1.5 |
| Word extent: complete / incomplete | ≥ 0.9 / < 0.85 | along the writing direction |
| Devanagari headline coverage | < 0.6 ⇒ incomplete | |
| Stage-0 PLAUSIBLE floor | match ≥ 0.6·matchThreshold | |
| Trace-level stroke cue (Han/kana) | after 2 misassigned strokes | hanzi-writer default is 3 misses |

---

## 6. Speed-weighted fluency score [proposal]

### 6.1 Per attempt

- **Time:** `T` = writingTime (first pen-down → last pen-up). Latency to first ink, `L`, is stored separately as retrieval time and is not mixed into motor speed (§6.4).
- **Expected time:**
  - glyphs: `T_exp` as today (strokes × sps × novelty);
  - words: Σ letters' T_exp + (letters − 1) × 0.25 × sps for transitions;
  - sentences: letters × 60 / lpm_known × novelty, plus words × 0.5 × sps for spaces.
- **Speed score** (log-scaled, so 2× slower and 2× faster are symmetric; capped, so racing does not pay):

  `S = clamp(1 − log(T / T_exp) / log(3), 0, 1)`

  This gives S = 1 at T ≤ T_exp, S ≈ 0.63 at 1.5×, S ≈ 0.37 at 2× and S = 0 at ≥ 3×.
- **Accuracy score** (only when legible; illegible gives A = 0):
  - glyphs: `A = 0.6·shape + 0.2·proportion/position + 0.2·strokeOrder` (order only where data exists; otherwise renormalise);
  - words and sentences: the fraction of letters or words legible × the mean A of those.
- **Outliers:** if `T > 6·T_exp`, or any single in-attempt gap exceeds 10 s (the learner was distracted), set S = null. Accuracy still counts, and the item is excluded from speed statistics.

### 6.2 Per-item proficiency shown to the learner

`P = A · (1 − w_t) + A · S · w_t`

Speed is multiplied by A, so speed can never compensate for illegibility. That follows the trade-off evidence in §3.1.

| Tier | w_t (speed weight) | Why |
|---|---|---|
| Letters (glyph recall) | 0.25 | form first; speed is a minor signal |
| Words | 0.35 | joining and transitions start to matter |
| Sentences | 0.50 | transcription fluency is the goal |
| Paragraphs (later) | 0.50 | same |

- **Display:** show **accuracy and speed as two separate bars** (pedagogy: never a fake-precise single score), with P as the "fluency" headline on the Progress page.
- **Verdict:** the legibility verdict stays the only pass/fail. P is never a verdict.

### 6.3 Per tier, per script: correct units per minute (rate correct score)

Over a rolling window, the last 20 recall-level attempts in a tier:

`CUPM = 60 × (legible units) / Σ T` (in seconds)

Units are letters for letters, words and sentences, and characters for Han and kanji.

- This is the Woltz & Was rate correct score and the Berninger and Chow "correct letters/characters per minute" measure, so it rests on established measures.
- **Relative fluency:** `F = CUPM / lpm_known`, the learner's own known-script baseline. For Han, compare with a characters-per-minute baseline from a short calibration in the known script, converted at 1 character ≈ 2.5 Latin letters, a heuristic to tune.
- **Existing unlock thresholds** map directly onto F: sentence tiers when F ≥ 0.5, paragraphs when F ≥ 0.7.
- **Guard against trading accuracy for speed:** F only counts for unlocks while window accuracy is ≥ 85%. If accuracy in the latest window drops ≥ 10 points while median S rises, show "slow down a little: accuracy dropped" and do not credit the speed gain.

### 6.4 Signals tracked but not scored yet

- **Retrieval latency L** (prompt → first ink) in recall. Long L at good motor speed means a recall problem, not a motor problem. At the sentence tier, real writing includes planning, so report "words per minute including pauses" as an extra figure.
- **Automaticity markers** already planned in stylus-and-grading §6: velocity peaks per stroke (NVP/NIV), on-paper vs in-air ratio against the known script.
- **Per-learner standardisation (BIS-style)** once enough history exists (≥ 50 attempts per tier): `z(A) − z(log T)` against the learner's own 30-day distribution, for "am I improving" curves that resist trade-off artefacts.

### 6.5 Optional timed mode

A 60 s "sprint" per tier: write as many correct items as possible, as in the DASH copy-fast and Alph15 style. It gives CUPM directly. It is optional and never gates anything. Pedagogy: timed modes are optional, and speed never fails an item.

---

## 7. What would need to change later (for the follow-up OpenSpec change, not done here)

- **practice-session spec:**
  - "After each submitted attempt" becomes "after each committed attempt (auto-detected completion, pen moving to another slot, or the check tick)";
  - add the grace and reopen behaviour;
  - add the end-of-item-only feedback rule per level.
- **handwriting-assessment spec:** add a "completion estimate" requirement (classes COMPLETE/PLAUSIBLE/INCOMPLETE/OVERFULL), with the dots and components rule as scenarios: "ب body without its dot is not graded until the dot or the stall timeout".
- **mastery-pacing spec:** add per-tier CUPM and F and the speed-weighted proficiency display; keep "speed never fails".
- **Code:**
  - a pure-Dart `CompletionDetector` in `lib/grading/` (input: strokes with times, reference info, ĝ; output: class and wait);
  - a timer and state holder in `PracticeController`;
  - logging fields as in §4.9;
  - a replay test over stored attempts.

## Sources

- hanzi-writer source: https://github.com/chanind/hanzi-writer (`src/Quiz.ts`, `src/defaultOptions.ts`)
- Skritter: https://play.google.com/store/apps/details?id=com.inkren.skritter.chinese&hl=en_US · https://hanziexpress.com/learn/skritter-alternative · https://legacy.skritter.com/forum/topic?id=32367981
- Google patents: https://patents.google.com/patent/WO2012159243A1 · https://patents.google.com/patent/US20150169950A1/en · https://patents.google.com/patent/US8116569?oq=word+too+long+finish+input+handwriting · https://patents.google.com/patent/US6493464B1/en
- MyScript iinkJS defaults: https://myscript.github.io/iinkJS/docs/configuration_DefaultConfiguration.js.html
- Apple Scribble premature conversion: https://discussions.apple.com/thread/252322597
- Arabic delayed strokes: https://academiccommons.columbia.edu/doi/10.7916/D8RR26MR/download · https://www.researchgate.net/publication/318069211_Arabic_Online_Handwriting_Recognition_AOHR_A_survey
- Kandel inter-letter intervals: https://wp.ull.es/calvarez/wp-content/uploads/sites/161/2023/09/Kandel-Alvarez-Valee_JEP.pdf · https://www.gipsa-lab.grenoble-inp.fr/~sonia.kandel/Publications/Kandel%20&%20Spinelli%202010%20M&C.pdf
- Pen-up time: https://arxiv.org/pdf/2609.31666 · https://pmc.ncbi.nlm.nih.gov/articles/PMC5018499/
- Word segmentation: https://www.researchgate.net/publication/224649390_Word_Extraction_from_On-Line_Handwritten_Text_Lines
- Guidance hypothesis and reduced feedback: https://www.krigolsonteaching.com/uploads/4/3/8/4/43848243/reduced_frequency_of_kr_1990_winstein_schmidt.pdf · https://en.cognitivepsychology.com/Psychological_Knowledge_of_Results
- Portier & van Galen 1992: https://www.sciencedirect.com/science/article/abs/pii/0167945792900165
- Sigrist et al. 2013: https://link.springer.com/article/10.3758/s13423-012-0333-8 · https://www.researchgate.net/publication/256450314_Terminal_Feedback_Outperforms_Concurrent_Visual_Auditory_and_Haptic_Feedback_in_Learning_a_Complex_Rowing-Type_Task
- Sherwood 1988 bandwidth KR: https://pubmed.ncbi.nlm.nih.gov/3399331/
- Chiviacowsky & Wulf 2002: https://www.researchgate.net/publication/10979896_Self-Controlled_Feedback_Does_it_Enhance_Learning_Because_Performers_Get_Feedback_When_They_Need_It
- Tablet faded feedback: https://www.researchgate.net/publication/339236171_Can_tablet_apps_support_the_learning_of_handwriting_An_investigation_of_learning_outcomes_in_kindergarten_classroom
- Danna & Velay 2015: https://www.ncbi.nlm.nih.gov/pmc/articles/PMC4335466/
- Berninger automaticity: https://inspe.univ-poitiers.fr/wp-content/uploads/sites/513/2020/05/BerningerRichardsAbbottCONF.pdf · https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2022.841573/full · https://researchsystem.canberra.edu.au/ws/portalfiles/portal/93838520/1-s2.0-S8755461524000240-main.pdf
- Chinese fluency and L2: https://digitalcommons.usu.edu/cgi/viewcontent.cgi?article=1041&context=etd2023 · https://www.researchgate.net/publication/391434026_The_Relationship_between_Stroke_Order_and_the_Writing_Speed_of_Chinese_Characters_Among_Chinese_Second_Language_Learners · https://www.sciencedirect.com/science/article/abs/pii/S1075293524000424
- Speed norms: https://www.montgomeryschoolsmd.org/siteassets/district/departments/hiat/resources/handwriting_speeds.pdf · https://www.researchgate.net/publication/233140483_The_slow_handwriting_of_undergraduate_students_constrains_overall_performance_in_exam_essays · https://onlinelibrary.wiley.com/doi/10.1111/j.1440-1630.2011.00955.x · https://www.researchgate.net/publication/227021086_Handwriting_Difficulties_and_Their_Assessment_in_Young_Adults_with_DCD_Extension_of_the_DASH_for_17-to_25-Year-Olds
- Speed-legibility trade-off: https://pmc.ncbi.nlm.nih.gov/articles/PMC11752449/ · https://pubmed.ncbi.nlm.nih.gov/42111580/ · https://www.researchgate.net/publication/240538622_The_Relationship_Between_Handwriting_Style_and_Speed_and_Legibility
- Integrated speed-accuracy scores: https://journalofcognition.org/articles/10.5334/joc.6 · https://link.springer.com/article/10.3758/s13428-018-1076-x · https://github.com/Liesefeld/BIS

**Verification notes.** Several papers were read only as abstracts or search summaries (Portier & van Galen, Sigrist, Chiviacowsky & Wulf, the speed norms); their status is marked [reported]. No public algorithm exists for Skritter, Apple or Google's shipping timeouts; the patents give claimed ranges, not product values. Every timing parameter in §4–§6 is a starting value, to be tuned with the replay test and the logged commit reasons.
