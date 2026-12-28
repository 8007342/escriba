# Tasks

The first release is groups 0 to 9, in this order. Each task is small, lands on its own `work/<slug>` branch, leaves the app working and names the test that proves it. Heavy runs (`flutter test`, builds, the harnesses) go through the host queue. Until group 5 lands, no learner sees a difference.

## Built differently

- A script has one optional second hand, `ScriptInfo.secondHand` (a `ScriptHand`), not a list of hands. `ScriptInfo.styles` stay the models of the first hand.
- 3.1 to 3.3: the shape classes are strings in `ScriptHand`, set by eye from the measurements in `measured.md`; the packs are unchanged.
- 4.1 and 4.2: no derived items. A card carries its hand, and the state of a letter there is stored under `<key>@<hand>`; `HandPath` (`lib/learning/hand_path.dart`) looks after those states alone, so no first-hand rule can see them.
- 5.5: no contrast cards for the look-alikes of a second hand yet.
- 5.7: dropped. Same and near letters start with a probe anyway.
- 7.3: a word is judged in one hand at a time; a word with mixed hands is not taken apart yet.
- 7.4, 7.5, 9.2: one tap on the tag switches the open card; there is no picker, and after the check the tag waits for the next card. What to do with the second hand is chosen on the Alphabets page.
- 9.4: letters written, not letters read.
- The tests are in `test/learning/hands_planner_test.dart` and `test/app/hands_test.dart`.

## 0. Measure before building

Measured in `docs/research/writing-hands/measured.md`. Built differently from the text below: the look-alikes and the joined flag of a second hand live in `lib/grading/hands.dart` (one table, keyed by hand), the bars are tested in `test/grading/other_hand_test.dart` and `hand_words_test.dart`, and `Assessment.otherHand` names the hand (null when the hand asked was matched). Both fonts ship whole. The planner switch of 6.5 is not needed: the bar is met.

- [x] 0.1 Shape classes. `test/grading/hand_classes_test.dart`, using `test/grading/variant_harness.dart`: each hand's model glyph given to the grader as an attempt against the other hand's reference, both ways; prints same, near or new per letter for `hebr` and `cyrl`. Test: the report lists all 27 Hebrew and 33 Russian small letters; т д г и п and א ל ש צ come out new or are listed as needing an override
- [x] 0.2 Look-alikes inside a hand. Same file: every pair of letters of one hand that the grader cross-matches. Test: the Russian cursive report holds т with ш and и with ш; the output is written to `docs/research/writing-hands/measured.md`
- [x] 0.3 Other-hand rate. `test/grading/variant_harness_test.dart`: a column "wrong letter called other hand" per script, with the decision order of design D7. Test: the column is printed for `cyrl` and `hebr`; the run fails above 2%
- [x] 0.4 Joined words. `test/grading/word_harness.dart`: correct Russian words drawn joined from the cursive model's skeleton, and wrong words. Test: prints the reject rate of correct words and the accept rate of wrong words; this number decides task 6.5
- [ ] 0.5 A Russian writer and a Hebrew writer look at a sheet of each cursive model (all letters, ten words). Their notes go to `docs/research/writing-hands/measured.md`. No code

## 1. Fonts
- [x] 1.1 Add `assets/fonts/script/GveretLevin-Regular.ttf` and `OFL-GveretLevin.txt` (google/fonts `ofl/gveretlevin`), family `GveretLevin` in `pubspec.yaml` and `ScriptFontFamilies`; a line in `assets/fonts/script/SOURCES.txt`. Test: new `test/content/hand_fonts_test.dart`: the font has a glyph for every letter and final of `hebr.json`
- [x] 1.2 Add `MarckScript-Regular.ttf` whole and unchanged (its name is reserved) with `OFL-MarckScript.txt`, family `MarckScript`; exclude it from `tool/fonts/subset.sh`. Test: `hand_fonts_test`: a glyph for every letter of `cyrl-ru.json`; the file's SHA-256 equals the recorded source hash
- [x] 1.3 Both fonts on the attributions list. Test: `test/app/view_models_test.dart`: the list names both with "SIL OFL 1.1"

## 2. Hands in code
- [x] 2.1 `ScriptHand` (id, name, models, joins) and `ScriptInfo.hands` in `lib/app/script_info.dart`; `hebr`: block, cursive; `cyrl`: print, cursive; every other script one hand holding today's styles; `cyrl-hand` removed. Test: new `test/app/hands_test.dart`: orders, joins, and one hand for `arab`, `latn`, `deva`
- [x] 2.2 `Services.modelStyle(scriptId, {hand})` in `lib/app/services.dart`: the thumbed model inside the hand; a vote for a retired style is ignored. Test: `hands_test`: a thumbs-up never changes the hand; a stored vote for `cyrl-hand` gives the print model
- [x] 2.3 Guard: no file outside `script_info.dart` and `services.dart` reads `ScriptInfo.styles` to pick a font for a card. Test: a source scan in `hands_test`

