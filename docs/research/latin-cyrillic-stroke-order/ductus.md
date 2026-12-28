# Latin and Cyrillic print ductus: how the pen moves

Research for stroke-order demos of the printed Latin alphabet (English, Spanish, French) and the printed Russian alphabet, written on 2026-12-28. The same ductus is in `ductus.json` as data; the plan for school cursive is in `cursive-plan.md`. No handwriting teacher has reviewed this. It is evidence for a review sheet, not a replacement for the review.

## 1. What this rests on, and what it does not

**The planned authorities could not be opened.** From this forge the connection was reset for every ministry, curriculum and handwriting-programme site that was tried: gov.uk, eduscol.education.fr, the New Zealand and Australian education sites, zaner-bloser.com, lwtears.com, primarium.info, the UCI repository, web.archive.org, Wikibooks, and every Russian teaching site. What did open: GitHub, Wikipedia, archive.org, Crossref, Google Fonts. So this research has **no school text read in full**. It rests on pen recordings, one school-model font that carries arrows, and Wikipedia. That is enough to say what writers do and where they differ. It is not enough to say what a ministry prescribes.

| Id | Source | What it gave | Opened? |
|---|---|---|---|
| `uji` | UJIpenchars, version 1: 11 writers at Universitat Jaume I (Spain) on a Tablet PC, two samples each of a–z, A–Z and 0–9, 1,364 samples | Stroke count, order, start point, first direction, turning direction, measured for this research with Lua scripts | Yes, data downloaded from a GitHub copy and measured. The data description (`uji.names`) was read in full. |
| `omniglot` | Omniglot (Lake, Salakhutdinov, Tenenbaum, *Science* 2015): 20 online crowd workers per character, drawn in a web browser. It has the Latin small letters and the 33 Russian small print letters. | The same measurements | Yes, data downloaded and measured; README read in full. The paper itself was not opened. |
| `pendigits` | Pen-Based Recognition of Handwritten Digits (Alimoglu and Alpaydin, 1997), training part: 7,494 digits, each resampled to 8 points in writing order | Start point, first direction and turning for the digits. It cannot show pen lifts. | Yes, a GitHub mirror, measured |
| `edu-arrows` | *Edu AU VIC WA NT Arrows*, a Google Fonts family (Tina Anderson, Corey Anderson) for the handwriting taught in Victoria, Western Australia and the Northern Territory. Every glyph has a start dot and one arrow. | Start point and first direction of a–z, A–Z, 0–9 in one official school style | Yes, font downloaded, rendered and read by eye |
| `playwrite` | TypeTogether *Playwrite*: README and `sources/data/models-all.csv`, the per-country choice of letter shapes that came out of the Primarium research | Which shape each country teaches, for 53 school models | Yes, both read in full |
| `wikipedia` | Regional handwriting variation; Russian cursive; Cursive; D'Nealian; Zaner-Bloser; fr: Écriture cursive; ru: Русское рукописное письмо | Allographs by region, Russian print against cursive, school models by country | Yes, through a summarising fetch tool, not read line by line. Most regional claims there carry no citation. |
| ERIC ED193663, ED381911; *Manuscript Writing and Lettering* (1920) | A Maryland county handbook (1980), an essay on D'Nealian against "circle-stick" print (1995), a London handbook | Letter families; the ball-and-stick against continuous-stroke dispute. The OCR text lost every figure, so no per-letter order. | Yes, OCR text searched, not read in full |

**Studies, title and DOI checked at Crossref only; neither abstract nor text was opened.** They are listed so a reader can follow them up, and nothing below depends on them: Goodnow and Levine, "The grammar of action" (1973, doi 10.1016/0010-0285(73)90005-4); Simner, "The grammar of action and children's printing" (1981, doi 10.1037/0012-1649.17.6.866); Meulenbroek and Thomassen, "Stroke-direction preferences in drawing and handwriting" (1991, doi 10.1016/0167-9457(91)90006-j); Graham, Weintraub and Berninger, "Which manuscript letters do primary grade children write legibly?" (2001, doi 10.1037/0022-0663.93.3.488); Sheehan and Graham on slanted manuscript alphabets (1993, doi 10.1080/00094056.1993.10521001); Bara and Morin on handwriting style in France and Quebec (2013, doi 10.1002/pits.21691).

**Seen only as search-result snippets, not opened, so not used as evidence:** a Zaner-Bloser stroke-description sheet hosted by a Pennsylvania school district; the New Zealand Ministry of Education's *Teaching Handwriting* (1985/2008 and the 2025 edition; a companion page is said to name Playwrite New Zealand as its font); the French ministry's document on cursive models A and B; Russian pages for parents that say print strokes run "top to bottom and left to right" and describe А as two slanted strokes from the top and a bar from left to right.

**Limits of the pen data.**

- The writers are adults. The UJI writers are Spanish and often write joined shapes even in a box that asks for one letter: 77% start **l** on the line with an upstroke, most write a looped **f**, 82% bar their **z** and all of them bar their **7**. That is a different allograph, not a different order for the same shape.
- The Omniglot writers drew with a mouse or trackpad, copying a picture. For Latin they knew the letters. For Russian most of them probably did not, so the Cyrillic numbers show how an untrained adult copies the shape, not how a Russian writes it.
- The samples are small: 22 per character in UJI, 20 in Omniglot. A percentage moves by 5 points per writer.
- Version 1 of the UJI set has no ñ, no accents, no ¿ or ¡. Version 2 (60 writers, with the Spanish letters and punctuation) is only on the UCI site, which could not be reached.

## 2. Rules that hold across letters

1. **Top to bottom, left to right.** Upright strokes are pulled down; bars are drawn rightward. In both datasets nearly every upright starts at its top when the letter is written as a separate printed shape.
2. **Round shapes turn anticlockwise from the top.** c, o, e, d, q, C, G, O, Q, 0, 6 and the Cyrillic с, о, е, ф: 85 to 100% anticlockwise in every dataset that has them. For a and g the measure could not always tell (the bowl is short), but it found no clockwise sample. This is the best-supported fact in the whole study. The ring of ю is the exception: 30% of the Omniglot writers drew it clockwise.
3. **A bowl that hangs on a stem already drawn turns clockwise.** Well supported for b and p (85 and 90% of Omniglot), B, D, P (59 to 73% of UJI, the rest undetermined) and the Cyrillic в, р (80 and 85%). For ь, ы, ъ only half of the Omniglot writers did so, and a third turned the other way.
4. **Stem first when the bowl is on the right (b h k m n p r); bowl first when the stem is on the right (a d g q).** Both datasets and the arrows font agree for every one of these letters by majority; the weakest is d, which about a quarter of the Omniglot writers began with the stem.
5. **Bars, dots and marks come last.** The bar of t and f and the dot of i and j: 94 to 100% of the UJI samples that have a separate stroke, 75 to 95% in Omniglot. The dots of ё and the mark of й follow the body in 70% of Omniglot.
6. **Lift or retrace is the writer's choice.** Omniglot writers lift between stem and bowl (b 85%, p 80%, h 70%, n 65%); UJI writers almost never do (b, h, n 100% one stroke). This is the old school dispute between "ball-and-stick" and "continuous-stroke" print (ERIC ED381911 describes it), and it changes the stroke count without changing the order. So the stroke count must never be judged.

## 3. The letters

How to read the tables. "Pen-downs" is the accepted range. The UJI and Omniglot cells give the most common stroke counts, where the first stroke starts in the glyph's own box (top quarter, bottom quarter, or mid), which way it first moves, and the turning direction of the roundest stroke; "→ yes" means that dataset agrees with the default on start and first move by the 60% rule in `ductus.json`. **Ready** means two independent sources agree on the start and two on the stroke count, and no dispute is recorded. "Start only" means two sources agree on the start but only one speaks about the count. "(twin)" means a Cyrillic letter borrowed evidence from the Latin letter or digit of exactly the same shape.

The default is always the shape the model font draws: Kalam for the school hand, NotoSans for print and for Cyrillic. Kalam has a one-storey a, a plain 1, a closed 4, and a 7 and z without bars. NotoSans has a two-storey a and a 1 with a flag.

### Latin small letters

