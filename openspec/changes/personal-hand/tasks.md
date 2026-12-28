# Tasks

Each group ships on its own and leaves the app working.

## 0. Measure before building
- [ ] 0.1 Harness run: how often does the recognition override in `HandwritingGrader` turn a failed stage-0 verdict into a pass, per script, with and without personal prototypes
- [ ] 0.2 From stored attempts on test devices: within-writer spread of slant, size, aspect and baseline per script; replace the placeholders in design D5 and D7
- [ ] 0.3 Choose the clear-pass margins (D3) on the harness: share of correct variants kept as evidence, share of wrong ones let in
- [ ] 0.4 Correct `assets/models/LICENSE.txt` and the manifest `source` lines for the four scripts whose prototypes are random curves (separate small change; listed here so it is not lost)

## 1. The gate ignores the learner
- [ ] 1.1 Remove personal prototypes from any score that decides legibility; switch the override off for scripts without a measured bundled model
- [ ] 1.2 Invariant test: harness verdicts identical with no profile and with adversarial profiles
- [ ] 1.3 Remove `LocalHandAdapter`, `addPersonalPrototype` and the `localHandBank` preference; keep the Settings switch as "learn my hand"

## 2. Forms
- [ ] 2.1 Content schema: forms per letter (id, hand, reference, source, confusables); parser and validation (no source, no form)
- [ ] 2.2 Grader: all forms of the target as alternates; confusables of the matched form; forms of other letters as competitors; the matched form reported in the assessment
- [ ] 2.3 Cyrillic: print and school-cursive forms for the letters that differ (т д г и п ш …), reference strokes authored from two agreeing sources each
- [ ] 2.4 Harness columns per form; ship a script's forms only when false accepts have not risen
- [ ] 2.5 Latin, Hebrew and Devanagari form lists (research and sources only)

## 3. Evidence and forms in use
- [ ] 3.1 Evidence rule (clear pass, not traced, not disputed; copy at half weight)
- [ ] 3.2 Counts per letter and form with decay; hand counts per script; "in use" at 0.8 with 5 or more
- [ ] 3.3 The one-time note "You write … like this. Keep it?" and the stated choice
- [ ] 3.4 Tests: five of five decides, four of five does not; a traced or failed attempt changes nothing

## 4. Personal model
- [ ] 4.1 Centres and spreads per script with counts and minimums; nothing returned below the minimum
- [ ] 4.2 Mean shape per form (stroke mapping, alignment, 32 points, median) with per-point spread
- [ ] 4.3 Confusable lead of the mean shape; freeze and the "growing alike" note
- [ ] 4.4 Rebuild from stored attempts; rebuild on a new grader version

## 5. Consistency
- [ ] 5.1 Bands per style and feature in `StyleProfile`
- [ ] 5.2 `QualityScorer`: personal centre clamped to the band, the style's sigma; no score for a feature without a centre
- [ ] 5.3 In-word consistency (height, slant, baseline, gaps) with no history
- [ ] 5.4 Steadiness trend and its wording; coaching notes relative to the learner's usual
- [ ] 5.5 Tests: a steady hand at 15° in a cursive style scores high; a steady hand below the line is coached toward the line

## 6. Guide
- [ ] 6.1 The grey model, demo and hint use the form in use
- [ ] 6.2 Slant, size and aspect applied within the band; centreline guides at one pen width
- [ ] 6.3 Blend toward the mean shape behind a switch; the blended guide must pass the gate or the reference is shown
- [ ] 6.4 "My hand" on the Alphabets page

## 7. Storage
- [ ] 7.1 Stores `personalHand`, `personalForms`, `personalShapes`; schema version; old bank dropped
- [ ] 7.2 Pin evidence attempts against pruning
- [ ] 7.3 Reset one script's personal hand; "Erase all my data" covers the new stores

## 8. Sample export
- [ ] 8.1 Writer for `escriba-samples` v2 from stored attempts, rejected and disputed ones included
- [ ] 8.2 "Was right" / "was wrong" mark on a checked attempt
- [ ] 8.3 Export page: the consent text, the timing switch, optional hand, preview with removal, unticked CC0 box
- [ ] 8.4 Tests: none of the excluded fields in the file; free-writing and typed-text cards excluded; no network request during export
- [ ] 8.5 Project side: where to send files, format check, deletion on request; legal check of the consent text before any file from others is accepted
- [ ] 8.6 Remove "export anonymous strokes (CC0)"

## 9. Verification
- [ ] 9.1 Harness before and after: "other hands rejected" for Cyrillic falls; false accepts do not rise
- [ ] 9.2 Device session: a learner writing school cursive is accepted from the first attempt and sees their own forms in the guide after two sessions
- [ ] 9.3 `openspec validate --all`
