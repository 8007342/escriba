# Flow, hint timing, pace and rewards

Research of 2026-12-31 for `plan/notebook-flow.md`. No code, spec or asset was changed. It builds on `practice-modes/research.md` (PM), `level-and-pace/README.md` (LP) and `pedagogy.md` (PED) and does not repeat them.

Marks: **[E]** evidence from a source read; **[M]** measured here, in this code; **[J]** judgement. Every number without [E] or [M] is a starting value to tune on the iPad. Section 6 says how each source was read.

## In short

1. **Flow.** The Director hears trouble but not speed, and its one "give me more" signal (`wantsMore`) is read by nothing. Speed should shorten what lies between cards, never the learner's time on a card.
2. **Hints.** Blank first is well supported. No source gives wait lengths. Each step of the sequence maps onto a level of help the app already has, so credit can fall in five steps instead of dropping straight to "trace".
3. **Pace.** Ugly writing that the grader accepts does not hold new characters back. Three other things do: the grader refusing readable writing, the share of words, and stroke order that was not confirmed. Raising the batch and session limits alone changes almost nothing.
4. **Rewards.** Three plain verdict levels carry the truth on every card. Effects are extra, and one shared backoff rule covers them all.

## 1. Flow

### What the sources say

- GameFlow (Sweetser and Wyeth 2005) has eight elements: concentration, challenge, skills, control, clear goals, feedback, immersion, social interaction. It was tested by expert reviews of two strategy games, one rated high and one low. It is a review checklist, not proof that a design causes flow. **[E, abstract]** The detailed criteria could not be opened, so none is quoted.
- Booth (Valve, 2009): "Algorithm adjusts pacing, not difficulty". Peaks alternate with relief; unchanging action tires, long quiet bores. **[E, slides]** Details in PM §4.
- Ambinder (Valve, 2011) let measured arousal drive the Left 4 Dead 2 director. The slides claim more enjoyment than with estimated arousal; the text read gives no sample size. In a second experiment arousal sped up a timer, and the slides report a "positive feedback loop" and "decay factor helps". **[E, slides]** That is the risk of any fire that makes people hurry.
- Valve's Portal talk (2008): an intense version of the last battle was dropped because it alienated players who liked the slower game. Another slide says "Players Learn Better When Not Stressed". **[E, slides; a designer's report, no data]**
- Flow and performance go together (r = 0.31, 22 studies of sport and games), but the review cannot say which causes which. **[E, abstract]** Learning flow correlates with well-fitted tasks across 108 studies. **[E, abstract]**

### What the app does, and what is missing [M]

| Flow needs | Today | Missing |
|---|---|---|
| Challenge near skill | Climb from 0.90 to 0.78, hard cards at 0.60 to 0.75, relief | A quick clean answer and an ordinary clean one count the same: strain × 0.60 |
| More when it is easy | `Director.wantsMore` after two easy waves | **Nothing in `lib` reads it** |
| No interruption | Auto-advance after 220 to 900 ms | Three easy cards in every 30 (two opening, one closing), even in full flight |
| Feedback on speed | "nice and quick" under 0.8× the expected time | It praises speed alone, whatever the shape |

### Proposal [J]

**Heat**, a number from 0 to 1, never shown and dropped at the end of the round. It is updated once per card, and rises only for writing with no help:

| Card | Heat |
|---|---|
| legible, time ratio ≤ 0.70 of the learner's own median of the last 20, pen down within half their usual start, match ≥ 0.75 | + 0.15 |
| legible, ratio ≤ 0.85 of that median, match ≥ 0.75 | + 0.05 |
| any other legible card | × 0.85 |
| model or strokes shown | × 0.70 |
| not legible | × 0.40 |

- **Heat ≥ 0.45 (three very quick cards):** auto-advance × 0.6, never under 220 ms; skip the closing easy card; prefer words and new letters over extra reviews. This is pacing. The difficulty band stays.
- **`wantsMore`:** open one new letter outside the word share, or a longer word.
- **Fire:** lights at heat ≥ 0.75 (five very quick cards) and goes out below 0.50. It is a warm edge outside the box, at most 6% opacity and 10 px wide, never under the ink. It fades in over 2 s and out over 4 s, and holds still between. It has no flicker, sound, number or name. Lighting it obeys the backoff rule in section 5.
- **Speed can spoil shape.** So a match under 0.75 cools the heat, and "nice and quick" should need match ≥ 0.85.
- Off for children and with reduced motion.

