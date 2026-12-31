# Scribbles: the drawing library

182 ballpoint drawings for the notebook pages: 103 main drawings, 29 adornments, 10 quiet
landscapes, 6 frames, 8 marks and 26 flags. The SVGs take 1.54 MB. Every topic of
`assets/content/domains.json` and of the content plan has at least five drawings.

| File | What it is |
|---|---|
| `<id>.svg` | One drawing. `flag-<cc>.svg` is a flag. |
| `art.json` | One record per drawing. The fields are below. |
| `words.json` | For each tag: the taught topic words and the taught items it shows. |
| `contact-*.png` | All drawings with their ids: main (two sheets), extras, flags. |
| `example-1.png` to `example-3.png` | Composed pages: recolouring, overlap, adornments, flags, and a haiku with one landscape. |

## How to draw them

- An ink drawing is one `path` with `fill="currentColor"` and `fill-rule="evenodd"`. Give it any
  one ink of the page. Path commands are only M m L l H h V v C c S s Z z.
- A flag has solid hex fills, painted in file order: for each colour first a pale base, then the
  hatching. Do not merge, recolour, mirror, stretch or cover a flag, or turn it more than 5 degrees.
- To lay one drawing over another, first fill each contour of the top one **by itself** with the
  paper colour (plus a thin paper-coloured stroke), then paint its ink. That hides what is
  underneath, as the duck in front of the bathtub in `example-1.png` shows.
- Corner drawings are drawn for the top left corner. Mirror or turn them by 90 degrees for the others.

## Before showing a drawing

Look at `spoils` when the page asks for a word: if the answer is there, the drawing gives it away.
`spoils` holds the topic word ids of everything visible. Words taught only as short words or letter
examples (duck, hedgehog, whale) have no topic id, so also look up the drawing's `tags` in
`words.json`: `items` lists those ids, as `word.<script>.<text>`. They are matched on the English
meaning, so an item can be a near synonym.

## Schema of a record in `art.json`

Names follow `openspec/changes/nf-scribbles` where it has one; those are marked with *.

| Field | Meaning |
|---|---|
| `id`* | Name of the drawing, unique. |
| `file`* | The SVG in this folder. |
| `kind` | `main`, `adornment`, `landscape`, `frame`, `mark` or `flag`. |
| `role`* | `main`, `adornment` or `mark`: how the composer uses it. Landscapes and frames are adornments, flags are main. |
| `box`* | Width and height of the SVG's view box. |
| `aspect` | Width divided by height. |
| `alt` | Short English text for screen readers. |
| `tags`* | Topic ids, then the names of everything the drawing shows. `any`: fits any page. `landscape`, `nature`: fits a quiet page. |
| `topics` | The topic ids alone. |
| `words` | Taught topic word ids the drawing can illustrate (its main subjects). |
| `spoils` | Taught topic word ids it gives away (everything visible). |
| `mood`* | Any of `funny`, `calm`, `warm`, `excited`, `serious`, `poetic`. |
| `themes` | Broad groups for choosing a set: animals, cosy, food, journey, music, nature, office, party, people, sea, space, sport, stories, study. |
| `seasons` | Seasons it suits; empty means all year. |
| `weight`* | Share of the box covered by ink, 0 to 1. For flags, the darkness of the whole flag. |
| `balance` | Centre of the ink, as x and y from 0 to 1. |
| `line` | Pen width as a share of the drawing's width. |
| `size` | Normal width, as a share of the page width. The pen line is then about 0.3 % of the page. |
| `minSize`*, `maxSize`* | Smallest and largest sensible width, as a share of the page width. |
| `rotate` | Largest turn either way, in degrees. |
| `mirror`* | May be mirrored. False for flags, writing, music notes and maps. |
| `overlap` | May sit partly over another drawing. |
| `bleed` | May run off the edge of the page. |
| `anchor`* | `corner`, `edge` or `any`: where it belongs. |
| `corners` | Good corners: `tl`, `tr`, `bl`, `br`. |
| `cut` | Sides where the drawing ends abruptly or its ground line stops; put these at a page edge if you can. |
| `colour`* | `ink`: one ink of the page. `full`: keeps its own colours. |
| `inks` | Suggested inks, best first. For a flag: its colours by name. |
| `country` | Flags only: two-letter country code. |
| `layers` | Flags only: the fill of each path, in painting order. |
| `licence`* | Licence of the drawing. |
| `source`* | One line on where it came from. |
| `made` | Model, full prompt and seed, or the note that a script drew it. |

## How they were made

Main drawings and landscapes: FLUX.2 klein 4B (Apache-2.0) on this computer, 1024 by 1024, 4 steps,
then an outline trace to one path. On `land-roof-rain` the rain was added by script; in `piggy-bank`
the sign on the coin was erased. Adornments, frames, marks, flags, `calendar-month`, `chart-bars`,
`molecule` and `atom-orbits` are strokes drawn by script. No drawing copies a character, brand or meme.

Flags whose emblem could not be drawn correctly at this size were left out, among them Mexico,
Brazil, Portugal, Croatia, Egypt, Saudi Arabia and Lebanon. Spain is the civil flag, without the arms.
