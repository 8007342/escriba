# Design

## Context

- **Existing scaffold** (`integration`): a Flutter 3.47 web app with Flame 1.38.
  - The notepad and desk chrome are plain Flutter widgets (`lib/notebook/*`, UI kit in `lib/notebook_ui/*`).
  - The Practice page hosts a placeholder Flame `GameWidget` (`lib/ink/writing_canvas.dart`) that records drags through Flame's `DragCallbacks`, which lose the pointer kind, pressure and tilt.
  - Deployment is Cloudflare Workers static assets (`wrangler.jsonc`, `scripts/cf-build.sh`).
- **Research inputs**, committed under `docs/research/`:
  - `pedagogy.md`: evidence, pacing numbers, teaching orders, ladder, domains, licensing.
  - `stylus-and-grading.md`: what arabiya does, what Flutter web delivers, rendering, grading stages, datasets and fonts.
- **Constraints**:
  - Offline PWA; all data local (IndexedDB).
  - Free-tier static hosting, so asset size matters.
  - GPL-3.0 project. Arabiya (GPL-3.0) code may be reused.
  - Adults first. Children's mode is designed for, but not tuned.
- **Content seed**: the first content seed was produced as JSON for Latin, Cyrillic, Arabic, hanzi starters, kana, kanji starters, Hebrew, Devanagari and domains. Entries flagged `verify` need native-speaker review.

## Goals / Non-Goals

**Goals:**
- A pure-Dart learning core (content model, pacing, scheduling, geometry and grading) that is testable without Flutter widgets or a browser.
- One generic grading path that works for **every** script on day one, with no hand-authored stroke data. Stroke-order checks are added where open stroke data exists.
- First playable letter exercises for all eight default target scripts.

**Non-Goals:**
- Trained neural classifiers (stage 3), handwriting data collection, or cloud sync.
- Word and higher tiers beyond what the unlock logic needs. Quotes, verses and paragraphs come in later changes.
- Children's-mode UI. The profile type and pacing limits exist; the visuals do not.
- A native low-latency canvas (HtmlElementView). It is deferred until latency is measured on real devices.

## Decisions

### D1. Module layout: a pure core and a thin UI

```
lib/content/   catalog model, pack loader, item ids            (pure Dart)
lib/learning/  mastery state machine, scheduler (FSRS), session/card planner, baseline   (pure Dart)
lib/grading/   geometry (resample, normalise, chamfer, $Q, DTW, Hungarian), stage0, stroke-order, stage1, preference   (pure Dart)
lib/ink/       input (Listener → samples), palm rejection, capability probe, brushes, ink surface (Flame)
lib/storage/   repository interface + IndexedDB impl + in-memory impl
lib/notebook/  existing chrome; pages become Practice/Alphabets/Languages/Progress/Settings
```
The pure modules import only `dart:math`, `dart:typed_data` and `package:fsrs`. That keeps unit tests fast, and it means we can later move grading into a Web Worker.
*Alternative:* a feature-first layout. That would have mixed UI and logic, and the grading and pacing logic is the part that most needs heavy testing.

### D2. Input: a Flutter `Listener` around the ink surface (arabiya's proven approach)

A `Listener` wrapping the surface receives every `PointerEvent`. Flutter web already expands `getCoalescedEvents()`. From each event we take the kind (stylus/touch/mouse), pressure (normalised by `pressureMin`/`pressureMax`, and recorded as absent unless it varies within the stroke), tilt, position and timestamp.
- **Palm rejection** (sticky pen mode): once a stylus has been seen, including hover, touches are ignored until the learner re-enables touch. A pen-down cancels any touch stroke in progress.
- **Page hygiene**: an empty `GestureDetector` pan claims the gesture arena. The scaffold already sets `touch-action: none` and suppresses the context menu.
- **Later**: a `dart:js_interop` side channel for altitude, azimuth, twist, eraser and predicted events sits behind an `InkInputSource` interface. It is a follow-up spike, not in this release.

*Alternative:* Flame's `DragCallbacks`. They drop the pointer kind and pressure. *Alternative:* a native `<canvas>` with JS events. Lower latency, but it means a second rendering stack; deferred.