## 2. Hint timing

### What the sources say

- An attempt that fails and is then answered taught as much as one that succeeds (Kornell, Klein and Rawson 2015). **[E, abstract]** So a blank box first costs a learner little, also for a new letter. PM §3.3 and LP §5 have more.
- Showing the answer a few seconds later helped only learners who were curious about it (a thesis of 2013). **[E, abstract]** So waits are seconds, not tens of seconds, and a tap must always end them. **[J]**
- Help that shrinks over practice beat plain retrieval when the material was very hard, and equalled it otherwise (Fiechter 2017, thesis). **[E, abstract]**
- Against hints: in three classroom experiments hints after a mistake were no better than showing the answer, and they used up practice time. **[E, abstract]** So the total must stay short.
- Stroke-order animations lowered later recognition in 40 learners of Chinese. **[E, abstract]** That supports strokes last. It did not test writing.
- Errorless practice kept a throwing skill better in one study of 30 people. **[E, abstract]** So a wrong movement may stick more than a wrong word, and the model should appear before the learner scribbles a guess. **[J]**
- **No source found gives a wait length for writing a letter from memory. All lengths below are [J].**

### Formula

`P` is `HandReader.patience` (2.2 to 7 s, 3 s at the start).

```
S     new 0.45, learning 0.8, acquired 1.0, mastered 1.2, fluent 1.3
C     1 + 0.04·clamp(strokes − 2, 0, 10) + 0.12·min(5, characters − 1)
known share of the last 5 unaided tries that were legible, averaged over
      the word's characters (0.5 if there are none)
K     0.8 + 0.4·known
n     times the full model was shown for this item, less one for each miss (0 to 3)

1 blank    P·S·C·K                                       0.8 to 6 s
2 flash    0.35 + 0.03·strokes + 0.10·(characters − 1)   0.35 to 0.9 s
3 blank    0.6 × step 1                                  0.6 to 4 s
4 fade-in  0.25·characters + 0.05·strokes                0.6 to 3 s, in writing direction
5 full     1.2·2^n  (new: 0.8·2^n)                       0.8 to 6 s, then strokes
```

Seconds, calculated with these limits: **[M]**

| Case | 1 | 2 | 3 | 4 | 5 | Strokes at |
|---|---|---|---|---|---|---|
| new letter, 1 stroke | 1.4 | 0.4 | 0.8 | 0.6 | 0.8 | 3.9 |
| new 我, 7 strokes | 1.6 | 0.6 | 1.0 | 0.6 | 0.8 | 4.6 |
| 山, learning, n = 1 | 2.5 | 0.4 | 1.5 | 0.6 | 2.4 | 7.4 |
| 山, acquired, n = 2 | 3.5 | 0.4 | 2.1 | 0.6 | 4.8 | 11.4 |
| 3-letter word, acquired, n = 2 | 4.9 | 0.7 | 2.9 | 1.1 | 4.8 | 14.4 |
| 8-letter word, acquired, n = 3 | 6.0 | 0.9 | 3.6 | 2.7 | 6.0 | 19.2 |

- The pen coming down stops the clock. If the pen then rests longer than step 1 with the item unfinished, the sequence goes on from where it was.
- A tap shows the next step at once.

### Credit

What counts is the most help shown before the last stroke: **[J]**

| Shown | Counts as | Evidence weight | Review schedule |
|---|---|---|---|
| nothing | recall | 1.0 (as today) | as today |
| flash only | recall, hinted | 0.8 (new) | at most Hard |
| fade-in under way | cover-write-compare | 0.5 (as today) | none; ask again after 4 cards |
| full model | copy | 0.25 (as today) | none; ask again after 4 cards |
| strokes | trace | 0.1 (as today) | none; ask again after 4 cards |

"Hard when a hint was needed" is already the rule in PED. If a due item needs the fade-in or more twice in one day, count it as forgotten once. The learner sees all five as correct.

**Three things in the code would go wrong [M]**

1. `_modelRevealed` is one yes or no, so every hint becomes a trace (`_commitAttempt`, `lib/app/practice_controller.dart`). It must hold the step reached.
2. `HandReader` learns the usual start (`_prompt`) only from cards with the model in sight. If all cards start blank, it stops learning, or learns the hint clock instead of the hand. Feed it only starts that come before the flash.
3. `noteHint` counts as "slow" (+0.15 strain). With hints on every new letter the Director would think everybody is struggling. Only a full model on a *known* item should add strain.

