# Tasks

Each task is small, lands on its own `work/<slug>` branch and leaves the app working. Each names the test that proves it. Heavy runs (`flutter test`, builds) go through the host queue.

## Deviations of the first release (groups 1 to 3, 4.1 to 4.3, 5, 6, 9.2)

Owner decisions still open were filled with defaults: a first start ticks the device's language if it is English, French or Spanish, else English; Chinese keeps two rows; English to English practises by sound and model.

- **3.1** A language whose explanations are not written yet cannot be ticked under "I understand" (grey box, one note below the table). A tick already stored stays and can be removed. This replaces the "partly translated" note of 4.8 until translations exist.
- **3.1** Explanations are looked up in the stored order, which keeps English, French, Spanish first and then the table's order, so upgraded profiles see the same language as before.
- **3.2** "learn all" ticks every language that is not understood: for upgraded profiles, the eight languages it ticked before.
- **3.3** The names go on two lines when the name column is under 260 px (the design says a page under 400 px): on a tablet's half page "Traditional Chinese" did not fit beside 繁體中文. A header on two lines is written smaller so that "understand" fits a 48 px column.
- **4.2** Sound hints are not shown on any page today; the rule is tested on the lookup.
- **4.2** Marked English is written `mother (en)`.
- **5.4** Children start guided on every track, also in letters they know: no probe.
- **5.5** Letters that no understood language uses are taught last, start with a trace, and never appear in a probe.
- **5.6** Recalled Latin letters are asked by sound too, with the example word and a gap (`gar_on`): the name of a letter is often the letter itself.
- **6.2** The existing growth of a batch after a confident first trace stops at 6; only a whole quick batch goes further.
- **6.5** The two controls are not shown on placement probes, which already ask what the learner knows. After "I know this" the page does not reveal the model by itself.
- **7** Not started. The set-aside after three failures is unchanged, and `practice_stall_test` passes unchanged.

## 1. Language model (data and pure Dart)
- [x] 1.1 `languages.json` built by `tool/content/normalize.lua`: eleven languages with tag, own name, track id, packs, writing system, direction, speech locale. Test: `--check` passes; a missing track or duplicate tag fails with a named error
- [x] 1.2 Language names in all eleven languages from Unicode CLDR, source and licence recorded in the pack. Test: 121 names present; Japanese name of Arabic is アラビア語
- [x] 1.3 `Language` and `Track` in `lib/content/`, parsed from `languages.json`; `Catalog.languages`, `Catalog.track(id)`, `Catalog.trackOf(language)`. Test: `catalog_test` for all eleven; `jpan` keeps three packs in order; unknown id gives null
- [x] 1.4 Replace direct `catalog.script(id)` lookups of a target with `catalog.track(id)` in `services.dart`, `practice_controller.dart`, `real_view_models.dart`. Test: the full existing suite passes unchanged (no behaviour change)
- [x] 1.5 `ScriptInfo.of` resolves by the track's writing system. Test: `ScriptInfo.of('arab')` unchanged; a track with writing system `latn` gets the Latin hands

## 2. Stored profiles
- [x] 2.1 Fixture profiles (v1, v2, defaults, one target only, unknown ids) under `test/storage/fixtures/`. Test: each loads and round-trips to identical JSON
- [x] 2.2 `knownLanguages` accepts any of the eleven tags; unknown tags and track ids are kept in storage and ignored in planning. Test: profile with `['ja']` and `['latn-en', 'xx']` loads; `targets` is `['latn-en']` once the track exists, `[]` before
- [x] 2.3 Guard: a calibrated v2 profile has no `latin.*` item state. Test: run calibration in a widget test, assert the item-state store has no Latin key
- [x] 2.4 Preference and style models for Latin tracks keyed by writing system. Test: a thumbs-up on `latn-en` is read back on `latn-fr`; other scripts' keys unchanged

