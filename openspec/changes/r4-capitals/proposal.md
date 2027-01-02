# Proposal: big and small letters

## Why

The owner, writing Latin words on an iPad, had "some issues with capitalization" and could not tell when a word expects a capital (`plan/notebook-round-four.md`, 64). Measured: of 240 words with a capital written small by people whose letters the app has never seen, 63% are refused, and nearly all of those with a note that names *another letter* ("this h reads as n"). Nowhere does a card or a Scribble say that it wants a capital, nor why.

## What changes

1. A word that can be read passes whatever its case, on word cards and in Scribbles, in every alphabet that has two cases.
2. A capital missing, one too many, or one inside a word passes with a friendly note that says the rule and spells the word right.
3. A letter card teaches the small letter: it says so, and a big one gets a note that says what it is, where the two differ in more than size.
4. Where a capital is expected the card says it before anything is written.

## Capabilities

### New capabilities
- `letter-case`: which case is asked for, how it is judged, and what is said of it.

## Out of scope

Cards that teach capitals (there are none today). The layout of the Scribbles page, where the cue has to stand: the builder "page" gets the text (`caseCue`).
