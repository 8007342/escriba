# Proposal: Language pairs, and Latin as a script to learn

## Why

Today the learner picks **scripts**, not languages, and the app assumes everyone reads the Latin alphabet:

- "I know" offers only English, French and Spanish. "I'm learning" offers eight scripts. Latin is a reference pack and can never be practised.
- A Japanese speaker cannot learn English. Nobody can use the app to improve their own handwriting (English to English).
- Calibration asks for the Latin letters `a n d m e s`, the word card asks for the sound "in Latin letters", and every hint in the app is English.
- The pace is already generous to quick learners, but one item that keeps failing can still close the gates for everything else.

The owner wants one table of languages with two ticks per row, Latin-script languages that can be learned, and a default path for adults where quick, correct writing earns faster progress. A children's path comes later and must not be blocked.

## What changes

- **One table of languages** (`language-pairs`). Three columns: "I understand" (tick), the language, "I'm learning" (tick). One row per language, eleven rows. Both ticks on one row are allowed.
- **Language over script.** A language has one writing track (what the planner calls a script today). The eight existing tracks keep their ids. Three new ones appear: `latn-en`, `latn-fr`, `latn-es`. Stored profiles keep their field names and values, so nothing is rekeyed.
- **Understood languages drive every word shown to the learner**: meanings, names, sound hints, examples and page text, with a stated fallback when a translation is missing.
- **Latin is learnable** (`latin-writing`). Letters the learner already writes are placed, not taught. The track then goes to accents, words, a model hand and joined (cursive) writing. Same-to-same works for every language.
- **Accelerated path as the default** (`accelerated-path`). Written rules for what speed and accuracy earn, how the learner skips, and how a failing item is set aside. The invariant "one item never blocks progress" is specified here with a test; the fix for today's bug is another session's work.
- **Child path stays possible.** Every pace number lives in one config keyed by profile type. No rule in this change reads "adult" anywhere else.

## Out of scope

- The children's path itself (order, mnemonics, pictures).
- New languages beyond the eleven. New scripts.
- Typing, keyboards and IME.
- Fixing the present "one failing word blocks everything" bug. This change only states what must hold.

## Capabilities

### New capabilities
- `language-pairs`: the language model, the three-column table, understood-language display and fallback, stored profile compatibility.
- `latin-writing`: Latin tracks for English, French and Spanish; known letters placed; accents, words, model hands and cursive; content and licences.
- `accelerated-path`: the adult default pace, learner skips, setting a failing item aside, and the never-blocked invariant.

### Changed behaviour of existing capabilities (not yet archived, so stated as new requirements)
- `script-catalog` "Default selection" and `learner-profile` "Profile type": superseded in part by `language-pairs`.
- `mastery-pacing` "New-item limits", "New-item gates", "Adaptive batch size", "Drop back": superseded in part by `accelerated-path`.

## Impact

- **Code:** `lib/content/` (languages and tracks), `lib/storage/records.dart` (no rename; a compatibility test), `lib/app/` (view models, services, adapters, practice controller, script info), `lib/notebook/pages/languages_page.dart`, `lib/learning/` (pacing config, planner).
- **Content:** a new `languages.json`; the Latin pack gains target data; `tool/content/normalize.lua` builds both. Translation work is large and is counted in `design.md` D9.
- **Assets:** three to six cursive school-hand fonts (Playwrite, SIL OFL 1.1), loaded only for a Latin track that is ticked.
- **Storage:** no schema bump is needed for the profile. Item states, attempts and proficiency records are untouched.
- **Privacy:** unchanged. Everything stays on the device. The browser's language list is read locally and never sent.
