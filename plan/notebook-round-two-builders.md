# Round two: brief for every builder

Read first: `plan/notebook-round-two.md` (the owner's requests, by number, and
answers) and the sections Quality, Commands, Commit and Report of
`plan/notebook-flow-builders.md`, which apply here too. Your worktree is
`/home/forge/.cache/tillandsias-project/worktrees/r2-<name>`, your branch
`work/r2-<name>`. Never push, merge, rebase or write in the shared checkout.

Write your design down first, short, as an OpenSpec change
`openspec/changes/r2-<name>/` (proposal, design, specs, tasks), and commit it
before the code, so that it survives a crash. Tick tasks as you go.

The owner approved this work and waits for it on an iPad with a Pencil. Decide
the details yourself by what serves the learner; list what you chose.

| name | requests | owns |
|---|---|---|
| tabs | 1, 2, 3, 4 | `lib/notebook/notebook.dart`, page_flip, page_riffle, `marker_tab.dart`, quick settings and `pages/quick/`, pen page, settings page, `lib/scribbles/sticker.dart` |
| card | 9, 12, 17 | `lib/notebook/pages/practice_page.dart`, `pages/card/`, ink capture and `lib/ink/` |
| word-strokes | 13 | `lib/app/demo_loader.dart`, `demo_fit.dart`, `pages/stroke_demo.dart`, `assets/refs/`, the scribble page's stroke demo |
| scribbles | 5 (drawing), 7, 8, 10, 11 | `lib/scribbles/` but the sticker, `pages/scribble_page.dart` |
| speech | 5 (word times), 6 | `lib/audio/`, `web/workers/tts_worker.js`, `ios/Runner/SpeechChannel.swift` |
| feedback (later, after the research) | 14, 15, 16 | `hintFor`, `feedbackToneFor`, `error_highlight.dart`, `lib/grading/feedback.dart` |

`lib/app/practice_controller.dart` is shared: keep changes there to a few lines
and put new code in files of your own.

Seams:
- `SpeechService.spokenRange` (`lib/audio/spoken.dart`): speech fills it, scribbles
  draws from it. Null means nothing is spoken or the place is not known.
- Erasing by scribbling must work on the scribble page too: card builds it as a
  part both pages can use, and wires it into both with a few lines.
- word-strokes adds its demo to the scribble page in a few lines; the page
  itself is scribbles'.
- Left-handed: tabs owns the setting. There is a left-hand layout for the card
  already; find it and drive both from the one toggle.

## Added later on 2026-12-31

| name | requests | owns |
|---|---|---|
| card-kinds | 18 | new files for the kinds of card, their icons and small art; joins them to the card after `card` is merged |
| korean | 20 | `docs/research/scribbles/content/*ko*`, `tool/scribbles/`, the built files in `assets/scribbles/` |
| scribbles | also 19, 21 | as above |
| card | also 22 | as above |
| latin-words | 23 | the Latin part of `lib/grading/word_grader.dart` and new files beside it |

New art is drawn like the rest in `docs/research/scribbles/drawings/` (ballpoint
line art, ours, no outside pictures). `korean` alone rebuilds `assets/scribbles/`;
others add drawings to the sources and say so in their report.
