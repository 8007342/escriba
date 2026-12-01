# Tasks

## 1. Research and content in the repo

- [x] 1.1 Commit the research reports to `docs/research/pedagogy.md` and `docs/research/stylus-and-grading.md`, and the raw content seed to `docs/research/content-seed/`; verify the files exist and the README links them
- [x] 1.2 Add dependencies `fsrs`, `perfect_freehand`, `idb_shim` (pinned versions at least two weeks old); verify `flutter pub get` and `flutter analyze` succeed
- [x] 1.3 Write `tool/content/normalize.lua` to convert the seed JSON into content-pack schema v1 (`assets/content/<pack>.json`: pack metadata, items, teachingGroups, confusables) with validation; verify it runs on all seed files and fails loudly on a deliberately broken file

## 2. Content catalog (`lib/content`)

- [x] 2.1 Implement the catalog model (Script, Glyph/Item, forms, names, examples, anchors, false friends, confusables, teaching groups) and the pack loader; verify with unit tests that load every bundled pack
- [x] 2.2 Implement default selection (known: en/fr/es; targets: arab, hans, hant, cyrl/ru, jpan (hira/kana/kanji), hebr, deva/hi) and shared Simplified/Traditional item linking (D8); verify with tests that 人 is one shared item and 学/學 are two linked items
- [x] 2.3 Add an attributions model fed by pack sources and licences; verify by a test that every pack declares a licence

## 3. Storage (`lib/storage`)

- [x] 3.1 Define the `Repository` interface and `MemoryRepository`; verify with repository contract tests
- [x] 3.2 Implement `IdbRepository` (idb_shim; stores profile/items/attempts/prefs; schema version and a migration hook; packed Float32 strokes); verify the same contract tests pass against the idb_shim memory factory
- [x] 3.3 Implement export (JSON) and erase-all with an in-page confirmation step; verify with a test that erase restores first-run defaults (API: `Repository.exportJson` and `eraseAll`; the confirmation UI is part of 8.3)

## 4. Ink capture (`lib/ink`)

- [x] 4.1 Implement the ink model (InkSample, InkStroke, Attempt, DeviceCaps, LessonFrame) and the packed codec; verify with round-trip codec tests
- [x] 4.2 Implement `ListenerInkSource`: pointer kind, normalised pressure (marked absent unless it varies), tilt, µs timestamps, hover tracking; plus sticky-pen palm rejection; verify with widget tests that synthesise stylus and touch pointer events (a palm touch during a pen stroke creates no ink)
- [x] 4.3 Implement the capability probe (sample rate, pressure varies, tilt, hover); verify with unit tests over synthetic sample streams
- [x] 4.4 Implement brushes (monoline, pressure pen via perfect_freehand with speed-simulated pressure, broad nib, pointed brush) and the display-only 1€ filter; verify with golden or geometry tests that broad-nib width varies with direction
- [x] 4.5 Replace the placeholder Flame canvas with the ink surface: a Flutter `Listener` feeding `InkController`, a Flame dry/wet layer, guides (ruled lines, box, baseline, 米字格 for Han, faint model for trace), undo and clear; verify with widget tests (undo leaves N−1 strokes) and a manual browser check that the page does not scroll while writing
- [x] 4.6 Add the iPadOS Scribble workaround and context-menu suppression in `web/index.html`; verify `flutter build web` succeeds and record the hardware check as pending in `docs/devices.md`

## 5. Grading (`lib/grading`)

