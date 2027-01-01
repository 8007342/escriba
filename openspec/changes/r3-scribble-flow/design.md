# Design: Scribbles, for reading and flow

## D1. One clock for all help (request 29)

`hint_flow.dart` owns the page's only waits. The box's own `HintSequence` no longer moves by itself on a Scribble; the flow tells it what to do. What comes next follows from what is there:

| on the page | next, if nobody touches it | wait |
|---|---|---|
| no notes | the Low notes | calm |
| notes, box blank | the missing word flashes once | 1.25 x calm |
| it has flashed | the grey model appears | 1 x calm |
| the whole model | the strokes | 2.4 s, doubling as in `r2-word-strokes` |

`calm` is 10 times the blank wait of a card for the same word and learner (`hintWaits`: patience of this hand, mastery, length), at least 20 s and at most 45 s. A card waits 0.8 to 6 s there. So with the default pace Low comes after 20 to 45 s, the flash after 45 to 101 s, the model after 65 to 146 s. "Hint speed" scales the waits and "hint progress" says how far it goes alone; "tap" means that not even the notes come alone.

The pen, a tap anywhere on the page, or a voice reading begins the present wait again; while the pen is down or a voice speaks, none runs. No wait runs while the page is hidden or after the verdict.

A rest in the middle of a word no longer brings help after a few seconds, and the check does not wait for that help.

Full never comes alone. The eye beside the box works as before.

## D2. What counts as help

As before: the flash, the model and the strokes through `HintStep` and `creditFor`. The notes never show the answer and cost nothing, at Low or at Full.

## D3. The icons

`hint_icons.dart` draws them as ballpoint doodles: bulb, question mark in a cloud, magnifier, key, signpost, lantern. Each sits on a dab of highlighter with a few rays, always in the same yellow, so that the eye finds it among blue drawings. Touch area at least 48. One or two lead to Low (by the seed); then they fade and another drawing at another place leads to Full; at Full there is none. In landscape the second one and, on some pages, the one to Full stand on the left page.

## D4. Everything has its place from the start

`hint_plan.dart` places the icons, the Low notes and the further notes of Full when the page is laid out, shown or not, on free paper. So nothing moves when a hint comes, and `r3-doodles` fills only what stays free. Order: icons, the translation, Low, the rest of Full. Small doodles make way, drawings of the template never, and no note stands beside a line of the sentence, where it would read on as a part of it. An icon always finds a place; the margin is the last resort. The picture of the missing word belongs to Low: it is left out of the sheet and fades in with it.

Full contains Low: a note that stands does not go or move.

## D5. Notes in many hands

Each note has its own hand (Caveat, Kalam, Marck Script, Klee; Arabic, Hebrew, Japanese and Korean words in their own fonts; transcriptions with dotted letters in the one font that has them), its own ink, size and angle, from the seed. They fade in one after another: 0.9 s each, 0.45 s apart. With reduced motion they stand there at once. Once they lie, they are one picture and ask for no frames.

## D6. The setting

"Hints start: off, low, full" in place of "word notes". `scribble.hints` was stored only for people who changed it: few reads as Low, lots as Full, off stays; everybody else starts at Off. A new start is used from the next scribble on, or at once while nothing is written.

## D7. Words after two or three characters (request 30)

Per language, `scribble.read` counts single characters passed: 3 points unaided, 2 with the model. From 6 points on no single character is asked. So do 3 words read. Before that the shares of `r2-scribbles` D2 hold.

While the estimate alone would still ask for characters, the words are chosen short: 3 letters at first, one more for every 3 words read, and easy to read. A word asked that early tells the shared estimate only when it goes well: a miss, or a copy, says nothing, so that the Mix keeps its pace.

The simulation, first scribble at which each comes (300 scribbles; in brackets how many single characters in all):

| learner | | first word | last character | several words | sentence |
|---|---|---|---|---|---|
| strong, new to the app | before | 3 | 18 (13) | 27 | 31 |
| | after | 3 | 2 (2) | 24 | 29 |
| average | before | 3 | 41 (29) | 63 | 77 |
| | after | 3 | 2 (2) | 73 | 79 |
| new | before | 3 | 203 (154) | 259 | 281 |
| | after | 3 | 3 (3) | 250 | 279 |

## D8. Readable is right (request 31)

Scribbles ask the grader `forReading` and pass what is `readable`. When it is readable but not legible the page says so in one of several kind lines, the marks stay on the ink, and the reward is that of any pass. Another word is named only when it is written well.

The grader's look for reading can take a second or more on the one thread there is. So the plain check comes first, and only when it refuses does the page write "hm, let me look closer ..." in pencil, wait until that is on the screen, and take the second look at the plain verdicts it already has. One `Look` covers all hands, a second at most, and is given up when the pen comes down, ink is rubbed out or another scribble lies there; then there is no verdict. Of the other words that fit, the best is named, and never a shorter one while the writing looks unfinished. `real_judge_test.dart` tries the page with the judge that ships.

## D9. The voice's line (request 27)

On about two pages in five the spoken word gets a ballpoint line below it in place of the highlighter. It glides like the marker when the place is a guess.
