# Proposal: A personal hand

## Why

Escriba grades every learner against one font per style. The variant harness shows what that costs: correct letters written in another hand are rejected 78% of the time for Cyrillic, 31% for Devanagari and 23% for Latin (`docs/research/error-highlighting.md` §3.5). Quality is scored as distance from the font, so a steady, legible hand that is not the font's is marked down.

The existing "local hand adaptation" does not fix this. Its prototypes are lost on reload and unused on the web worker path, and in the Dart fallback they can raise the score that turns a failed verdict into a pass, so an accepted shape can make the next similar one pass. The exported sample file holds only accepted attempts, without time, size, position or verdict, so it cannot show where the grader is wrong.

No open model or dataset can do this work for us (`docs/research/personal-style/open-models.md`): there is no openly licensed rater of handwriting quality at all, and no ready recogniser for these scripts.

## What Changes

- **Several accepted forms per letter.** A letter may have more than one published form (print т and school-cursive т), each with a source and its own confusables. Any of them passes the legibility gate, for every learner, from the first attempt.
- **Legibility ignores the learner.** The verdict depends on the attempt and the content only. Nothing learned about a learner can change it. The path where personal prototypes raise a recognition score that decides legibility is removed.
- **Learning which forms a learner uses**, from attempts that passed clearly and were not traced, and the hand they belong to.
- **A personal model per script**: their usual slant, size, aspect and baseline, and a mean shape per form, rebuilt from stored attempts.
- **A personal guide**: the form they use for each letter, at their slant and size, with a bounded pull toward their own mean shape. A guide that would not pass the gate is never shown.
- **Consistency instead of likeness.** Quality scores how steady the learner is around their own centre, inside the style's acceptable band and with the style's fixed tolerance.
- **A new sample export**: opt-in, to a file, with rejected and disputed attempts, verdicts, frame and optional timing, behind a plain consent page and a preview. The app sends nothing.

This replaces the requirement "Local hand adaptation and opt-in anonymous stroke export" of `fluid-learning-tts-and-ml` (capability `neural-handwriting-engine`).

## Out of scope

- A learned quality rater or a new recogniser (no data; see `open-models.md` §2 for the small classifier that could follow).
- Morphing between different forms of a letter, or between unrelated fonts.
- Uploading samples, accounts, or any server.
- Authoring the forms for every script. The first set is Cyrillic print and school cursive; other scripts follow the same format.

## Impact

- New: `lib/personal/` (forms in use, personal model, mean shapes), a "my hand" view, the export page.
- Changed: content packs (forms per letter), `Stage0Verifier` callers (forms as alternates, confusables per form), `QualityScorer` (centres), `HandwritingGrader` (no personal input to legibility), `LocalHandAdapter` and the `localHandBank` preference (removed), Settings.
- Storage: three small IndexedDB stores; schema version raised; the old bank is dropped, not migrated.
- Research: `docs/research/personal-style/personal-style.md` (design reasoning), `open-models.md` (licences and what was checked).
- Every number in the design (margins, sample counts, bands) is a starting value. Group 0 measures them before anything ships.
