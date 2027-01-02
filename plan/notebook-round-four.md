# Round four: the owner's feedback on 1.3.0 (2027-01-02)

Written on an iPad with a Pencil, practising Arabic a lot. Numbers go on from
`plan/notebook-round-two.md`. Status is kept here.

What works, keep it: Latin recognition; the notes and highlights that match the
errors; the coloured tags for word and letter; the word by word highlight while
a sentence is read; "the dots are the letter"; the small drawings.

## Where to start, and how fast

37. Learning to and from languages with the same alphabet: Scribbles and regular
    Practice both start with words. Only learners of another alphabet start
    with letters.
38. Letters and words move on much, much faster when the learner knows a language
    with the same alphabet (English, Spanish, French, Italian). Go by the
    distance between languages and scripts: Greek and Cyrillic are easier for
    someone who writes Latin. Research it.

## Reading what was written

39. Arabic errors are few, but always the same: ة ("the one that looks like ö")
    and a simple word with two dots are never recognized. In longer words with
    several dots, one or two are missed.

## Feedback after an answer (research first, by a Fable agent)

40. The notes are better but sometimes still hard to relate to the writing.
41. When a part, a letter or a word is removed and written again, the grade
    changes with it: "write it lower", "leave some space", with that part marked.
42. With several errors, the most important comes first, so that a bad word is
    improved step by step until it is mastered.
43. A bad grade says what to fix. An Arabic b was refused a hundred times; only
    when written lower came "just on the line!". The refusal never said that it
    was too high.
44. The special notes ("the dots are the letter") are great: more of them, with
    their own ballpoint styles and icons, sparkling and sprinkled about.
45. Rubbing out by scribbling over does not always work, it takes a few tries.
    The text below flashes back in one or two stray redraws before it is gone.

## The Scribbles page

46. Show what is expected: a letter, a word, or several words, like the cards'
    coloured tags.
47. Steps: letter, word, a box for each word, several words. Several words in
    one line are tight: allow more than one line.
48. Far more generous hints: now they are a word or two. At the hint level of
    advanced Scribbles, mark an important word with a marker and write its
    meaning over it in ballpoint.
49. A tap on a word says it. A ballpoint mouth reads whole lines; the whole text
    only once the answer has been accepted.
50. Where a close translation exists, write it below some cards, as something
    to reveal while the sentence is read. Above all for jokes and fun facts.
51. Jokes, memes and word play: the hints explain the words of the pun ("I'm
    Hungary": hungry and Hungary, with both spellings). Nobody may learn
    something wrong because they missed a joke.
52. When Scribbles do not go on by themselves: a share icon. Going on by itself
    also waits for it once it is tapped.
53. Ballpoint icons for the kind: tongue twister, fact, joke, pun and so on.
54. Hints come faster after the first tap: now it feels as if the tap was missed.
55. The stroke order is often missing on Scribbles.
56. After the flash, when the word fades in, or after the grey underline button,
    the strokes play at once and go on while the learner writes. Wait a little
    longer, and stop for good once writing starts.

## Whimsy

57. Quick settings: "Whimsicalness", LOW (as now) and FULL, the new default. FULL
    fills the pages with many more figures: composed stick figures, fluffy
    critters, cars, spaceships, boats, planes.
58. Practice cards too get ballpoint drawings: related to the word where our
    files have one, new ones with a few alternatives where not.

## Coming

59. Test users will try Hangul; feedback follows. Korean comes before other new
    words (36 syllables missing from the hand font, demo strokes a little high).

## Choices made without asking (the owner may overrule them)

- Letters a learner's own languages do not have (ñ, é, ß) still get a short
  card of their own, in passing, among the words.
- FULL never draws in the writing box or over the model, nor behind text that
  is to be read.
- Meanings and translations are in the learner's own language, the first one
  they understand.
- A word play that cannot be translated is explained, not translated.

## Builders

Rules as in `plan/notebook-round-two-builders.md`. Worktree `r4-<name>`, branch
`work/r4-<name>` from `work/notebook-flow`, change `openspec/changes/r4-<name>/`.

| name | requests | owns | when |
|---|---|---|---|
| feedback-research (Fable) | 40 to 44 | `docs/research/feedback-after-grading.md`, `openspec/changes/r4-feedback/`; no code | now |
| marks | 39 | `lib/grading/`, reading of dots and marks | now |
| pace | 37, 38 | `lib/learning/`, `lib/scribbles/level.dart` and its steps | now |
| ink | 45, 54, 55, 56 | `pages/card/`, erasing, `stroke_demo.dart`, `hint_flow.dart` | now |
| content | 48 to 51 (the words), 53 (which kind) | `docs/research/scribbles/content/`, `tool/scribbles/`, `assets/scribbles/`, `lib/scribbles/model.dart` | now |
| page | 46, 47, 48 to 53 (the page) | `lib/scribbles/` layout and hints, `scribble_page.dart` | after ink, with content's format |
| whimsy | 57, 58 | drawings, `art*`, `doodles.dart`, `figures.dart`, the quick setting, card drawings | after the first ones |
| feedback | 40 to 44 | `feedback.dart`, `teacher_note.dart`, `error_highlight.dart` | after the research and marks |

The Mac session works on progress sharing and owns `lib/sync/`, and for now
`lib/app/services.dart`, `bootstrap.dart` and the Settings page's sharing
switch. `practice_controller.dart` and `session_planner.dart`: small changes.
Nothing goes to `integration` until the owner has merged 1.3.0.