| | Pen-downs | Default path | UJI (Spain) | Omniglot | Arrows font agrees on start | Ready |
|---|---|---|---|---|---|---|
| a | 1–2 | start at the top right of the bowl -> anticlockwise round the bowl -> up to the top right -> straight down the stem | strokes 1 100%; start top 73%; moves down-left 55%, left 32%; anticlockwise 100% → yes | strokes 2 50%, 1 40%; start top 80%; moves left 60%, down-left 20%; anticlockwise 60% → yes | yes | **ready** |
| b | 1–2 | start at the top -> straight down to the line -> back up to half height -> clockwise round the bowl | strokes 1 100%; start top 64%; moves down 64%, up-right 32%; anticlockwise 45% → yes | strokes 2 85%, 1 10%; start top 90%; moves down 90%, down-left 5%; clockwise 85% → yes | yes | **ready** |
| c | 1 | start at the top right (about 2 o'clock) -> anticlockwise over the top -> down the left -> round the bottom -> stop at the lower right | strokes 1 100%; start top 91%; moves left 82%, down-left 9%; anticlockwise 95% → yes | strokes 1 95%, 2 5%; start top 100%; moves left 85%, down-left 15%; anticlockwise 95% → yes | yes | **ready** |
| d | 1–2 | start at the top of the bowl, at half height -> anticlockwise round the bowl -> up to the full height -> straight down the stem | strokes 1 91%, 2 9%; start mid 86%; moves down 50%, down-left 36%; anticlockwise 100% → yes | strokes 2 45%, 1 30%; start mid 70%; moves down 35%, left 35%; anticlockwise 85% → yes | yes | **ready** |
| e | 1 | start in the middle at the left -> straight across to the right -> anticlockwise up and over the top -> down the left -> round the bottom -> stop at the lower right | strokes 1 100%; start mid 91%; moves up-right 59%, right 41%; anticlockwise 100% → yes | strokes 1 90%, 2 10%; start mid 100%; moves right 90%, up-right 10%; anticlockwise 100% → yes | yes | **ready** |
| f | 2 | 1. start at the top right of the hook -> curve left over the top -> straight down 2. lift -> bar from left to right | strokes 1 64%, 2 36%; start mid 68%; moves up-right 45%, down 27% → **no** | strokes 2 85%, 3 15%; start top 80%; moves left 55%, up 20% → yes | yes | start only |
| g | 1–2 | start at the top right of the bowl -> anticlockwise round the bowl -> up to the top right -> straight down below the line -> hook to the left | strokes 1 86%, 2 14%; start top 91%; moves down-left 27%, down 23% → yes | strokes 1 55%, 2 35%; start top 95%; moves down-left 50%, down 30%; anticlockwise 55% → yes | yes | **ready** |
| h | 1–2 | start at the top -> straight down -> back up to half height -> over the arch -> straight down | strokes 1 100%; start top 82%; moves down 82%, up 9% → yes | strokes 2 70%, 1 25%; start top 95%; moves down 95%, up 5% → yes | yes | **ready** |
| i | 2 | 1. start at the top of the stem -> straight down 2. lift -> dot above, last | strokes 2 82%, 1 14%; start mid 45%; moves up-right 41%, down 27%; anticlockwise 55% → **no** | strokes 2 75%, 3 10%; start mid 70%; moves down 95%, up 5% → yes | yes | **ready** |
| j | 2 | 1. start at the top of the stem -> straight down below the line -> hook to the left 2. lift -> dot above, last | strokes 2 95%, 1 5%; start mid 77%; moves down 73%, up-right 18%; clockwise 68% → yes | strokes 2 95%, 5 5%; start top 80%; moves down 90%, up-left 10%; clockwise 55% → yes | yes | **ready** |
| k | 2–3 | 1. start at the top -> straight down 2. lift -> from the right at mid height slant in to the stem -> slant out to the bottom right | strokes 2 59%, 1 23%; start top 100%; moves down 91%, down-left 9% → yes | strokes 2 55%, 3 30%; start top 95%; moves down 90%, down-right 5% → yes | yes | **ready** |
| l | 1 | start at the top -> straight down | strokes 1 100%; start bottom 77%; moves up-right 86%, up 14%; anticlockwise 91% → **no** | strokes 1 100%; start top 95%; moves down 95%, up 5% → yes | yes | **ready** |
| m | 1–3 | start at the top left -> straight down -> back up -> over the first arch and down -> back up -> over the second arch and down | strokes 1 100%; start top 64%; moves down 41%, right 23% → **no** | strokes 1 35%, 2 35%; start top 95%; moves down 95%, up 5%; clockwise 55% → yes | yes | **ready** |
| n | 1–2 | start at the top left -> straight down -> back up -> over the arch -> straight down | strokes 1 100%; start top 73%; moves down 68%, up-right 18% → yes | strokes 2 65%, 1 30%; start top 100%; moves down 100% → yes | yes | **ready** |
| o | 1 | start at the top (12 to 2 o'clock) -> anticlockwise all the way round -> close at the start | strokes 1 100%; start mid 50%; moves down 45%, down-left 36%; anticlockwise 100% → yes | strokes 1 95%, 2 5%; start top 100%; moves down-left 45%, down 25%; anticlockwise 95% → yes | yes | **ready** |
| p | 1–2 | 1. start at the top left -> straight down below the line 2. back up the stem (retrace, or lift) -> clockwise round the bowl -> close on the stem | strokes 1 73%, 2 27%; start top 68%; moves down 86%, up-right 9%; clockwise 64% → yes | strokes 2 80%, 1 10%; start top 95%; moves down 90%, down-left 5%; clockwise 90% → yes | yes | **ready** |
| q | 1–2 | start at the top right of the bowl -> anticlockwise round the bowl -> up to the top right -> straight down below the line | strokes 2 73%, 1 27%; start top 100%; moves down-left 50%, left 14%; anticlockwise 95% → yes | strokes 2 70%, 1 25%; start top 100%; moves left 60%, down-left 25%; anticlockwise 85% → yes | yes | **ready** |
| r | 1–2 | start at the top left -> straight down -> back up -> short arch to the right | strokes 1 91%, 2 9%; start top 77%; moves down 86%, up 9% → yes | strokes 2 65%, 1 25%; start top 100%; moves down 100% → yes | yes | **ready** |
| s | 1 | start at the top right -> curve left over the top -> swing right through the middle -> round the bottom to the left | strokes 1 100%; start top 86%; moves left 68%, down-left 14% → yes | strokes 1 90%, 2 10%; start top 95%; moves left 85%, down-left 10% → yes | yes | **ready** |
| t | 2 | 1. start at the top -> straight down -> small curve to the right at the foot 2. lift -> bar from left to right, last | strokes 2 91%, 1 9%; start top 82%; moves down 50%, down-left 32%; anticlockwise 59% → yes | strokes 2 100%; start top 95%; moves down 95%, right 5% → yes | yes | **ready** |
| u | 1–2 | start at the top left -> down -> round the bottom -> up to the top right -> straight down | strokes 1 100%; start top 64%; moves down 64%, up-right 32%; anticlockwise 82% → yes | strokes 1 90%, 2 5%; start top 95%; moves down 100%; anticlockwise 70% → yes | yes | **ready** |
| v | 1–2 | start at the top left -> slant down to the bottom -> slant up to the top right, no lift | strokes 1 100%; start top 64%; moves down 68%, down-right 9%; anticlockwise 55% → yes | strokes 1 75%, 2 25%; start top 90%; moves down-right 50%, down 45% → yes | yes | **ready** |
| w | 1–2 | start at the top left -> down, up, down, up, no lift | strokes 1 82%, 2 18%; start top 55%; moves down 77%, down-right 14%; anticlockwise 59% → yes | strokes 1 70%, 2 15%; start top 95%; moves down 60%, down-right 30% → yes | yes | **ready** |
| x | 2 | 1. start at the top left -> slant down to the bottom right 2. lift -> start at the top right -> slant down to the bottom left | strokes 2 100%; start top 86%; moves down-right 32%, down 23% → yes | strokes 2 90%, 3 10%; start top 100%; moves down-right 65%, down-left 25% → yes | yes | **ready** |
| y | 1–2 | 1. start at the top left -> slant down to the middle 2. lift -> start at the top right -> slant down through the end of the first stroke to the bottom left | strokes 1 77%, 2 23%; start top 95%; moves down-right 45%, down 18% → yes | strokes 2 95%, 3 5%; start top 100%; moves down-right 60%, down 25% → yes | yes | **ready** |
| z | 1 | start at the top left -> right along the top -> slant down to the bottom left -> right along the bottom | strokes 2 82%, 1 18%; start top 95%; moves right 73%, down-right 23% → yes | strokes 1 95%, 4 5%; start top 100%; moves right 100% → yes | yes | start only |

### Latin capitals

| | Pen-downs | Default path | UJI (Spain) | Omniglot | Arrows font agrees on start | Ready |
|---|---|---|---|---|---|---|
| A | 2–3 | 1. start at the top -> slant down to the bottom left 2. lift -> back to the top -> slant down to the bottom right 3. lift -> bar from left to right | strokes 2 68%, 1 32%; start bottom 50%; moves up 41%, down 32% → **no** | – | yes | no |
| B | 1–2 | 1. start at the top left -> straight down 2. back to the top (lift, or retrace the stem) -> clockwise round the upper bowl to the middle of the stem -> clockwise round the lower bowl to the foot | strokes 1 73%, 2 27%; start top 86%; moves down 95%, down-left 5%; clockwise 73% → yes | strokes 2 75%, 1 10%; start top 95%; moves down 95%, up 5%; clockwise 80% (small в) → yes | yes | **ready** |
| C | 1 | start at the top right (about 2 o'clock) -> anticlockwise over the top -> down the left -> round the bottom -> stop at the lower right | strokes 1 100%; start top 95%; moves left 68%, down-left 23%; anticlockwise 86% → yes | strokes 1 95%, 3 5%; start top 90%; moves left 75%, down-left 15%; anticlockwise 100% (small с) → yes | yes | **ready** |
| D | 1–2 | 1. start at the top left -> straight down 2. back to the top (lift, or retrace) -> clockwise round to the foot of the stem | strokes 1 68%, 2 32%; start top 95%; moves down 95%, down-left 5%; clockwise 59% → yes | – | yes | start only |
| E | 3–4 | 1. start at the top left -> straight down 2. lift -> top bar from left to right 3. lift -> middle bar from left to right 4. lift -> bottom bar from left to right | strokes 3 73%, 1 27%; start top 86%; moves down 73%, down-left 14%; anticlockwise 50% → yes | – | yes | start only |
| F | 2–3 | 1. start at the top left -> straight down 2. lift -> top bar from left to right 3. lift -> middle bar from left to right | strokes 3 50%, 2 41%; start top 77%; moves down 86%, down-left 14% → yes | – | yes | start only |
| G | 1–2 | start at the top right -> anticlockwise round to the lower right -> up -> short bar in to the left | strokes 1 91%, 2 9%; start top 100%; moves down-left 64%, left 36%; anticlockwise 91% → yes | – | yes | start only |
| H | 2–3 | 1. start at the top left -> straight down 2. lift -> top right -> straight down 3. lift -> bar from left to right | strokes 2 45%, 3 36%; start top 100%; moves down 100%; anticlockwise 45% → yes | strokes 3 100%; start top 90%; moves down 90%, right 10% (small н) → yes | yes | **ready** |
| I | 1–3 | 1. start at the top -> straight down 2. only if the model has bars: top bar from left to right 3. bottom bar from left to right | strokes 1 55%, 3 32%; start top 100%; moves down 73%, down-left 14% → yes | – | yes | start only |
| J | 1–2 | 1. start at the top -> straight down -> hook to the left 2. only if the model has a top bar: from left to right | strokes 1 68%, 2 32%; start top 91%; moves right 64%, down 32%; clockwise 55% → yes | – | yes | start only |
| K | 2–3 | 1. start at the top left -> straight down 2. lift -> from the top right slant in to the middle of the stem -> slant out to the bottom right | strokes 2 68%, 3 18%; start top 100%; moves down 91%, down-left 9%; anticlockwise 45% → yes | strokes 3 65%, 2 25%; start top 100%; moves down 100% (small к) → yes | yes | **ready** |
| L | 1 | start at the top left -> straight down -> right along the line, no lift | strokes 1 100%; start top 100%; moves down 73%, down-left 18% → yes | – | yes | start only |
| M | 1–2 | 1. start at the top left -> straight down 2. back to the top left (lift, or retrace) -> slant down to the middle -> slant up to the top right -> straight down | strokes 1 100%; start top 45%; moves down 55%, up 23% → **no** | strokes 1 55%, 2 20%; start bottom 65%; moves up 60%, down 35% (small м) → **no** | **no** | no |
| N | 1–3 | 1. start at the top left -> straight down 2. back to the top left (lift, or retrace) -> slant down to the bottom right -> straight up | strokes 1 100%; start top 55%; moves down 64%, up 18% → **no** | – | **no** | no |
| O | 1 | start at the top (12 to 2 o'clock) -> anticlockwise all the way round -> close at the start | strokes 1 100%; start top 82%; moves down-left 68%, down 32%; anticlockwise 100% → yes | strokes 1 95%, 2 5%; start top 90%; moves down-left 50%, left 20%; anticlockwise 90% (small о) → yes | yes | **ready** |
| P | 1–2 | 1. start at the top left -> straight down 2. back to the top (lift, or retrace) -> clockwise round the bowl to the middle of the stem | strokes 1 68%, 2 32%; start mid 55%; moves down 91%, down-left 9%; clockwise 68% → yes | strokes 2 70%, 3 15%; start top 95%; moves down 95%, up 5%; clockwise 85% (small р) → yes | yes | **ready** |
| Q | 2 | 1. start at the top (12 to 2 o'clock) -> anticlockwise all the way round -> close at the start 2. lift -> short tail from inside the bowl down to the right | strokes 2 86%, 1 14%; start top 68%; moves down-left 64%, down 23%; anticlockwise 100% → yes | – | yes | start only |
| R | 1–2 | 1. start at the top left -> straight down 2. back to the top (lift, or retrace) -> clockwise round the bowl to the middle of the stem -> slant down to the bottom right | strokes 1 73%, 2 27%; start top 73%; moves down 91%, down-left 5% → yes | – | yes | start only |
| S | 1 | start at the top right -> curve left over the top -> swing right through the middle -> round the bottom to the left | strokes 1 100%; start top 95%; moves left 82%, down-left 14% → yes | – | yes | start only |
| T | 2 | 1. start at the top centre -> straight down 2. lift -> bar along the top from left to right | strokes 2 82%, 1 18%; start top 86%; moves down 68%, right 27% → yes | strokes 2 90%, 3 10%; start top 100%; moves right 70%, down 30% (small т) → yes | yes | start only |
| U | 1 | start at the top left -> down -> round the bottom -> up to the top right | strokes 1 100%; start top 91%; moves down 82%, down-left 18%; anticlockwise 86% → yes | – | yes | start only |
| V | 1–2 | start at the top left -> slant down to the bottom -> slant up to the top right, no lift | strokes 1 100%; start top 95%; moves down 100% → yes | – | yes | start only |
| W | 1–2 | start at the top left -> down, up, down, up, no lift | strokes 1 73%, 2 27%; start top 73%; moves down 86%, down-right 14% → yes | – | yes | start only |
| X | 2 | 1. start at the top left -> slant down to the bottom right 2. lift -> start at the top right -> slant down to the bottom left | strokes 2 100%; start top 91%; moves down-left 45%, down-right 27% → yes | strokes 2 95%, 6 5%; start top 95%; moves down-right 65%, down 15% (small х) → yes | yes | **ready** |
| Y | 1–3 | 1. start at the top left -> slant down to the middle 2. lift -> start at the top right -> slant down to the middle 3. straight down to the line | strokes 1 64%, 2 36%; start top 100%; moves down-right 73%, down 18% → yes | strokes 2 95%, 3 5%; start top 95%; moves down-right 60%, down 30% (small у) → yes | yes | **ready** |
| Z | 1 | start at the top left -> right along the top -> slant down to the bottom left -> right along the bottom | strokes 2 86%, 1 14%; start top 100%; moves right 95%, up-right 5% → yes | – | yes | start only |

### Digits

| | Pen-downs | Default path | UJI (Spain) | Omniglot | Arrows font agrees on start | Ready |
|---|---|---|---|---|---|---|
| 0 | 1 | start at the top (12 to 2 o'clock) -> anticlockwise all the way round -> close at the start | strokes 1 95%, 2 5%; start top 100%; moves down 50%, down-left 45%; anticlockwise 100% → yes<br>Pendigits: start top 78%; moves down-left 48%, down 32%; anticlockwise 99% → yes | – | yes | start only |
| 1 | 1 | start at the top -> straight down | strokes 1 100%; start mid 77%; moves up-right 77%, down 14% → **no**<br>Pendigits: start mid 84%; moves up-right 47%, right 41% → **no** | – | yes | no |
| 2 | 1 | start at the top left -> clockwise over the top -> slant down to the bottom left -> right along the line | strokes 1 100%; start top 77%; moves right 77%, down-right 9% → yes<br>Pendigits: start top 60%; moves up-right 53%, right 26% → yes | – | yes | start only |
| 3 | 1 | start at the top left -> clockwise round the upper curve to the middle -> clockwise round the lower curve -> stop at the bottom left | strokes 1 100%; start top 100%; moves right 73%, down-right 23%; clockwise 82% → yes<br>Pendigits: start top 90%; moves right 52%, up-right 40%; clockwise 98% → yes | – | yes | start only |
| 4 | 1–2 | 1. start at the top -> slant down to the left -> right across 2. lift -> straight down through the bar | strokes 2 55%, 1 45%; start top 100%; moves down 64%, down-left 36%; anticlockwise 59% → yes<br>Pendigits: start top 100%; moves down-left 54%, down 23%; anticlockwise 61% → yes | – | yes | start only |
| 5 | 1–2 | 1. start at the top left -> straight down -> clockwise round the belly to the bottom left 2. lift -> top bar from left to right, last | strokes 2 73%, 1 27%; start top 100%; moves down 41%, right 27% → **no**<br>Pendigits: start top 95%; moves down 30%, right 22%; clockwise 79% → **no** | – | **no** | no |
| 6 | 1 | start at the top right -> curve down the left side -> anticlockwise round the bottom -> up and close the loop | strokes 1 100%; start top 100%; moves down-left 77%, left 23%; anticlockwise 100% → yes<br>Pendigits: start top 100%; moves left 65%, down-left 30%; anticlockwise 100% → yes | – | yes | start only |
| 7 | 1–2 | start at the top left -> right along the top -> slant down to the bottom | strokes 2 100%; start top 100%; moves right 91%, down-right 5% → yes<br>Pendigits: start top 97%; moves right 84%, up-right 11%; clockwise 84% → yes | – | **no** | start only |
| 8 | 1 | start at the top right -> left over the top (an S) -> down through the middle -> round the bottom -> back up through the middle to the start | strokes 1 100%; start top 64%; moves down 36%, up-right 18% → **no**<br>Pendigits: start top 66%; moves left 34%, down-left 12% → **no** | – | yes | no |
| 9 | 1 | start at the top right -> anticlockwise round the bowl -> up to the start -> straight down | strokes 1 100%; start top 91%; moves left 50%, down-left 27%; anticlockwise 73% → yes<br>Pendigits: start top 69%; moves left 44%, right 14% → **no** | – | yes | start only |

### Cyrillic small print letters

| | Pen-downs | Default path | UJI (Spain) | Omniglot | Arrows font agrees on start | Ready |
|---|---|---|---|---|---|---|
| а | 1–2 | 1. two-storey shape of the print model: start at the top left of the hook -> over the top -> straight down the right side 2. lift -> bowl: from the stem at half height anticlockwise round and back to the stem | – | strokes 2 80%, 1 15%; start top 85%; moves right 65%, up-right 30%; anticlockwise 65% → yes | – | no |
| б | 1 | start at the right end of the flag -> left along the flag -> down the left side -> anticlockwise round the bowl -> close | strokes 1 100%; start top 100%; moves down-left 77%, left 23%; anticlockwise 100% (as 6) → yes<br>Pendigits: start top 100%; moves left 65%, down-left 30%; anticlockwise 100% (as 6) → yes | strokes 1 100%; start top 100%; moves down-left 90%, down 5%; anticlockwise 100% → yes | yes (as 6) | **ready** (twin) |
| в | 1–2 | 1. start at the top left -> straight down 2. back to the top (lift, or retrace the stem) -> clockwise round the upper bowl to the middle of the stem -> clockwise round the lower bowl to the foot | strokes 1 73%, 2 27%; start top 86%; moves down 95%, down-left 5%; clockwise 73% (as B) → yes | strokes 2 75%, 1 10%; start top 95%; moves down 95%, up 5%; clockwise 80% → yes | yes (as B) | **ready** (twin) |
| г | 1–2 | 1. start at the top left -> straight down 2. lift -> top bar from left to right | – | strokes 2 60%, 1 40%; start top 80%; moves down 45%, left 20% → **no** | – | no |
| д | 2–6 | 1. left side: from the top slant down to the left 2. lift -> from the top right along the roof -> straight down the right side 3. lift -> base bar from left to right 4. lift -> left foot, down 5. lift -> right foot, down | – | strokes 2 40%, 6 20%; start bottom 55%; moves up 35%, right 30% → yes | – | no |
| е | 1 | start in the middle at the left -> straight across to the right -> anticlockwise up and over the top -> down the left -> round the bottom -> stop at the lower right | strokes 1 100%; start mid 91%; moves up-right 59%, right 41%; anticlockwise 100% (as e) → yes | strokes 1 95%, 2 5%; start mid 95%; moves right 80%, up-right 20%; anticlockwise 100% → yes | yes (as e) | **ready** (twin) |
| ё | 3 | 1. start in the middle at the left -> straight across to the right -> anticlockwise up and over the top -> down the left -> round the bottom -> stop at the lower right 2. left dot, after the body 3. right dot | strokes 1 100%; start mid 91%; moves up-right 59%, right 41%; anticlockwise 100% (as e) → yes | strokes 3 70%, 4 20%; start mid 90%; moves right 80%, up-right 10%; anticlockwise 100% → yes | yes (as e) | start only |
| ж | 3–5 | 1. middle stem first: top -> straight down 2. lift -> left side: from the top left in to the middle -> out to the bottom left 3. lift -> right side: from the top right in to the middle -> out to the bottom right | – | strokes 3 55%, 4 25%; start top 95%; moves down 60%, down-right 35% → yes | – | no |
| з | 1 | start at the top left -> clockwise round the upper curve to the middle -> clockwise round the lower curve -> stop at the bottom left | strokes 1 100%; start top 100%; moves right 73%, down-right 23%; clockwise 82% (as 3) → yes<br>Pendigits: start top 90%; moves right 52%, up-right 40%; clockwise 98% (as 3) → yes | strokes 1 95%, 2 5%; start top 100%; moves right 80%, down-right 20%; clockwise 100% → yes | yes (as 3) | **ready** (twin) |
| и | 1–3 | 1. start at the top left -> straight down 2. slant up to the top right 3. straight down | – | strokes 1 70%, 3 20%; start top 95%; moves down 95%, up 5% → yes | – | no |
| й | 2–4 | 1. as и: start at the top left -> straight down 2. slant up to the top right 3. straight down 4. lift -> the short mark above last, a small cup from left to right | – | strokes 2 55%, 4 25%; start mid 70%; moves down 90%, down-right 10% → yes | – | no |
| к | 2–3 | 1. start at the top left -> straight down 2. lift -> from the top right slant in to the middle of the stem -> slant out to the bottom right | strokes 2 68%, 3 18%; start top 100%; moves down 91%, down-left 9%; anticlockwise 45% (as K) → yes | strokes 3 65%, 2 25%; start top 100%; moves down 100% → yes | yes (as K) | **ready** (twin) |
| л | 1–3 | 1. start at the top -> slant down the left side to the foot 2. lift -> from the top right along the roof -> straight down | – | strokes 1 50%, 2 35%; start bottom 55%; moves up-right 50%, right 40% → yes | – | no |
| м | 1–2 | 1. start at the top left -> straight down 2. back to the top left (lift, or retrace) -> slant down to the middle -> slant up to the top right -> straight down | strokes 1 100%; start top 45%; moves down 55%, up 23% (as M) → **no** | strokes 1 55%, 2 20%; start bottom 65%; moves up 60%, down 35% → **no** | **no** (as M) | no |
| н | 2–3 | 1. start at the top left -> straight down 2. lift -> top right -> straight down 3. lift -> bar from left to right | strokes 2 45%, 3 36%; start top 100%; moves down 100%; anticlockwise 45% (as H) → yes | strokes 3 100%; start top 90%; moves down 90%, right 10% → yes | yes (as H) | **ready** (twin) |
| о | 1 | start at the top (12 to 2 o'clock) -> anticlockwise all the way round -> close at the start | strokes 1 100%; start top 82%; moves down-left 68%, down 32%; anticlockwise 100% (as O) → yes | strokes 1 95%, 2 5%; start top 90%; moves down-left 50%, left 20%; anticlockwise 90% → yes | yes (as O) | **ready** (twin) |
| п | 1–3 | 1. start at the top left -> straight down 2. lift -> from the top left right along the roof -> straight down | – | strokes 2 45%, 1 30%; start top 70%; moves down 35%, right 35% → yes | – | no |
| р | 1–2 | 1. start at the top left -> straight down below the line 2. back up the stem (retrace, or lift) -> clockwise round the bowl -> close on the stem | strokes 1 73%, 2 27%; start top 68%; moves down 86%, up-right 9%; clockwise 64% (as p) → yes | strokes 2 70%, 3 15%; start top 95%; moves down 95%, up 5%; clockwise 85% → yes | yes (as p) | **ready** (twin) |
| с | 1 | start at the top right (about 2 o'clock) -> anticlockwise over the top -> down the left -> round the bottom -> stop at the lower right | strokes 1 100%; start top 95%; moves left 68%, down-left 23%; anticlockwise 86% (as C) → yes | strokes 1 95%, 3 5%; start top 90%; moves left 75%, down-left 15%; anticlockwise 100% → yes | yes (as C) | **ready** (twin) |
| т | 2 | 1. start at the top centre -> straight down 2. lift -> bar along the top from left to right | strokes 2 82%, 1 18%; start top 86%; moves down 68%, right 27% (as T) → yes | strokes 2 90%, 3 10%; start top 100%; moves right 70%, down 30% → yes | yes (as T) | start only |
| у | 1–2 | 1. start at the top left -> slant down to the middle 2. lift -> start at the top right -> slant down through the end of the first stroke to the bottom left | strokes 1 77%, 2 23%; start top 95%; moves down-right 45%, down 18% (as y) → yes | strokes 2 95%, 3 5%; start top 95%; moves down-right 60%, down 30% → yes | yes (as y) | **ready** (twin) |
| ф | 2–3 | 1. ring first: anticlockwise from the top 2. lift -> stem from the top straight down through the ring | – | strokes 2 80%, 3 15%; start top 60%; moves down 50%, down-left 40%; anticlockwise 90% → yes | – | no |
| х | 2 | 1. start at the top left -> slant down to the bottom right 2. lift -> start at the top right -> slant down to the bottom left | strokes 2 100%; start top 91%; moves down-left 45%, down-right 27% (as X) → yes | strokes 2 95%, 6 5%; start top 95%; moves down-right 65%, down 15% → yes | yes (as X) | **ready** (twin) |
| ц | 2–3 | 1. start at the top left -> straight down -> right along the line 2. lift -> right stem from the top straight down 3. the small tail last: a short step right and down | – | strokes 2 55%, 3 25%; start top 90%; moves down 90%, right 10% → yes | – | no |
| ч | 1–2 | 1. start at the top left -> down -> curve right at half height 2. lift -> right stem from the top straight down | – | strokes 2 60%, 1 40%; start top 100%; moves down 95%, down-right 5% → yes | – | no |
| ш | 1–4 | 1. start at the top left -> straight down -> right along the line 2. lift -> middle stem from the top down 3. lift -> right stem from the top down | – | strokes 2 50%, 4 25%; start top 75%; moves down 80%, right 20% → yes | – | no |
| щ | 2–5 | 1. as ш: start at the top left -> straight down -> right along the line 2. lift -> middle stem from the top down 3. lift -> right stem from the top down 4. the small tail last | – | strokes 3 55%, 4 25%; start top 85%; moves down 90%, right 10% → yes | – | no |
| ъ | 1–2 | 1. start at the left end of the flag -> right -> straight down 2. back up to the middle (retrace, or lift) -> clockwise round the bowl to the foot | – | strokes 1 40%, 2 40%; start top 100%; moves right 55%, down-right 35%; clockwise 60% → yes | – | no |
| ы | 2–3 | 1. start at the top left -> straight down 2. back up to the middle (retrace, or lift) -> clockwise round the bowl to the foot 3. lift -> separate stem at the right, top down | – | strokes 3 55%, 2 40%; start top 100%; moves down 100%; clockwise 50% → yes | – | no |
| ь | 1–2 | 1. start at the top left -> straight down 2. back up to the middle (retrace, or lift) -> clockwise round the bowl to the foot | – | strokes 2 55%, 1 45%; start top 100%; moves down 100%; clockwise 50% → yes | – | no |
| э | 2 | 1. start at the top left -> clockwise over the top -> down the right -> round to the bottom left 2. lift -> middle bar from left to right | – | strokes 2 95%, 3 5%; start top 95%; moves right 95%, down-right 5%; clockwise 100% → yes | – | no |
| ю | 2–3 | 1. start at the top left -> straight down 2. lift -> short bar from the stem to the right 3. ring: anticlockwise from the top | – | strokes 3 75%, 4 15%; start top 95%; moves down 90%, down-left 5%; anticlockwise 70% → yes | – | no |
| я | 2–3 | 1. start at the top right -> straight down 2. lift -> from the top right anticlockwise round the bowl back to the stem 3. leg: from the bowl slant down to the bottom left | – | strokes 2 55%, 3 30%; start top 85%; moves down 85%, up 15%; anticlockwise 55% → yes | – | no |

### Cyrillic capitals

| | Pen-downs | Default path | UJI (Spain) | Omniglot | Arrows font agrees on start | Ready |
|---|---|---|---|---|---|---|
| А | 2–3 | 1. start at the top -> slant down to the bottom left 2. lift -> back to the top -> slant down to the bottom right 3. lift -> bar from left to right | strokes 2 68%, 1 32%; start bottom 50%; moves up 41%, down 32% (as A) → **no** | – | yes (as A) | no |
| Б | 2–3 | 1. start at the top left -> straight down 2. back up to the middle (retrace, or lift) -> clockwise round the bowl to the foot 3. lift -> top bar from left to right | – | – | – | no |
| В | 1–2 | 1. start at the top left -> straight down 2. back to the top (lift, or retrace the stem) -> clockwise round the upper bowl to the middle of the stem -> clockwise round the lower bowl to the foot | strokes 1 73%, 2 27%; start top 86%; moves down 95%, down-left 5%; clockwise 73% (as B) → yes | strokes 2 75%, 1 10%; start top 95%; moves down 95%, up 5%; clockwise 80% (small в) → yes | yes (as B) | **ready** (twin) |
| Г | 1–2 | 1. start at the top left -> straight down 2. lift -> top bar from left to right | – | strokes 2 60%, 1 40%; start top 80%; moves down 45%, left 20% (small г) → **no** | – | no |
| Д | 2–6 | 1. left side: from the top slant down to the left 2. lift -> from the top right along the roof -> straight down the right side 3. lift -> base bar from left to right 4. lift -> left foot, down 5. lift -> right foot, down | – | strokes 2 40%, 6 20%; start bottom 55%; moves up 35%, right 30% (small д) → yes | – | no |
| Е | 3–4 | 1. start at the top left -> straight down 2. lift -> top bar from left to right 3. lift -> middle bar from left to right 4. lift -> bottom bar from left to right | strokes 3 73%, 1 27%; start top 86%; moves down 73%, down-left 14%; anticlockwise 50% (as E) → yes | – | yes (as E) | start only |
| Ё | 5–6 | 1. start at the top left -> straight down 2. lift -> top bar from left to right 3. lift -> middle bar from left to right 4. lift -> bottom bar from left to right 5. left dot, after the body 6. right dot | strokes 3 73%, 1 27%; start top 86%; moves down 73%, down-left 14%; anticlockwise 50% (as E) → yes | – | yes (as E) | start only |
| Ж | 3–5 | 1. middle stem first: top -> straight down 2. lift -> left side: from the top left in to the middle -> out to the bottom left 3. lift -> right side: from the top right in to the middle -> out to the bottom right | – | strokes 3 55%, 4 25%; start top 95%; moves down 60%, down-right 35% (small ж) → yes | – | no |
| З | 1 | start at the top left -> clockwise round the upper curve to the middle -> clockwise round the lower curve -> stop at the bottom left | strokes 1 100%; start top 100%; moves right 73%, down-right 23%; clockwise 82% (as 3) → yes<br>Pendigits: start top 90%; moves right 52%, up-right 40%; clockwise 98% (as 3) → yes | strokes 1 95%, 2 5%; start top 100%; moves right 80%, down-right 20%; clockwise 100% (small з) → yes | yes (as 3) | **ready** (twin) |
| И | 1–3 | 1. start at the top left -> straight down 2. slant up to the top right 3. straight down | – | strokes 1 70%, 3 20%; start top 95%; moves down 95%, up 5% (small и) → yes | – | no |
| Й | 2–4 | 1. as и: start at the top left -> straight down 2. slant up to the top right 3. straight down 4. lift -> the short mark above last, a small cup from left to right | – | strokes 2 55%, 4 25%; start mid 70%; moves down 90%, down-right 10% (small й) → yes | – | no |
| К | 2–3 | 1. start at the top left -> straight down 2. lift -> from the top right slant in to the middle of the stem -> slant out to the bottom right | strokes 2 68%, 3 18%; start top 100%; moves down 91%, down-left 9%; anticlockwise 45% (as K) → yes | strokes 3 65%, 2 25%; start top 100%; moves down 100% (small к) → yes | yes (as K) | **ready** (twin) |
| Л | 1–3 | 1. start at the top -> slant down the left side to the foot 2. lift -> from the top right along the roof -> straight down | – | strokes 1 50%, 2 35%; start bottom 55%; moves up-right 50%, right 40% (small л) → yes | – | no |
| М | 1–2 | 1. start at the top left -> straight down 2. back to the top left (lift, or retrace) -> slant down to the middle -> slant up to the top right -> straight down | strokes 1 100%; start top 45%; moves down 55%, up 23% (as M) → **no** | strokes 1 55%, 2 20%; start bottom 65%; moves up 60%, down 35% (small м) → **no** | **no** (as M) | no |
| Н | 2–3 | 1. start at the top left -> straight down 2. lift -> top right -> straight down 3. lift -> bar from left to right | strokes 2 45%, 3 36%; start top 100%; moves down 100%; anticlockwise 45% (as H) → yes | strokes 3 100%; start top 90%; moves down 90%, right 10% (small н) → yes | yes (as H) | **ready** (twin) |
| О | 1 | start at the top (12 to 2 o'clock) -> anticlockwise all the way round -> close at the start | strokes 1 100%; start top 82%; moves down-left 68%, down 32%; anticlockwise 100% (as O) → yes | strokes 1 95%, 2 5%; start top 90%; moves down-left 50%, left 20%; anticlockwise 90% (small о) → yes | yes (as O) | **ready** (twin) |
| П | 1–3 | 1. start at the top left -> straight down 2. lift -> from the top left right along the roof -> straight down | – | strokes 2 45%, 1 30%; start top 70%; moves down 35%, right 35% (small п) → yes | – | no |
| Р | 1–2 | 1. start at the top left -> straight down 2. back to the top (lift, or retrace) -> clockwise round the bowl to the middle of the stem | strokes 1 68%, 2 32%; start mid 55%; moves down 91%, down-left 9%; clockwise 68% (as P) → yes | strokes 2 70%, 3 15%; start top 95%; moves down 95%, up 5%; clockwise 85% (small р) → yes | yes (as P) | **ready** (twin) |
| С | 1 | start at the top right (about 2 o'clock) -> anticlockwise over the top -> down the left -> round the bottom -> stop at the lower right | strokes 1 100%; start top 95%; moves left 68%, down-left 23%; anticlockwise 86% (as C) → yes | strokes 1 95%, 3 5%; start top 90%; moves left 75%, down-left 15%; anticlockwise 100% (small с) → yes | yes (as C) | **ready** (twin) |
| Т | 2 | 1. start at the top centre -> straight down 2. lift -> bar along the top from left to right | strokes 2 82%, 1 18%; start top 86%; moves down 68%, right 27% (as T) → yes | strokes 2 90%, 3 10%; start top 100%; moves right 70%, down 30% (small т) → yes | yes (as T) | start only |
| У | 1–2 | 1. start at the top left -> slant down to the middle 2. lift -> start at the top right -> slant down through the end of the first stroke to the bottom left | strokes 1 77%, 2 23%; start top 95%; moves down-right 45%, down 18% (as y) → yes | strokes 2 95%, 3 5%; start top 95%; moves down-right 60%, down 30% (small у) → yes | yes (as y) | **ready** (twin) |
| Ф | 2–3 | 1. ring first: anticlockwise from the top 2. lift -> stem from the top straight down through the ring | – | strokes 2 80%, 3 15%; start top 60%; moves down 50%, down-left 40%; anticlockwise 90% (small ф) → yes | – | no |
| Х | 2 | 1. start at the top left -> slant down to the bottom right 2. lift -> start at the top right -> slant down to the bottom left | strokes 2 100%; start top 91%; moves down-left 45%, down-right 27% (as X) → yes | strokes 2 95%, 6 5%; start top 95%; moves down-right 65%, down 15% (small х) → yes | yes (as X) | **ready** (twin) |
| Ц | 2–3 | 1. start at the top left -> straight down -> right along the line 2. lift -> right stem from the top straight down 3. the small tail last: a short step right and down | – | strokes 2 55%, 3 25%; start top 90%; moves down 90%, right 10% (small ц) → yes | – | no |
| Ч | 1–2 | 1. start at the top left -> down -> curve right at half height 2. lift -> right stem from the top straight down | – | strokes 2 60%, 1 40%; start top 100%; moves down 95%, down-right 5% (small ч) → yes | – | no |
| Ш | 1–4 | 1. start at the top left -> straight down -> right along the line 2. lift -> middle stem from the top down 3. lift -> right stem from the top down | – | strokes 2 50%, 4 25%; start top 75%; moves down 80%, right 20% (small ш) → yes | – | no |
| Щ | 2–5 | 1. as ш: start at the top left -> straight down -> right along the line 2. lift -> middle stem from the top down 3. lift -> right stem from the top down 4. the small tail last | – | strokes 3 55%, 4 25%; start top 85%; moves down 90%, right 10% (small щ) → yes | – | no |
| Ъ | 1–2 | 1. start at the left end of the flag -> right -> straight down 2. back up to the middle (retrace, or lift) -> clockwise round the bowl to the foot | – | strokes 1 40%, 2 40%; start top 100%; moves right 55%, down-right 35%; clockwise 60% (small ъ) → yes | – | no |
| Ы | 2–3 | 1. start at the top left -> straight down 2. back up to the middle (retrace, or lift) -> clockwise round the bowl to the foot 3. lift -> separate stem at the right, top down | – | strokes 3 55%, 2 40%; start top 100%; moves down 100%; clockwise 50% (small ы) → yes | – | no |
| Ь | 1–2 | 1. start at the top left -> straight down 2. back up to the middle (retrace, or lift) -> clockwise round the bowl to the foot | – | strokes 2 55%, 1 45%; start top 100%; moves down 100%; clockwise 50% (small ь) → yes | – | no |
| Э | 2 | 1. start at the top left -> clockwise over the top -> down the right -> round to the bottom left 2. lift -> middle bar from left to right | – | strokes 2 95%, 3 5%; start top 95%; moves right 95%, down-right 5%; clockwise 100% (small э) → yes | – | no |
| Ю | 2–3 | 1. start at the top left -> straight down 2. lift -> short bar from the stem to the right 3. ring: anticlockwise from the top | – | strokes 3 75%, 4 15%; start top 95%; moves down 90%, down-left 5%; anticlockwise 70% (small ю) → yes | – | no |
| Я | 2–3 | 1. start at the top right -> straight down 2. lift -> from the top right anticlockwise round the bowl back to the stem 3. leg: from the bowl slant down to the bottom left | – | strokes 2 55%, 3 30%; start top 85%; moves down 85%, up 15%; anticlockwise 55% (small я) → yes | – | no |

### Letters with marks, and ¿ ¡

No pen data and no opened source covers ñ, á é í ó ú ü, à è ù, â ê î ô û, ë ï ÿ, ç, œ, ¿ or ¡. `ductus.json` holds them with `ready: false` and these assumptions:

- **Base letter first, mark last.** This follows the dot of i and j and the dots of ё in the pen data, and it is what every school is said to teach (background).
- An accent replaces the dot of i (í, î, ï).
- **Direction of the accents is assumed**: acute from its top down to the left, grave from its top down to the right, circumflex and tilde from left to right.
- **œ**: o, then e from where they touch. Whether the pen lifts is not known.
- **¿ and ¡**: dot first, then the body downward, is assumed from the top-down rule. Spanish writers may just as well write the body first. The larger UJI set has exactly these characters and would settle it.

Capitals with accents (É, À, Ç, Ñ, Œ) follow the same rule and are not listed separately.

## 4. Where sources disagree

| Topic | Versions | Default and reason |
|---|---|---|
| **Lift or retrace** (b d h m n p r a g q, B D P R) | One stroke with a retrace: 73 to 100% of UJI. Stem, lift, bowl or arch: 65 to 85% of Omniglot. | One stroke, because it becomes the cursive movement later. A lift is never a fault (`may_merge_with_next`). |
| **Capital M and N** | Start top left, pull down, then the diagonals: 55 and 64% of UJI; US programmes (background). Start bottom left, push up, one zigzag: the Victorian arrows font, 65% of Omniglot for м, a quarter of UJI. | Top left, because it keeps the top-down rule that every other letter follows. Not ready; show only. |
| **Capital A** | Apex first, two strokes down, then the bar: Victorian font. Bottom left, up and down in one stroke, then the bar: half of UJI. | Apex first. Not ready; show only. |
| **T and Cyrillic Т т** | Stem, then bar: about two thirds of UJI, Victorian font. Bar, then stem: about two thirds of Omniglot for т. | Stem first. Accept both orders. |
| **x, X, х** | Left-to-right diagonal first: about 65% of Omniglot. UJI is split evenly. | Left-to-right first. Accept both. |
| **H and Cyrillic Н н** | Stem, stem, bar against stem, bar, stem: 9 to 8 in Omniglot. | Stem, stem, bar. Accept both. |
| **E** | Stem, top, middle, bottom (US programmes, background) against an L first, then middle, then top (most UJI writers who use three strokes). | Stem, top, middle, bottom. Show only. |
| **y** | A v with a tail, two strokes: 95% of Omniglot. A u with a descender, one stroke: 77% of UJI, Victorian font. Two shapes. | Follow the font: Kalam and NotoSans draw the v shape. |
| **1** | Plain downstroke: Kalam, Victorian font. Upstroke flag first, one stroke: 77% of UJI, 88% of Pendigits. Two shapes. | Follow the font. Never judge the start of 1. |
| **7** | Start at the left end of the top: 95% of UJI, 98% of Pendigits. The Victorian arrows font puts the start dot at the right end of the bar, which no writer does. Bar through the stem: all 22 Spanish samples. | Left to right. Treat the font's arrow as an error. Show the bar as a variant for Spanish and French. |
| **5** | Down and round, bar last: the largest group of UJI, a little under half. Bar first: about a fifth of UJI. Bar first from its right end, one stroke: Victorian font. | Bar last. Show only. |
| **0** | Anticlockwise: 100% of UJI, 99% of Pendigits. Clockwise: the Victorian arrows font. | Anticlockwise. |
| **4** | Open, two strokes: 55% of UJI. Closed, one stroke: 45%. | Follow the font. |
| **8** | No common start or direction in either dataset. | Start top right, S first. Show only. |
| **z, Z** | Plain: Omniglot, both fonts. With a bar: 82 and 86% of UJI. | Plain. Offer the bar as a variant for Spanish and French. |
| **J, I** | With or without top bar; J's bar first in 64% of UJI. | Follow the font. |
| **Cyrillic г, п, л** | From the top, two strokes, against one stroke pushed up from the bottom left: Omniglot splits about evenly. | From the top. Not ready. |
| **Cyrillic д, ж, ш, щ** | No order reaches a third of the Omniglot writers. | A guess from the rules of §2. Not ready. |

## 5. Allographs: the shapes to accept

`playwrite` means the country recipe in Playwrite's `models-all.csv`; "Wikipedia" means *Regional handwriting variation*, where most claims are uncited.

| Letter | Accepted shapes | Where | Source |
|---|---|---|---|
| a | One-storey ɑ (handwriting everywhere) against two-storey a (print type) | The school models all use ɑ | Playwrite recipes list one a shape for all 53 models; pen data |
| g | Open-tail g (handwriting) against looptail g (print type, read only); straight descender | Polish hands, straight | Wikipedia; pen data |
| b | Closed bowl; open b; cursive b from the line | Open b: Victoria | edu-arrows; UJI |
| f | Print f on the line; f with a descender or loop | Loop: Spain (most UJI writers), French and Latin American cursive | UJI; Playwrite (`f.ful`, `f.mrr`, `f.mlp`) |
| k | Two or three strokes; one stroke with a loop | Loop: England, US modern, Victoria | Playwrite (`k.ful`, `k.lop`); edu-arrows |
| p | Stem from x-height; stem rising above the bowl | France | Wikipedia |
| q | Plain; tail flicked right; bar across the descender | Flick: North America, New Zealand. Bar: Europe; 73% of the Spanish UJI writers | Wikipedia; Playwrite (`q.mod_nz`); UJI |
| r | Arch r; cursive r with a shoulder | | Playwrite (`r.ful`, `r.cnt`) |
| t | Curved foot; straight foot; bar crossing or sitting on top | | pen data |
| y | v with a tail; u with a descender | u shape: Spain, Australia | UJI; edu-arrows |
| z | Plain; barred; with a descender | Bar: Italy, Germany, Spain. Descender or loop: France, US cursive | Wikipedia; UJI |
| G, U | Plain; with a stem on the right | Stem: Australia, New Zealand | Playwrite (`G_locl.au`, `U_locl.au`); edu-arrows |
| I, J | Plain stroke; with bars | | UJI; fonts |
| M, N | Pulled down from the top; pushed up from the bottom | Bottom start: Victoria | edu-arrows; UJI |
| Z | Plain; barred | As z | Wikipedia; UJI |
| 0 | Plain; slashed | Slash: Germany, technical writing | Wikipedia |
| 1 | Plain stroke; with a flag; with flag and foot | Flag: continental Europe, Turkey | UJI; Pendigits; Wikipedia |
| 2 | Plain; with a loop at the foot | Older US, German and Austrian teaching | Wikipedia |
| 4 | Open; closed | | UJI |
| 7 | Plain; barred | Bar: continental Europe; all Spanish UJI samples | UJI; Wikipedia |
| 9 | Straight stem; hooked foot; curved stem | Hook: parts of Europe | Wikipedia |
| Cyrillic а, е, о, р, с, у, х | Written as the Latin letters of the same shape | | shape |
| Cyrillic т | Print т (a small T) against cursive т (looks like Latin m, sometimes with a line above). Russians writing fast by hand use either. | | Wikipedia (Russian cursive) |
| Cyrillic д | Print д (roof on two feet) against handwritten д (like Latin g, or like ∂) and capital Д (like Latin D) | | Wikipedia (Russian cursive) |
| Cyrillic г | Print г against cursive г (a mirrored s shape) | | background |
| Cyrillic и, п | Print и and п against cursive и (like Latin u) and п (like Latin n) | | Wikipedia (Russian cursive) |
| Cyrillic ш | Print ш against cursive ш (like Latin w, sometimes with a line under it) | | Wikipedia (Russian cursive) |
| Cyrillic л, м | Flat-topped or pointed л; in cursive both start with a small hook on the line | | fonts; ru.wikipedia |

A learner who prints Russian will be read without trouble, but adult Russians write cursive (Wikipedia: Cursive; Russian cursive), so the print shapes are a first step, not the target hand.

## 6. Open data that already has ordered strokes

Licences were read at the source named. "GPL-3.0 may ship it?" is this researcher's reading, not legal advice.

| Item | What it is | Licence, as read | GPL-3.0 may ship it? | Useful? |
|---|---|---|---|---|
| **Hershey fonts** (`futural`, `rowmans`, `scripts`, `cursive`, `cyrillic`, `cyrilc_1` in kamalmostafa/hershey-fonts) | Single-line vector letters as pen-down and pen-up moves; Latin print, Latin script and Russian | Read in `hershey-fonts.notes`: "may be used by anyone for any purpose, commercial or otherwise", provided the acknowledgements to A. V. Hershey (U.S. National Bureau of Standards) and to James Hurt travel with the data, and the data is not converted to the U.S. NTIS format | Yes, with the two acknowledgements kept beside the data | Geometry only. The stroke order is a plotter's: for A it happens to be left side, right side, bar, but nothing says it follows handwriting. A second centreline, not a source of order. |
| **Edu AU VIC WA NT Arrows / Dots / Guides / Pre / Hand**, and the Edu NSW ACT, QLD, SA, TAS beginner fonts | Outline fonts of the Australian state school styles. *Arrows* has a start dot and one arrow per glyph. | SIL OFL 1.1, read in `OFL.txt` (copyright 2023 The VIC WA NT School Hand Australia Project Authors) | Yes as a font file with its licence text. Data traced from its outlines is a modified version and stays under the OFL; it cannot be relicensed as GPL, so keep it as a separate OFL asset with the notice. | Yes, as evidence (used here). The arrows are drawn into the outline, not stored as data; they give the first stroke only; 0, 5 and 7 look wrong. |
| **Playwrite** (53 school models in the source repository; 52 families in Google Fonts, each with a *Guides* version) | Outline fonts of national school cursive; a recipe file of letter variants per country | SIL OFL 1.1, read in `OFL.txt` (copyright 2023 The Playwrite Project Authors) | Yes, same conditions as above | Yes for shapes and for the cursive model (see `cursive-plan.md`). It holds no stroke order. |
| **Relief SingleLine** (isdat-type) | A single-line Latin sans for pen plotters, open paths | SIL OFL 1.1, read in `OFL.txt` | Yes, same conditions | A clean centreline for print Latin. Path order is the designer's, not checked against handwriting. |
| **Omniglot** | Pen traces, Latin and Cyrillic, 20 writers per letter | MIT, read through the GitHub licence API | MIT is compatible with GPL-3.0, but the Arabic research set the rule that MIT is not an accepted data licence in this project | Measure, do not redistribute |
| **UJIpenchars** 1 and 2 | Pen traces, Latin with Spanish letters in version 2 | UCI page not opened; a search snippet reports CC BY 4.0 for version 1; the GitHub copy has no licence | Not verified | Measure only. Version 2 is the most valuable missing dataset. |
| **Pendigits** | Digits, 8 points each | UCI page not opened; the mirror's licence file is empty | Not verified | Measure only |
| **Russkopis** (MihailJP) | Outline font of Russian cursive, old and new spelling, built on Symbola | "X11 License" read in `LICENSE` | Yes | Not a school model, and no stroke order |
| EMS single-line fonts (Evil Mad Scientist Hershey Text), `RayJ7/letter-formation-toolkit`, tracing apps on GitHub (TraceMe, just-kidding) | Possibly ordered strokes for a–z | **Not opened** (site unreachable, or GitHub's request limit was used up) | Unknown | Unknown. None is a school authority. |
| IAM-OnDB, DeepWriting, BRUSH, MathWriting | Online handwriting sets | Known as research-only or non-commercial (background, not checked) | No | No |

**Nothing found has ordered, handwriting-true strokes for print letters under a licence that could ship.** As for Hangul and Arabic, the templates have to be original work. `ductus.json` is original: the waypoints were written by hand from the findings above and copy no dataset.

## 7. What is safe to reward or check, and what only to show

The pen data draws the line clearly. Something is safe to check only if nearly every writer in every dataset does it.

| Fact | Evidence | Use |
|---|---|---|
| Anticlockwise turn of c o d e q, C G O Q, 0 6, Cyrillic с о е (and a, g, where no clockwise sample was found) | 85 to 100% in every dataset | **Safe to check**, and the most useful thing to check: it is the habit that carries into cursive |
| S, s, C, G start at the top, right of centre; 2, 3, З start at the top left; e starts in the middle going right | 77 to 100% | Safe to reward |
| Bowl before stem in a d g q; stem before bowl in b h k n m p r | Agreed by all three sources, by majority | Safe to reward when the strokes are separate. Never a fault: the continuous form has no order to check. |
| Dot of i, j and bar of t, f after the body | 94 to 100% in UJI, 75 to 95% in Omniglot | Safe to reward; do not fault |
| Starting an upright at the top | 64 to 100% for most letters; the rest are joined-up shapes started from the line | Reward. Do not fault: a third of the Spanish writers start b and u from the line, and three quarters start l there. |
| **Stroke count** | Lifts differ by 30 to 85 points between the two groups of writers | **Never check.** Mark every retrace `mayMerge`. |
| Order of bars (E, F, H), of diagonals (x, X), of stem and bar (T, 5), ring and stem (ф) | Split | Show only; list both orders in `acceptedOrders` |
| Start of A, M, N, 1, 8, y | Two schools, or two shapes | Show only |
| Any Cyrillic letter without a Latin twin | One naive source | Show only |
| Accents, ñ, ç, ¿ ¡ | No evidence | Show only |

`RefStroke.mayMerge` and `RefGlyph.acceptedOrders` already express this; `may_merge_with_next` and `accepted_orders` in `ductus.json` map straight onto them. Until a school source is read, the cautious choice is the one made for Arabic: run both scripts as `demoOnly`, and let the facts marked safe drive praise, never a fault.

## 8. For the tool that walks the centreline

- **Retraces.** b, d, h, m, n, p, r, B, D, P, R, и go back along a line already drawn. The walker has to accept a path that covers a centreline branch twice.
- **Kalam** is a slanted handwriting font with a one-storey a; the waypoints are upright and need the slant. **NotoSans** draws a two-storey a, a flagged 1 and print д, л: `ductus.json` has the two-storey Cyrillic а as its own form, and Latin a in NotoSans needs the same template.
- **Dots and accents** are separate pieces, as in Arabic.
- **Cyrillic has no school-hand font in the app.** `cyrl-hand` uses Caveat, a casual hand. See `cursive-plan.md`.

## 9. What could not be verified

- **No ministry text, national curriculum or handwriting programme was opened.** Every ready flag rests on pen data and one font. The first thing to add is one school text per language: the English national curriculum and DfE writing framework, the French ministry's cursive models A and B, a Spanish or Mexican primary handbook, a Russian букварь or печатные прописи.
- **No Russian source at all** for print letters. 43 of 66 Cyrillic letters have one naive source or none. All of б г д ж и й л п ф ц ч ш щ ъ ы ь э ю я in both cases need a Russian reviewer or a Russian copybook.
- **Accents, ñ, ç, œ, ¿ ¡**: no evidence. UJIpenchars version 2 has them.
- **Capitals** have one pen dataset each, except where a Cyrillic small letter has the same shape. Seventeen capitals are "start only" for that reason alone; most of them are one or two obvious strokes.
- **Digits** have no second source for stroke count, and three arrows of the school font contradict the pen data.
- The studies in §1 were not read. Children's data, left-handed writers and any measure of which order is faster or more legible are all missing.
- The arrows font was read by eye from a render; each reading is in `ductus.json` under `edu-arrows` and can be checked against the font.
- Wikipedia pages were read through a summarising tool.

## 10. Demos shown on weaker evidence (28 December 2026)

Every Latin and Russian letter now has a demo, shown only and never judged. A letter the sources settle stays `ready`; a letter shown on less carries `demo_evidence` in `ductus.json`, and its asset says the same in `evidence`:

- `two sources`: two source families agree on the start and the first move; the order of later strokes follows the largest group (Latin D E F G I L Q R S U V W Z f z, Cyrillic А Е М м Т т).
- `one source`: Omniglot's pen data for the Russian small letter only; the capital follows the small letter (most Russian letters).
- `general rule`: no source for this very shape; drawn by the rules of section 2 (Latin A J M N T, the two-storey a, Б, the Macedonian letters, æ Æ Œ, and every letter with a mark).

The two-storey a is what Noto Sans draws; the sources describe the one-storey a. It is shown as the hook over the top and the stem in one stroke, then the bowl anticlockwise from the stem. A search for a school source on this form found none.

Letters with a mark are made by rule (`tool/refs/print/marks.json`): the base letter whole, then the mark. A French CE1 teacher's guide asks for accents traced from left to right, and Eduscol places the bar of t, the dot of i and the diacritics after the letters; both were found by search and could not be opened from this network. So the acute rises from its lower left end, the grave falls from its upper left end, and circumflex, caron, breve, tilde and macron run from left to right. í ì î ï ī are the bare stem and the mark, as the font draws them.

For a native writer to check: Ж (middle stem first), И (three strokes, the slant upwards as in the zigzag most writers draw), Ф (ring first), Ш Щ Ц (left stem and base in one stroke), Д (sides and roof, base, then feet), Б (top bar last), Њ (bar and bowl in one stroke), and the direction of the acute.

## Sources

- UJIpenchars, copy used: https://github.com/trishaapv/stroke-based_handwriting_recognition/tree/main/data ; original: UCI Machine Learning Repository, https://archive.ics.uci.edu/dataset/160/uji+pen+characters and https://archive.ics.uci.edu/dataset/177/uji+pen+characters+version+2 (doi 10.24432/C5FG8S), **not opened**; paper: Llorens, Prat, Marzal, Vilar and others, LREC 2008, https://aclanthology.org/L08-1467/ (downloaded, could not be converted to text here)
- Omniglot: https://github.com/brendenlake/omniglot ; Lake, Salakhutdinov, Tenenbaum, *Science* 350 (2015), doi 10.1126/science.aab3050 (not opened)
- Pendigits mirror: https://github.com/bschlief/pendigits
- Edu AU VIC WA NT Arrows: https://github.com/google/fonts/tree/main/ofl/eduauvicwantarrows ; source repository https://github.com/googlefonts/VICWANTSchoolhandAustralia
- Playwrite: https://github.com/TypeTogether/Playwrite (README, `OFL.txt`, `sources/data/models-all.csv`); Primarium, https://primarium.info, **not opened**
- Hershey fonts: https://github.com/kamalmostafa/hershey-fonts (`hershey-fonts.notes`, `COPYING`)
- Relief SingleLine: https://github.com/isdat-type/Relief-SingleLine
- Russkopis: https://github.com/MihailJP/Russkopis
- Wikipedia: https://en.wikipedia.org/wiki/Regional_handwriting_variation , https://en.wikipedia.org/wiki/Russian_cursive , https://en.wikipedia.org/wiki/Cursive , https://en.wikipedia.org/wiki/D%27Nealian , https://en.wikipedia.org/wiki/Zaner-Bloser_(teaching_script) , https://fr.wikipedia.org/wiki/%C3%89criture_cursive , https://ru.wikipedia.org/wiki/Русское_рукописное_письмо
- archive.org: https://archive.org/details/ERIC_ED193663 , https://archive.org/details/ERIC_ED381911 , https://archive.org/details/manuscriptwritin00educ
- Seen only as search-result snippets, not opened: Zaner-Bloser stroke descriptions (https://www.zaner-bloser.com/texas/RG0123N_download_strokes.pdf and a copy at tesd.net); New Zealand Ministry of Education, *Teaching Handwriting* (https://eng.mataurangamaori.tki.org.nz/content/download/3401/20997/file/Teaching-handwriting-Nov-2025.pdf); French ministry, "Les écritures cursives A et B" (https://cache.media.eduscol.education.fr/file/premier_degre/05/9/Document_accompagnement_polices_de_caracteres_cursives_V2_295059.pdf, cited by fr.wikipedia); Russian pages on printing letters (https://natalirepik.ru/blog/pechatnye-bukvy-dlya-doshkolnikov/ , https://iq007.ru/blog/expert/pechatnye-bukvy); ParaType Propisi (https://www.myfonts.com/collections/propisi-font-paratype)
