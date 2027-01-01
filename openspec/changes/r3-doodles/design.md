# Design

## D1. Accents
FLUX.2 klein draws nine doodles on a sheet; `tool/scribbles/trace` cuts them out and follows each line as pen strokes. What is thicker than the pen (an eye) stays a filled shape. `tool/scribbles/idle.lua` draws patterns, borders and what the model got wrong. A centre line is a third of the size of an outline, and its pen can have the same width on every page, so all accents look like one hand with one pen.

`docs/research/scribbles/accents/picked.txt` and `idle.txt` name what was kept: id, group, what it shows, taught words, moods. Sheets and seeds are in `sheets.txt`. They ship in `art.json` (rows) and `art.bin`, apart from the other drawings: `compose()` does not know them.

## D2. Order on a page
`compose()`, then all hints the page may ever show (r3-scribble-flow), then `sprinkle(spec, sentence, library, page:, taken:)`. It fills only what is left, so nothing covers words, box, controls or hints, and nothing vanishes when a hint fades in. Same seed, same page.

## D3. Never the answer
An accent or a scene whose names or taught words are in the sentence's `avoid`, or is its item, is not drawn. Scenes name what they show as well ("sleep", "fish"). As a hint, `picturesOf` finds accents by taught word or by a list of untaught answers; the rule that the hint is never the only drawing stays.

## D4. Repetition
`DoodleMemory` holds what the last 30 Scribbles showed, and the next one takes other accents. Scenes rest for at least 8. Two pages side by side count as one Scribble: each has its own half of the drawings, so they never share one, whichever is laid out first. Kept with the learner's progress on the device.

## D5. Figures
A pose is twelve angles. From them come joints, strokes with a little wobble, and anchors: hands, head, mouth, seat, feet. Hands reach: the arm bends to a point wherever it is, so no pair needs its own numbers. A drawing's anchors are measured from its own lines: the height of its upper and lower edge at any place, and its sides. Only the faces that may get a moustache are noted, once per drawing.

## D6. Scenes
A scene is a list: who, in which pose, held to what. Two kinds: with its own props in a free place, or on a drawing that is already there. New ink lies over old, often in another colour.

## D7. Calm
Everything is one picture painted once: no motion. Ink stays under `ScribbleConfig.mostInk`. Poems and serious pages get a few accents and at most a quiet scene, emails and signs next to nothing.