## 3. Pace and variety

### What limits new characters today [M]

| Gate | Where | Mixes up ugly and unknown? |
|---|---|---|
| Letters being learned at once: 4, growing to 8 | `_learningNow`, `_batchCap` | No: needs legible recalls only |
| 12 new per session, up to 24 | `sessionNewItems` | No, though it grows only when the batch was also quick |
| Recall accuracy ≥ 0.85 over 20 | `_gatesOpen` | **Yes, through the grader** |
| Session accuracy < 0.70 ends new letters | `_stopNew` | **Yes, through the grader** |
| Two misses drop a rung, three set it aside | `stepMastery`, `setAsideAfterFails` | **Yes, through the grader** |
| Trace straight to recall | `stepMastery`: stroke order right, or shape ≥ 0.9 with a prompt start | **Yes**, when stroke order was not judged or was wrong |
| Skip of a rung | shape ≥ 0.9 | **Yes** |
| Mastered: shape ≥ 0.85 on 3 days | `_afterLegibleRecall` | Yes, but it holds back no new letter |
| Words take up to half the cards while quick | `wordShareCruising` | No, but it pushes letters out |
| The next five letters are re-sorted, easiest first; fewer strokes count as easier | `_easiestFirst` | No, but it undoes variety in the pack's order |

"Through the grader" means this: legible needs match ≥ 0.70. A character the learner clearly knows but writes at 0.65 is stored as **forgotten**.

### Simulated [M]

The simulator of LP, in a copy, on Simplified Chinese with 12 seeds. These are made-up learners: compare rows, do not read them as people. All rows are in `intake-simulation.txt`.

| New characters met after 300 cards | shape 0.93 | shape 0.70 | shape 0.70, 15% refused |
|---|---|---|---|
| today | 38.7 | 39.3 | **24.3** |
| batch from 5, session 24 to 32, gate 0.75 | 40.5 | 40.8 | 26.9 |
| words at most 25% | 46.3 | 42.9 | 26.8 |
| known after 1 later recall | 47.3 | 44.5 | 27.9 |
| all of these | **52.9** | **51.8** | **37.3** |
| today, stroke order not judged | 32.8 | 34.3 | 22.3 |

- "Known after 1 later recall" acquires the character. Proposed rule 2 below only frees its place, which was not simulated.
- Ugly but accepted writing loses nothing. Refused writing costs more than a third.
- About 9 characters come in the first 30 cards, and about 5 when stroke order is not judged.
- At 60 cards the higher limits give one more character. So "too simple" comes mostly from *which* characters come, not from the limits.

### Proposed rules [J]

1. **A third answer between right and wrong: "known, untidy".** Match 0.60 to 0.70, coverage ≥ 0.65, and no other character fits better. Show the correction. Do not count it as forgotten, in any gate, or toward setting aside; ask again after 4 cards. Check it first against the grader's wrong-letter tests: it must not let wrong letters through.
2. **"Met" opens the next character, not "acquired".** A place frees after one legible recall at least 3 cards after the model was seen. One more recall acquires it for a learner on the fast path, and reviews go on.
3. Batch 5, growing to 8; session 24, up to 32; accuracy gate 0.75 over 20; words at most 25% while characters are left to meet. Children keep today's numbers.
4. Stroke order "not judged" counts like "right" for the jump to recall. Wrong order gets a correction, not a rung.
5. At most 12 characters met but not acquired, so that reviews do not pile up.

**Should mastery change what is asked? No.** Shape ≥ 0.85 on 3 days should set what is *praised and corrected*, and the Progress page. What is asked should depend on recall and spacing. One exception: when the learner chooses calligraphy, shape may choose the letters.

### The first 40 characters

`chinese-first-40.tsv` has them with strokes, both scripts, and the words each one opens. All 40 are in the packs today.

人 大 天 口 日 · 月 明 我 女 好 · 你 中 国 一 本 · 木 林 山 水 火 · 小 心 手 目 看 · 见 不 有 上 下 · 门 车 生 学 十 · 来 电 字 家 三