## 3. The table
- [x] 3.1 `LanguagesViewModel.rows` (tag, own name, name in the first understood language, script code, direction, understood, learning, note) with `setUnderstood` / `setLearning`; the mock view model follows. Test: `view_models_test`: upgrade fixture gives the expected ticks; last understood language cannot be unticked; both ticks on one row hold
- [x] 3.2 Three-column table in `languages_page.dart` with keys `understand-box-<tag>` and `learn-box-<tag>`; "learn all" replaces "mix all languages". Test: widget test taps both ticks on a row and reads the profile
- [x] 3.3 Layout rules of design D10 (column widths, wrapping header, 44 px targets, centred names, pinned header). Test: widget tests at 360×640, 640×360, 390×844, 844×390, 800×1280, 1280×720: no overflow, every row reachable, header visible, tick rects ≥ 44×44
- [x] 3.4 Practice with nothing ticked under "I'm learning" shows the notice and the link. Test: widget test
- [x] 3.5 Update the e2e harness and `docs/ux/` shots for the new keys. Test: `e2e_test` green; `idle_frames_test` green on the Languages page

## 4. Explanations in an understood language
- [x] 4.1 One function for text lookup with the order of design D4 (understood languages, spelling as meaning, marked English, nothing). Test: unit tests for each of the four outcomes
- [x] 4.2 Use it for word meanings, example glosses, item names, topic names and sound hints in `adapters.dart` and `practice_controller.dart`. Test: with `['ja']`, the Arabic word أم shows お母さん; a letter with en/fr/es hints shows none
- [x] 4.3 Optional enrichment (etymology, morphology, notes, idioms) hidden when not in an understood language. Test: with `['ko']` the enrichment view has no etymology; with `['en']` it is unchanged
- [ ] 4.4 Calibration glyphs from the first understood language's script (six per language, in `languages.json`). Test: with `['ja']` calibration shows six kana and stores a baseline; with `['en']` it shows `a n d m e s`
- [ ] 4.5 Known-script slot and transliteration rules when no understood language is Latin. Test: `['ar']` learning Russian: card has an Arabic meaning, no transliteration
- [ ] 4.6 Page text moved to a string table with English filled; lookup falls back to English with a mark. Test: no user-visible string literal is left in `lib/notebook/pages/` (a lint test lists offenders); a missing key renders the marked English
- [ ] 4.7 Coverage report in `normalize.lua`: present, missing and unreviewed per language and kind, compared with a committed baseline. Test: the report reproduces the counts in design D9 for en/fr/es; lowering a count fails the run
- [ ] 4.8 "Partly translated" note on a row, from the coverage data. Test: widget test with a stubbed coverage

## 5. Latin tracks
- [x] 5.1 Latin pack: items filtered per language into `latn-en` (26), `latn-fr` (42), `latn-es` (33); per-language `tts` cues and speech locale. Test: counts; `ñ` only in Spanish; pack validation passes
- [x] 5.2 Latin letters as learning items with one shared state key. Test: planner with `latn-en` and `latn-fr` active introduces `a` once; acquiring it on one track acquires it on the other
- [x] 5.3 Words for Latin tracks from the topic words (one word, 2 to 7 letters; "to eat" cleaned to "eat"), ids `word.<track>.<text>`. Test: at least 180 words per track; a word spelled alike in two languages is two items
- [x] 5.4 Preset self-report "I can write it" when an understood language shares the writing system; self-report page skips that track. Test: `placement_test`: `['es']` learning French gets a probe and no self-report row; `['ar']` learning English gets the self-report row
- [x] 5.5 Placement places base letters plus accented letters used by an understood language. Test: `['es']` learning French: `é ü` placed, `ç œ è` new
- [x] 5.6 Same-language word cards: sound and model, no translation. Test: `['en']` learning English: recall card has no meaning text and requests speech
- [x] 5.7 Alphabets and Progress pages list a Latin track being learned. Test: widget tests

