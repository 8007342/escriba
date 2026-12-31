# Design: Ink drops, praise and shine

R = `docs/research/flow-and-rewards/README.md`. Its numbers are starting values; they live in `RewardConfig`. Mockup: `docs/ux/nf/practice-memory-ipad-landscape.svg` (a woah), `docs/ux/nf/ink-drops.svg`. As built: `docs/ux/nf/ink-drops-*.png`, `level-*.png`, `effects-good.png`, `effects-woah.png`, `thermometer-*.png`, `shine-*.png` (made by `tool/ux_shots/effect_strips_test.dart` and `reward_shots_test.dart`).

## D1. Inks

`InkColor` keeps its six names (stored settings keep working) and gains ten. Order in the row: darkest at one end, lightest at the other. No red, no green and no amber: the teacher writes in them. None is near the model's second ink (`3B82C4`) or the "excellent" blue (`1565C0`).

| # | Name | Label | Value | New |
|---|---|---|---|---|
| 1 | `black` | black | `16161A` | |
| 2 | `blueBlack` | blue-black | `1F2E5A` | (the default) |
| 3 | `indigo` | indigo | `2B2A6B` | yes |
| 4 | `aubergine` | aubergine | `3D1F3F` | yes |
| 5 | `sepia` | sepia | `5A3A22` | |
| 6 | `teal` | teal | `0E5563` | |
| 7 | `violet` | violet | `4B2A7B` | |
| 8 | `plum` | plum | `6A1F4A` | |
| 9 | `slate` | slate | `4F5F85` | yes |
| 10 | `turquoise` | turquoise | `1E8A9A` | yes |
| 11 | `lilac` | lilac | `7A5BC0` | yes |
| 12 | `rose` | rose | `A04474` | yes |
| 13 | `mint` | mint | `45B39A` | yes, light |
| 14 | `sky` | sky | `5AA8DC` | yes, light |
| 15 | `blossom` | blossom | `E07FB0` | yes, light |
| 16 | `midnight` | midnight | `0F2F38` | yes, second in the row, after black |

The owner asked for contrasting darks and lights at both ends, so the three light inks go below the usual floor: every ink has a contrast of at least 3.5:1 against the paper `FFFEFB`, the light ones at least 2.2:1 (a test computes it). The row runs from dark to light: black, midnight, blue-black, ... rose, mint, sky, blossom. The grader reads strokes, not colour, so a light ink changes no verdict. The mockup still shows twelve.

**Drops.** `InkDrop` replaces `InkDab` in the colour row of the calligraphy page (the wave stays in the try-out box, which shows the real stroke). A drop is a teardrop, point up and leaning 8° to the right, filled with the ink, with one small paper-white glint at its lower left and a hairline of the same ink at 60% along its right side; its outline wobbles by the `Hand` jitter, seeded by the ink's name.

| Screen | Drop (w×h) | Pitch | Rows | Tap area |
|---|---|---|---|---|
| iPad landscape (left page, text width about 430) | 20×28 | 30 | two rows of 8 under "colour:" | 30×44 |
| iPad portrait | 24×34 | 40 | one row of 16 if it fits, else two of 8 | 40×44 |
| phone | 20×28 | what eight need of the page, 28 to 32 (30 at 390 px) | two rows of 8 | the pitch × 44 |

The chosen ink keeps the hand-drawn circle of `ChoiceRow`, as now. The shimmer row ("a drop of: none, gold, silver, rose") is unchanged. The brushes, the stroke renderer and the shimmer are not touched.

## D2. Three levels, on every card

