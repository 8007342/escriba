# A smooth opening

## Why

The owner, on an iPad and in the browser: the book that opens while the app loads is pretty but not smooth; it seems to move with the loading (`plan/notebook-round-two.md`, 35).

Measured (design, D1): on a second start with a processor four times slower, 103 to 115 of the 150 frames of the drawing were never shown and it stood still for up to 0.9 s; the turn of the cover lost its first 0.5 to 0.7 s of 0.9, so it was hardly seen at all.

## What changes

- The ink on the web cover is played by the browser's compositor alone, by its own clock and in the rhythm of a hand. Nothing the app does while loading can slow it.
- Ready early: the pen hurries along the rest of its way. Late: a light passes over the pressed lines now and then.
- On the web the compositor turns the cover too. On the iPad the app makes everything the turn needs first, and turns it only when its frames come evenly. A late frame delays the turn and is not jumped over.
- Less work at the start: the wood of the desk is painted once and not twice.