| **[M]** | Today | Proposed |
|---|---|---|
| Mean strokes, first 13 | 3.0 | 4.8 (Traditional 5.1) |
| Words after 13 characters | 11, of which 8 are numbers or months | 7: 大人 人口 明天 女人 你好 中国 中国人 |
| 你好 | not within the first 40 | at character 11 |

- Principle: parts before wholes (日 月 明, 木 林, 目 看), common characters early, and a hard one among easy ones. Two papers show, by calculation, that an order built from parts plus frequency beats earlier orders, textbooks included. **[E, abstracts; models, not learners]** The mix of hard and easy is **[J]**.
- **The pack order alone is not enough.** `_easiestFirst` would pull simple characters forward again. For Chinese give strokes no weight there, or shrink its window from 5 to 2. Teaching groups must be redrawn too, because placement tests by group.
- Numbers come later, spread out, as rests.
- Traditional has 國 (11 strokes) at 13 and 學 (16) at 34. Swap 國 with 山 if that is too much.

## 4. Verdict and praise

### Three levels, on every card

The present "excellent" is beauty ≥ 0.75 with no note. Calculated from the formulas in `quality.dart`, on made-up hands: **[M]**

| Hand | Latin | Chinese | Arabic | Weakest feature |
|---|---|---|---|---|
| near the model | 0.97 | 0.98 | 0.96 | 0.85 to 0.93 |
| good | 0.86 | 0.89 | 0.83 | 0.64 to 0.80 |
| ordinary | 0.70 | 0.74 | 0.67 | 0.53 to 0.61 |
| right place, shaky line | 0.72 | 0.73 | 0.71 | 0.08 to 0.11 |
| flowing, wrong proportions | 0.71 | 0.72 | **0.76** | 0.29 |

So 0.75 alone can call an uneven hand excellent. The weakest feature must count.

| Level | Rule [J] |
|---|---|
| **Passes** | legible. The ink stays plain; the quiet tick only |
| **Good** | beauty ≥ 0.75, weakest weighted feature ≥ 0.50, match ≥ 0.75. A handwritten note |
| **Woah!** | beauty ≥ 0.90, weakest ≥ 0.75, match ≥ 0.85, stroke order not wrong, at least 4 weighted features measured, first try, nothing shown beyond the flash. With 1 or 2 strokes: beauty ≥ 0.95. A larger note |

- Beauty takes no account of `match`, so both are needed. The final `beauty` also blends in the learner's own taste when a preference model exists (`pipeline.dart`); use `quality.beauty` for these levels, so the bar stays the same. **[M]**
- Use all features even when "calligraphy feedback" is off. Today that setting removes the quality notes first, and so makes "excellent" easier. **[M]**
- Features differ by device: a finger or mouse gives no pressure. Never praise a feature that was not measured.
- Tune on real writing: aim at woah on 2% to 10% of a careful adult's cards.

### Praise

`praise-notes.tsv` has 9 or 10 notes for each of the 8 scripts, each tied to one feature. **All need a native reader.** Hebrew and Devanagari have no note on stroke order, because Hebrew order is unsourced and Devanagari references are few.

- Praise raises motivation when it is specific, accurate and about things the learner controls. **[E, abstract, revisiting Henderlong and Lepper, 2020]** Inflated praise made children with low self-esteem seek fewer challenges. **[E, abstract, Brummelman 2014]** So name what was good, and keep the "whole" notes for woah.
- Choose the feature scoring ≥ 0.90 that is furthest above the learner's own average for it. Do not repeat a note within 20 cards. With no feature at 0.90 there is no note, just the tick.
- A teacher also notices counters, stroke endings, joins, the gaps between letters and the headline of Devanagari. The grader has no score for these, so the notes do not claim them. "Baseline" measures only how high the ink sits.
- A letter better than ever by 0.10 or more, under the woah level, may get "your best one yet" in writing. It is honest, and it reaches learners who never see a woah.

## 5. Effects

### Which effects suit the moment

- With 3,018 players, none and extreme "juice" both lowered play time, motivation and performance against medium and high. **[E, abstract, Kao 2020]**
- In a preregistered experiment with 1,699, feedback that depended on success raised every motive; simply amplifying it lowered them. **[E, abstract, 2024]** So the link to good writing matters more than size.
- Decorative animation beside material lowered recall of it. **[E, abstract]**
- An fMRI study links judging calligraphy with imagining the movement that wrote it. **[E, abstract]** A glint in writing order builds on that. **[J]**

