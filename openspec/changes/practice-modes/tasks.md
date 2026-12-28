# Tasks

The first release is groups 1 to 5, in this order. Each task is small, lands on its own `work/<slug>` branch, leaves the app working and names the test that proves it. Heavy runs (`flutter test`, builds) go through the host queue, one file at a time (`flutter test --no-pub -j 2 <file>`). Nothing in `lib/grading/`, `lib/ink/` or the stroke demos is touched by any task.

Two files are shared with `openspec/changes/find-your-level`: `lib/learning/session_planner.dart` and `lib/learning/pacing_config.dart`. Before each of tasks 1.2, 2.2, 2.3 and 4.3, pull that change's latest commits and build on them.

## 1. Early cards and the schedule (design D5)

- [x] 1.1 `ItemState.record(..., schedule: true)`: with `schedule: false` the main FSRS card and an existing facet card are not reviewed; a missing facet card is created by a legible attempt. Test: `test/learning/early_cards_test.dart`, "a legible early recall leaves the card equal field by field", ten times in one day and across five days
- [x] 1.2 `SessionPlanner.recordOutcome`: work out `early` from the state before the attempt (acquired and not due; per facet card by its own due date); legible gives `schedule: false`; the first miss of an item in the session gives `schedule: false` and a recheck (`_rechecks`, `_nextRecheck`, after at least 3 other cards); an illegible recheck is rated as today. Test: same file, "one slip", "two misses", "session ends before the recheck"
- [x] 1.3 Due reviews are untouched. Test: same file, a due recall gives the card that `test/learning/scheduling_test.dart` expects, in a planner with any focus
- [x] 1.4 The stored attempt gets `meta['early']`. Test: `test/app/practice_wiring_test.dart`, an early card's stored attempt has it and a due one has not

## 2. The focus in the planner and in storage (D1 to D4, D13)

- [x] 2.1 `lib/learning/practice_focus.dart`: `PracticeMode`, `PracticeFocus` (`admits`, `withMode`, `withScript`, `allScripts`, `toJson`, `fromJson`); `practice_preferences.dart`, `CardKind` and `PracticePreferences` go. Test: `test/learning/practice_focus_test.dart` (replaces `practice_preferences_test.dart`), the storage cases of design D15.1
- [x] 2.2 `SessionPlanner`: `focus` replaces `preferences` and `pinnedScript`; `_activeScripts` and `_rotation` read it; shared-form owners, `_carriedLearning` and placement probes are set up for all targets; `_candidates`, `_wordCandidates`, `_extraCandidates` filter by `focus.admits`; the preference branches of `_batchCap`, `_wantWord`, `_wantExtraReviews` and `_best` go; `PacingConfig.preferredScriptTurns`, `.preferredWordShare`, `.preferredReviewShare` go. Test: same file, "letters", "words", "languages", and every test of `session_planner_test.dart` still passes in `mix`
- [x] 2.3 Catch-up (D2 rule 2): due reviews of the other kind, due for 24 hours or more, at most 1 card in 5. Test: same file, "ten letter reviews due for two days", "due two hours ago"
- [x] 2.4 `review`: reviews only, due first, then early cards; placement waits. Test: same file, "review with three due", "nothing new in review"
- [x] 2.5 `SessionPlanner.release()` and `startRound(int cards)`. Test: same file, "release leaves the item as it was"; "a focus never raises the count of new items" over 200 cards with a switch every 5
- [x] 2.6 `AppServices`: `PrefKeys.practiceFocus`, `practiceFocus`, `savePracticeFocus`, read at load; `practicePreferences` is no longer read and its key is left alone. Test: `test/app/stored_profiles_test.dart`, a profile with a `practicePreferences` record loads with every item state unchanged, in `mix`
- [x] 2.7 `PracticeController`: `setMode`, `toggleLanguage`, `allLanguages` change the planner's focus without a new planner and apply D4 to the open card; `roundCards` is 10 in a review round; after a review round the mode before it returns; `pin`, `pinScript`, `moreOfScript`, `moreOfKind` go; `_runScripts` reads the focus. The old controls call the new methods until group 3 lands. Test: `test/app/practice_modes_test.dart`, "untouched card", "card with ink", "review round", "the planner is the same object after a switch"

## 3. Stickers, Quick Settings, run pages (D11)