### D3. Rendering: painters draw, a model holds the ink

The `InkController` (a ChangeNotifier) owns the attempt's strokes. An `InkPainter` (a `CustomPainter` with `repaint: controller`) renders two layers:
- a **dry layer**: finished strokes, cached as a `Picture`;
- a **wet layer**: the active stroke, redrawn on every new sample.

A separate `GuidePainter` renders the guides (rules, box, faint model, the 米字格 grid for Han); the stroke-order demo is a `CustomPainter` driven by an `AnimationController`. *Revised:* the first version used a Flame `GameWidget` per slot; its game loop rendered every frame even when idle, which dropped a software-rendered browser to ~1 fps. Nothing renders unless input or an animation is active (regression test: `test/perf/idle_frames_test.dart`).

Brushes implement one interface:
- **pressure pen**: a perfect-freehand-style outline, from the `perfect_freehand` package (MIT) or a small port;
- **broad nib**: a swept rectangle with a fixed nib angle per style, for Arabic and Hebrew;
- **pointed brush**: for Han and kana;
- **monoline**: for Latin, Cyrillic and Devanagari defaults.

Without real pressure, width comes from speed (simulated pressure). A display-only 1€ filter smooths the rendered stroke; raw samples are always stored.

### D4. Stage-0 grading for all scripts: compare against the font glyph, then check confusables

To grade any glyph without authored strokes:
1. **Render the reference.** Draw the target glyph from the style's font into the same lesson frame (box and baseline) as the learner's slot, using a `PictureRecorder`, then `toImage` at 64×64, then a binary mask. Thin the mask to a skeleton. Cache the result per (glyph, style).
2. **Rasterise the attempt.** Draw the learner's ink at matching stroke width into a 64×64 mask in the same frame.
3. **Score shape and placement.** Compute:
   - symmetric chamfer distance (via distance transforms);
   - coverage of the reference skeleton by the ink, and the fraction of ink that is extra;
   - an IoU of the dilated masks;
   - the bounding-box proportion and the baseline offset in the lesson frame.

   These combine into `shape`, `proportion` and `position` scores, with thresholds set per script.
4. **Check confusables.** Score the same attempt against the glyph's confusable set: content-pack `confusables` (such as ت/ث, ب/ت/ث/ن/ي, シ/ツ, ソ/ン, ש/ע, ב/כ) plus false friends. The attempt is **legible** only if the target scores above threshold **and** beats every confusable by a margin. A confusable that wins produces feedback naming it ("looks like ث: check the dots").

Cost: a few 64×64 distance transforms per attempt, well under 10 ms in Dart.
*Alternatives:*
- $P/$Q point clouds against font outlines. These are sensitive to how points are sampled from the outline. $Q is kept for later, using templates the learner has accepted.
- Hand-authored strokes for all scripts. Too slow to start with; added gradually.

### D5. Stroke order and direction where open data exists

The `RefStroke` model holds medians, the stroke direction, `acceptedOrders` and a `mayMerge` flag. Reference sources:
- **Han** (Simplified and Traditional): Make Me a Hanzi / hanzi-writer-data medians. Arphic Public License, shipped as separate data with `ARPHICPL.TXT`. Only the starter characters are bundled.
- **Kana and kanji**: KanjiVG. CC BY-SA 3.0, with attribution; converted to medians.
- **Hangul**: no open median data under an accepted licence (see `docs/research/hangul.md`). Original jamo medians in `tool/refs/hangul.lua`; syllable blocks are composed from their jamo (initial, vowel, final in their block positions) and snapped onto the Gowun Dodum outlines. Written to `assets/refs/hangul/`.
- **Arabic, Cyrillic, Hebrew and Devanagari**: no open data. Authored progressively in `assets/refs/<script>/`. Until a glyph has references, order is not graded (the spec allows this).

The matcher assigns each learner stroke to a reference stroke with a Hungarian assignment. The cost of each pairing is the DTW distance between the learner stroke and the reference stroke, compared both forwards and reversed. From the result:
- **Order errors** come from inversions in that assignment.
- **Direction errors** are strokes where the reversed comparison fits better.
- **Per-stroke acceptance** is a Dart port of hanzi-writer's matcher (MIT): Fréchet distance after rotation search, start and end distance, and length ratio. The same data drives the demo animation.