## 6. Accelerated path
- [x] 6.1 New numbers in `PacingConfig` (batch maximum 8, session limit step 4 and ceiling 24, cruising recalls, cruising word share), child values unchanged. Test: `pacing_config_test` pins every adult and child value
- [x] 6.2 Batch growth above 6 needs median time ratio ≤ 1.2; session limit grows by 4 per clean, quick batch. Test: planner simulations for the three scenarios in the spec
- [x] 6.3 Cruising: trace straight to recall; 2 recalls (1 interleaved) acquire. Test: `session_planner_test`: a cruising learner acquires a new letter in 3 cards; a non-cruising one as today
- [x] 6.4 Next group probe-first after two groups tested out or placed. Test: planner simulation
- [x] 6.5 "I know this" and "not now" on the card, in the view model and the page. Test: controller tests for the three scenarios; widget test that both controls fit at 360 px
- [x] 6.6 Guard: the age band is read only where the pacing profile is chosen. Test: a source test fails on any other use of `ageBand` or `isChild` in `lib/`

## 7. One item never blocks (the invariant; the bug fix is another session's)
- [ ] 7.1 A learner simulator for planner tests: per-item pass probability and time ratio. Test: it reproduces two existing `practice_stall_test` cases
- [ ] 7.2 The invariant as property tests, written to fail today if the bug is present: X is a first-batch letter, a later letter, a carried-over item, a word, a joined-form word, a shared Han character. Test: these six
- [ ] 7.3 Set-aside rule (two failures in a row, or three attempts without a rung; at most one return, with more help, after 10 cards) on top of whatever fix has landed. Test: the six tests of 7.2 pass; exposure-count test
- [ ] 7.4 Set-aside items excluded from the batch, carried-learning and word-unlock gates; counted at most twice in both accuracy measures. Test: one test per gate
- [ ] 7.5 The set-aside mark stored with the item state (an added field; older records read as not set aside). Test: storage round-trip; an old record loads
- [ ] 7.6 "Hard for now" list on the Progress page with retry. Test: widget test after three simulated sessions

## 8. Hands and joined writing
- [ ] 8.1 Add the chosen Playwrite fonts with their OFL text and `SOURCES.txt` entries; load them only for a Latin track being learned. Test: asset test for the licence files; a test that no cursive font is requested without a Latin track
- [ ] 8.2 Country school hands as `ScriptStyle`s for `latn`. Test: the hand picker lists them; trace guide uses the picked font
- [ ] 8.3 Letter-pair items (about 40 per language) and their unlock after 20 acquired words. Test: unlock test; pairs are spelled with acquired letters
- [ ] 8.4 Joined pairs and words graded for legibility only; join order shown, never judged. Test: variant harness: a legible two-stroke "th" passes
- [ ] 8.5 Stroke templates for the 26 lower-case letters of the default hand, with the template tool used for Arabic. Test: every template lies on its glyph; nothing reaches the grader's order check
- [ ] 8.6 Templates for capitals and accented letters. Test: as 8.5; the build report lists forms without a template

## 9. Content and translations
- [ ] 9.1 Read and record the licence of every new source at the source (Wikidata, Tatoeba, JMdict were unreachable while planning; `wordfreq` is rejected). Test: the content tool fails on a source without a recorded check
- [x] 9.2 Fill the 127 missing French and Spanish glosses of Latin example words. Test: coverage report shows 0 missing for en/fr/es
- [ ] 9.3 Example words to three per letter per Latin language (202 to add) and about 40 short frequent words each. Test: pack validation; counts in the report
- [ ] 9.4 Japanese as an understood language: page text, required pack texts, calibration glyphs; reviewed by a reader of Japanese. Test: coverage report shows required texts complete; the note is gone from the 日本語 row
- [ ] 9.5 The same for each of ar, zh-Hans, zh-Hant, ru, he, hi, ko, one task and one review each. Test: as 9.4 per language
- [ ] 9.6 Page text in French and Spanish. Test: coverage report
- [ ] 9.7 Phrases and one cloze scene per Latin language. Test: pack validation; a phrase card appears on a Latin track

## 10. Verification
- [ ] 10.1 `openspec validate language-pairs-and-latin --strict`, `flutter analyze`, the full test suite and `idle_frames_test`
- [ ] 10.2 End-to-end runs: Japanese to English from a fresh profile; English to English; an upgraded profile with Arabic progress. Test: three e2e scripts
- [ ] 10.3 Real devices: the table on a 360 px phone in both orientations, with a finger and a stylus
