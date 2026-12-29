# Proposal: Calligraphy pens

## Why

The learner found the Arabic pen a delight to write with, Latin and the other alphabets a hairline, and the Han, kana and Hangul brush a blob that spills over the letter. They asked for the Arabic pen everywhere, a place for the pen and its ink, and small red "beta" marks where things may still break.

## What changes

- **One reed for every script.** The broad nib that writes Arabic writes all of them, at the angle each script's own broad pen is held, and as wide as the letters allow. The round one-width pen is gone.
- **A "calligraphy" note** on the bottom edge of the notebook, spelled with a slip of the pen that is crossed out. It opens a page with: left or right hand, pressure and tilt, tip and its size, ink colours, and a drop of something sparkly. The page has room to try the pen.
- **"beta" in red** beside the languages no native writer has read, and beside stroke demos whose order rests on thin evidence.

## Impact

- Code: `lib/ink/render` (pen, brushes, shimmer), `script_info.dart`, the practice page, a new pen page, the notes on the notebook's edge.
- What is stored and graded is the raw ink, so grades and progress do not change.
- The nib angles other than Arabic's are general rules of the craft. A calligrapher of each script has not looked at them.