Computed from `quality.beauty` (not the blend with the learner's taste), with all features even when "calligraphy feedback" is off. "Weakest" is the lowest weighted feature that was measured. A feature the device cannot measure (pressure with a finger) is left out.

| Level | Rule | What every card shows, backoff or not |
|---|---|---|
| **passes** | legible | the quiet green tick. The ink stays plain |
| **good** | beauty ≥ 0.75, weakest ≥ 0.50, match ≥ 0.75 | the tick, and a praise note (D3) in green pen at body size on the first line of the notes strip |
| **woah** | beauty ≥ 0.90, weakest ≥ 0.75, match ≥ 0.85, stroke order not wrong, at least 4 features measured, first try, credit `blank` or `flash`. With 1 or 2 strokes: beauty ≥ 0.95 | the tick drawn in royal-blue fountain ink; the script's "whole" note in that ink at 1.6× body size across both lines of the notes strip, turned −2°, with a double underline; its gloss in small pencil beneath |

On a good card the note takes the place of "good!" and the pace; amber notes, "that was a hard one" and the word just spoken keep the second line, and when there are such notes the gloss of the praise stands beside it on the first. A pass keeps "good!", the pace and "easy to read". A good card with no praise to give shows "good!" and the pace.

A pass and a woah therefore differ in colour, size and place even when no effect plays. Target on real writing: woah on 2% to 10% of a careful adult's cards; tune the thresholds, not the look.

"Right, own shape" (`nf-latin-letters` D6) can be good and cannot be woah.

**Words.** `WordGrader` passes each letter's feature scores on (`Assessment.letters`). For a word a feature is the mean of that feature over its letters, "weakest" is taken over those means, and one more condition holds: no letter's beauty is under 0.60. A word judged whole (a joined hand, or the line model of `nf-latin-words`) has no letter scores: it can be good by its mean beauty ≥ 0.75 and shape ≥ 0.75, and cannot be woah.

## D3. Praise

`assets/content/praise.json`: per language tag, one note per feature and one "whole" note, each with an English gloss. From `docs/research/flow-and-rewards/praise-notes.tsv`, with these changes: the Arabic "whole" note is `خط جميل جدًا!` ("very beautiful handwriting"; the religious phrase is left out), and Spanish and French are added:

| Feature | Spanish | French |
|---|---|---|
| size | tamaño justo | juste la bonne taille |
| aspect | bonitas proporciones | belles proportions |
| baseline | bien apoyada en la línea | bien posée sur la ligne |
| slant | inclinación pareja | inclinaison régulière |
| fluency | trazo seguro | un geste assuré |
| smoothness | línea muy suave | un trait bien souple |
| width | bonito contraste de grosor | jolis pleins et déliés |
| match | forma clara y cuidada | une forme nette et soignée |
| order | trazos en su orden | tracé dans le bon ordre |
| whole | ¡qué letra tan bonita! | quelle belle écriture ! |

- English, Spanish and French are for the owner to check. Every other language's notes are beta; Settings, "What is beta", says so in one line. No beta mark is put on a note.
- A language with no notes of its own gets the English note of its script only if English is an understood language; otherwise the tick alone.
- **Choice for good:** among features scoring ≥ 0.90, the one furthest above this learner's own running average for it. Not the note used in the last 20 cards. If no feature is at 0.90: no note, the tick alone.
- **Woah:** the "whole" note.
- **"your best one yet"** (in the understood language, pencil, second line): a letter whose beauty is at least 0.10 above its own best so far, under the woah level.
- The learner's own average starts at 0.75 for a quality never measured. Not praised: the order of a single stroke, and "upright" for joined Hebrew. Traditional Chinese has notes of its own.
- Under a note in a language the learner is learning, its gloss in an understood language, in small pencil.
- Notes are handwriting (Kalam or the script's hand font), never a banner.

## D4. Effects

All start when the grey model and the red strokes are gone (`HintSequence.finish()`) and the verdict is known. One effect per card. Sizes are in em of the box (1 em is 142 px on the iPad for a letter).

| # | Effect | Level | Also needs | Length | What it does |
|---|---|---|---|---|---|
| 1 | Glint | good | smoothness or fluency ≥ 0.90 | 900 ms | one soft highlight runs once along the strokes in the order and direction written; the ink 35% lighter under it |
| 2 | Wet ink | good | width ≥ 0.85 with real pressure, else match ≥ 0.85 | 900 ms | a sheen over 40% of the ink's width, 25% lighter, drying from the first stroke to the last |
| 3 | Line light | good | baseline ≥ 0.95 | 400 ms | a 1 px pencil-gold line (`B8923A`, 80%, 1.4 px so that it is seen beside the blue rule) appears under the writing and stays |
| 4 | Ink bloom | good | size and aspect ≥ 0.90 | 800 ms | a halo of the ink's own colour, 0.03 em, 10%, spreads into the paper and stays |
| 5 | Gold leaf | woah | beauty ≥ 0.93 | 1200 ms | the strokes turn gold (`C9A227` to `E7C65A`, a still gradient) in writing order and stay so until the next card. With gold shimmer ink: effect 6 instead |
| 6 | Raised light | woah | size and aspect ≥ 0.90 | 900 ms | light from the top left, a 2 px shadow at 25% below: the ink seems raised; stays |
| 7 | Star points | woah | match ≥ 0.90 | 1100 ms | 3 to 5 four-point sparkles, 0.05 to 0.07 em, one after another at stroke ends and turns, 300 ms up and down each, never two at one place |
| 8 | Seal | woah | Chinese, Japanese, Korean; order right; match ≥ 0.85 | 350 ms | a small red seal (`B3261E`, 4% of the box's area, the app's own mark: the axolotl's outline) pressed once at the lower corner away from the rail; stays |
| 9 | Illumination | woah | other scripts; baseline and size ≥ 0.90 | 1400 ms | a fine pen-and-gold ornament grows in the cleared band beside the first letter, outside the box, under 6% of the box's area; stays |
| 10 | The page waits | woah | with 5 to 9 | 1600 to 2200 ms in all; 1200 ms for a woah without an effect | no motion: the next card waits, so the note can be read |

- **Choice:** of the effects whose needs are met, the one shown longest ago (`shown` counters, D7). If none is met, a woah uses 7 without its extra need and a good card shows only its note.
- **Curves:** every rise `Curves.easeOut`, every fall `Curves.easeIn`, at least 250 ms each way (the glint is 900 ms long so that its light still travels); one rise and one fall per place; nothing repeats; nothing covers the ink; no change of the whole page.
- **First tries only.** A later try has its level and note and no effect. An attempt reopened and judged again plays no second one, and the one it had counts.
- **Not for square cells:** 3 (no line to sit on). Under reduced motion 1 is never chosen.
- **Input wins.** The pen coming down, the eraser or "next" ends an effect within 120 ms (it jumps to its still end state). No effect blocks input. Auto-advance waits for the effect's end plus 250 ms.
- **One controller** for all effects, run once with `forward()`, stopped at the still picture. Effects that "stay" are a still layer until the next card.
- **Left out on purpose:** confetti, falling particles, shaking, zoom, flashing, bouncing, pulsing, sound.

## D5. One backoff for everything

It covers effects 1 to 10 and the lighting of the fire, in all scripts together.

```
state   day, gap, since                    (saved with the learner)
new practice day (the first card on a new local date):  gap = 3, since = 0
card    since += 1 for every first try, whatever the result
play    allowed when since ≥ gap
after   since = 0; gap = gap × 2
```

Nothing else changes `gap`: not a miss, not a better score, not a new script, not a break within the day. There is no cap and no decay.

**Checked for a learner who writes beautifully on every card** (`reward_backoff_test.dart` asserts both lines):

| Cards that day | Effects | On cards |
|---|---|---|
| 30 | 3 | 3, 9, 21 |
| 120 | 5 | 3, 9, 21, 45, 93 |

(The sixth would come on card 189.) A learner who earns one only now and then gets it whenever `since` has reached `gap`.

**What is never held back:** the verdict, the level's look of D2 and the earned note. A held-back woah still counts for the thermometer. Effects are never counted, listed, announced or mentioned, so a missing one says nothing. The rule is explained in one pencil line in Settings beside "shine": "the shine comes less often the more of it you earn in a day".

## D6. Fire

When `PracticeViewModel.fire` turns true (heat ≥ 0.75, `nf-pace-and-hands` D6) and the backoff allows an effect, the fire lights, and that counts as an effect (`since = 0`, `gap × 2`). If the backoff does not allow it, it does not light, and the next rise of heat through 0.75 may try again.

- A warm edge just outside the box's outline: colour `FFB45A`, at most 6% opacity, 10 px wide, fading outward, a little stronger at the lower corners. Never under or over the ink; inside the cleared band, so no rule crosses it.
- Fades in over 2 s (`easeOut`), holds perfectly still, fades out over 4 s (`easeIn`) when `fire` turns false or the round ends. Between the fades no frame is drawn.
- No flicker, no sound, no number, no name anywhere in the interface.
- Off for child profiles, with reduced motion, and when "shine" is off.

## D7. Data

| What | Where | Shape |
|---|---|---|
| backoff | `profile.settings['reward']` | `{"day": "2026-12-31", "gap": 3, "since": 0, "shown": {"glint": 4, …}, "n": 17}` (`shown[id]` is the value of `n` when it last played); also `cards` (first tries so far) and `notes` (`{"ru.size": 17}`: the card a note was last used on, for the rest of 20 cards) |
| shine | `profile.settings['shine']` | bool, default true |
| thermometer | `profile.settings['thermo']` | `{"<script>": {"baseline": [0.97, 0.95, …up to 10, descending], …}}` |
| running averages for praise | same map, key `avg`: `{"<script>": {"baseline": [mean, count], …}}` | |
| best beauty per item | item state, `bestBeauty` (double) | for "your best one yet" |
| per attempt | `meta.level` ("pass", "good", "woah"), `meta.effect` (id or absent) | |
| notes | `assets/content/praise.json` | `{"en": {"baseline": ["sits right on the line", "…gloss"], …}}` |

`bestBeauty` is the third item-state field added in wave 0 (with `fullShown` and `met`).

## D8. Thermometer

On the Progress page, top of the right page (first on a single page after the script bars), for the script the page already shows (`tierScriptName`):

- Heading "my hand, at its best" with the lime highlight.
- One row per quality that has been measured at least 3 times: on the line (baseline), size, proportions (aspect), slant, flow (fluency), smooth line (smoothness), thick and thin (width), shape (match), stroke order (order).
- A row is the label and a thermometer lying on the rule: a bulb at the left (8 px), a tube 38% of the row's width (60 to 220 px, as the bars above it), three tick marks at 0.5, 0.75 and 0.9, filled in blue-black ink up to the value. Drawn with `Hand`, seeded by the label.
- **Value:** the mean of the learner's 10 best first-try legible attempts for that quality in that script (fewer while there are fewer). The first three all count, since nothing is drawn before; after that, while the ten are filling, one below the mean is left out, and a full ten only swaps its lowest for a better one. So the value never falls.
- A quality the device cannot measure reads, in pencil, "not measured with this pen" ("not measured" on a phone).
- No number, no percentage, no level names, no goal line.

Row heights: one line each (36, 57 and 35 px on the three screens); nine rows fit the right page in landscape; in portrait the page scrolls as it does today.

## D9. Settings

`lib/notebook/pages/settings/shine.dart`: a `CheckLine` "shine on fine writing" (key `setting-shine`), on by default, with the pencil line of D5. Off: no effects and no fire; levels, notes and the thermometer stay.

## D10. Files

**Owned:** `lib/learning/reward_backoff.dart`, `lib/app/rewards.dart`, `lib/notebook/pages/card/bling_layer.dart`, `fire_layer.dart`, `praise_note.dart`, `lib/notebook/pages/progress/thermometer.dart`, `lib/notebook/pages/settings/shine.dart`, `assets/content/praise.json`, `lib/ink/render/pen.dart` (`InkColor` only), `lib/notebook/pages/pen_page.dart` ("Ink" rows only), `lib/notebook/pages/ink_drop.dart`, tests `test/learning/reward_backoff_test.dart`, `test/app/rewards_test.dart`, `test/app/ink_drops_test.dart`.

**Touched at a seam:** `lib/app/practice_controller.dart` (the two wave-0 lines); its `toneFeedback` (the levels replace the "excellent" rule and its `beauty` parameter); `lib/notebook/pages/practice_page.dart` (`_Feedback`: where the praise stands); `lib/notebook/pages/settings_page.dart` (one line for the beta note); `lib/grading/word_grader.dart` and `assessment.dart` (`Assessment.letters`, in wave 2); `lib/learning/item_state.dart` (`bestBeauty`, wave 0); `real_view_models.dart` (the thermometer's values).

## D11. Replaces

| Change, capability | Requirement | What happens |
|---|---|---|
| `calligraphy-pens`, calligraphy-pens | "The learner's pen" | The list of inks becomes the sixteen of D1, shown as drops. Tip, size, hand, pressure, tilt, shimmer stand |
| same | "Shimmer is still", "The pen never changes a grade" | Stand. Effects also end still, and no ink or effect changes a grade |
| `design-learning-runtime`, practice-session | "Feedback tones" | The tones stand. "excellent" (beauty ≥ 0.75 and no note) is replaced by the levels of D2 |
| same | "Immediate feedback" | Stands; "at most two improvement hints" still holds, a praise note is not a hint |
| `practice-modes`, practice-director | "No pressure devices" | Stands in full: no points, levels, badges, streaks, countdowns, timers. The thermometer shows no number and counts nothing |
| same | "A hard card passed is named" | Stands; its star is not an effect and is not under the backoff |
| `design-learning-runtime`, practice-session | "Proficiency display" | Stands; the thermometer is added above it |
| `fluid-learning-tts-and-ml`, fluid-practice-flow | "Fluency-scaled auto-advance" | Waits for an effect's end plus 250 ms |
| `fluid-learning-tts-and-ml`, adaptive-mastery-velocity | "Burst speed drills and fluent batch summaries" | Stands; the fire is not a drill and names nothing |

## D12. Reduced motion

| Effect | Still version |
|---|---|
| 1 Glint | none: the note only |
| 2 Wet ink | a still sheen for the rest of the card |
| 3, 4 | appear at once |
| 5 Gold leaf | gold at once |
| 6 Raised light | still relief at once |
| 7 Star points | three still points |
| 8, 9 | appear at once |
| 10 | the same wait |
| Fire | off |

## D13. Tests

1. `ink_drops_test.dart`: sixteen inks; the six old names decode from stored settings; contrast ≥ 3.5:1 each, ≥ 2.2:1 for the three light ones; no ink within ΔE 12 of red pen, green pen, amber, the second ink or the excellent blue; sixteen drops with tap areas of the table at three sizes; the chosen one is circled; the six old inks draw in the colours they had, through the same brush (the renderer is not touched).
2. `reward_backoff_test.dart`: the two lines of D5's table exactly; a new local date resets; a miss, a new script and a restart of the app change nothing; fire lighting consumes the same gap.
3. `rewards_test.dart`: the level rules of D2 on made-up scores (including "right place, shaky line" at beauty 0.72 with weakest 0.1: passes only; "flowing, wrong proportions" at 0.76 with weakest 0.29: passes only); one or two strokes need 0.95; a second try is never woah; credit `fadeIn` is never woah.
4. Words: letter scores are averaged; one letter at beauty 0.55 blocks good; a word judged whole is never woah.
5. Praise: the feature furthest above the learner's average is chosen; no repeat within 20 cards; no feature at 0.90 gives no note; a held-back effect still shows the note; an unmeasured feature is never named; Arabic's whole note is the one of D3.
6. Effect choice: longest ago among those whose needs are met; gold shimmer swaps 5 for 6; seal only for square-cell scripts.
7. Timing: an effect starts only after `finish()`; pen down ends it within 120 ms; auto-advance waits end + 250 ms; 100 ms after any effect ends `expectIdle` passes; with the fire lit and held, `expectIdle` passes.
8. No flash: for each effect, sampled at 60 Hz, no pixel region rises and falls in luminance by 10% more than once.
9. Child profile: effects play, the fire never. "shine" off: neither; notes stay.
10. Thermometer: best-10 mean; adding a low attempt changes nothing; never decreases over a random series of 200 attempts; unmeasured quality says so; no digit appears in its rows.
11. A search of `lib/` finds no "badge", "streak", "points" or "countdown" in any string shown to the learner.
12. Reduced motion: the table of D12.