- [x] 5.1 Implement geometry utilities (resample, normalise, distance transform, chamfer, IoU, DTW, discrete Fréchet, Hungarian); verify with unit tests on known shapes
- [x] 5.2 Implement reference mask rendering from the style font into the lesson frame (PictureRecorder → 64×64 mask → skeleton) with a cache; verify with a widget test that renders ب and Ж masks with non-empty coverage
- [x] 5.3 Implement the stage-0 verifier (shape, proportion and position scores; confusable margin check; feedback keys; grader version); verify with an adversarial test set (tap, scribble, confusable ت vs ث, false friend, a correct synthetic sample drawn from the reference skeleton)
- [x] 5.4 Import Make Me a Hanzi / hanzi-writer-data medians for the starter Han characters and KanjiVG for the first kana rows (Lua tool → `assets/refs/`, licences alongside); verify that the reference count matches the starter list and the licence files are present
- [x] 5.5 Implement the stroke-order and direction matcher (DTW + Hungarian assignment, accepted orders, a port of hanzi-writer's stroke matcher); verify with tests: 十 written vertical-first gives an order error; a reversed stroke gives a direction error
- [x] 5.6 Implement stage-1 quality features and per-style expert weights; verify with tests that a half-height attempt scores low on proportion
- [x] 5.7 Implement the stage-2 preference model (L2-regularised logistic regression toward expert weights, trained on-device) gated by legibility; verify with a test that preference never flips an illegible verdict

## 6. Learning engine (`lib/learning`)

- [x] 6.1 Implement `PacingConfig` with every threshold from the specs, and the baseline calibration computation (letters per minute, time per stroke); verify with unit tests
- [x] 6.2 Implement the mastery state machine (ladder progression, acquired / mastered / fluent rules, drop-back) as pure functions over attempt history; verify with scenario tests mirroring each `mastery-pacing` spec scenario
- [x] 6.3 Integrate FSRS (desired retention 0.90, grade mapping from D7, recall attempts only); verify that a failed review schedules sooner than a passed one
- [x] 6.4 Implement the session planner (reviews first, new-item limits and gates, script interleaving with at most two in a row, the 70% review share, the stop-new and end-on-a-win rule); verify with tests: 8 cards / 7 targets interleave; a backlog blocks new items; 60% accuracy stops new items
- [x] 6.5 Implement the content-unlock evaluation (words at 80% of the first teaching group; speed-based tiers); verify with tests

## 7. Practice UI and first exercises

- [x] 7.1 Build the prompt card on the notepad page (known glyph + names + example; one target glyph with name, transliteration and example meaning; assistance-level badge; two writing slots, with RTL slots for Arabic and Hebrew); verify with widget tests for a Latin→Cyrillic card and a Latin→Arabic card
- [x] 7.2 Build the baseline calibration flow (a timed familiar-letter task) shown before the first practice; verify with a widget test that the first Practice visit shows calibration and stores a baseline
- [x] 7.3 Build the attempt feedback view (verdict, at most two hints, model overlay, time vs expected, thumbs up/down); verify with a widget test that a slow but legible attempt is shown as correct
- [x] 7.4 Build the stroke-order demo animation for glyphs with reference strokes; verify with a widget test that the demo runs for 十
- [x] 7.5 Wire the first exercises: starter teaching groups for Arabic, Russian print, hiragana and katakana first rows, Hebrew block letters, Devanagari vowels and first consonants, Han basic strokes and starter characters (Simplified and Traditional), and kanji starters; verify that a session starts for each pinned script in a widget test

## 8. Other notepad pages

- [x] 8.1 Languages page: known languages, target script selection, interest domains; verify that deselecting a target removes it from planning but keeps its progress (test)
- [x] 8.2 Alphabets page: per-script glyph grid with mastery-state colouring, plus style previews with thumbs-up (style votes choose the model hand); verify with widget tests
- [x] 8.3 Progress page: per-script state counts and the tier lock map; Settings page: recalibrate, calligraphy feedback toggle, touch-writing toggle, export, erase, attributions; verify with widget tests

## 9. Fonts and assets

- [x] 9.1 Subset the OFL fonts (Noto Sans, Amiri, LXGW WenKai / TC, Klee One, Noto Sans Hebrew, Noto Sans Devanagari) to the packs' glyphs with a build-time tool; commit the subsets and OFL licence texts; verify `flutter build web` succeeds and that `build/web` stays under 25 MB of assets (Workers static-asset limits per file are respected)

## 10. Integration checks

- [x] 10.1 Run `flutter analyze` and the full `flutter test` through the host queue; verify both are clean
- [x] 10.2 Run `flutter build web --release` and `npx wrangler deploy --dry-run`; verify both succeed (no deploy)
- [ ] 10.3 Run a local preview with a browser check (tablet landscape and phone portrait): complete the calibration and one card per script; record screenshots in the PR description

## 11. UX after the first stylus test

- [x] 11.1 Feedback tones: `FeedbackTone { problem, maybe, good, excellent }` on the verdict, the mark on the attempt, each note and the pace (red / amber on a yellow highlighter / green / blue pens), classified from the grader's feedback keys (`feedbackToneFor`, `toneFeedback`); positive notes for clean attempts; verdict line no longer clipped under the thumbs at 1280×720; verify with unit tests of the classification and widget tests at 1280×720, 1920×1080, 800×1280 and 390×844
- [x] 11.2 Fill the screen: the notebook, desk margin and tabs scale to any viewport (no letterboxing), ruling grows with the page (24–60 px); verify with layout tests at 1024×600, 1280×720, 1920×1080 and 2560×1080 and no-overflow tests at the new sizes
- [x] 11.3 Portrait as a folded-back notebook: one page with the spiral on its left edge, the folded-under back half peeking out, slim vertical-label tabs; verify with layout tests at 800×1280, 768×1024 and 390×844
- [x] 11.4 Specs (notepad-shell fill and folded portrait; practice-session feedback tones) and UX screenshots regenerated with `tool/ux_shots` (new: 1280×720, 1920×1080, 800×1280 and phone feedback in each tone)

## 12. Automatic check and fluency

- [x] 12.1 Specs: automatic check (completion classes, adaptive waits from ĝ, slot change, hover hold, undo/erase, grace window, first attempt counts, check tick with a filling arc, silent writing), completion estimate per script, writing activity events, checking settings, speed score and fluency per tier; verify `openspec validate design-learning-runtime --strict`
- [x] 12.2 Implement the pure-Dart `CompletionDetector` and completion estimators (`lib/grading/completion.dart`) with an injectable clock; verify with unit tests: ب without its dot never completes, i without its dot is incomplete, a three-stroke kanji completes on the third matched stroke, an idle timeout grades incomplete with "unfinished?", undo restarts the wait, hover holds it
- [x] 12.3 Report pen-down, pen-up, undo, clear and hover from `InkController`; wire the detector into `PracticeController` and the practice page (auto-check, grace window, retries, check-now tick with a pencil arc, the trace-level stroke hint); verify with a widget test that writing a full glyph produces a verdict without tapping check
- [x] 12.4 Settings: "check automatically" and quick/normal/patient pace; verify with a widget test
- [x] 12.5 Fluency metrics (`lib/learning/fluency.dart`): speed score S, accuracy A, proficiency P per tier, CUPM and F feeding the speed unlocks only while accuracy is at least 85 percent; store S, A, P and the detector log (commit reason, class, wait, ĝ, reopens, undos, hover) in each attempt; verify with unit tests
- [x] 12.6 Headless e2e: a `waitForVerdict` helper in `tool/e2e/strokes.js`

## 13. Placement, fast progression and a never-empty Practice tab

- [x] 13.1 Specs: proficiency estimate (Elo θ per script, word offset, difficulty priors, attempt score with speed), placement (self-report, probe, re-test, credit, silent placement), accelerated acquisition and rung skipping, new-item batches and gates (85% over review and probe recalls, min 8), never-empty queue, early reviews, word share, rounds, word cards and grading, recall from memory, proficiency records; design D12 and D13; verify `openspec validate design-learning-runtime --strict`
- [x] 13.2 `lib/learning`: `proficiency.dart`, `placement.dart`, planner priorities (placement → reviews → learning → new → words → early reviews → last resort), chained adaptive batches, probe-first fast-track acquisition, rung skips, resumed ladders, placed items; verify the un-skipped stall tests and the placement tests (a proficient learner reaches words in ≤ 10 cards per script, a novice stays at letters)
- [x] 13.3 Words: `wordEntriesFor` from `domains.json` and example words (letters split by longest match), `WordGrader` (whole word + sliding windows), the word estimator for the automatic check, a wide word box; verify that every default target has words spelled only with its letters and that мина is not accepted for мама
- [x] 13.4 App: self-report page (circled choices, "start writing" tick), probe cards with "I don't know this one", recall hides the model, rounds with an "another round" tick, proficiency stored in prefs (erase clears it; re-placement after a wipe); verify with widget and controller tests on tablet and phone
- [ ] 13.5 Device check on a stylus tablet: placement as "I can write it" in Russian, word cards graded fairly, word thresholds tuned from real attempts

## 14. First-card glyphs, prompt layout and default settings (device report)

- [x] 14.1 Root cause of "a character is missing or a question mark on its first card": new words, probe-first letters and placement probes start at recall, which hides the model until the attempt is checked; the bundled script fonts are not the cause (the web engine downloads the font manifest before the first frame). Specs: practice-session "Recall from memory" (pencilled "?", "from memory" note and slot label, "I don't know this one" on every hidden card), "Glyphs drawn once their fonts are there", "Prompt stays in the text area"; verify `openspec validate design-learning-runtime --strict`
- [x] 14.2 Recall cards read as a question: pencilled "?" in the handwriting font, "write this letter/word from memory", slot label "write it from memory", "I don't know this one" on every card that hides its model; verify with widget tests on tablet and phone (a new word at recall, then at copy after "I don't know"; demo/trace/copy never show "?")
- [x] 14.3 Late fonts: the writing slot's guide layer repaints on `systemFonts` changes and the grader's reference-mask cache is cleared on them; verify with a widget test that loads the trace glyph's font after the first frame
- [x] 14.4 Prompt layout: the known/target glyph or word and the style samples shrink to fit one line right of the red margin (`FitLine`), the copy model shrinks to the margin, and a word's writing box is measured in its model font (`slotFrame(ems:)`); verify with widget tests at 390×844, 800×1280 and 1280×720 for long Arabic, Hebrew, Devanagari and Han words at copy, trace and recall
- [x] 14.5 Defaults: calligraphy notes on, checking pace quick for adults (children stay patient); stored only when changed, so existing profiles that never chose follow the new defaults; specs calligraphy-styles and learner-profile; verify with widget and controller tests

## 15. Practice bookmarks: the run's start, its overview and "more of"

- [x] 15.1 Specs: notepad-shell "Practice bookmarks" (top notes "start" and "so far", bottom note "now"; decoration elsewhere), practice-session "Run start page" (settings, start over by cross-out and tick) and "Run overview and preferences" (tallies per script and kind, circled "more", stored per profile, the card waits while away), mastery-pacing "Practice preferences"; design D15; verify `openspec validate design-learning-runtime --strict`
- [x] 15.2 `lib/learning/practice_preferences.dart` and planner weighting (rotation with extra turns, weighted new-item slots, word share, one more batch slot, early reviews mixed in), hard rules kept; verify with unit tests (preferred script about twice the cards and never three in a row, word share up and down, early reviews, due reviews first, new-item caps, a change applies from the next card)
- [x] 15.3 App: `PracticeLeaf` navigation in the notebook (flip order start → so far → now, labelled edge notes in Practice, taller edge margin), `RunStartPage` and `RunOverviewPage`, run tally and restart in `PracticeController`, automatic check held while the card is away, `practicePreferences` pref; verify with widget tests at 1280×720, 1920×1080, 800×1280 and 390×844 (navigation, ink kept, start-over confirmation, preferences stored and reloaded) and the idle-frames test on the run pages

## 16. Korean Hangul

- [x] 16.1 Research (`docs/research/hangul.md`): teaching order, block composition, stroke order rules, learner confusions, Revised Romanization, open stroke data and licences, model font
- [x] 16.2 Content: `gen/hangul.lua` seed (19 consonants, 21 vowels, the 68 syllable blocks of the Korean short words, 9 teaching stages, confusables), Korean domain words and short words (`gen/domains_ko.txt`, `gen/hangul_words.lua`), the `hang-ko` pack via `normalize.lua`
- [x] 16.3 Stroke references: `tool/refs/hangul.lua` (original jamo medians, blocks composed and fitted to Gowun Dodum) → `assets/refs/hangul/`; Gowun Dodum subsetted (`tool/fonts/subset.sh`, SOURCES.txt, OFL)
- [x] 16.4 Register `hang`: default target (preselected), script info (font, refs, square cells), word keys, Korean names, attributions; specs updated for eight default targets; verify the pack, word, stroke-order, completion and grading tests and the eight-target rotation tests
- [ ] 16.5 Native-speaker review of the Hangul `verify` entries, the Korean domain words and the composed block references

## 17. Fair grading and error highlighting

- [x] 17.1 Research (`docs/research/error-highlighting.md`): how tutors show errors after a check (hanzi-writer, Skritter, Ringotan, terminal vs concurrent feedback) and matching tolerant of natural variation (size and aspect normalisation, deslanting, skeletons, robust chamfer, allographs, relative confusable margins)
- [x] 17.2 Variant harness (`test/grading/variant_harness.dart`): correct variants (size, aspect, slant, rotation, offset, wobble, proportions, dots moved, dots as dashes, a dot pair as one dash, natural mixes, other fonts as other hands) and wrong attempts (listed confusables, other letters, a missing or an extra dot) over the app's fonts, frames and grader for Latin, Cyrillic, Arabic, Hebrew, Devanagari, kana and Han; verify the false-reject rate is at most 2% overall and 5% per script, other letters accepted at most 2%, with the before/after table in the research note
- [x] 17.3 Stage 0: a shape frame relative to the letter's size, a half-free aspect fit, a slant search, reference strokes as a second model, listed confusables by the better fit with placement, the script's nearby letters as competitors, dots counted from ink or taps and required; completion counts short strokes as dots only for references with dots; verify with the harness and the existing grading tests
- [x] 17.4 Error regions (`lib/grading/highlight.dart`): stray ink runs, missing model parts and the model's placement on the ink from the stage-0 fit, rejected strokes from the stroke matcher; verify with unit tests (a missing leg of П, an extra diagonal, Ж written small and off-centre)
- [x] 17.5 Practice page: neon pink highlighter on stray ink, dashed red ghosts on missing parts, yellow highlighter on rejected strokes, the model in faint green pen on the ink with a "compare with model" / "hide model" tick; verify with widget tests and the idle-frames test
- [ ] 17.6 Device check on a stylus tablet: the highlight reads well on real ink; collect false rejects from real attempts into the harness

## Workflow follow-up

- Hardware validation on iPad + Pencil, a Windows pen device and an Android S Pen (pressure, palm rejection, Scribble).
- Native-speaker review of the content entries flagged `verify`.
- Open a PR `integration → main` when the operator wants to ship; archive the change after review.