### D6. Stage-1 quality and stage-2 preference

- **Stage 1 (quality)**: features against the style's proportions:
  - height, aspect and baseline from the lesson frame;
  - slant from principal axes;
  - smoothness: velocity peaks per stroke and log-dimensionless jerk;
  - width rhythm, when pressure exists.

  Features map to 0–1 scores through per-style ranges and combine into a `beauty` score using expert weights, held in content data.
- **Stage 2 (preference)**: logistic regression over the stage-1 features, L2-regularised toward the expert weights, and trained on-device from thumbs-up and thumbs-down on the learner's own attempts. Style thumbs-ups pick the model hand separately (a counter per style).
- **Legibility gate**: both stages run only after the legibility check passes. The preference model can never flip legibility.

### D7. Pacing: our own state machine on top of FSRS

- **Mastery states**: new → learning → acquired → mastered → fluent, with the rules and drop-back exactly as the `mastery-pacing` spec states. They live in `lib/learning/mastery.dart` as pure functions over an item's attempt history, so we can tune them without migrations.
- **Scheduling**: FSRS from `package:fsrs` (open-spaced-repetition Dart port, MIT) at desired retention 0.90.
  - Grade mapping: Again = illegible; Hard = legible but slower than 1.5× expected; Good = legible within 1.5×; Easy = within 1.0× and shape ≥ 0.9.
  - Only recall-level attempts feed FSRS; trace and copy attempts feed the ladder.
- **Session planner**:
  - pulls due reviews first, then learning items, then new items (subject to the limits);
  - interleaves target scripts round-robin over every script with a card available (learning before new within a script), with a no-more-than-two-in-a-row constraint, and spreads new-item slots one per script, fewest introduced first, so targets left out get the next session's new items;
  - keeps at least 70% review when reviews are available;
  - applies the stop-new-items rule when session accuracy falls below 70%.

### D8. Chinese Simplified and Traditional, and kanji

All three stay separate, selectable targets, per the operator's preselection.
- A character that is identical in Simplified and Traditional (人, 口, 日) is **one shared item** with two script tags, so the learner practises it once.
- A character that differs (学/學) becomes two linked items. Within a session, the Traditional variant is scheduled after the Simplified one has been acquired, when both targets are selected.
- Kanji are separate items because their readings and examples differ. Where the form is identical, they reuse Han reference data.

*Alternative:* the research's advice of one primary set, with the other as a variant layer after about 300 characters. That is better for focused Chinese learners, so it is offered as a setting ("primary Chinese set") for a later change.

### D9. Content packs and fonts

- **Content packs**: `assets/content/<pack>.json` with schema version 1:
  - `pack`: id, version, script, direction, sources, licences;
  - `items[]`: id, forms, names{lang}, translit, sound, anchors, confusables, order, strokeCount, examples[{text, translit, meanings{en,fr,es}}], verify;
  - `teachingGroups[]`.

  A Lua tool (`tool/content/normalize.lua`) converts the research seed JSON into this schema and validates it. That follows the forge rule of Lua over Python.
- **Fonts**: OFL fonts, subsetted to the glyphs in the packs, shipped with their licence files:
  - Latin and Cyrillic: Noto Sans, plus Playwrite or Bad Script for a cursive style;
  - Arabic: Amiri (naskh), with Aref Ruqaa later;
  - Simplified Chinese: LXGW WenKai;
  - Traditional Chinese: LXGW WenKai TC;
  - Japanese: Klee One;
  - Hebrew: Noto Sans/Serif Hebrew;
  - Devanagari: Noto Sans Devanagari;
  - Korean Hangul: Gowun Dodum.

  Subsetting runs as a build-time tool, using fonttools `pyftsubset` because that library forces Python (allowed by the forge rule), or `hb-subset` if it is available. The subsetted fonts are committed, so the Cloudflare build needs no Python.

### D10. Storage

A `Repository` interface has two implementations:
- `IdbRepository`, using `idb_shim` with IndexedDB on web;
- `MemoryRepository`, for tests.

