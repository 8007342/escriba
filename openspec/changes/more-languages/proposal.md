# Proposal: More languages, one file each

## Why

The learner wants many more languages (Portuguese, Italian, Romanian, Greek, and small ones such as Macedonian, Croatian, Telugu and Nahuatl) and asked what one costs. Until now a language was spread over nine files of code and data.

## What changes

- **A language is one file.** `docs/research/languages/<tag>.json` holds its letters, words, names and sources. `tool/content/language.lua` checks it and builds the pack the app loads. No Dart code changes when the app already knows the writing system.
- **Eight languages to prove it:** pt, it, ro, hr, nah (Latin letters), mk (Cyrillic), el and te (new writing systems).
- **Beta.** They stand apart on the Languages page under a red warning, are off until ticked, and "learn all" leaves them out.
- **Letters are learned once.** The Portuguese *a* and the French *a*, the Macedonian *ж* and the Russian one, share their progress. Letters the learner already writes come first.
- **Silence instead of a wrong voice.** A language no system voice speaks is never read by another language's voice and never asked by ear.

## Impact

- Code: `lib/content` (language packs, `stateId`), `adapters.dart`, `script_info.dart`, `services.dart`, the planner (`silentScripts`), the Languages page.
- Assets: `assets/content/lang/`, the font Mandali (Telugu), Greek in Noto Sans, ș ț in the notebook hands.
- Stored progress is untouched.
