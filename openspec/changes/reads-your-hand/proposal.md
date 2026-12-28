# Proposal: The app reads your hand

## Why

The learner asked for an app that adapts by itself: no import or export, no questionnaire, pace and variety that follow each person while they write, stubborn letters brought in slowly, and the languages they already understand as a very low step into a new one.

Before this change the first visit measured six letters, each new script opened with a question ("I don't know this one"), letters followed fixed rules that were the same for everybody, and Settings offered two exports.

## What changes

- **Nothing to answer.** No speed measuring, no placement page, no "I don't know this one". The first card is a letter to write.
- **Waiting is an answer.** A letter asked from memory shows its model after a pause fitted to the learner's own rhythm. Who knows it has begun by then; who does not is taught, and nothing counts against them.
- **A small personal model.** It learns after every letter, on the device, what tells for this learner that a letter comes from memory: ease and promptness against their own habit, the letter's family, its likeness to letters they know, earlier answers.
- **Stubborn letters come back little by little** and hold up no new letter.
- **Words already understood come early.** Likeness between a word and the learner's own languages is found automatically; the next letters are chosen to open such words. Twenty-six words most languages share join the content.
- **The pace is found out by writing** and only told in Settings.
- **No export.** Both files, their code and their settings are gone. "Erase all my data" stays.
- **A new icon:** a stylus whose ink curls into the speech scroll of the Aztec codices, the sign of the *tlatoani*, the one who speaks.

## What this replaces in other changes

| Change, capability | Requirement | What happens to it |
|---|---|---|
| `design-learning-runtime`, `practice-session` | "Baseline calibration" | Removed; "The pace is found out by writing" |
| `design-learning-runtime`, `mastery-pacing` | "Placement self-report" | Removed |
| `design-learning-runtime`, `learner-profile` | "Export and reset" | The export is removed; the reset stays |
| `find-your-level`, `level-and-pace` | "A new script asks first" | Replaced for adults by "A new script opens with a letter shown" |
| `find-your-level`, `level-and-pace` | "Cards that confirm are questions, not lessons" | They offer no "I don't know this one"; the model fades in instead |
| `fluid-learning-tts-and-ml`, `neural-handwriting-engine` | "Local hand adaptation and opt-in anonymous stroke export" | The adaptation stays, the export is removed |
| `personal-hand`, `handwriting-sample-export` | all | Not to be built |

## Impact

- Code: `lib/learning/hand_reader.dart`, `session_planner.dart`, `lib/app/familiar_words.dart`, `adapters.dart`, `practice_controller.dart`, `services.dart`, the practice and settings pages.
- Content: `domains.json`, topic `world`. Written without a native reader's check.
- Stored data: one new preference, `handReader`. A pace measured by an earlier version is where the learner's pace starts from.
- Children keep their fixed path; only their pace adapts.