## 3. Content
- [ ] 3.1 `hands` per letter in the pack schema (`lib/content/model.dart`, `lib/content/pack_parser.dart`): per hand a shape class, an optional reason, look-alikes with a source, an optional stroke count. Test: `test/content/catalog_test.dart`: parses; a class override without a reason fails; look-alikes without a source fail
- [ ] 3.2 `tool/content/normalize.lua` writes `hands` for `hebr.json` and `cyrl-ru.json` from a hand-kept table seeded with the output of 0.1 and 0.2. Test: `--check` passes; т д г и п and א ל ש צ are new; every Hebrew letter has a cursive stroke count from `docs/research/hebrew-devanagari-stroke-order/ductus.json` where it is settled
- [ ] 3.3 Stored classes agree with the grader. Test: `hand_classes_test` fails when a stored class without a reason differs from the computed one

## 4. Progress per hand
- [ ] 4.1 `LearningItem.hand`, `baseId`, `shapeClass`; `stateKey` appends `@<hand>` (`lib/learning/models.dart`). Test: `test/learning/session_planner_test.dart`: first-hand keys are byte-identical to today's
- [ ] 4.2 `learningItemsFor` in `lib/app/adapters.dart` adds one derived item per letter and second hand; words get no derived item. Test: `test/app/view_models_test.dart`: `cyrl` yields 33 print and 33 cursive letter items; `arab` is unchanged
- [x] 4.3 Stored profiles. Fixtures under `test/storage/fixtures/` (v2 with progress; v2 with `@` keys). Test: `test/storage/repository_contract_test.dart`: each round-trips to identical JSON; `storageSchemaVersion` is 2
- [x] 4.4 First-hand views ignore second-hand states: `needsPlacement` in `services.dart`, silent placement and `UnlockEvaluator` (`lib/learning/unlocks.dart`), script totals in `lib/app/real_view_models.dart`. Test: with twenty `@` states added to a fixture, placement, unlocked tiers and Progress totals are the same as without them
- [x] 4.5 Attempt meta carries `hand` and `matchedHand` (`lib/app/practice_controller.dart`). Test: `test/app/practice_wiring_test.dart`: a stored cursive attempt has both

## 5. The path
- [x] 5.1 Numbers in `lib/learning/pacing_config.dart`: open after 8 letters (child: all), learning at once 3 (1), new per session 8 (2), same probes 12 (4), share 0.30 (0.20), gap 3, stop below 0.70 over 10 with at least 5, word share 3 in 4, reading words 1 in 6 after 5 letters. Test: `test/learning/pacing_config_test.dart`: both profiles; a scan finds no age-band branch elsewhere
- [x] 5.2 Opening rule in `lib/learning/session_planner.dart`: the script threshold; per letter after first-hand acquisition and not in the same session, placed and tested-out letters exempt. Test: new `test/learning/hands_planner_test.dart`: "one sleep behind", "already writes print", "not yet acquired"
- [x] 5.3 Pace by class: same is one probe that places; near is probe-first with two recalls; new starts with the side-by-side card, then the ladder. Test: `hands_planner_test`: cards to acquire are 1, 2 and at most 5 (3 when cruising); a failed same probe continues as near
- [x] 5.4 Budget and gates: second-hand items outside the first hand's batch, session count, recall gate, stop-new rule and cruising window; own windows for the second hand; the 30% share. Test: `hands_planner_test`: the learner who fails every cursive card finishes print in the same number of print cards as without cursive and in at most 1/0.7 of the total; no 10-card window holds more than 3 cursive cards
- [x] 5.5 Mixing: due reviews of both hands by date; the same letter 3 cards apart; soft credit across hands for same letters; contrast pairs from the hand's look-alikes. Test: `hands_planner_test`: order of eight mixed reviews; a same letter is not reviewed twice in one session
- [x] 5.6 `Card.hand`; a word's hand chosen at issue (all letters acquired in it; 3 in 4 second hand); in a joined hand the first card a trace, the second a copy; facet `form@<hand>` on the word. Test: `hands_planner_test`: a word with one letter missing in cursive is never asked in cursive; over 40 word cards the split is 30 and 10
- [ ] 5.7 Learners who used the retired Cyrillic style: a letter whose stored attempts are mostly `cyrl-hand` starts cursive with one probe. Test: `hands_planner_test` with a fixture of such attempts: print state untouched; one legible probe places the cursive letter

