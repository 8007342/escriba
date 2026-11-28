# Escriba: pedagogy research

Research date: 2026-11-28. Scope: a handwriting-first app that teaches adults to write Arabic, Simplified Chinese, Traditional Chinese and Russian (Cyrillic), and teaches children to write for the first time. Reference languages are English, French and Spanish.

**How to read the labels.** Every recommendation carries one of these tags:
- **[E]**: evidence-based. A peer-reviewed study, a meta-analysis or an official standard supports it directly.
- **[E~]**: extrapolated. The evidence comes from a nearby domain, such as vocabulary, mathematics or children rather than adults.
- **[H]**: heuristic. It is a design judgement, consistent with the evidence but not tested. Treat it as a tunable parameter and log the data you need to tune it.

Citations are numbered `[n]` and resolve in the references section at the end.

---

## 0. Executive summary

1. **Handwriting really does help.** In adults learning the Arabic alphabet, handwriting practice reached letter-identification criterion in about 2 sessions. Typing and video practice needed about 6. Only handwriting carried over to untrained tasks: spelling, reading new words and letter naming [1]. Handwritten learning also improves recognition of novel characters and mirror-image discrimination over weeks [2][3]. In Chinese, character writing predicts reading [5][6]. Free copying beats tracing, and tracing beats typing [8][9]. **[E]**
2. **The core loop combines several proven techniques:** retrieval practice (g ≈ 0.51 vs restudy) [12], spacing, using FSRS [14][15], interleaving of confusable items once each item is introduced (g ≈ 0.42) [16], a model→trace→copy→cover-write-compare→recall ladder whose support fades with skill [9][17][20], and mastery gates (ES ≈ 0.52) [18]. **[E]/[E~]**
3. **Pacing is relative to the user's own baseline.** We measure their speed and smoothness writing a script they already know (alphabet task, DASH-style [22][23]), then judge target-script items against stroke-normalised expectations. Section 3 gives the full promotion rule.
4. **We drop the story but keep the arabiya lessons:** honest assessment, recording exposure separately from mastery, constrained-template ink checks, and separate rubrics for everyday writing and for calligraphy.
5. **Content licensing has to be decided before the content pipeline is built.** Ship only public-domain, openly licensed or original content. Lyrics and modern film or book quotes need licences; US law has no safe word count [44][45].

---

## 1. Does handwriting (vs typing or recognition) improve letter and character learning?

### 1.1 Key studies

| Study | Population / design | Finding | Strength |
|---|---|---|---|
| **Wiley & Rapp 2021**, *Psychological Science* [1] | 42 adults learning the **Arabic** alphabet; handwriting vs typing vs video; ~6 sessions | All groups reached 28-letter identification, the handwriting group after ~2 sessions vs ~6 for the others. Only handwriting generalised to writing, spelling new words, reading unfamiliar words and letter naming, none of which were trained. Authors' interpretation: handwriting builds motor *and* amodal letter representations. | Strong RCT, small N, adults; directly relevant (Arabic). |
| **Longcamp et al. 2005, 2006, 2008** [2][3] | Adults learning novel characters, handwriting vs typing over ~3 weeks | Better recognition and mirror-image discrimination for hand-learned characters, and the advantage lasted longer. fMRI showed premotor and visual-imagery activation for hand-learned characters. | Replicated pattern, small Ns (12–20). The advantage can appear only at delayed test (4–5 weeks) [4]. |
| **James & Engelhardt 2012** [7] | Pre-literate 5-year-olds; printing vs typing vs tracing; fMRI | The reading network (fusiform, IFG, posterior parietal) was recruited for letters only after **free handwriting**. Tracing and typing did not recruit it. | Small neuroimaging study, tentative. |
| **Li & James 2016**, *JEP: General* [8] | 4–5-year-olds; copying vs tracing vs viewing | Seeing **variable** self-produced exemplars drove better symbol categorisation. Tracing did not reproduce the benefit. | Mechanism: the variability of one's own output matters. |
| **Perea et al. 2025**, *JECP* [9] | 5-year-old pre-readers; hand-copying, tracing, typing | Both handwriting groups beat typing on all post-tests. **Copying beat tracing** on memory-demanding tasks such as dictation. | Recent, supports fading trace → copy quickly. |
| **Tan, Spinks et al. 2005**, *PNAS* [5] | Chinese children | Character-writing skill was strongly associated with reading ability. | Correlational; a later study found writing/reading dissociations [6b]. |
| **Guan, Liu, Chan, Ye & Perfetti 2011**, *J. Ed. Psych.* [6] | Adult CFL learners; writing vs pinyin typing vs reading only | Writing strengthened **orthographic** representations (lexical decision, meaning judgements). Pinyin coding strengthened phonology. | Two experiments, directly relevant to Chinese. |
| **Character amnesia** [10] | University students in China | Character amnesia on 6% of trials, affecting 42% of the characters tested. It is attributed to phonetic (pinyin) input that skips orthographic-motor retrieval. | Motivates the app: recognition without production decays. |
| **Santangelo & Graham 2016 meta-analysis** [11] | Handwriting instruction, school children | Legibility ES = 0.59, fluency ES = 0.63. Writing quality ES = 0.84, length ES = 1.33. Technology-based instruction ES = 0.85 for legibility. **Motor-only drills ≈ 0** (0.10 / −0.07). | Strong. Practise **writing letters**, not abstract motor drills. |
| **Van der Weel & Van der Meer 2024** [24] | Adults, HD-EEG | More theta/alpha connectivity when handwriting than when typing. | Contested by Pinet & Longcamp's commentary [24b]. Do not cite as strong evidence. |
| **Mueller & Oppenheimer 2014 note-taking** and its replication **Morehead et al. 2019** [25] | Lecture notes | The conceptual advantage did not replicate; a small factual advantage remained. Note-taking meta-analyses give g ≈ 0.14–0.25 or ≈ 0 [26]. | Not about letter learning. **Don't use it for marketing claims.** |

### 1.2 Implications for Escriba
- **Handwriting is the right primary modality** for learning a new script **[E]**. The evidence is strongest for *letter and character* learning and weak for note-taking.
- **Free writing beats tracing.** Use tracing only as a brief first exposure, at most 1–2 attempts per item for adults and a few more for young children, then move quickly to copying and recall **[E]** [8][9].
- **Variability helps.** Let users see their own past attempts and several exemplar hands and fonts, not one canonical glyph **[E~]** [8].
- **Measure retention after a delay.** Handwriting advantages can show up only on delayed tests [4]. Promotion therefore requires success on separate days (section 3) **[E]**.
- **Skip abstract motor drills such as loops and zig-zags for adults.** For pre-writing children a short pre-writing stroke stage is conventional, but the meta-analysis shows motor-only work gives ≈0 gains, so keep it minimal and letter-oriented **[E]** [11].

---

## 2. Proven techniques and how to use them

### 2.1 Retrieval practice **[E]**
- Adesope et al. 2017 meta-analysis (272 effect sizes): practice testing vs restudy g = 0.51; vs no activity g = 0.93. Effects are larger when the practice test and final test are 1–6 days apart (0.82) than when they are under a day apart (0.56) [12].
- **For us:** the "recall" write, which produces the glyph from its name, sound or meaning with the model hidden, is the main learning event. Viewing and tracing are not.

### 2.2 Spacing, and which algorithm **[E]**
- Cepeda et al. 2008: the optimal gap is about 10–20% of the retention interval for delays of weeks, falling to about 5% for a 1-year interval. Spacing beats massing robustly [13].
- **Algorithm recommendation: FSRS** (Free Spaced Repetition Scheduler), currently FSRS-6 or the newer FSRS-7.
  - In the open srs-benchmark (~10k Anki collections, ~350M reviews), FSRS-6 log-loss is 0.346 and FSRS-7 is 0.340 [14]. Earlier versions of the table, as reported by secondary sources, put Anki-SM-2 around 0.62 and SM-2 around 0.72, with FSRS beating SM-2 on ~99% of collections [15].
  - Caveats: the benchmark is maintained by the FSRS authors, and SM-2 was never designed to output probabilities.
  - FSRS is open source (MIT-licensed implementations exist in Rust `fsrs-rs` and in TS/Dart/Go). It exposes a **desired-retention** knob and can be **re-fitted per user** after a few hundred reviews.
  - SM-2 is acceptable as a fallback but fixes the ease factor and can't target a retention level.