Object stores:
- `profile`: a single record holding the schema version, known languages, targets, age band and baseline;
- `items`: per-item mastery and FSRS card;
- `attempts`: metadata plus raw strokes as packed `Float32List`s of x, y, t, p (about 5 KB per letter);
- `prefs`: preference weights and style votes.

Export is a JSON download produced by a user gesture. Because artifacts and some sandboxes block downloads, the export uses the browser's normal save path in the deployed PWA. Erasing data deletes the database after an in-page confirmation step.

### D11. Automatic check: estimate on every pen-up, commit after an adaptive wait

From `docs/research/auto-evaluation.md`. A pure-Dart `CompletionDetector` (`lib/grading/completion.dart`) holds the per-card state machine EMPTY → WRITING → PENDING(W) → COMMITTED → RECORDED, with an injectable clock and no timers of its own: it tells the practice controller when to wake next. On each pen-up a cheap completion estimate (stroke matching for glyphs with reference strokes; stage-0 dots, components, coverage and the Devanagari headline otherwise; extent and dots for words) picks the class and so the wait W from the learner's inter-stroke gap ĝ (p90 of the last 40 gaps). Pen-down cancels; hover holds; a pen-down in another slot commits at once; the check tick commits now. After an automatic commit the verdict shows at once but is recorded only after a grace window, so a late dot reopens the attempt without leaving a bogus outcome in FSRS. Word cards pass the target as a glyph sequence, so the same detector serves them. Speed enters proficiency through `S = clamp(1 − ln(T/T_exp)/ln 3, 0, 1)` multiplied by accuracy (`lib/learning/fluency.dart`); it never changes a verdict.

### D12. Word cards: words from acquired letters, graded as a whole and in windows

From `docs/research/placement-and-progression.md` §2.6 and §3.4. Word items are built in `lib/app/adapters.dart` (`wordEntriesFor`) from `domains.json` (short words, then domain words, interest domains first) and the letters' example words. Each word is split into the script's letters by greedy longest match over every item's glyph, forms and variants (so لا, क्ष and きゃ are one letter); a word with any untaught part is dropped. The planner sees a word as a `LearningItem` with `components` (letter state keys) and offers it only when all of them are acquired; words start at recall on the fast track (fallback: copy).

Grading, the simplest sound option: per-glyph grading would need the ink segmented into letters, which fails for joined scripts (Arabic, Devanagari) and for learners' own spacing. Instead the target slot gets a box as wide as the word (`slotFrame(chars:)`), the grader renders the whole word from the style font into that frame, and `WordGrader` (`lib/grading/word_grader.dart`) runs stage 0 twice: over the whole frame (size, placement, overall shape; at 64² a 4-letter word is only ~15 px a letter, too coarse alone: ЖИЖИ passed for мама), then in square windows one box-height wide sliding at half a window's step, after stretching the ink horizontally onto the reference word's extent. Each window sees about one letter at single-glyph resolution; the word is legible only if the whole and every window are. Tests: мама passes (also written 10% narrower), ЖИЖИ, мина, нама and мам fail. No confusables and no stroke order for words. Completion uses the automatic check's word estimator (D11).

**Revised 2026-12-27.** Windows cut letters in half and stretched each slice to a full letter, and at 64² a short stroke is as small as a dot: natural hands were rejected for 93% of Chinese words and 75% of four-letter Arabic ones. Words are now graded in two ways:

- *Square cells* (Han, kana, Hangul; `word_cells.dart`): strokes are shared out to characters by cell, by gaps or by writing order, and each character goes through the single-character pipeline, stroke order included.
- *One line* (every other script; `word_shape.dart`): ink and model are compared at 64 px per em, however long the word, aligned elastically along the line. The weakest letter-wide stretch decides. Look-alike spellings compete. Arabic dots are counted from the spelling and checked by side and order.

`test/grading/word_cells_test.dart` and `word_line_test.dart` hold the acceptance rates per script.

### D13. Proficiency, placement and a never-empty queue