| Draws the eye to the strokes | Keep small, beside the work | Leave out |
|---|---|---|
| glint in writing order, wet ink, gold leaf, raised light, ink bloom | seal, illuminated ornament, line under the word, few sparkles at stroke ends | confetti, falling particles, screen shake, zoom, flashing, bouncing, a repeating pulse, anything that hides the ink |

This table is **[J]**. So is what follows on tradition: gold belongs to illuminated manuscripts and to fine Arabic-script books, the seal to East Asia. Use the app's own mark on the seal, never a real person's or office's name. In Japan the 花丸 flower circle is common praise for children **[E, Wikipedia]**, so it may suit a child's profile better than an adult's.

### Catalogue [J]

`effects.tsv` has every number. All start when the grey model and the red strokes have gone.

| | Effect | Tier | Needs, beyond the tier | Length |
|---|---|---|---|---|
| 1 | Glint along the strokes, in writing order | good | smoothness or fluency ≥ 0.90 | 0.7 to 0.9 s |
| 2 | Wet ink that dries | good | width ≥ 0.85 with pressure, else match ≥ 0.85 | 0.9 s |
| 3 | Gold pencil line under the word | good | baseline ≥ 0.95 | 0.4 s |
| 4 | Ink bloom | good | size and aspect ≥ 0.90 | 0.8 s |
| 5 | Gold leaf | woah | beauty ≥ 0.93 | 1.2 s |
| 6 | Raised light | woah | size and aspect ≥ 0.90 | 0.9 s |
| 7 | 3 to 5 star points | woah | match ≥ 0.90 | 1.1 s |
| 8 | Seal (Chinese, Japanese, Korean) | woah | order right, match ≥ 0.85 | 0.35 s |
| 9 | Margin ornament (other scripts) | woah | baseline and size ≥ 0.90 | 1.4 s |
| 10 | The page waits | woah | with 5 to 9 | 1.6 to 2.2 s in all |

One effect at a time. Of those whose need is met, take the one shown longest ago. If none is met, a woah uses 7 without its extra need, and a good card gets only its note. Gold leaf would not be seen on gold shimmer ink: use 6 there.

**Words:** the word grader returns a mean beauty and shape scores but no feature scores. Today a word could trigger only 2, 5 and 7, and "weakest feature" cannot be checked. **[M]** Pass the letters' features on, or keep woah to single characters at first.

### One backoff rule for everything

It covers effects 1 to 10 and the lighting of the fire, in all scripts together.

```
state   gap = 6, since = "never", lastDay            (saved with the learner)
card    since += 1 for every first try, whatever the result
play    allowed when since ≥ gap × m      m = 1 for woah, 2 for good and for the fire
after   since = 0;  gap = min(192, gap × 2);  the style is marked as shown
new day gap = max(6, gap ÷ 2), once per day of practice, however long the break
```

Nothing else changes `gap`: not a miss, not a better score, not a new script. Simulated over 14 days, without the fire: **[M]**

| Cards a day | Woah / good cards | Shown day 1 | Day 2 | Day 14 | 14 days |
|---|---|---|---|---|---|
| 30 | 2% / 5% | 1.1 | 1.0 | 0.9 | 13 |
| 30 | 20% / 40% | 2.0 | 1.3 | 1.0 | 16 |
| 30 | 90% / 10% | 2.0 | 2.0 | 1.0 | 16 |
| 90 | 5% / 20% | 3.0 | 1.7 | 1.0 | 17 |
| 90 | 90% / 10% | 4.0 | 1.0 | 1.0 | 17 |

**Honest for someone who always writes beautifully:** the effect is rare, but the verdict is not. A held-back woah still gets its written note and still counts for the thermometer. The bar never moves. Effects are never counted, listed or mentioned, so a missing one says nothing. The settled rate is about one a day for nearly everybody. To make it more generous, use gap × 1.5 instead of × 2.

### Safe and still