- **Settings:** desired retention **0.90** default (FSRS default) **[E~]**; allow 0.85–0.95. Use 0.90 for children too, but cap their maximum interval at 60 days during the first year **[H]**.
- **Map handwriting grades onto FSRS's 4 buttons automatically:**
  - Again = failed recall.
  - Hard = correct but slow (> 1.5× expected time) or needed a hint.
  - Good = correct within time.
  - Easy = correct, fast (≤ 1.0× expected) and smooth.
  
  **[H]**
- Each glyph is not one card. **Schedule separate "facets"**:
  - (a) name/sound → write;
  - (b) for Arabic, positional form in a word;
  - (c) for Chinese, meaning → write and pinyin → write;
  - (d) the reverse "see glyph → name" facet, kept cheap and only occasionally scheduled.
  
  Production facets carry the mastery decision **[E~]** [1][6].

### 2.3 Interleaving vs blocking **[E]**
- Brunmair & Richter 2019 meta-analysis: g = 0.42 overall. The effect is **larger when categories are similar to each other** and smaller or reversed for dissimilar word lists [16].
- **For us:**
  - *Introduce* a confusable family together, in a short block: ب ت ث ن ي; 日 目 白; б в; ш щ.
  - Then *interleave* the family members in recall so the learner must discriminate them (dots, small strokes).
  - Across families, mix due reviews from different families.
  - Avoid interleaving two *brand-new* similar items before either has had one successful copy **[E~/H]**.

### 2.4 Dual coding and mnemonics **[E]**
- Embedded picture mnemonics, where the letter shape is drawn into a picture whose name starts with the sound, sped learning of Hebrew letters by English-speaking preschoolers, reduced confusions and improved one-week retention and transfer [27].
- **For us:**
  - Optional illustrated mnemonics for each letter, tied to the reference language (en/fr/es). The example word is chosen per reference language.
  - Use them heavily for children and offer them to adults.
  - For Chinese, show the component story (木 tree → 林 grove → 森 forest) with images, plus the radical's meaning.

### 2.5 The see → trace → copy → cover → write → compare → recall progression **[E]/[E~]**
- *Cover-Copy-Compare* (CCC) is a well-studied self-management procedure. In a meta-analytic review it was moderately effective for spelling (PND ≈ 73.5%) [17].
- Guidance should fade: worked-example research shows that support helps novices and hurts experts (the **expertise reversal effect**) [20]. Tracing studies show free copying wins [8][9].
- Feedback frequency should decrease as skill grows (the guidance hypothesis [21]). Note that a 2022 meta-analysis did not confirm a reduced-frequency benefit [21b], so treat this one as **[E~]**.
- **Escriba ladder per item:**
  1. **See:** animated model with stroke order, plus name, sound and example word in the reference language.
  2. **Trace:** 1–2 attempts over a faded guide. It may give feedback during the stroke.
  3. **Copy:** the model stays visible beside the writing area.
  4. **Cover-write-compare:** the model is shown for about 3 s, hidden while the user writes, then overlaid on their attempt for comparison.
  5. **Recall:** prompt only (name, sound or meaning), no model.
  6. **Timed recall / in-context:** inside words.
  
  The first time a later stage succeeds, the earlier ones are skipped on later encounters.

### 2.6 Stroke order instruction
- **Chinese [E]:**
  - Learning correct stroke order improved CSL learners' **writing accuracy**, and probably speed [28a].
  - Stroke-order learning alone did *not* improve recognition, while handwriting exercises did [28b].
  - Animations can add load or interfere if overused [28c].
  - Stroke omission is the dominant CFL writing error (73.7%) [28d].
  - **Decision:** teach and assess stroke order and direction for Chinese, because it is part of the standard and of legibility. Show the animation once in "See", then use static step views. Grade order leniently at first (warn) and strictly by the "fluent" stage.
- **Arabic [H]:** the sequence is less codified. The body is written right to left, and dots and short vowels are usually added after the letter body or word skeleton. Arabiya's research explicitly warns **not to impose one rigid stroke order** for everyday Arabic and to allow delayed dots. Adopt that.
- **Cyrillic and Latin [H/E~]:** use the conventional school formation (top-down starts, the direction of curves such as the anticlockwise "c-family"). Check start point and direction for children, where forming habits matters (UK families [31]). Check them leniently for adults.

### 2.7 Feedback timing **[E~]**
- Formative feedback should be about the task, specific and elaborated ("what, how, why") [19].
- **For us:**
  - Give *immediate* feedback after each attempt (on submit or pen-up timeout) during acquisition, naming **one** concrete fix, e.g. "one dot below, not above" or "stroke 3 goes left to right".
  - During recall, show the compare overlay *after* the attempt, never during it.
  - At the fluent stage, give summary feedback after a set of 5 items.
  - Never show a fake-precise score (an arabiya lesson).

### 2.8 Mastery learning **[E]**
- Kulik et al. 1990 meta-analysis: ES = 0.52 (0.57 on local tests, 0.29 on standardised tests) [18]. Bloom-style criteria are typically 80–90% correct before moving on. Slavin's critique questions the effects on standardised measures [18b].
- **For us:** gate new material on demonstrated *delayed* mastery of prerequisites (section 3), not on time spent.

### 2.9 Desirable difficulties **[E]**
- Bjork & Bjork list varying the conditions of practice, interleaving, spacing, and testing instead of re-presenting [29].
- **For us:** vary the writing size, the box vs a free line, the guide lines, the prompt type (sound, meaning, name) and the exemplar font. Introduce variation only once accuracy is stable, because difficulties are "desirable" only if the learner can succeed at them.

### 2.10 Cognitive load **[E]**
- Working memory holds about 4 chunks in adults (3–5) [30]. Children's capacity rises steadily from age 4 to 14, and adults hold more than twice what 4-year-olds do [32].
- Incremental-rehearsal and drill-ratio research shows strong effects when **≥ 70–90% of items in a practice set are known** and weaker ones below 50% known [33].
- **For us:** introduce at most 3–5 new items per session (adults) or 2–3 (children aged 5–7), and keep each practice block at least 70% known items (section 3). Use one new demand at a time: don't introduce a new letter *and* a new positional form *and* a new prompt type together.

---

## 3. Pacing and velocity: measurable thresholds and the promotion rule

### 3.1 Fluency metrics that already exist

| Metric | Norms | Source |
|---|---|---|
| **Alphabet task**: write the alphabet from memory in lowercase, count legible letters in correct sequence. Run over 15 s (Berninger PAL "Alph15") or 60 s (DASH). | Children: Medwell & Wray interpolated "automaticity thresholds" of **12 / 15 / 17 / 20 / 22 letters per minute at ages 7–11**. Below 12 lpm at age 7 strongly predicted failing writing standards [22]. Berninger: automaticity explained ~25% of variance in composition quality [22b]. | [22][22b] |
| **DASH / DASH 17+**: copy best, copy fast, free writing, alphabet | Ages 17–18: alphabet ≈ **80 letters/min (SD ≈ 25)**; copy best ≈ 24 wpm; free writing ≈ 23.5 wpm (SD ≈ 5). DASH-2 (2026) extends norms to 8–25 years. UK guidance notes a population-wide slowing since standardisation. | [23] |
| **Copying speed by grade** (Graham, Berninger, Weintraub & Schafer 1998, fastest copying) | About 17–21 letters/min in grade 1, 32–36 in grade 2, 45–50 in grade 3, ≈112–118 in grade 8 | [34] |
| **Kinematic automaticity: NIV** (number of inversions in velocity per stroke, on a digitiser) | Fluent adults ≈ 1 per stroke; one sentence-task norm is 1.13. Higher values mean controlled, non-automatic writing. | [35] |

A stylus app can measure all of these directly: time per glyph, pen-down time, pauses between strokes, NIV, and stroke count and order.

### 3.2 Baseline calibration (first session, about 3 minutes) **[H, built on E]**
1. **Known-script alphabet task.** Have the user write the Latin alphabet, or the alphabet of another script they already write, for 60 s, scored as DASH scores it. Call the result `ALPM_known`.
2. **Copy 10 familiar letters** one at a time, in random order, in the same writing box the app uses. Record each letter's time, stroke count, pen-down and pen-up durations, and NIV. From these, derive:
   - `t_stroke` = median ms per stroke, including pen-up transitions;
   - `NIV_known` = median NIV.
