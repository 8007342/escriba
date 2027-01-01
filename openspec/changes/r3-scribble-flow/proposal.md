# Scribbles, for reading and flow

## Why

Requests 27, 29, 30 and 31 of `plan/notebook-round-two.md`. A Scribble is a page to look at and take in, where new words are understood in context. It is not an exam. Today its notes stand there from the start, the box helps after two or three seconds as on a card, a new learner gets single letters for two hundred pages, and an ugly word is refused.

## What changes

- The page opens with hints off. One or two small ballpoint icons lead to the Low hints, a new one from there to Full. Untouched, Low fades in late, later the word flashes once, and last the model and its strokes come.
- "Word notes: off, few, lots" becomes the start of the hints: Off (default), Low, Full.
- After two or three single characters a language asks for words, short and easy ones first. Regular cards keep their pace.
- An answer that can be read passes, with a smile, and the marks stay.
- The voice's marker underlines on some pages.

## Impact

`lib/scribbles/`, `lib/notebook/pages/scribble_page.dart`, the row in `pages/quick/quick_page.dart`, and one method in `lib/app/hint_sequence.dart`. The grader's side of 31 is `r3-reading`, more drawings `r3-doodles`.