## 6. Grading per hand
- [x] 6.1 `PracticeController` uses the card's hand for the model, trace guide, estimate and reference, letters and words (`lib/app/practice_controller.dart`, the calls now using `s.modelStyle(c.script)`). Test: `test/app/practice_wiring_test.dart`: a cursive card renders and grades with the cursive family
- [x] 6.2 `Assessment.matchedHand` and the decision order right, wrong letter, other hand, not legible (`lib/grading/assessment.dart`, `lib/grading/pipeline.dart`, `lib/grading/handwriting_grader.dart`), with the 0.05 margins in `lib/grading/config.dart`. Test: new `test/grading/other_hand_test.dart`: the three scenarios of "Right, other hand or not legible"; the result is the same with and without a personal profile
- [x] 6.3 Look-alikes and competitors from the hand asked (`_confusables`, `_competitors` in `practice_controller.dart`). Test: `other_hand_test`: cursive т has ш and not print г
- [x] 6.4 Words follow the hand: `apartScripts` becomes a property of the hand passed to `WordGrader` (`lib/grading/word_grader.dart`, `lib/grading/word_letters.dart`). Test: `test/grading/word_apart_test.dart`: שלום in cursive with uneven gaps passes; Russian print words as before
- [x] 6.5 Joined words: letter by letter first, then the whole-word path; lifts free; late marks free. Offered only if 0.4 met the bar (at most 15% correct words rejected, no more wrong words passed than print). Test: `test/grading/word_line_test.dart`: дом joined passes, дом lifted passes, дым for дом fails; with the switch off the planner issues no cursive Russian word
- [x] 6.6 Harness bars as tests: wrong letters passed not above the committed figure per script; other hand at most 2%, else the script's switch is off. Test: `test/grading/variant_harness_test.dart`

## 7. Other hand, and switching
- [x] 7.1 Outcome "other hand" in `practice_controller.dart`: nothing recorded for the hand asked; soft credit to the hand written when acquired there; the card returns after 3 cards, once. Test: new `test/app/other_hand_flow_test.dart`: item state of the hand asked identical before and after; session accuracy unchanged; the second time it does not return
- [x] 7.2 The note and the retry (`lib/app/view_models.dart`, feedback in `lib/notebook/pages/practice_page.dart`): one sentence, "could be better" tone, model shown. Test: `test/app/feedback_tone_test.dart`: tone and wording; never the error tone
- [ ] 7.3 Words with mixed hands: word counted, letters credited only where they matched, letters named. Test: `other_hand_flow_test`
- [x] 7.4 Switch before the check: re-issue in the chosen hand, ink kept, nothing recorded for the hand left, its card back after 3 cards; a letter not open there starts at copy with both shapes. Test: new `test/app/hand_switch_test.dart`: no stored attempt, due date unchanged, ten switches leave every state identical
- [ ] 7.5 Switch after the check applies from the next card. Test: `hand_switch_test`

## 8. Reading
- [x] 8.1 Planner issues `CardFacet.reading` cards: words whose letters qualify, 1 in 6 word cards after 5 letters; single letters only for look-alike sets. Test: `hands_planner_test`
- [x] 8.2 The card: prompt drawn in the hand read, slot graded in the hand written, no model; "I can't read it" (`practice_controller.dart`, `practice_page.dart`). Test: new `test/app/reading_card_test.dart`: a legible print дом reviews `reading@cyrl-cursive` as Good; "I can't read it" as Again; an illegible answer reviews nothing
- [x] 8.3 Soft credit for the letters written. Test: `reading_card_test`: a due print letter is refreshed, its ladder unchanged

## 9. Shown
- [x] 9.1 Hand tag on the slot's label line: name, two sample letters that are not the target, underlined when the hand changed; hidden with one open hand (`view_models.dart`, `practice_page.dart`). Test: `test/notebook_pages_test.dart` at 360×640, 640×360, 390×844: visible, no overflow, 44 px target; the sample never holds the target
- [x] 9.2 Hand picker from the tag: status per hand, "ask this card in", "write words in". Test: widget test taps each action and reads the controller
- [x] 9.3 Alphabets page: "Hands" with learn or pause, models and thumbs (`lib/notebook/pages/alphabets_page.dart`). Test: pausing cursive stops cursive cards and keeps its states
- [x] 9.4 Progress page: a line per open hand, written and read; script totals unchanged (`lib/notebook/pages/progress_page.dart`, `real_view_models.dart`). Test: `view_models_test` with a two-hand fixture
- [x] 9.5 Side-by-side card for a new shape (`stroke_demo.dart` where an order is settled, else the two models). Test: widget test: both shapes and "same letter, other hand" at 360×640
- [x] 9.6 Strings in the string table; screenshots under `docs/ux/`; e2e run with cursive open. Test: `test/app/e2e_test.dart` green

## 10. Verification
- [x] 10.1 Harness report before and after, kept in `docs/research/writing-hands/measured.md`
- [ ] 10.2 Device session, Hebrew and Russian: two days, second hand opens on day two, a switch and an other-hand answer behave as specified
- [x] 10.3 `openspec validate writing-hands --strict`

## Later releases (not in this change's first release)
- [ ] L1 Russian join data and letter demos from a copybook, with a Russian writer; cursive capitals; an italic print face for reading
- [ ] L2 Hebrew demos for the 15 unsettled cursive letters; a newspaper face for reading; block as read-only if the owner chooses it
- [ ] L3 Reading by choosing; several same probes on one strip card
- [ ] L4 Latin joined hands with Playwrite models (replaces stages 4 and 5 of `language-pairs-and-latin` D5)
- [ ] L5 Arabic ruqʿa; East Asian and Korean hands to read only
- [ ] L6 Fonts of a hand loaded only when the hand is open
- [ ] L7 The children's path
