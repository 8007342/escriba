# Doodles: what they are made of, and how far they could tell a story

For request 34 of `plan/notebook-round-two.md`. The first half says what is built, with its numbers. The second half is thinking only: none of it is built.

## What is there

| Part | Number |
|---|---|
| Small drawings made | 975: 900 traced from the local image model, 75 written as patterns |
| Kept | 467: 397 traced, 70 patterns |
| Dropped | 508, most of them the weaker of two versions of one subject |
| Stick figures | 38 poses, 14 faces, 14 hats |
| Scenes | 59: 40 with their own props, 19 on a drawing or paper that is already there |
| Download | 346 KB more (2.93 MB to 3.28 MB), about 0.2 MB compressed |
| Graphics card | about 9 minutes in all |

Contact sheets: [small drawings 1](sheets/accents-1.png), [2](sheets/accents-2.png), [3](sheets/accents-3.png), [poses](sheets/poses.png), [scenes](sheets/scenes.png). Prompts, seeds and the list of what was kept are in `accents/`.

**Pictures for missing words.** Sentences that ask for a word and have a picture of it:

| | en | es | fr | ar | ja | he | ko | all |
|---|---|---|---|---|---|---|---|---|
| Sentences | 236 | 223 | 283 | 255 | 268 | 245 | 229 | 1,739 |
| Before | 46 | 45 | 43 | 30 | 38 | 25 | 24 | 251 |
| Now | 143 | 135 | 148 | 117 | 129 | 89 | 96 | 857 |

Half still have none. Most of those are words nobody can draw: "because", "always", "to become".

**Repetition.** One learner, 300 Scribbles in three languages, simulated:

| | Different ones met | In the first 30 | Soonest back | Median | Scenes met | Scene soonest back | Median |
|---|---|---|---|---|---|---|---|
| iPad, two pages | 459 | 264 | 31 | 42 | 51 | 9 | 28 |
| iPad, one page | 448 | 168 | 31 | 55 | 54 | 9 | 34 |
| Portrait | 449 | 168 | 31 | 59 | 55 | 10 | 34 |
| Phone | 453 | 180 | 31 | 54 | 55 | 9 | 33 |

"Back" counts Scribbles. A drawing that a figure holds may return sooner than one that stands alone. A scene that returns has another person, another face and usually another thing in it.

**Speed.** Choosing and placing takes 1.0 to 1.2 ms a page on the build computer. It was not measured on an iPad. The page is painted once and then rests.

## How composable it is

- **Poses** are twelve angles. A new one is one line of numbers and a look at the pose sheet.
- **Hands reach.** The arm bends to a point wherever it is, so "hold", "push" and "hang from" need no numbers for each pair.
- **Drawings measure themselves.** The top, the foot and the sides come from the lines of the drawing. Any drawing with a flat enough top can be sat on. Only faces that may get a moustache are noted by hand, once per drawing.
- **A scene** is about six lines of data. Nearly any small drawing can stand in for its prop, so 59 scenes give thousands of pictures.

What it cannot do: turn a drawing round, bend it, or know what it is *for*. A figure can hold an umbrella by its middle. Each such case needs a word in the data.

## Could they tell a story?

### A returning figure
One figure, always in the same hat and the same colour, on perhaps one page in five. It costs no download: the hat and the colour are already data. The code is small: the memory would keep one more line.

It is the best value of all ideas here. Children look for a figure they know, and it asks nothing of them. The risk is that it becomes a mascot that praises and begs. It should never speak, never look at the learner, and never react to a mistake.

### A story over several pages
Three forms, from cheap to dear:

1. **A running gag.** The same figure tries to reach the same star: with a ladder, with a balloon, on a tower of friends. Four to six scenes with one thread, shown in order, with other pages in between. Nothing breaks if the learner skips a page or stops for a week. It needs a list of scene names and a place in it.
2. **A consequence.** Yesterday's snail carries today's letter. The next page must know what was on the last one. The memory already knows that, but every pair has to be written and checked by a person.
3. **A plot** with a beginning and an end. Here the honest answer is no. A learner sees pages in an order nobody can foresee, reads a sentence that is about something else, and may stop at any time. A plot would compete with the sentence, and the sentence is the reason for the page.

A gag must fit beside any sentence, so it must stay off pages whose answer it shows. With one thread of six scenes that is easy. With twenty threads somebody has to check each against 2,000 sentences, or the rule that protects answers will quietly leave holes in the story.

### Old pages that changed
When the learner turns back, a new figure stands on an old drawing. This is "new drawings bring mayhem over old ones" taken at its word. It is cheap, since a page is made from its seed and a second seed can lie on top. But a notebook is trusted because what is written stays. It should only ever add, and never touch the learner's own ink.

### Tiny movements
A figure could draw itself stroke by stroke when the page opens, in under a second, and then rest. The strokes are already in order, so it needs no new data. Blinking or waving is possible too, as a pose is only numbers and two poses can be blended.

I would not do it now:
- While anything moves, the page paints a new picture for each frame. On an iPad that competes with the Pencil at the moment the learner starts to write.
- Movement at the edge of sight pulls the eye from the sentence, and small children are pulled most.
- It must be off with reduced motion, so the story may never depend on it.

If it is ever tried: once per page, only after an answer is accepted, one figure, under a second. That moment is free, and the joy belongs there.

## What I would do next

| Idea | Work | Download | Worth it |
|---|---|---|---|
| A returning figure | small | none | yes |
| One running gag of six scenes | small | none | yes, then watch whether anybody notices |
| A figure that draws itself after a right answer | medium, needs an iPad to judge | none | perhaps |
| 300 more small drawings | mostly looking and throwing out | about 0.3 MB | no: 467 already last over 30 pages |
| Old pages that change | medium | none | later |
| A plot over many pages | large, and never finished | small | no |

"Work" is a judgement, not a measurement. The dear part is never the drawing or the bytes. It is a person looking at every result: of the small drawings more than half were thrown away.