3. **Children who cannot yet write letters:** use pre-writing shapes (line, circle, cross, square, triangle) to get `t_stroke`. Do not run an alphabet task.
4. **Recalibrate every 4 weeks** with a short version, because speed changes and devices differ.

### 3.3 Expected time for a target item **[H]**
`T_exp(item) = n_strokes(item) × t_stroke × k_script`

- `n_strokes` comes from the stroke data: the Chinese standard stroke count, and Arabic body strokes plus dot groups.
- `k_script` is a novelty factor: start at **1.5** for a new script, and decay it toward **1.0** as the user's measured target-script `t_stroke` converges. Fit it from data after about 200 attempts.

### 3.4 Accuracy score **[H]**
Each attempt gets a pass/fail plus a 0–1 shape score. It **fails** if any of these is true:
- a wrong or missing component (dot count or position, a missing stroke);
- extra ink above the allowed amount;
- coverage of the reviewed template below the threshold;
- Chinese only: a wrong stroke **count**, or a reversed stroke direction.

Wrong Chinese stroke **order** is a *soft* error until the item reaches stage S5 (fluent), and a hard error from then on. Start with the arabiya-style transparent geometry checks and add a recogniser later. Thresholds must be set against an educator-labelled benchmark, measuring false accept and false reject separately (arabiya plan).

### 3.5 Item stages and the promotion rule

| Stage | Name | Advance when | Evidence |
|---|---|---|---|
| S0 | See | The demo has been watched once | — |
| S1 | Trace | **2 passing traces** (children: 3). Skip it for adults once the script is past the first family. | [8][9] E |
| S2 | Copy | **2 consecutive passing copies** | CCC [17] E~ |
| S3 | Cover-write-compare | **2 consecutive passes** | CCC [17] E~ |
| S4 | Recall (in session) | **3 passing recalls in the session**, at least 2 of them after ≥ 2 intervening items (spaced within the session) → **"Acquired"**. The item enters the FSRS queue. | Retrieval + spacing [12][13] E; counts H |
| S5 | Consolidating | FSRS reviews. Promote to **"Mastered"** when all of these hold: **3 consecutive passing recalls on 3 different calendar days**, the last at least 3 days after acquisition; **shape score ≥ 0.85** (H) on each; **median time ≤ 1.5 × T_exp**; for Chinese, correct stroke order. | Delayed-test effects [4][12]; mastery 80–90% [18]. The numbers are H. |
| S6 | Fluent (automatic) | **Mastered**, plus the last 3 timed recalls at **≤ 1.2 × T_exp** with **NIV ≤ 1.5 × NIV_known**, plus FSRS stability ≥ 21 days | NIV automaticity [35] E~; numbers H |

**Rule on speed.** Speed is never a reason to *fail* an item. Slow-but-correct recalls get FSRS "Hard". Speed only gates S6 and the content unlocks that need fluency, and timed modes are optional. This follows the arabiya rule against penalising motor differences, and the evidence that accuracy has to come before fluency [11][22].

### 3.6 When to introduce new items **[H, constrained by E]**
Introduce a new batch only if **all** of these hold:
1. The previous batch is **Acquired**, and at least 50% of the batch before that is **Mastered**.
2. Recall accuracy over the last 20 graded recalls is **≥ 85%**. This keeps practice in the "mostly known" band that drill-ratio research supports [33] and matches the FSRS target of 0.9.
3. The due-review backlog is **less than 1 session's worth**. Reviews come before new items.

**Batch size per session:**

