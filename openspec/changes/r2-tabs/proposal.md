# Proposal: one row of tabs, one page turn

## Why

After 1.2.1 on the iPad the owner asked (`plan/notebook-round-two.md`, 1 to 4): the Scribbles sticker must stick out of the notebook like the other top tabs, larger and older; every tab must change page with one page turn; Quick Settings and the small calligraphy sticker must become a few single-page tabs with drawn icons; and a "left handed" toggle must bring the side stickers to the left.

## What changes

- The top edge has, from left to right: a worn Scribbles label, the settings tabs (fountain pen, hand, mouth, eye, light bulb), and the practice modes. They are there on every page.
- One order of all pages decides which way a page turns; from any tab to any other it is one turn. The open tab does nothing.
- The half-page Quick Settings sheet and the side calligraphy sticker are gone; what they held is on the settings tabs.
- Two new settings the owner named: how fast hints come, and how far they go by themselves.
- "Left handed" mirrors the notebook: side stickers on the left; in portrait the spiral moves to the right.

## Out of scope

The writing card, the scribble page's own look, speech itself.

## Capabilities

### New capabilities
- `notebook-tabs`

## Impact

`lib/notebook/`, `lib/scribbles/sticker.dart`, a few lines in the scribble and practice pages, `web/index.html` (the closed cover's place).
