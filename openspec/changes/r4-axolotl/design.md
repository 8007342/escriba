# Design

## D1. The figure

Nine versions were drawn (`docs/ux/axolotl/versions.png`, sources in `tool/axolotl/versions.dart`), each clean, by a shaky hand, as red strokes and small.

- Plain whiskers (A) are the fewest to think about but read as a spider; curls (E) as snails; zigzag feathers (D) are hard to draw.
- A stroke for each gill (B, H) reads well but takes ten strokes. Spikes (C) look like a sun. Round ends (G, H) look like a frog's hands. High loops (F) look like a rabbit.
- **Chosen: I.** Head, eye, eye, smile, then the three feathers of each side in one looped line. Six strokes; the face is there first, and the gills turn it into an axolotl. It is the face of the axolotl on the cover.

Order: head from the top, anticlockwise like an o; eyes and smile from left to right; the left gills, then the right ones, each from the top down. It is a `RefGlyph` in cell space, so the demo and the matcher read it like a letter. Nobody is judged by order or direction.

## D2. The judge

Its own pure function, because the letters' grader compares with a font. It looks at the drawing as a person would, wherever and however large it is:

1. The head: one of the largest strokes, or two together, that goes round its own middle and stays about as far from it.
2. Inside it at least two marks; outside it at least three gills' worth of ink on both sides together, some on each side. One looped line, three lines, or petals all count.
3. Not much more ink than that: a scribble has no head, and a dot has nothing.

`done` (all there) goes on soon; `enough` waits longer, as more may come; `unfinished` names the parts missing; `mess` is a lot of ink without a head. After two times of help it takes a head with any two more marks. There is no red cross.

## D3. The page

Landscape: the figure in ink on the left page, the box on the right, as on every card. Portrait: the box alone, high on the page. The box is as large as the page allows, up to 400 px.

The tabs stay tucked in, the notebook's own opening does not wait for them, and nothing in the page moves until the cover lies: the landing stays as it is.

Steps:
1. *Hello*: the axolotl is there in ink, and blinks once.
2. *Watch*: it turns to the faint grey of a model, and the red strokes draw it.
3. *Draw*: the pen may come down at any time; the strokes then go at once. When the pen rests for a few seconds the parts still missing are shown in red, and only those.
4. *Check*: the pencil arc round the tick, then the green tick, as on a card. A tap on the tick checks at once.
5. *Alive*: it blinks and wiggles its gills, in the learner's ink, with a little pink in its cheeks. Then the page turns.

A mess fades away and the strokes show again. Beside the box stand three of a card's icons in their usual order: tick, eraser, eye. Eraser and eye come when they are of use (ink is there; the strokes have played). Scribbling over rubs out as everywhere.

The way past: a small pencil arrow in the page's top corner, away from the hand. After two times of help it is drawn in ink.

Reduced motion: the strokes are shown all at once with their numbers, nothing blinks, the cheeks get their colour, the page changes without a turn.

Screen reader: the page says in the device's language, where we have it (English, Spanish, French), what there is to do, and the way past comes first. Each step is announced.

The ink is the one this launch lends (`r4-journeys`), and the notes under the settings tabs wait until the page has been left.

## D4. When

First launch: no stored profile, no answers, no letter states, no practice days, and the note `axolotl` is not there. Proficiency records do not count: practice writes them by itself for a new learner. The note is written when the page is left, drawn or passed by.

- "Erase everything" erases the note too, and the notebook turns to the page at once: it is a new notebook.
- Anything that arrives from another device (answers, languages, days) ends it: an untouched page turns to the card. A drawing that has begun is not taken away.

`FirstLaunch` listens to `AppServices` and decides; neither it nor the Mac session's sharing need to know of the other.

## D5. What the drawing tells

`DrawingTells`, each null unless sure:

- **Hand**: where the palm rested while the pen wrote: close beside it and below, on the same side in nine of ten of at least 120 samples, over four strokes or more. Direction of strokes is no sign: they follow the demo. Nor is the pen's lean for now: Flutter and the iPad may count its angle from opposite sides, which only a real Pencil can settle. It is kept with the note.
- **Finger, pen or mouse**: what drew all strokes.
- **Size**: a pen that drew it at less than 0.55 of the model's size writes small, at more than 1.3 large.
- **Pace**: seconds a stroke; kept with the note, used for nothing yet, since a first try says little about speed.

They are applied as ordinary settings when the page turns, and only to settings the learner has never touched. Everything stays on the device.

## D6. Again

The note keeps the strokes, thinned out, in the box's space. `OwnAxolotl` draws them in the pen of today, and wiggles once. It sits at the end of a round.

## D7. For the quick settings

`AxolotlSample(settings: AxolotlSettings(...))` plays once when it appears and whenever speed or going on changes, and on a tap: red strokes, ink over them, tick, and the next one coming by itself or the arrow waiting. Pen, ink and box size change at once without a replay. At rest it draws no frames.