- WCAG 2.3.1 allows at most three flashes in a second. A flash is a pair of opposing luminance changes of 10% or more, with a separate test for saturated red. **[E, full]** Go further: one rise and one fall per place, at least 250 ms each way, nothing repeated, no full-page change. The seal appears once and stays, so it is not a flash.
- WCAG 2.3.3 asks that motion set off by an action can be switched off. **[E, full]** With reduced motion show the still version at once. Add one setting, "shine", on by default.
- **No frames when idle:** one finite `AnimationController` for all effects, never `repeat()`. It ends on a still picture and is then stopped. The fire animates only its two fades. The existing shimmer ink already stays still. **[M]** Test it: no scheduled frame 100 ms after an effect ends.
- A pen coming down or "next" ends an effect within 120 ms. No effect blocks input. Auto-advance waits for its end plus 250 ms, much as it already waits for the voice.

## Risks in the owner's wishes

| Wish | Risk | How to lower it |
|---|---|---|
| Shine for excellent work | Rewards for performance lowered interest (d = −0.28), mostly tangible ones **[E, PM §5.1]**. A shine that people come to expect moves toward that **[J]** | Never announce, count or list it; the note is the real message |
| Unpredictable and thinning out | It resembles a slot machine's schedule, and thinning can feel like getting worse **[J]** | The same verdict and note every time; explain the rule in Settings |
| Fire | A hurry loop **[E, Ambinder]** and worse shapes **[J]** | It needs shape, cools quickly, stays still, is never named, is off for children |
| Thermometer that only rises | It cannot show a decline, and a sum would reward quantity **[J]** | Mean of the learner's best 10 attempts per quality |
| Six-step hint sequence | Waiting it out is easier than recalling **[J]** | Credit falls with help; helped items return after 4 cards |
| Faster intake | More reviews the week after **[J]** | At most 12 not yet acquired; watch for failures above 20% |

## 6. Sources

**Slides or full text read here**

- Valve's slides, at `https://archive.org/details/valve-publications`: Booth 2009, *The AI Systems of Left 4 Dead* (pages 63 to 92); Ambinder 2011, on biofeedback (text to page 60; charts are not in the text); *Portal postmortem* 2008 (pages 30 to 50); *Physical Gameplay in Half-Life 2* 2006 (pages 7 to 20), which says a design trains a skill, then tests it.
- W3C, *Understanding* 2.3.1 `https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html` and 2.3.3 `https://www.w3.org/WAI/WCAG22/Understanding/animation-from-interactions.html`, the relevant passages.
- Wikipedia, passages on hanamaru, seals of East Asia and illuminated manuscripts: pointers only.

**Abstract only** (OpenAlex or Semantic Scholar)

- GameFlow 2005, doi 10.1145/1077246.1077253
- Flow and performance 2021, doi 10.1080/1750984x.2021.1929402; learning flow 2026, doi 10.1111/bjep.70075
- Kornell, Klein and Rawson 2015, doi 10.1037/a0037850
- Delay and curiosity, thesis 2013, doi 10.31274/etd-180810-3501
- Fiechter 2017, thesis, *Enhancing memory and self-regulated learning with scaffolded retrieval*
- Hints as feedback 2019, doi 10.1037/xap0000212
- Errorless throwing 2020, doi 10.31459/turkjkin.809194
- Radical marks and stroke animation 2022, doi 10.3389/fpsyg.2022.783613
- Learning order of characters: 2013, doi 10.1371/journal.pone.0069745; 2016, doi 10.1371/journal.pone.0163623
- Praise 2020, doi 10.4324/9780429327667-7; Brummelman 2014, doi 10.1177/0956797613514251
- Kao 2020, doi 10.1016/j.entcom.2020.100359; juicy feedback 2024, doi 10.1145/3613904.3642656
- Decorative animation 2020, doi 10.1152/advan.00102.2019; calligraphy and motor imagery 2021, doi 10.3389/fnhum.2021.706425

**Found, but no abstract available; nothing rests on them:** Finn and Metcalfe 2010 (stepwise feedback); Fiechter and Benjamin 2017 and 2019; Carpenter and DeLosh 2006; Hays, Kornell and Bjork 2010; the 2015 meta-analysis on challenge and skill. Publishers, the ACM library, the QUT archive and GDC Vault refused the connection. So GameFlow's criteria and other pacing talks were not read.

## 7. Files

- `chinese-first-40.tsv`, `intake-simulation.txt`, `praise-notes.tsv`, `effects.tsv`.
- The simulation used a copy of the code at commit 0d1eed3, since deleted, from before the "six letters" fix. Added to the simulator: Simplified Chinese, a switch for the stroke-order verdict, and counts of characters met.
