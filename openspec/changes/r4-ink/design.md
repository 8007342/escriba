# Design

## D1. What counts as rubbing out

`r2-card` D5 stands: judged when the pen lifts, by its legs, against the older ink. Measured with simulated hands (`test/ink/scratch_hands.dart`) it misses most scratches that are slow, small, short, round, over one dot, across a word or made in several strokes. Changes:

- Turning points are found in proportion to the scratch, not to the letter height.
- Slowness alone is no writing: the least speed falls from 2.5 letter heights a second. The false alarms were always measured without it.
- Beside the usual zigzag other shapes count, each with a stricter condition where it is laxer in another: fewer legs when they are long, straight and lie on each other; small legs when nearly all of them cross one piece of older ink; legs longer than any letter; many tall legs across a word; circles that stay in place.
- **Several strokes** count together when they follow each other closely and each of them is a zigzag itself. Single lines never join, so the strokes of 三 or ш are no scratch, nor is a dot: a stroke of a few samples never counts as part of one.
- What lies wholly inside the scratch goes too, as a dot between two legs.

## D2. Gone at once

The cause of the flash: `ErasedInk` painted the erased strokes again for 200 ms, at first at full strength, while the same moment starts the estimate of what is left. On the web both share one thread, so of the whole fade one or two frames were seen: the old ink, once more. The fade goes. What is rubbed out is missing in the next frame and in every later one. The arrow that brings it back stays.

A verdict under way when ink is rubbed out is dropped, whatever the pen did since. The shine of a right answer goes when any stroke it lies on is gone.

## D3. The strokes wait, and stop at the pen

- The whole model stands longer before the strokes come by themselves: 2.5 s on a card (2.0 s for a new item), 4.5 s (3.5 s) on a Scribble, doubling as before.
- The pen ends it: from the first pen-down the strokes do not come by themselves any more, on cards and on Scribbles, neither after a rest nor after the page was away. A tap on the eye shows them. The eraser and "start again over the shape" begin anew, with the longer wait.
- A demo that is still playing when the pen comes down goes whole. On a card a finished one is wiped round the pen as before; that was the owner's own wish.
- A rest in an unfinished word on a card still brings the glimpse and the model, not the strokes.

## D4. Strokes for what Scribbles ask

Counted over every shipped sentence and what is made from it. To do: letters inside an Arabic word get strokes of their joined form, several Arabic words are put together from the files of the words, the words beside the gaps get files, and the kanji of the sentences come from KanjiVG into a set of their own that the grader does not read (`kanji_words`, like `hangul_words`).

Not done: joined forms the research does not settle stay without strokes.

## D5. The tap answers

- The icon reacts when it is touched, not when it is let go.
- After a tap the first hint is there within 100 ms; the others follow in the calm order. Hints that come by themselves fade in as before.
- The model asked for by a tap on the eye begins at the first ink, not at the edge of the box.