From `docs/research/placement-and-progression.md` §3. Two models side by side: FSRS per item decides *when* to review; a per-script Elo ability θ (plus a word-tier offset δ) in `lib/learning/proficiency.dart` decides *what next* (placement, probe-first introductions, word share). Item difficulty priors come from teaching order, strokes and Latin look-alikes; each attempt scores 0 (illegible) or 1.0 → 0.7 (1.2× → 2.5× expected, floor 0.6), weighted by assistance level. The stored records (prefs key `proficiency`) are new data next to the unchanged item records, so older databases load unchanged; a script with states but no record gets one derived from its states.

Placement (`lib/learning/placement.dart`): a one-page self-report, then a galloping/bisecting probe over teaching groups and two word bands (3–8 cards), crediting the groups passed as acquired ("placed", first review within 2 days). Silent placement for blank self-reports: two legible probe-first recalls start the probe inline.

The planner (`lib/learning/session_planner.dart`) never returns null before the 80-card cap while content remains: placement → due reviews → learning → new items (batches of 4 that chain and adapt 3–6, ≤ 12 per session) → words → early reviews of weak items → the next new item even with the accuracy gate closed. The 85% gate counts only review and probe recalls (`AttemptRecord.gate`), and blocks only from 8 of them. Acceleration: probe-first introductions (2 recalls to acquire), two-rung skips on excellent first tries, ladders resumed one rung lower. The practice page shows rounds of 30 cards ending in a ticked "another round" box, instead of "nothing due".

Root cause recap (research §1): a per-session cap of 4 new items, no learning steps in FSRS and no restart of a session left the queue empty after 40 cards, and acquisition recalls in the 85% window could lock new items until reviews fell due days later.

### D14. First cards from memory, late fonts and text that fits

A device report ("the first time a character loads it is missing or a question mark; it shows from the second round") traced to D13's fast track, not to fonts: new words and probe-first letters start at recall, which hides the model, and a failure drops them to copy or demo, where the model shows. Flutter web awaits the font manifest (all bundled script fonts) in engine initialisation before `main` runs, and every content code point is covered by the bundled subsets. The fix keeps the fast track and makes the card read as a question: a pencilled "?" in the handwriting font, "from memory" notes, and "I don't know this one" on every hidden card. Defence in depth for fonts that do arrive late (a platform fallback font, a font re-registered at run time): `GuidePainter` takes `PaintingBinding.systemFonts` as its repaint listenable, and `AppServices.fontsChanged` drops cached reference masks; `Text` widgets already re-lay out on that notification.

Long words used to wrap letter by letter in fixed-width glyph cells (portrait) and spill over the red margin, right-to-left ones leftwards; a word's writing box was sized at 0.6 em a letter, so wide words overflowed it and their trace ran into the margin. Text in the prompt is now laid out on one line and shrunk to its cell (`FitLine`), and the word box uses the word's width measured in its model font.

### D15. Practice bookmarks: the run's pages behind the top and bottom notes

The top and bottom sticky notes were decoration; in Practice they now navigate the practice run, which gets two pages of its own before the active card. Mapping: the **top** edge holds the run's front pages, like bookmarks at the head of a notebook: "start" (lime) → the run's first page (its settings and "start over"), "so far" (pink) → the run overview; the **bottom** edge, nearest the writing hand, holds "now" (yellow, the Practice colour) → back to the active card. The fourth note (blue, bottom) stays decoration. The page order is start → so far → now, so turning to "start" flips backward and "now" forward. Outside Practice the notes stay unlabelled decoration (labels that do nothing would mislead), and the Practice section tab always lands on "now".

The navigation state lives in `NotebookState` (a place is a section plus a `PracticeLeaf`; each place keeps its own page keys so a page keeps its state across flips). The card's ink is held by `PracticeController`'s ink controllers, so it survives the card page leaving the tree; while the card is away (`setCardShown(false)`) the automatic-check timer is not armed, so a letter is never graded unseen, and the check resumes on return. The edge margin grows a little (landscape 14–26 px, portrait 18–30 px) so a labelled note is about a fingertip high; the pages still fill the screen within the fill-screen limits.

