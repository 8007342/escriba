# Proposal: Writing hands

## Why

A script can have more than one hand. Hebrew is printed in block letters and written in cursive. Russian is printed in one alphabet and written in another: т д г и п look different by hand. A learner needs block to read a newspaper or subtitles, and needs cursive to write and to read what people write.

Today Escriba cannot teach two hands:

- A style is a font picked with thumbs. The planner does not know which hand a card asks for.
- Progress is stored per letter (`ItemState`, keyed by item). A letter acquired in print counts as acquired in cursive.
- Grading draws one font as the reference. A correct cursive т fails while print is the model, and the other way round.
- Hebrew has no cursive model at all. The Cyrillic "handwritten" style is Caveat, which mixes print and cursive shapes.
- Words in Hebrew, Cyrillic and Latin are judged letter by letter, which only works when letters stand apart. Russian cursive joins.

Two other changes speak about this and do not agree on the words: `personal-hand` has "forms" with a `hand` field, `language-pairs-and-latin` has a "model hand" stage and a "joined writing" stage, and `calligraphy-styles` lets the thumbs choose "the model hand".

## What changes

- **A hand is something you learn. A model is a font that draws it.** Each script lists its hands in order. The thumbs choose a model inside a hand. They no longer choose the hand, and they never touch progress.
- **Progress per hand.** The letter (its sound, name and place in the order) is learned once. Writing it and reading it are tracked for each hand. Existing progress stays where it is and belongs to the script's first hand. Stored data keeps its version: the second hand adds new keys and changes none.
- **Two skills.** Writing a hand, and reading a hand. Reading is practised with cards the app already has: a word shown in one hand, written by the learner in the hand they know.
- **A path, letter by letter.** The second hand opens early. Each letter enters it after that letter is acquired in the first hand, at a pace set by how different its shape is: one probe for a shape that is the same, two recalls for a near one, the full ladder for a new one. The second hand has its own budget and can never close a gate of the first.
- **Switching.** The learner can switch hand on any card. Nothing is failed, moved or averaged by a switch. A correct letter written in the other hand is named kindly and counts neither as a pass nor as a failure.
- **Grading per hand.** The reference, the look-alikes and the word method follow the hand asked.
- **Shown plainly.** Every card says which hand it asks for. Progress is shown per hand.
- **First release.** Hebrew cursive (Gveret Levin) and Russian cursive (Marck Script, the closest open font; it is not the school copybook).

## What this replaces in other changes

| Change | Requirement or section | What happens to it |
|---|---|---|
| `design-learning-runtime`, `calligraphy-styles` | "Style thumbs-up": the most-liked style becomes the model hand of the script | Replaced by "Hands and models": thumbs choose a model inside a hand |
| `design-learning-runtime`, `mastery-pacing` | "Mastery states": one state per item | Extended by "Progress per hand" |
| `design-learning-runtime`, `practice-session` | "Words of separate letters are judged letter by letter": by script | Replaced by "Words follow the hand": by hand |
| `personal-hand`, `handwriting-assessment` | "Several accepted forms per letter" | Kept as the legibility verdict. "Credit follows the hand asked" adds what the planner does with it. The scenario "Another hand passes at the first attempt" now ends in "other hand", not in a pass for the hand asked |
| `personal-hand`, `personal-hand` | "Forms in use", "Personal guide from published forms" | Limited to forms inside the hand asked. Evidence in another hand goes to that hand |
| `personal-hand`, design D2 and D4 | `"forms": [...]` on a letter; hand counts per script | The key `forms` is taken in today's packs (lower, upper, positional). Forms are listed under `hands`. Hand counts per script are dropped |
| `language-pairs-and-latin`, `latin-writing` | "Model hands for Latin", "Joined writing", and stages 4 and 5 of design D5 | Latin gets two hands, print and joined. Country school fonts are models of the joined hand. It opens by the rule of this change, not after 20 words. Built in a later release |

## Out of scope

- The children's path. Its numbers have a place in the pacing configuration and are not tuned here.
- Latin, Arabic, Devanagari and East Asian second hands (listed under later releases in `design.md`).
- Cursive capitals, and stroke order in a second hand. Order is shown where a source exists and is never judged.
- A learned recogniser. The grader stays the one the app has.

## Capabilities

### New capabilities
- `writing-hands`: hands and models, progress per hand, the reading skill, the path, switching, what is shown.
- `hand-grading`: references and look-alikes per hand, a correct letter in the other hand, words in joined and unjoined hands, the measures that must hold before a hand ships.

### Changed behaviour of existing capabilities (not yet archived, so stated as new requirements)
- `calligraphy-styles`, `mastery-pacing`, `practice-session`, `handwriting-assessment`, `personal-hand`, `latin-writing`: as in the table above.

## Impact

- **Code:** `lib/app/script_info.dart` (hands), `lib/app/services.dart`, `lib/app/adapters.dart`, `lib/app/practice_controller.dart`, `lib/app/view_models.dart`, `lib/learning/` (models, planner, pacing configuration), `lib/grading/` (assessment, pipeline, word grader), `lib/content/` (model, parser), the practice, alphabets and progress pages.
- **Content:** `hands` per letter in `hebr.json` and `cyrl-ru.json`, built by `tool/content/normalize.lua`.
- **Assets:** two fonts, 143 KB together, each with its licence text.
- **Storage:** no schema bump. New item-state keys of the form `<letter>@<hand>`; no existing record is rewritten.
- **Privacy:** unchanged.
- **Research:** `docs/research/writing-hands/evidence.md`.
