# Proposal: Practice modes and a director

## Why

The learner wants to choose what to practise in one tap, and today cannot:

- To practise one language for a while they go to the Languages page, deselect the others, come back, and later select them again. Deselecting a language is meant to pause it, not to steer a round.
- Three half-overlapping controls already try to steer a round: "more" circles on the "so far" page (weights, `PracticePreferences`), "+ letter" and "+ word" in Quick Settings (one card each, `PracticeMix`), and the script pin in Quick Settings (which starts the run over). None of them is a mode, and none is on the page the learner writes on.
- The top edge of the Practice page has room for sticky notes, and two of the three there ("start", "so far") are about the run, not about what to practise.

The order of cards inside a round is also flat. The planner picks by priority (due, learning, new, words, early reviews), so a round can open with three hard cards in a row, give a struggling learner five misses running, and give an expert thirty cards they cannot miss. Look-alike pairs and speed strips are issued the moment they are possible, not when the learner is ready for something hard.

Extra practice is not safe for the schedule either. An early review of an item reviewed the same day multiplies its FSRS stability by up to 2 (read in `fsrs` 2.0.1, `_shortTermStability`; see `docs/research/practice-modes/research.md` §6). Any mode that offers more practice would make that worse.

## What changes

- **One focus replaces three controls.** A focus is a mode (`mix`, `letters`, `words`, `review`) and a set of languages (all the selected ones, or some of them). It replaces the "more" circles, "+ letter", "+ word" and the pin. The Languages page keeps its meaning: which languages the learner is learning at all.
- **Modes on the top stickers.** The top edge of Practice carries `quick`, `mix`, `letters`, `words`, `review`. The run's pages move to the bottom edge in page order: `start`, `so far`, `now`. Every sticker has a tap area of at least 44 px.
- **Languages in Quick Settings.** The sheet's first rows are "practise:" (the same four modes) and "languages:" (`all`, then each selected language, several can be circled).
- **Switching loses nothing.** A switch keeps the session, its caps, the run and its tally. An open card with ink on it stays; an untouched one goes back without a grade.
- **Extra practice cannot move a schedule up.** A card asked before it is due leaves its FSRS card as it is when written legibly, and needs two misses in the session to count as a lapse. Due reviews left outside a mode come in at 1 card in 5 once they are a day late.
- **A director orders the round.** It estimates the learner's strain from misses, "I don't know", slow or hinted answers, hesitation and retries, and shapes each round as waves: build up (success chance 0.90 falling to 0.78), one or two hard cards (0.60 to 0.75, or a stretch card for a learner with nothing that hard), then relief (0.95 or the model shown) for as long as the strain lasts. Rounds open and close on likely successes.
- **Calm feedback only.** A hard card passed gets a small pencilled star and "that was a hard one". No points, streaks, countdowns, badges or reminders.

## What this replaces in other changes

| Change, capability | Requirement | What happens to it |
|---|---|---|
| `design-learning-runtime`, `notepad-shell` | "Practice bookmarks", "Bookmarks in portrait" | Replaced by "Stickers on the Practice page": modes on top, the run's pages on the bottom |
| `design-learning-runtime`, `practice-session` | "More of a script or kind" | Removed. "Run overview" keeps its tallies and shows the focus instead of "more" circles |
| `design-learning-runtime`, `mastery-pacing` | "Practice preferences", "Preferred scripts", "Preferred kinds of card" | Removed. Replaced by "Modes" and "Languages of a focus" |
| `design-learning-runtime`, `practice-session` | "Early reviews": they feed spaced repetition | Replaced by "Early cards leave the schedule alone". They still feed the recall-accuracy gate |
| `design-learning-runtime`, `practice-session` | "Never-empty practice queue": the priority order | Kept as what is admitted. "Order inside a round" lets the director choose among the admitted cards |
| `design-learning-runtime`, `practice-session` | "Session shape": the closing run of a struggling session | Kept. The director's relief and closing cards come before it and make it rarer |
| `fluid-learning-tts-and-ml`, `quick-settings-and-exploration` | "Quick Settings instant controls and script pinning": Pin script | The pin is replaced by "languages:". The other controls stay |
| `fluid-learning-tts-and-ml` | "+ letter", "+ word" in Quick Settings (`PracticeMix.character`, `.word`) | Removed. "across languages" stays |

## Out of scope

- Placement, ability estimates, new-item limits and mastery rules: `openspec/changes/find-your-level`. This change asks that change for one number per card (D6) and gives it one signal (D9).
- The children's path. A child profile sees no mode stickers and no director; its rounds are planned as today.
- The handwriting grader and stroke guidance. Nothing here reads or changes a verdict.
- Timed modes, dictation-only and look-alike-only modes, and "best of this round": later (design, "Later").

## Capabilities

### New capabilities
- `practice-modes`: the focus, the four modes, the languages of a focus, switching, early cards and the schedule, the stickers and the Quick Settings rows.
- `practice-director`: success chance per card, strain, the waves of a round, hard and stretch cards, relief, the bars a simulated learner must meet, and feedback that fits the notebook.

### Changed behaviour of existing capabilities (not yet archived, so stated as new requirements)
- `notepad-shell`, `practice-session`, `mastery-pacing`, `quick-settings-and-exploration`: as in the table above.

## Impact

- **Code:** `lib/learning/practice_preferences.dart` (becomes the focus), `session_planner.dart`, `item_state.dart`, `pacing_config.dart`, a new `lib/learning/director.dart`; `lib/app/practice_controller.dart`, `services.dart`, `view_models.dart`, `mock_view_models.dart`, `practice_variety.dart`, `section.dart`; `lib/notebook/notebook.dart`, `lib/notebook_ui/marker_tab.dart`, `pages/quick_settings_sheet.dart`, `pages/run_pages.dart`, `pages/practice_page.dart`.
- **Storage:** one new prefs key, `practiceFocus`. The key `practicePreferences` is no longer read and is left where it is. No item state, attempt or profile record changes shape.
- **Privacy:** unchanged. Nothing leaves the device.
- **Research:** `docs/research/practice-modes/research.md`, with the simulation `director_sim.lua`.