Preferences ("more of") are pure planner weights (`PracticePreferences`, `lib/learning`): extra rotation turns for a preferred script, word share up (60%) or down (half), one more batch slot for new letters, early reviews mixed in up to 35% of the cards. They never reorder the hard rules (placement, due reviews and the 70% review share, caps and gates, stop-new, interleaving). They are stored as prefs key `practicePreferences` next to the existing records; a missing record means none, so older databases need no migration. Starting the run over is destructive only for the run's tally, but still follows the cross-out-and-tick rule so a stray strike cannot lose a round.

### D16. Fair stage 0 and the error highlight

From `docs/research/error-highlighting.md`. A device test found correct-looking letters that the automatic check kept waiting on and then graded wrong: the estimate and the verdict share stage 0's match, so a false reject shows first as a long wait. A variant harness (`test/grading/variant_harness.dart`: correct variants in size, aspect, slant, rotation, offset, wobble, proportions and dot handling, plus listed confusables, other letters and wrong dots, over the app's fonts and frames for seven scripts) measured the false-reject and false-accept rates and drove these changes to D4: shapes are compared in a frame relative to the letter's size; the attempt's aspect is fitted half way and small slants are tried; glyphs with reference strokes are also graded against the strokes' own shape; a listed confusable rejects only when it fits at least as well, weighed with where the ink sits in the box; the script's nearby letters reject only when one fits clearly better; dots are counted from the ink or from taps and dashes and must match. The completion estimate counts short strokes as dots only for references with dots.

The comparison that decides the verdict also yields the error regions (`lib/grading/highlight.dart`): stray ink runs, missing model parts mapped back through the inverse fit, rejected strokes from the stroke matcher, and the model's placement on the ink. The practice slot draws them once, as a static layer over the learner's untouched ink: neon pink highlighter on stray ink, dashed red ghosts for missing parts, yellow highlighter on rejected strokes, and the font model in faint green pen on the ink (shown at once when not legible, on request when legible). Regions are not stored; the grader version is 1.1.0.

## Risks / Trade-offs

- [Word windows at the word's height assume the word is written on one line at roughly even spacing] → The ink is stretched onto the reference extent first; thresholds for words are the single-glyph ones and need tuning on device data (the window match of a correct synthetic word is ~0.83, of a one-letter substitution ~0.65).
- [Placement trusts a short probe (±1 group) and the self-report] → Placed items are verified by a first review within 2 days; two lapses in a group lower θ; measure the share of placed items that lapse (target < 15%).
- [Font-glyph comparison penalises valid handwriting that differs from the font (for example a school-cursive д vs print д)] → Grade against the *style's* exemplar font, use tolerant dilation, and set thresholds per script from a small adversarial test set (scribble, tap, confusables, correct samples). Learners can thumbs-up their own accepted variant, which is then added as a template.
- [Raster rendering of text in Flutter web is asynchronous and depends on the renderer] → Cache reference masks per glyph and style, and pre-render them while the card animates in. Test on the CanvasKit and skwasm renderers.
- [Arphic PL and CC BY-SA data alongside GPL-3.0 code] → Ship them as separate data files with their licences, and list them on the attributions page. They are aggregation, not linking. Bundle only the starter subsets.
- [iPadOS Scribble swallows fast Pencil strokes] → Apply the community workaround (prevent default on `touchmove` for pen pointers) in `web/index.html`, and validate it on hardware; this is listed as a manual check.
- [Pacing thresholds are mostly heuristic] → Keep every threshold in one `PacingConfig`, and log the data needed to tune it later.
- [Bundle size: CJK fonts] → Subset to the starter glyphs (a few hundred KB each). Load each script's font lazily on first use.
- [Seed content accuracy] → Show `verify` entries with a small "needs review" marker in dev builds. Native-speaker review is a follow-up.

## Migration Plan

This is the first runtime release, so there is nothing to migrate. Storage schema v1 is introduced with the migration hook in place. The work lands on `integration` through `work/*` branches. Deployment stays manual (Cloudflare Git integration, on the operator's trigger).

## Open Questions

- Which exact Cyrillic cursive font to use (no OFL Russian school-cursive font was found). Print-first teaching makes this deferrable.
- The default nib angle per Arabic and Hebrew style. Tunable data, not code.
