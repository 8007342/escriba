# Design: tabs

## D1. The top edge

| place | tab | page |
|---|---|---|
| 1 | "sCriBbLes", a worn label, taller and wider than the rest | a scribble |
| 2 | fountain pen | ink, nib, accent drops, paper to try them |
| 3 | hand | left handed, finger writing, automatic check and its wait, going on |
| 4 | mouth | the voice, and the languages practised now |
| 5 | eye | writing size, hint speed, hint progress, notes on calligraphy, own style, shine |
| 6 | light bulb (only with scribbles) | next scribble, its hints, its topic |
| 7 to 10 | mix, letters, words, review | the card |

In landscape 1 to 6 are on the left page and the modes on the right. On a phone, where ten tabs of 44 points do not fit, the settings give way: they share one tab, and a row of the same drawings under the page's title leads to the others.

A mode with nothing to give yet is pale; it turns to the run's first page, which says what it waits for.

The page moves down so that the tabs stand clear of it and the label can be larger.

## D2. The order

scribbles, pen, hand, mouth, eye, bulb, start, so far, mix, letters, words, review, Alphabets, Languages, Progress, Settings. The card counts as its mode. A page later in the order comes from the right. So each row reads in its own order, and the run's pages stand before the card, as their tags do.

## D3. The turn

The pages that leave are pictures, taken before anything changes. So one card can turn to the next (mix to letters) and no page is alive twice. While a page turns it takes no ink, and neither card nor scribble counts as shown, so no clock runs; both start when the page lies. With reduced motion the page is there at once.

## D4. What survives

The exercise (card or scribble) last open is remembered. On a settings tab, and in the Settings section, an open scribble is only covered: "back", or its label, leads to the same one with its ink. Any other page leaves it, and the next one is new, as before.

## D5. Left hand

`PenSettings.leftHanded` is the one setting; the card's layout reads it already. In landscape the layout is mirrored: side stickers left, nothing right. In portrait the spiral is on the left, so the whole notebook is mirrored: spiral right, stickers left, and pages hinge on the right. A later page still comes in from the right. The closed cover follows. A written scribble keeps its layout until the next one.

## D6. A settings page

Rows of whole rules, at least 44 points high, writing on the last rule of the row. Circles are drawn round the word within its own row and its own width. Everything is sized from `RuleMetrics`. In landscape the page's second half is on the right page.

## D7. Hint speed and progress

`hint.speed` (slow, normal, fast) stretches the waits of the breathing box; `hint.progress` (tap, glimpse, letter, strokes) is the last step that comes by itself. A tap on the eye still shows more. Both are read when a wait begins, so a change counts on the open card.