- [x] 3.1 `MarkerTab`: `semanticLabel`, `enabled`. Test: `test/notebook_ui_test.dart`, a disabled tab is grey and reports disabled (built as `faint`; the labels and states are on the tap layer, and a note with nothing to give yet opens Quick Settings, which say why)
- [x] 3.2 `PracticeLeaf.start` and `.overview` move to the bottom edge; `NotebookState._edgeTabs` lays out five top notes and three bottom notes by the rule of D11. Test: `test/app/practice_modes_test.dart`, at 390×844, 844×390, 800×1280 and 1280×800 the eight notes are on screen and apart; `test/app/practice_nav_test.dart` updated
- [x] 3.3 `NotebookState._edgeTabHits`: the 44 px tap layer, above the pages and under the sheet. Test: same file, every tap area is at least 44×44, none overlaps another, and none covers a tappable widget of the page; with the sheet open the part of "quick" on the desk closes it
- [x] 3.4 `_onMode`: sets the mode, closes the sheet, turns to "now"; the note in force sticks out; a mode not offered is grey. Test: same file, "mode from a run page", "beginner"
- [x] 3.5 Semantics: identifiers, labels, selected, disabled, one announcement per switch. Test: same file, the table of D11
- [x] 3.6 `QuickSettingsSheet`: rows "practise:" and "languages:"; "+ letter", "+ word" and the pin row go; `PracticeMix` keeps `translate`; `pickMix` keeps its `translate` branch. Test: `test/app/practice_mix_test.dart` reduced to "across languages"; `practice_modes_test.dart`, "two languages", "one language shows the link to Languages", each choice at least 44 px tall
- [x] 3.7 Run pages: the focus line on "start" and "so far"; "more" goes from `_TallyRow`. Test: `test/notebook_pages_test.dart` and `test/app/view_models_test.dart` updated
- [x] 3.8 A child profile: no mode notes, no "practise:" row. Test: `practice_modes_test.dart`, "child profile"
- [x] 3.9 `test/app/first_cards_test.dart`, `group2_fluid_flow_test.dart`, `practice_wiring_test.dart`, `test/perf/idle_frames_test.dart` updated for the moved notes and removed controls; idle frames stay at zero
- [ ] 3.10 New captures in `docs/ux/` of Practice and the sheet at the four sizes

## 4. The director (D6 to D9)

- [x] 4.1 `lib/learning/director.dart`: `DirectorConfig`, `DirectorPhase`, `Band`, `Director` (strain, phases, `want`, `observe`, `gentle`, `wantsMore`). Pure Dart. Test: `test/learning/director_test.dart`, every case of D15.3
- [x] 4.2 `SessionPlanner.successChance(Card)` by the table of D6 (or find-your-level's estimate when it exists). Test: `director_test.dart`, "a due review", "a new letter with its model"
- [x] 4.3 `SessionPlanner.next` with a director (adult, `DirectorConfig.on`): the band filter in `_nextRegular`, `_nextRelief` (D8 rule 1), `_nextStretch` (D9), look-alike pairs and strips out of the chain, the floor of 0.60, due reviews kept in the round; `recordOutcome`, `noteRetry`, `noteHint` send signals. Off by default. Test: `test/learning/session_planner_test.dart` passes with the director off; `director_test.dart`, "two due reviews", "only hard recalls left", "twenty due, twenty left", "a beginner with nothing acquired"
- [x] 4.4 The controller sends retries and hints, calls `startRound`, stores `meta['phase']`. Test: `test/app/practice_wiring_test.dart`
- [x] 4.5 Move the `Learner` model of `test/learning/level_and_pace_sim_test.dart` to `test/learning/helpers.dart`; `test/learning/director_sim_test.dart` with the bars of D15.4, printing the table. Test: the bars hold (built with its own learner model in that file, and with the bars of D16)
- [x] 4.6 Turn the director on for adults once 4.5 holds. If a bar fails, change the rule or the number in `design.md` and `director_sim.lua` first, then the test

## 5. Feedback (D10)

- [x] 5.1 `AttemptFeedbackView.hardOne`; the pencilled star and "that was a hard one"; "hard ones: N of M" on "so far". Test: `test/app/feedback_presentation_test.dart`, "passing a hard card", "relief draws nothing extra"; idle frames stay at zero (built as an ordinary note, D16 rule 8)
- [x] 5.2 Round end: the letters acquired, highlighted; the two "waiting" lines. Test: `test/app/practice_modes_test.dart`, "words mode, Arabic only"
- [ ] 5.3 A check that no Practice page shows a streak, points, a timer or a countdown, and that nothing schedules a notification. Test: same file, "a day missed"

## 6. Later

- [ ] 6.1 `tricky` (look-alike pairs and the weakest items, 10 cards), from Quick Settings only
- [ ] 6.2 `by ear` (dictation only), from Quick Settings only
- [ ] 6.3 A calm copy page that never touches a schedule
- [ ] 6.4 Calibration: from stored attempts, the legible share per band of estimated chance (five bands), per level of assistance; replace the three constants of D6 with the learner's own rates. Written to `docs/research/practice-modes/measured.md`
- [ ] 6.5 "Best of this round" at round end
- [ ] 6.6 A personal-best pace line on the Progress page