| Learner | New letters | New Chinese characters |
|---|---|---|
| Adults | **3–5** (≈ Cowan's 4 [30]). Default 4. A confusable family may go up to 5 if it shares a body shape (ب ت ث ن ي). | 3–5 per session while learning components; up to **8–10 per day** once ~150 components are known, split across 2 sessions |
| Children aged 5–7 | **2–3** [32] | — |
| Children aged 8–12 | **3–4** | — |

**Session length:**
- Adults: **10–15 min**, which is about 40–80 written attempts.
- Children aged 5–7: **5–8 min**.
- Within a session, keep **≥ 70% of attempts on known items** [33].

**Throughput sanity check:** 4 new letters per session, 1 session per day, means an alphabet of 28–33 letters is introduced in about 2–3 weeks and mastered in about 3–5 weeks. Wiley & Rapp's adults reached *identification* in 2 handwriting sessions [1], so faster learners should get adaptive batch growth: +1 per batch when the previous batch was acquired with ≥ 95% first-try accuracy, to a maximum of 6.

### 3.7 When to drop back **[H]**
- **Item lapse:** if an item fails recall **twice in a row**, or fails once at S6, the next encounter starts at **S3 (cover-write-compare)**, and FSRS registers "Again". If it fails 3 times within 7 days, return it to **S2** and show the mnemonic.
- **Session distress:** if accuracy over the last 10 attempts is below **70%**, stop introducing items for that session, switch to reviewing the 5 easiest due items, and end on a success. This follows GameFlow's challenge/skill balance and the arabiya "pressure → relief" pacing idea.
- **Speed regression:** if the median time is above 2 × T_exp while accuracy is fine, the item stays at its stage and gets an *optional* fluency drill (write it 3× quickly), with no demotion.
- **Confusion pairs:** when errors show a systematic confusion (writes ت for ث), schedule a **contrast set**: interleaved discrimination writes of the pair for 2 sessions.

### 3.8 Unit-level unlocks (letters → words → …) **[H]**
- **Words unlock** for a script when **≥ 80%** of the letters in the current family set are *Acquired*. Words use only letters that are Acquired or better (decodable words).
- **Longer content unlocks** when the **target-script alphabet task ≥ 50% of `ALPM_known`**. (For Chinese the "alphabet task" is 60 s of writing mastered characters from a prompted list.)
- **Paragraphs unlock** at **≥ 70%** of `ALPM_known`, plus ≥ 90% of the required glyphs Mastered.
- **Children:** use the Medwell & Wray thresholds (12–22 lpm by age 7–11 [22]) as the *Latin* target for "automatic" and as a dashboard signal for parents.

---

## 4. Script-specific orders and difficulty

### 4.1 Arabic
**What makes it hard [E]:**
- Letters share base shapes and are told apart by dot number and position.
- Letters have positional forms (isolated, initial, medial, final).
- Ligatures, and six letters that **never connect to the following letter** (ا د ذ ر ز و).
- Right-to-left writing, with dots and vowels added afterwards [36].
- Visually similar letters raise confusability in children [36b], and items with more dots produce more spelling errors [36].
- A 2026 review recommends instruction that **moves from partially connected to fully connected forms**, emphasising shape, dot and ligature distinctions [36].

**Recommended order [E~/H].** Use shape families, balanced with frequency so that real words are available early. It is very close to arabiya's six stages:

| Step | Letters | Why |
|---|---|---|
| 1 | **ا ب ت ث ن ي** | Alif is one stroke. The "tooth" body is shared by ب ت ث ن ي in initial and medial form, told apart only by dots. Gives words such as باب، بيت، بنت، ثابت. |
| 2 | **د ذ ر ز و** | The remaining non-connectors. Words with few joins: دار، زيت، ورد، ثوب. |
| 3 | **م ل ك ه (ة)** plus the **لا** ligature | High-frequency connectors. ة as a final-only form. |
| 4 | **ج ح خ** | Belly family, told apart by dot (none / above / below). |
| 5 | **س ش** then **ص ض** | Teeth and loops, plus dots. |
| 6 | **ط ظ** | Vertical stroke on a loop. |
| 7 | **ع غ** | Positional forms change the most. |
| 8 | **ف ق** | Dot count, and the depth of the final tail. |
| Then | hamza seats (أ إ ؤ ئ ء), ى, short vowels and shadda (optional layer) | — |

**Other Arabic decisions:**
- **Positional forms:** do not teach all 4 forms of a letter in isolation. Teach isolated plus the form used in the first words, and introduce other forms *inside words*. Positional forms are separate FSRS facets.
- **Hand style:** start with **Naskh**-like print handwriting, because it matches printed text. Offer **Ruqʿa**, the most common everyday handwriting, as a later "everyday hand" track, and Thuluth/Diwani as calligraphy-only tracks [37]. This is practitioner consensus with no controlled studies **[H]**.
- **Assessment:** allow dots to be added late. Do not enforce one stroke order (arabiya).

### 4.2 Cyrillic (Russian)
**Print vs cursive [H, with E~ reasoning].**
- Russian schools teach the handwritten cursive (пропись) and most handwriting is cursive [38], but print is what learners read.
- There are no controlled studies on which to teach foreign learners first [38].
- **Recommendation:**
  - **Phase A:** print-form recognition plus *upright handwritten print* for the first 1–2 weeks, so reading and writing reinforce each other.
  - **Phase B:** **cursive** as the default handwriting target once ≥ 80% of the print forms are Acquired. A "print only" option stays available for learners who just want to write legibly.
  - Teach cursive's *own* false friends explicitly: cursive **т** looks like Latin *m*, **и** like *u*, **п** like *n*, **д** like *g*, **г** like a Latin *r*-shape, **л/м** with their initial hooks. Practise ш/щ/и/л/м in contrast sets, because they merge in cursive [38].

**Letter order [E~/H].** Combine Latin similarity with frequency (о е а и н т с р в л к м д п у …) so that words come early:

| Step | Letters | Notes |
|---|---|---|
| 1 | **А О К М Т Е** | True friends. Е says "ye". Words: кот, мама, там, мата. |
| 2 | **В Н Р С У Х** | False friends: they look Latin but sound different. Teach as contrast sets against Latin (В≠B, Н≠H, Р≠P, С≠C sound, У≠Y, Х≠X). Words: нос, сок, рот, вот, сухо. |
| 3 | **И Л П Д Г Я Ы Ь** | Frequent new shapes. Words: дом, мир, папа, да, я. |
| 4 | **Б З Й Ч Ж Ш** | — |
| 5 | **Ю Э Ц Щ Ф Ё Ъ** | Rarest. |

Cyrillic false friends against Latin are a known source of beginner misreadings [39]. Interleave each false friend with its Latin look-alike in recognition drills (cheap facet), and in writing drills **[E~]** [16].

### 4.3 Chinese (Simplified and Traditional)
**Standards [E]:**
- PRC stroke order: **GF 0023-2020 通用规范汉字笔顺规范**, 8,105 characters. It supersedes the 1997 standard [40].
- Taiwan stroke order: the MoE **常用國字標準字體筆順手冊** [40]. Some characters differ between the two standards, so store stroke data per standard and per character set.

**Stroke-type layer (S0 for the script) [E~/H]:**
- Teach the basic strokes: 横 héng, 竖 shù, 撇 piě, 点 diǎn, 捺 nà, 提 tí, plus the 折/钩 compounds (about 25–32 named stroke types).
- Teach the core order rules: top→bottom; left→right; horizontal before vertical; 撇 before 捺; outside→inside, then close the frame; centre before symmetric sides.

**Components first [E].**
- Explicit radical and component instruction helps CFL learners learn new characters (Taft & Chung 1999) [41]. Learners rate component strategies as among the most useful (Shen 2005) [41b]. Radical-based grouping helps under some conditions [41c].
- Too much simultaneous radical and stroke annotation can interfere [28c]: show the component structure, but don't overload the screen.

**Order [E/H]:** each character should be both frequent *and* buildable from known components.
1. **Pictographic, high-frequency simple characters that also serve as components:** 一 二 三 十 人 口 日 月 木 水 火 山 土 女 子 大 小 中 心 手 目 田 力 王 门/門 …
2. Then use a **topological order**: every component before the characters that contain it (cf. Yan et al.'s topological-sort optimisation [42]). Weight it by
   - character frequency (top 100 ≈ 40% of text, top 1,000 ≈ 86–91%, top ~3,000 ≈ 99% [43]);
   - membership in exam handwriting lists: the HSK 3.0 handwriting list of **100 characters for levels 1–2**, rising to ~1,200 at the advanced levels [44a]; the TOCFL 8,000-word list for Traditional [44b];
   - usefulness for the user's chosen domains.

**Simplified vs Traditional [E~/H].**
- Recommend **one primary set per learner**. The default is Simplified for HSK/Mainland goals and Traditional for Taiwan/Hong Kong/TOCFL goals, chosen at onboarding.
- **The second set is a "variant layer"**, unlocked after about 300 Mastered characters. It focuses on characters whose forms differ, grouped by systematic simplification rules (言→讠, 金→钅, 門→门, 馬→马, 糸→纟); shared characters carry over free.
- Evidence:
  - Transfer is **asymmetric**: Simplified readers transfer analytic skills to Traditional better than the reverse [45a].
  - A programme teaching both sets from scratch found many learners acquired both, though most preferred Simplified [45b].
  - Learning both from day 1 doubles load during the stroke and component phase, when working memory is the bottleneck [30].
- Users who insist can turn on "both, in parallel"; it then shows the pair together only for differing characters.

**Data:**
- **Make Me a Hanzi** / **Hanzi Writer** stroke data covers both sets (Arphic Public License; modifications must be released freely) [46].
- **CC-CEDICT** for glosses (CC BY-SA).
- Taiwan-standard stroke data must be checked separately.

### 4.4 Children's Latin letters (first writing)
- **UK practice [E~ / official guidance].** The national curriculum asks Year 1 pupils to form lowercase letters correctly and to *group letters into formation families*. Schools use four families [31]:
  - **curly caterpillar** (anticlockwise from the top right): c a d g o q e s f;
  - **long ladder**: l i t u j y;
  - **one-armed robot**: r n m h b p k;
  - **zig-zag**: v w x z.
- **Handwriting Without Tears** [47] teaches capitals first, using frame-and-grid starts. Its lowercase order begins with **c o s v w t** (letters shaped like their capitals) and **separates b from d and g from q** to prevent reversals.
- **Recommended Escriba order for children [H, drawn from both programmes]:**

| Step | Letters | Notes |
|---|---|---|
| 1 | **c o a d g q** | Curly family; teach the shared start. Put d and g in a later sub-batch than b and q. |
| 2 | **l i t j** | Ladder |
| 3 | **r n m h** | Robot |
| 4 | **u y** | — |
| 5 | **e s f** | — |
| 6 | **k b p** | b is kept away from d by several sessions |
| 7 | **v w x z** | Zig-zag |

  Capitals come in parallel only for the child's name and for sentence starts.
- **Content order:** link letters to phonics (sounds) and to the child's own name. Words use only mastered letters (decodable). The illustrated embedded mnemonics [27] are the default for children.
- **Pre-writing:** at most a few minutes of strokes (|, —, O, +, /, \, X), then move straight to letters, because motor-only drills show ≈0 transfer [11].

---

## 5. The progression ladder and vocabulary selection

### 5.1 Ladder

CEFR describes communicative ability, not handwriting, so the alignment below is approximate and refers to the *content's* language level [48]. The script track (L0–L3) can be completed without knowing the language, using glosses.

| Level | Unit | Length | Content source | CEFR | Unlock rule |
|---|---|---|---|---|---|
| L0 | Strokes / components (Chinese strokes, Arabic base shapes, children's pre-writing) | 1 stroke | — | — | Start |
| L1 | Single letters / characters (isolated form) | 1 glyph | Script order (section 4) | — | L0 done |
| L2 | Forms in context: Arabic positional forms and joins, Cyrillic cursive joins, two-character Chinese words | 2 glyphs | — | Pre-A1 | ≥ 80% of the family Acquired |
| L3 | **2–3 letter decodable words** | 2–3 | Frequency list filtered to known letters | Pre-A1 | ≥ 80% of the family Acquired |
| L4 | **4–7 letter high-frequency words**, cognates first | 4–7 | KELLY A1 / frequency lists | A1 | ≥ 60% of the alphabet Mastered |
| L5 | **2–3 word chunks**: greetings, noun+adjective, collocations ("good morning", "red flower") | 2–3 words | Phrasebook / KELLY A1 | A1 | Alphabet task ≥ 30% of `ALPM_known` |
| L6 | **Short sentences** (4–8 words), one idea | ≤ 8 words | Tatoeba (CC BY) / original | A1–A2 | ≥ 50% |
| L7 | **Proverbs and short quotes** (≤ 15 words) | ≤ 15 | PD literature, science, proverbs (section 7) | A2 | ≥ 50% |
| L8 | **Verses / couplets** (2–4 lines): PD poetry, folk songs, Tang poems, Pushkin, al-Mutanabbi | 2–4 lines | PD only | A2–B1 | ≥ 60% |
| L9 | **Short paragraph** (30–60 words) in a chosen domain | 30–60 | Original texts written for the domain dictionary | B1 | ≥ 70% |
| L10 | **Paragraphs** (80–150 words): domain articles, PD essay excerpts | 80–150 | PD / original | B1–B2 | ≥ 70% plus fluency (S6 on ≥ 80% of the glyphs) |
| L11 | **Dictation and free composition**: write from audio or meaning, write your own sentence or caption | Free | User prompts | B1+ | Opt-in |

Running across every level:
- **Mixing:** reviews from lower levels keep being interleaved.
- **Choice:** at L5 and above, the user picks the next domain or quote collection from 2–3 options.
- **Calligraphy track** (section 6.3): a separate optional ladder of the same items in a chosen style, unlocked once an item is Mastered.

### 5.2 Picking vocabulary
- **Frequency first.** Use:
  - **KELLY** lists: about 9,000 words per language with CEFR levels A1–C2 for **Arabic, Chinese, Russian** and English, cross-translated [49];
  - **SUBTLEX** subtitle frequencies (English, Chinese SUBTLEX-CH, Spanish, French);
  - HSK 3.0 / TOCFL for Chinese [44];
  - for Russian, the Lyashevskaya & Sharoff frequency dictionary;
  - for Arabic, the Buckwalter & Parkinson frequency dictionary and KELLY.
  
  Check each list's licence before bundling it.
- **Within a level, prefer:**
  1. cognates and loanwords from the reference language: Spanish↔Arabic *aceite/زيت*, *azúcar/سكر*, *almohada*; Russian *такси, кофе, парк, банан*; Chinese loans like 咖啡, 沙发;
  2. words that are **decodable** from the glyphs the user has Mastered;
  3. concrete, imageable nouns, for dual coding.
- **Domain dictionaries.** Each word carries tags `{domain, CEFR, frequency rank, script-glyph set}`, so the generator can pick "words in *gardening* using only known letters".

### 5.3 Domain list

**Generic "cover-all" domains (18).** These are built from the CEFR/Threshold Level themes (personal identification, house and home, daily life, free time and entertainment, travel, relations with other people, health and body care, education, shopping, food and drink, services, places, language, weather) [48][50], plus the ACTFL/AP themes (Families and Communities, Personal and Public Identities, Beauty and Aesthetics, Science and Technology, Contemporary Life, Global Challenges) [51]:

1. People & identity (names, nationality, jobs, describing people)
2. Family & relationships
3. Home & household objects
4. Food & drink, cooking
5. Daily routine, time, dates, calendar
6. Numbers, quantities, money & basic math
7. Body, health & wellbeing
8. Shopping & services
9. Travel, transport & directions
10. Places: city, country, buildings
11. Nature: weather, seasons, landscape, environment
12. Animals & plants
13. School, learning & work
14. Free time, sports & games
15. Arts, music, beauty & aesthetics (feeds the calligraphy track)
16. Science & technology
17. Culture, traditions, holidays & religion (handle with care)
18. Feelings, opinions & communication (greetings, politeness, media)

**Hobby / interest domains** (user-selectable, add to the list over time): gardening and houseplants (tillandsias!); crochet, knitting and sewing; cooking and baking; coffee and tea; astronomy; birdwatching and wildlife; hiking and outdoors; cycling and running; football and other sports; chess and board games; music theory and instruments; photography; drawing and painting; calligraphy and typography; programming and computing; mathematics; physics; chemistry; biology and medicine; history; geography and maps; film and theatre; pets; cars and mechanics; travel phrases for specific countries; faith texts (opt-in).

---

## 6. Engagement without a story

### 6.1 What the evidence says
- **Gamification works, modestly.** Sailer & Homner 2020 meta-analysis: cognitive g = 0.49, motivational g = 0.36, behavioural g = 0.25. Heterogeneity is high, and the cognitive effect is the most robust in rigorous studies [52]. **[E]**
- **Rewards can undermine intrinsic interest.** Deci, Koestner & Ryan 1999 (128 studies): *expected tangible* rewards contingent on engagement, completion or performance undermine free-choice intrinsic motivation (d ≈ −0.28 to −0.40). The effect is stronger in **children**. **Positive informational feedback increases** it (d ≈ +0.33) [53]. **[E]**
- **Choice helps.** Patall et al. 2008 (41 studies): choice increases intrinsic motivation, effort and performance, with diminishing returns beyond about 5 options [54]. **[E]**
- **Streaks are not established.** There is no peer-reviewed causal evidence for streaks in learning outcomes. Company data show lower streak thresholds keep far more people going, and streaks work through loss aversion, which can push people toward "the easiest lesson to keep the streak" [55]. **[E~ weak]**
- **Flow:** GameFlow's challenge/skill balance, clear goals and feedback (cited in arabiya's research) is a design-critique framework, not efficacy evidence.
- **Calligraphy as intrinsic motivation:** calligraphic handwriting is associated with lower heart rate, relaxation and better attention in small trials (Kao's group and others) [56]. This is **[E~ weak]**, but consistent with offering calligraphy as a calm, aesthetic, self-directed activity.

### 6.2 Design recommendations
1. **Visible competence.** Show a per-glyph mastery map (the alphabet as a grid colouring in from Seen → Acquired → Mastered → Fluent), speed and smoothness curves against the user's own baseline, and "then vs now" comparisons of their own handwriting. This is informational feedback, which raises intrinsic motivation [53]. **[E]**
2. **Autonomy:** the user picks domains, quote collections, calligraphy styles and the script order variant. Offer 2–4 options at a time, not dozens [54]. **[E]**
3. **Meaningful payoff instead of story:** each unit ends by writing something real with the glyphs just learned, such as one's name, a friend's name, a proverb, a line of a poem, or a plant label for the garden. **[H]**
4. **Streaks, done gently:** use a *weekly* goal (e.g. 4 of 7 days), automatic freezes, and no shaming. Keep streaks off by default for children. Never gate content on streaks. **[H, guided by 53/55]**
5. **No tangible rewards for completion** (gems, prizes), especially for children. Cosmetic unlocks tied to mastery, such as new ink colours or new nibs, are acceptable as *unexpected* or *informational* rewards. **[E]** [53]
6. **Optional challenges:** time-attack, accuracy streaks and "write the alphabet in 60 s" personal bests, with comparisons only to oneself by default.
7. **Children vs adults [E/E~]:**
   - Children: shorter sessions (5–8 min); 2–3 new letters; big targets; illustrated mnemonics [27]; more tracing early; praise that names the specific thing done well; a parent dashboard; streaks and leaderboards off; capacity limits [32]; stronger reward-undermining effects [53].
   - Adults: transparency (why this item is next), control over pace, meaningful and domain content, speed metrics.
   - Arabiya's separation of story from mastery carries over directly: **exposure is never recorded as mastery**.

### 6.3 Calligraphy track and "thumbs-up"
- **Separate everyday legibility from calligraphic precision** (an arabiya decision; keep it).
- Each calligraphy style needs its own reviewed rubric for proportions, nib angle, joins and rhythm, and must never penalise valid everyday variants.
- **Example styles:**
  - Arabic: Naskh, Ruqʿa, Thuluth, Diwani, Kufic.
  - Chinese: 楷书 kǎishū first, then 行书 xíngshū, 隶书 lìshū.
  - Cyrillic: пропись cursive, ustav/poluustav (historical), modern brush lettering.
  - Latin: italic, copperplate, foundational hand.
- **Thumbs-up gallery:** users browse exemplars (PD manuscripts, commissioned or licensed hands, and opt-in user submissions) and thumbs-up the styles they like. The likes then:
  - (a) choose the default exemplar font for "See" and "Compare";
  - (b) recommend calligraphy lessons;
  - (c) feed a "beautiful handwriting" collection.
  
  This exercises autonomy [54] and gives aesthetic goals **[H]**.
- **Stylus features:** pressure and tilt are optional enhancements only. A broad-nib simulation uses pointer tilt where it is available. Phones must remain fully usable.

---

## 7. Copyright: what is safe to ship

*This is not legal advice. Get a review before commercial launch, and record provenance for every content item.*

### 7.1 Facts
- **US public domain:** works published in **1930 or earlier** are PD in the US as of Jan 1, 2026 (1931 joins on Jan 1, 2027). Sound recordings are on a separate 100-year schedule: 1925 recordings are now PD [57].
- **Life+70 countries** (EU, UK, Russia and others): a work is PD only if its author died in **1955 or earlier** (as of 2026). Some countries are longer: **Mexico is life+100**, so only authors who died by 1925.
- **No safe word count.** US fair use is a case-by-case four-factor test, and the Copyright Office says there is no fixed number of words [58]. Short phrases and titles are not copyrightable [59], but a famous film line is part of a copyrighted screenplay, and taking the "heart" of a short work weighs against fair use.
- **Song lyrics:** displaying them requires a **print/lyric licence** from the publishers, usually via aggregators such as LyricFind or Musixmatch. Performance licences do not cover text display. Even a verse is risky [60].
- **Translations are separate works.** A PD original in a modern translation is still copyrighted. Use PD translations or our own.
- **Wikiquote** text is CC BY-SA, but the quotations themselves keep their original copyright. Use it as a *finder* for sourced, attributed quotes, not as a licence.

### 7.2 Pipeline design
Tag every content item with `{source, author, author_death_year, first_pub_year, translator, licence, jurisdictions_ok[], attribution_text, verified_quote_source}`. Then:

**Tier A: ship in the bundle.**
- (a) Works PD worldwide: author died ≤ 1925 for full safety including Mexico, or ≤ 1955 plus published ≤ 1930 for US + EU/UK.
  - Examples: Cervantes, Shakespeare, Molière, Victor Hugo, Pushkin, Tolstoy, Chekhov, Dostoevsky, classical Arabic poetry (al-Mutanabbi, Abu Nuwas, Ibn Arabi), Gibran (d. 1931, so PD in life+70 jurisdictions, but check his 1923 English works for Mexico), Tang/Song poetry, the Analects, Laozi.
  - Science: Galileo, Newton, Darwin, Faraday, Curie (d. 1934), Einstein (d. 1955; his writings are PD in life+70 countries from 2026, but check publication dates for the US).
- (b) **CC0 / CC BY** corpora: **Tatoeba** sentences (CC BY 2.0 FR, some CC0) for sentence levels with translations in many languages; Wikisource PD texts; Project Gutenberg texts (strip the Gutenberg trademark/licence header if redistributing).
- (c) US federal government works such as NASA texts (US PD; check other jurisdictions).
- (d) **Original content** that we write or commission: domain paragraphs, example sentences, "movie-style" lines, original verses.
- (e) Traditional proverbs, nursery rhymes and folk songs, as text *we* transcribe, not someone else's modern arrangement or translation.

**Tier B: needs a licence, not shipped by default.**
- Modern book quotes, film or TV quotes, and any song lyrics after 1930.
- If wanted: a lyric licence through an aggregator, or a publisher agreement for a curated "modern quotes" pack.

**Tier C: user-supplied.** Users can paste their own text (a favourite quote or song) for *private* practice. It is stored privately, never shared or redistributed, and the terms of service make the user responsible. This keeps most of the value of "write my favourite song verse" without our distributing the text.

**Also:**
- **Data licences:** Make Me a Hanzi / Hanzi Writer stroke data is under the Arphic Public License, a copyleft for the data [46]. CC-CEDICT is CC BY-SA. Check the KELLY and SUBTLEX licences. **arabiya is GPL-3.0**: reusing its Dart code or data (the alphabet catalogue, stroke waypoints, ink rubric) makes escriba's distributed code GPL-3.0 too. Either accept that, reimplement, or ask the author, who is the same organisation, to relicense.
- **Religious texts** (Qur'an, Bible): the texts are PD, but put them in an opt-in "faith texts" domain with respectful handling. Never use them in games or as fail examples.
- **Quote accuracy:** many popular quotes are misattributed. Require a primary-source citation (`verified_quote_source`) before shipping a quote.

---

## 8. The sibling project (arabiya): what applies and what doesn't

Sources read:
- `README.md`
- `plan/comic-writing-direction.md` (the main research document)
- `plan/roadmap.md`
- `openspec/specs/*`
- `lib/src/data/arabic_alphabet_catalog.dart`
- `lib/src/ink/ink_rubric.dart`

**Applies, so adopt it:**
- **The north star:** independent, legible, comfortable writing. Chapter completion, tracing, recognition confidence and XP are *not* evidence of fluent writing. Track formation, dot distinctions, contextual forms, joins and non-joins, spacing, recall, spelling, composition and speed **separately**.
- **Progression:** motor familiarisation → guided formation → copying → recall → contextual joins → words from audio or meaning → short messages → unfamiliar composition, with spaced, varied returns. This matches sections 2.5 and 5.1.
- **Assessment honesty.** Separate three questions: what the user intended to write, whether it is legible and well formed, and whether they can retrieve it independently. Start with transparent geometric checks on a small reviewed set (coverage, extra ink, required components, dot placement). Reject taps, scribbles and partial paths. Allow legitimate variants and delayed dots. **Don't impose one rigid stroke order for Arabic.** Feedback names one concrete next action, with no invented precision scores. Build an educator-labelled benchmark split by writer, device and session, and measure false accept and false reject before any model training.
- **Ink capture:** coordinates, timestamps, pointer type, optional pressure and tilt, pen lifts, stroke order. Pointer Events with coalesced events where available. Test on real devices (Yoga stylus laptops, iPhone).
- **Recogniser options:** ML Kit digital ink has no web SDK; MyScript is cloud-only; $P+ is a baseline; ONNX Runtime Web (WASM) for a future local model.
- **Calligraphy as a separate track** with style-specific, educator-reviewed rubrics.
- **Non-dominant-hand play** as a separate, non-promised experiment.
- **Readability numbers** (proposed, not standards): letter demos at 96–160 logical px, learning words at 48–64, controls at ≥ 24, touch targets around 56 px, support for 200% text scaling, no artificial Arabic letter-spacing, room for marks.
- **Arabic letter staging:** ا و ي ب ت ث / د ذ ر ز / ن م ل ك ه / ج ح خ س ش / ف ق ع غ / ص ض ط ظ. Section 4.1 adjusts it slightly (ن moves into the tooth family; ص ض move next to س ش).
- **Spanish phonetic bridges and cognates** (ذ ≈ the soft d of *almohada*, خ ≈ Spanish j, زيت/aceite, سكر/azúcar). These are directly useful as reference-language example words.

**Does not apply, so drop it:**
- The comic and story layer: SceneBeat model, chapters, cast, regional books, character voices, dialect switchboard, the courtship/rooftop scenes, layered replay.
- Writing as a way to trigger story consequences. Replace it with meaningful real-world payoffs (section 6.2-3).
- Story-gated progression. Arabiya's audit already found its old chapter gate awarded mastery from one multiple-choice answer, which is exactly what to avoid.
- Dialect and register work: out of scope for a script-writing app, beyond choosing MSA spellings.

**Partly applies:**
- Valve's "Director" pressure/recovery pacing becomes our *session distress rule* (section 3.7): supported attempt → independent attempt → relief, driven by measured skill.

**Licence caution:** arabiya is GPL-3.0 (section 7.2).

---

## 9. Open questions and what to measure
1. Validate the shape-score thresholds (pass/fail, 0.85) against an educator-labelled benchmark for each script.
2. Fit `k_script` and the per-user FSRS parameters after about 200 attempts and about 400 reviews respectively.
3. Run an A/B test on new-items-per-session (3 vs 5) against 7-day retention.
4. Compare trace-skip for adults (straight to copy) against 1 trace.
5. Run an A/B test on cursive-first vs print-first Russian handwriting.
6. Check whether the 50%/70% of `ALPM_known` unlock thresholds predict comfortable paragraph writing (measure the drop-off).
7. Get the arabiya relicensing decision.

---

## References

1. Wiley, R. W., & Rapp, B. (2021). The Effects of Handwriting Experience on Literacy Learning. *Psychological Science*. https://pmc.ncbi.nlm.nih.gov/articles/PMC8641140/ · press summary https://www.sciencedaily.com/releases/2021/07/210708111508.htm
2. Longcamp, M., et al. (2008). Learning through Hand- or Typewriting Influences Visual Recognition of New Graphic Shapes. *J. Cognitive Neuroscience*. https://www.semanticscholar.org/paper/Learning-through-Hand-or-Typewriting-Influences-of-Longcamp-Boucard/788523aec6e98c49e018c6de714ef9d50601e651
3. Longcamp, M., et al. (2006). Remembering the orientation of newly learned characters depends on the associated writing knowledge. https://www.researchgate.net/publication/6782573
4. Advantage of Handwriting Over Typing on Learning Words: N400 evidence (2021). https://pmc.ncbi.nlm.nih.gov/articles/PMC8222525/
5. Tan, L. H., Spinks, J. A., Eden, G., Perfetti, C., & Siok, W. T. (2005). Reading depends on writing, in Chinese. *PNAS* 102(24). https://www.pnas.org/doi/pdf/10.1073/pnas.0503523102
6. Guan, C. Q., Liu, Y., Chan, D. H. L., Ye, F., & Perfetti, C. A. (2011). Writing strengthens orthography and alphabetic-coding strengthens phonology in learning to read Chinese. *J. Educational Psychology* 103(3). https://www.semanticscholar.org/paper/Writing-strengthens-orthography-and-strengthens-in-Guan-Liu/3af7ec4fd0a673f064dde081f9cb067334fda743
   6b. How Characters Are Learned Leaves Its Mark on the Neural Substrates of Chinese Reading (2022). https://www.eneuro.org/content/9/6/ENEURO.0111-22.2022
7. James, K. H., & Engelhardt, L. (2012). The effects of handwriting experience on functional brain development in pre-literate children. *Trends in Neuroscience and Education* 1. https://can.lab.indiana.edu/publications/pub-files/2012-james-engelhardt.pdf
8. Li, J. X., & James, K. H. (2016). Handwriting generates variable visual output to facilitate symbol learning. *JEP: General* 145. https://www.apa.org/pubs/journals/features/xge-xge0000134.pdf
9. Perea, M., et al. (2025). The impact of handwriting and typing practice in children's letter and word learning. *J. Experimental Child Psychology*. https://www.sciencedirect.com/science/article/pii/S0022096525000013 · https://www.uv.es/mperea/HandwritingJECP.pdf
10. Character amnesia: Huang et al. (2021) mega-study; 30-item test (2024). https://link.springer.com/article/10.1007/s11145-023-10506-3 · https://doi.org/10.1162/jocn_a_02346
11. Santangelo, T., & Graham, S. (2016). A Comprehensive Meta-analysis of Handwriting Instruction. *Educational Psychology Review* 28. https://eric.ed.gov/?id=EJ1100680
12. Adesope, O. O., Trevisan, D. A., & Sundararajan, N. (2017). Rethinking the Use of Tests: A Meta-Analysis of Practice Testing. *Review of Educational Research* 87(3). https://www.researchgate.net/publication/315706448
13. Cepeda, N. J., Vul, E., Rohrer, D., Wixted, J. T., & Pashler, H. (2008). Spacing effects in learning: A temporal ridgeline of optimal retention. *Psychological Science* 19. https://files.eric.ed.gov/fulltext/ED505660.pdf
14. open-spaced-repetition. srs-benchmark (accessed 2026-11). https://github.com/open-spaced-repetition/srs-benchmark
15. Secondary summaries of FSRS vs SM-2 benchmark results. https://www.taalhammer.com/how-fsrs-works/ · https://studycardsai.com/blog/spaced-repetition-statistics
16. Brunmair, M., & Richter, T. (2019). Similarity matters: A meta-analysis of interleaved learning and its moderators. *Psychological Bulletin* 145(11). https://www.psychologie.uni-wuerzburg.de/fileadmin/06020400/2019/Brunmair_Richter_in_press__2019_META-ANALYSIS_OF_INTERLEAVED_LEARNING.pdf
17. Joseph, L. M., Konrad, M., et al. (2012). A meta-analytic review of the cover-copy-compare and variations of this self-management procedure. *Psychology in the Schools* 49. https://www.researchgate.net/publication/264296795 · https://files.eric.ed.gov/fulltext/EJ1182861.pdf
18. Kulik, C.-L. C., Kulik, J. A., & Bangert-Drowns, R. L. (1990). Effectiveness of Mastery Learning Programs: A Meta-Analysis. *RER*. http://competencyworks.pbworks.com/w/file/fetch/70372726/1170612.pdf
    18b. Slavin, R. E. (1990). Mastery Learning Re-Reconsidered. http://competencyworks.pbworks.com/w/file/fetch/70372686/1170613.pdf
19. Shute, V. J. (2008). Focus on Formative Feedback. *RER* 78. https://myweb.fsu.edu/vshute/pdf/shute%202008_b.pdf
20. Kalyuga, S., et al. Expertise reversal effect. https://link.springer.com/article/10.1007/s11251-009-9102-0
21. Winstein, C. J., & Schmidt, R. A. (1990). Reduced frequency of knowledge of results enhances motor skill learning. https://www.researchgate.net/publication/232429606
    21b. Meta-analysis of the reduced relative feedback frequency effect (2022). https://www.sciencedirect.com/science/article/abs/pii/S1469029222000334
22. Medwell, J., & Wray, D. (2014). Handwriting automaticity: the search for performance thresholds. *Language and Education* 28(1). https://nottingham-repository.worktribe.com/OutputFile/713765
    22b. Berninger alphabet task (Alph15), PAL. https://inspe.univ-poitiers.fr/wp-content/uploads/sites/513/2020/05/BerningerRichardsAbbottCONF.pdf · https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2013.00818/full
23. Barnett, A., et al. DASH 17+ (17–25-year-olds) and DASH-2. https://www.researchgate.net/publication/227021086 · https://www.pearsonassessments.com/content/dam/school/global/clinical/us/assets/dash/dash-technical-report.pdf · https://www.sasc.org.uk/media/vwcndzk1/dash2-guidance-stec-june-2024-vs2.pdf
24. Van der Weel, F. R., & Van der Meer, A. L. H. (2024). Handwriting but not typewriting leads to widespread brain connectivity. *Frontiers in Psychology*. https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2023.1219945/full
    24b. Pinet & Longcamp, general commentary. https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2024.1517235/full
25. Morehead, K., Dunlosky, J., & Rawson, K. A. (2019). How much mightier is the pen than the keyboard for note-taking? *Educational Psychology Review* 31. https://www.semanticscholar.org/paper/How-Much-Mightier-Is-the-Pen-than-the-Keyboard-for-Morehead-Dunlosky/1efbbebd1d2fce0519c959bc075bcd87a7bd87a8
26. Typed vs handwritten lecture notes meta-analysis (2024). https://www.researchgate.net/publication/382215211
27. Shmidman, A., & Ehri, L. C. (2010). Embedded picture mnemonics to learn letters. *Scientific Studies of Reading* 14(2). https://www.semanticscholar.org/paper/Embedded-Picture-Mnemonics-to-Learn-Letters-Shmidman-Ehri/706d4e0b8c221a67194101dee633351e638acc28 · https://www.thereadingleague.org/wp-content/uploads/2025/01/Brick-by-Brick-Insights-on-Alphabet-Instruction-From-Research.pdf
28. Chinese stroke-order studies:
    28a. Influence of computer-assisted stroke order learning on Chinese character writing. https://www.chinaxiv.org/user/view.htm?uuid=75f60c65-d585-4c7a-a781-29f8d0bac37d&filetype=pdf
    28b. Effect of stroke-order learning and handwriting exercises on recognizing and writing Chinese characters by CFL learners (2017). https://www.sciencedirect.com/science/article/abs/pii/S0747563217302649
    28c. Interference effects of radical markings and stroke order animations (2022). https://www.ncbi.nlm.nih.gov/pmc/articles/PMC9403612/
    28d. Examination of Chinese character writing errors among CFL learners. https://www.researchgate.net/publication/359139135
29. Bjork, E. L., & Bjork, R. A. Making things hard on yourself, but in a good way. https://static1.squarespace.com/static/631f3333434573769b6da366/t/64513774777e291579ff8078/1683044212516/2019.01.09+Bjork.pdf
30. Cowan, N. (2001). The magical number 4 in short-term memory. *Behavioral and Brain Sciences*. https://www.researchgate.net/publication/11830840
31. UK primary handwriting families and the Year 1 curriculum expectation. https://fox.rbkc.sch.uk/wp-content/uploads/2025/10/Parents-and-carers-developing-handwriting-workshop-PDF.pdf · https://www.gov.uk/government/publications/national-curriculum-in-england-english-programmes-of-study
32. Gathercole, S. E., Pickering, S. J., Ambridge, B., & Wearing, H. (2004). The structure of working memory from 4 to 15 years of age. *Developmental Psychology*. https://personalpages.manchester.ac.uk/staff/ben.ambridge/papers/Gathercole,%20Pickering,%20Ambridge%20&%20Waring%20(2004).pdf
33. Burns, M. K. (2004). Empirical analysis of drill ratio research. *Remedial and Special Education*. https://journals.sagepub.com/doi/10.1177/07419325040250030401
34. Graham, S., Berninger, V., Weintraub, N., & Schafer, W. (1998). Development of handwriting speed and legibility in grades 1–9. *J. Educational Research* 92. https://www.montgomeryschoolsmd.org/siteassets/district/departments/hiat/resources/handwriting_speeds.pdf
35. NIV handwriting automaticity (Mai & Marquardt; Tucha). https://journals.plos.org/plosone/article?id=10.1371%2Fjournal.pone.0296096 · https://www.frontiersin.org/journals/psychology/articles/10.3389/fpsyg.2016.01308/full
36. Diglossia and Orthographic Complexity in Arabic: A Critical Review (2026). https://link.springer.com/article/10.1007/s10936-026-10214-3 · Early spelling errors in Arabic: visual-orthographic features (2025). https://link.springer.com/article/10.1007/s11145-025-10731-y
    36b. Asaad, H., & Eviatar, Z. (2013). The effects of orthographic complexity and diglossia on letter naming in Arabic. https://iipdm.haifa.ac.il/images/publications/Zohar_Eviatar/Asaad&Eviatar2013a.pdf
37. Ruqʿah script. https://en.wikipedia.org/wiki/Ruq%CA%BFah_script · Naskh/Ruqʿa practitioner guidance. https://arabify.org/arabic-calligraphy-guide
38. Russian cursive. https://en.wikipedia.org/wiki/Russian_cursive
39. Cyrillic false friends for Latin readers (practitioner guides). https://www.fluentin3months.com/russian-alphabet/ · https://dailycyrillic.com/learn/how-to-read-russian
40. Stroke Orders of the Commonly Used Standard Chinese Characters (GF 0023-2020); Taiwan MoE handbook. https://en.wikipedia.org/wiki/Stroke_Orders_of_the_Commonly_Used_Standard_Chinese_Characters · https://en.wikipedia.org/wiki/Stroke_order
41. Taft, M., & Chung, K. (1999). Using radicals in teaching Chinese characters to second language learners. https://www.researchgate.net/publication/268260875
    41b. Shen, H. H. (2005). An investigation of Chinese-character learning strategies among non-native speakers of Chinese. https://www.researchgate.net/publication/223426174
    41c. The Effect of Radical-Based Grouping in Character Learning in CFL. https://www.lrdc.pitt.edu/perfettilab/pubpdfs/ChineseRadicalBasedGrouping.pdf
42. Yan, X., et al. (2016). Optimizing the Learning Order of Chinese Characters Using a Novel Topological Sort Algorithm. https://arxiv.org/pdf/1602.08742
43. Chinese character frequency (Jun Da, MTSU). https://lingua.mtsu.edu/chinese-computing/old-version1/statistics/chisa.html · https://en.wikipedia.org/wiki/Modern_Chinese_characters
44. Chinese exam lists:
    44a. HSK 3.0 standards (GF 0025-2021) and handwriting list. https://en.wikipedia.org/wiki/Hanyu_Shuiping_Kaoshi · https://www.thepurelanguage.com/Articles/Hsk3HandwritingList
    44b. TOCFL 華語八千詞表. https://en.wikipedia.org/wiki/Test_of_Chinese_as_a_Foreign_Language
45. Simplified vs Traditional:
    45a. Liu, T., et al. (2016). Transfer of perceptual expertise: simplified and traditional Chinese character recognition. *Cognitive Science*. https://onlinelibrary.wiley.com/doi/10.1111/cogs.12307
    45b. Teaching both Simplified and Traditional characters to learners of Chinese as L2 (2023). https://journals.uni-lj.si/ala/article/view/14407
46. Hanzi Writer (MIT code; Arphic-licensed data from Make Me a Hanzi). https://github.com/chanind/hanzi-writer
47. Learning Without Tears: teaching order. https://www.lwtears.com/support/product-information/why-handwriting-without-tears-teaching-order-different-how-does-it-work · https://www.lwtears.com/sites/default/files/2022-03/HWT-TEACHING-ORDER-PRINT.pdf
48. Council of Europe. CEFR (2001) and the CEFR Guide for Users. https://rm.coe.int/common-european-framework-of-reference-for-languages-learning-teaching/16802fc1bf · https://www.ecml.at/Portals/1/documents/CoE-documents/CEFR%20Guide%20for%20users.pdf
49. Kilgarriff, A., et al. (2014). Corpus-based vocabulary lists for language learners for nine languages (KELLY). *Language Resources and Evaluation* 48. https://ssharoff.github.io/kelly/ · https://spraakbanken.gu.se/en/projects/kelly
50. van Ek, J. A., & Trim, J. L. M. *Threshold 1990*. https://s9577412bcd03c8a2.jimcontent.com/download/version/1532622236/module/13603507427/name/072_Threshold%20Level_1990_EK_TRIM.pdf
51. ACTFL World-Readiness Standards; NYSED themes; College Board AP language themes. https://www.actfl.org/educator-resources/world-readiness-standards-for-learning-languages · https://www.nysed.gov/sites/default/files/programs/world-languages/standards-themes-topic-proficiency-ranges_0.pdf · https://secure-media.collegeboard.org/digitalServices/pdf/ap/ap-course-overviews/ap-spanish-language-and-culture-course-overview.pdf
52. Sailer, M., & Homner, L. (2020). The gamification of learning: a meta-analysis. *Educational Psychology Review* 32. https://opus.bibliothek.uni-augsburg.de/opus4/files/109056/109056.pdf
53. Deci, E. L., Koestner, R., & Ryan, R. M. (1999). A meta-analytic review of experiments examining the effects of extrinsic rewards on intrinsic motivation. *Psychological Bulletin* 125. https://home.ubalt.edu/tmitch/642/articles%20syllabus/Deci%20Koestner%20Ryan%20meta%20IM%20psy%20bull%2099.pdf
54. Patall, E. A., Cooper, H., & Robinson, J. C. (2008). The effects of choice on intrinsic motivation and related outcomes: a meta-analysis. *Psychological Bulletin* 134. https://eric.ed.gov/?id=EJ787695
55. Streak evidence (weak / company-reported). https://oulurepo.oulu.fi/bitstream/handle/10024/54117/nbnfioulu-202502121605.pdf?sequence=1&isAllowed=y · https://mobbin.com/blog/streaks-are-about-losing-a-study-of-859-streak-designs
56. Kao, H. S. R., et al. Chinese calligraphic handwriting for health and behavioural therapy; RCTs. https://www.tandfonline.com/doi/abs/10.1080/00207590544000059 · https://www.sciencedirect.com/science/article/abs/pii/S0020748909003502 · https://journals.plos.org/plosone/article/file?id=10.1371%2Fjournal.pone.0214917&type=printable
57. Duke Center for the Study of the Public Domain: Public Domain Day 2026. https://web.law.duke.edu/cspd/publicdomainday/2026/
58. U.S. Copyright Office: Fair Use FAQ. https://www.copyright.gov/help/faq/faq-fairuse.html · Fair Use Index https://www.copyright.gov/fair-use/
59. U.S. Copyright Office Circular 33: Works Not Protected by Copyright. https://www.copyright.gov/circs/circ33.pdf
60. Lyric display rights and LyricFind. https://www.musicadmin.com/guides/what-are-lyric-rights/ · https://en.wikipedia.org/wiki/LyricFind
61. Sibling project: arabiya (GPL-3.0), especially `plan/comic-writing-direction.md`. https://github.com/8007342/arabiya

**Verification notes.** Several PMC full texts (refs 1 and 8) could not be fetched during this session (connection resets), so their figures come from abstracts and press releases. The DASH, Medwell & Wray, Graham 1998 and some meta-analysis numbers come from secondary summaries. Check the effect sizes against the originals before quoting them externally.
