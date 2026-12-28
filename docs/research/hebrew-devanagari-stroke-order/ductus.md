# Hebrew and Devanagari ductus: how the pen moves

Research for stroke-order demos of Hebrew (block print and everyday cursive) and Devanagari for Hindi, written on 2026-12-28. The same findings are in `ductus.json` as data; `words.md` covers words. Nobody who writes Hebrew or Hindi has reviewed this. It is evidence for a review sheet, not a replacement for the review.

**In short.** Devanagari: 25 of 44 letters have two compared sources that agree (17 consonants, 8 vowels); the general rule rests on eight books. Hebrew cursive: **12 of 27 letters are ready** since a second full source was read (see "Second cursive source"). Hebrew block print: **none**; its only stroke order is one unsourced open dataset.

## 1. What this rests on

Most sites could not be reached from this forge: the proxy lets through Wikipedia and Commons, archive.org, GitHub, Hugging Face, arXiv, OpenAlex and Google Fonts, and resets the rest. So the evidence is books on archive.org (text, and page scans looked at as pictures), Commons media and one GitHub dataset.

| Id | Source | What it gave | How it was read |
|---|---|---|---|
| `snell-script` | R. Snell, *Beginner's Hindi Script* (Teach Yourself, 2000) | Stage-by-stage drawings of every consonant and vowel; rules for words and the headline | Page scans, pp. 5–34. Text sentences certain; the first stage of each drawing is a few pixels and was read with care |
| `fsi-hindi` | J. W. Stone, *An Introduction to Written Hindi: A Programmed Course in the Devanagari Script* (Foreign Service Institute, 1965) | Stroke count per letter, direction notes, the word rule | OCR text in full. Its numbered diagrams did not survive |
| `commons-jackpotte` | Wikimedia Commons, animations "Devanagari … .gif" by JackPotte | Order of parts, frame by frame | 22 of about 43 files opened; the server refused the rest (too many requests) |
| `commons-opiaterein` | Commons, "Deva-क-order.gif" and five more | Order of parts | 2 of 6 opened (क, घ) |
| `lambert` | H. M. Lambert, *Introduction to the Devanagari Script* (OUP, 1953) | General order of strokes, signs before the headline, the reed pen | OCR text. Its calligraphy figures were not opened |
| `mcgregor` | R. S. McGregor, *Outline of Hindi Grammar* | Order inside a syllable | Full text |
| `snell-hindi` | Snell and Weightman, *Teach Yourself Hindi* | Left to right, headline last, hanging from the line | Full text |
| `goldman` | Goldman and Sutherland Goldman, *Devavanipravesika* | Distinctive part, vertical, top line last | Full text |
| `coulson` | M. Coulson, *Teach Yourself Sanskrit* | The same, and the broad-nib variant | Full text |
| `perry` | E. D. Perry, *A Sanskrit Primer* (1885), §20 | The same, and a headline-first variant | Full text |
| `shapiro` | M. C. Shapiro, *A Primer of Modern Standard Hindi* | The headline is often left out in rapid writing | Full text |
| `is16500` | IS 16500:2012, the Central Hindi Directorate standard as an Indian Standard | The headline stays in use | OCR text (Hindi) |
| `rosen-course` | Rosen School of Hebrew, *Curso de Hebreo*, table "Cómo escribir las letras" | Numbered arrows for all 27 cursive letters; what Israelis write | Page scan and full text |
| `commons-etams` | Commons, "Aleph / Bet / He / Tav stroke order.png" (made for the English Wikibooks Hebrew course) | Arrows for four cursive letters | All four opened. They do not say which colour is first |
| `motizzle-hebrew` | M. Sorkin, `how-to-write-letters`, `docs/data/hebrew.json` | Ordered strokes with direction for the 27 block letters | Downloaded and measured (start, end, count). It names no source for its order |
| `fsi-hebrew` | Reif and Levinson, *Hebrew Basic Course* (FSI, 1965), Reader | Letters not to confuse, and why; niqqud use | Full text |
| `routledge-etzion` | G. Etzion, *The Routledge Introductory Course in Modern Hebrew* | Print against cursive; letters do not connect | Full text. Its handwriting tutorial is online and was not opened |
| `wiki-he-cursive` | Hebrew Wikipedia on Hebrew handwriting; English Wikipedia, "Cursive Hebrew" | Use, schooling, history | Full text |

**Read as abstract only** (OpenAlex): Goodnow, Friedman, Bernbaum and Lehman 1973; Vaknin-Nusbaum and Lahav 2026; Santosh, Nattee and Lamiroy 2012; Nachshon and Alek 1981. **Seen only as search-result snippets, not opened:** the IU Pressbooks *Hindi script* course, a Google patent on Devanagari segmentation, jewfaq.org, elon.io, hebrewversity.com. Each is marked where it is used.

## 2. Hebrew: the two hands

Hebrew has two living alphabets for the same 22 letters and 5 finals. **Block print** (ktav dfus, square script) is what is printed and typed. **Cursive** (ktav yad, often just "ktav") is the Ashkenazi cursive that became the everyday hand of modern Hebrew and Yiddish (`wiki-he-cursive`). Every letter is the same letter in two shapes: they must be listed as **allographs** of one item, as `ductus.json` does (`"allographs": ["block", "cursive"]`). The content pack already holds a cursive description per letter (`extra.cursive`).

Rules that hold in both sources with per-letter data:

1. **Letters are never joined** (`routledge-etzion`, `rosen-course`).
2. **A roofed letter starts at its upper left**, runs right along the top and comes down the right side, although the line runs right to left. Cursive ב ד ה כ ך ס ם פ צ ק ר ת in `rosen-course`; block ב ג ד ה ז ח י כ ך נ ן ר ת in `motizzle-hebrew`; ב ה ת in `commons-etams`.
3. **Strokes run downward.** Straight letters (ו ז י ן, cursive נ) are drawn top to bottom.
4. **Cursive is mostly one stroke per letter** (`wiki-he-cursive`); `rosen-course` numbers two strokes only for א ה ח ק ת.

Rule 2 may be what an old study measured: Goodnow and others (1973) had children and adults in the United States and Israel copy shapes and found differences in stroke paths "stemming from the patterns taught for forming letters" (abstract only; the paper itself would say which).

### Block print, by letter

Source: `motizzle-hebrew` only. Confidence **low** for every letter: one author, no source named, made for children. Waypoints in `ductus.json` are a rough hand draft from these descriptions.

| Letter | Strokes | Path |
|---|---|---|
| א | 3 | Long diagonal from upper left to lower right. Upper right arm, top down to the diagonal. Lower left leg, from the diagonal down. |
| ב | 2 | Upper left → right along the top → down. Then the base, **right to left**. |
| ג | 2 | Top left → short roof → down the right side. Then the foot, down-left. |
| ד | 2 | Roof left → right. Stem top → bottom. |
| ה | 2 | Upper left → right → down the right side. Then the short left leg, top → bottom. |
| ו ן | 1 | Top → down. ן goes below the line. |
| ז | 2 | Roof left → right. Stem from its middle, down. |
| ח | 2 | As ה, the left leg starting at the roof. |
| ט | 1 | From the inward curl → right and down → along the bottom → up the left side. |
| י | 1 | Top left → short roof → short stem. |
| כ ך | 1 | Upper left → over the top → round → base to the left. ך: straight stem below the line. |
| ל | 1 | Top of the ascender → down → right along the roof → down-left. |
| מ | 2 | Recorded as: from the bottom right, up, over the top, down the left leg; then the small tick at the top left. Unusual; a reviewer should decide. |
| ם ס | 1 | Closed shape in one stroke (ם from the top right, leftward; ס from the top left, clockwise). |
| נ | 1 | Top left → roof → down → base to the left. |
| ע | 2 | Left arm down. Right arm down, sweeping to the bottom left. |
| פ ף | 1 | From the inner tongue → up → over the top → down the right side → base to the left (ף: stem below the line). |
| צ ץ | 2 | Right arm first, down-left. Then the left arm: diagonal to the bottom right and base back to the left (ץ: into the long stem). |
| ק | 2 | Recorded as descender first, then the roof. The cursive source has the roof first. |
| ר | 1 | Upper left → right → down. |
| ש | 2 | Right arm down → along the base → up the left arm. Then the middle arm, down. |
| ת | 2 | Upper left → right → down the right side. Then the left leg with its foot to the left. |

### Cursive, by letter

Source: `rosen-course`, read from a scan of its arrow table; `commons-etams` for four letters.

| Letter | Strokes | Path | Confidence |
|---|---|---|---|
| א | 2 | Right part first: a c-shaped curve from its top. Then the straight slanted stroke on the left, downward. | **Medium.** Both sources show the same two parts and directions. Rosen numbers the curve 1; the Commons picture uses two colours without a legend. |
| ב | 1 | Upper left → over the top → down and round → base out to the left. | **Medium.** Same path in both. |
| ה | 2 | Arch from the upper left over the top and down the right side. Then the short separate stroke inside on the left, downward. | **Medium.** Same in both; Rosen numbers the arch 1. |
| ת | 2 | Arch from the upper left → down the right side. Then the left leg, down, ending in a foot turned to the left. | **Medium.** Same in both. |
| ד ר כ ך | 1 | Upper left → over the top to the right → down (ך far below the line; כ round and back to the left). | Low: one source. |
| ו ז י ן נ | 1 | Top → down (נ with a foot to the left). | Low: one source. |
| ח | 2 | Arch from the left over the top and down the right; then the left leg downward. | Low. One-stroke ח is common (background, not sourced). |
| ק | 2 | Head: upper left → over the top → round. Then the descender on the left, downward. | Low: one source. |
| ס ם | 1 | From the upper left over the top to the right, clockwise, closing the loop. | Low: one source. |
| פ צ | 1 | Upper left → over the top → round, then inward (פ) or a second bow (צ, like a 3). | Low: one source. |
| ע | 1 | From the upper right, down-left, then the loop. | Low: one source. |
| ג ט ל מ ף ץ ש | 1 | The arrow could not be read with certainty (it sits beside the lower part of the letter). | **Hold.** |

### Second cursive source (added later on 2026-12-28)

`abzug-cursive`: C. Abzug, James Madison University, numbered arrows for all 27 letters. Another session read it from page images; the notes are in `../fetched/abzug-hebrew-cursive-alef-bet.md`. It replaces the confidence column above where they differ. Its numbers count movements, so pen lifts still rest on `rosen-course`.

| Result | Letters |
|---|---|
| **Ready:** same start, direction and order of parts | א ה ח ת ק ר כ ו י ן נ פ |
| Conflict: ס runs anticlockwise here, clockwise in `rosen-course`; ע starts at the top left here, at the upper right there | ס ע |
| Not settled: a path is unclear in this source, or the shape differs | ב ד ז ך ם צ |
| One source only, because the `rosen-course` arrow could not be read | ג ט ל מ ף ץ ש |

The same author's block-letter slides show shapes only, with no order, so block print gains nothing.

## 3. What adults in Israel write, and what to teach

| Claim | Source | Read |
|---|---|---|
| "One types in print and writes in cursive." | `routledge-etzion` | Full text |
| Print letters "are almost never used when writing by hand. So although it is necessary to recognise them, the student of Hebrew should not practise writing them." (translated from Spanish) | `rosen-course`, an Israeli online school | Full text |
| "Modern Hebrew, especially in informal use in Israel, is handwritten with the Ashkenazi cursive script." | English Wikipedia, "Cursive Hebrew" | Full text |
| Cursive "is taught in primary school after pupils have got to know the alphabet and learnt to write in print." | Hebrew Wikipedia | Full text |
| In Israeli first grades, some classes learn print ("manuscript") handwriting all year with cursive only in the last two months, others learn both from the start. In a study of 102 first graders the print-first group read better at the end of the year. | Vaknin-Nusbaum and Lahav 2026 | **Abstract only** |
| Israelis do not handwrite block print. | jewfaq.org, elon.io | **Snippets only** |

**Answer.** Adults in Israel write cursive. Block letters by hand are a school stage and a thing for forms and signs. No source opened gives a survey with numbers; the statements above are from two course books, two encyclopedia articles and one abstract, and they agree.

**Recommendation.**

1. Reading uses block print from the first lesson, as now.
2. Writing: offer **block print first, as a short on-ramp**, because writing the printed shape fixes what the learner must read, and Israeli schools do the same before or beside cursive. Keep it short: the school that teaches adults abroad says not to practise it at all.
3. Introduce **cursive as soon as the block letters are recognised**, not after the whole course, and make it the hand for words. An adult who wants to read a note, a whiteboard or a shopping list needs it, and it is faster (one stroke per letter).
4. Model each letter as one item with two allographs, and let the learner choose the hand, as `cyrl-print` and `cyrl-hand` already do. Never grade one hand against the other's model.

The roadmap needs an open cursive font before cursive can be a model hand (§8).

## 4. Hebrew letters that beginners mix up

Block print, from `fsi-hebrew` (full text) unless marked:

| Pair | What separates them |
|---|---|
| ב / כ | ב has a small projection at the lower right corner (the base sticks out past the stem); כ is one smooth curve. |
| ג / נ | ג has a notch at the bottom (its foot); נ has a flat base. |
| ד / ר / ך | ד: the roof projects past the stem at the upper right; ר is a smooth corner; ך goes below the line. |
| ה / ח / ת | ה: the left leg does not touch the roof. ח: it does. ת: the left leg has a foot turned to the left. |
| ו / ז / ן | ו: the stem hangs from the right end of the top. ז: from the centre of the top, with a bend. ן: goes below the line. |
| ו / י | י is short and stays in the upper half (content pack; background). |
| ט / מ | ט is open at the top; מ is open at the bottom. |
| ם / ס | ם is box-shaped below; ס is rounded. |
| ע / צ | ע: the right arm curves down to the left and the left arm joins it. צ: the left arm slants to the bottom right and meets the base at a sharp angle. |
| פ / כ / ב | פ has the tongue curling inside (content pack; background). |

For grading this means: **corner or curve**, **gap or touch at the roof**, **where the stem meets the roof**, and **height class** (short, on the line, below the line) are the features to measure, more than overall shape.

Cursive has its own traps. The pack's descriptions suggest ו / ן / ז (length), ר / כ / ב (foot), ד / ר, ס / ם (the tail), ג / ז, ח / ת / ה, ע / צ. No source opened describes cursive confusables in words; this list is from the shapes in `rosen-course` and background, and needs a reviewer.

## 5. Devanagari: the rule every book gives

1. **Distinctive part first, then the upright, the headline last.** `lambert`: "first, the characteristic part of the character, usually on the left side of the upright stroke; then the upright stroke, if there is one; and finally the head-stroke." `goldman`: "the distinctive portion is written first, then the vertical line, and only last is the top line added." `coulson`: "In each letter the distinctive element should be written first", then vertical, then horizontal. `perry`: "the Hindus generally begin at the left of the letter, and make the horizontal top-stroke last." `snell-hindi`: "begin on the left of each character and follow through to the right, completing the character with the headstroke." `snell-script`, `fsi-hindi` and `mcgregor` say the same.
2. **Left to right, top to bottom** (`lambert`, `goldman`). `snell-script` says "starting at the lower left side", but his own drawings mostly start with the curl at the upper left; the animations do too.
3. **The upright is drawn from the top down** (`fsi-hindi`: "the vertical line is drawn from the top down, and the horizontal top line is added last"; `lambert`: "from the top downwards"). **The headline runs left to right** for a right-handed writer (`coulson`, the only source that says it in words).
4. **Letters hang from the line** and fill about two thirds of the space (`snell-hindi`, `snell-script`, `fsi-hindi`, `lambert`).
5. **No cursive hand.** `snell-script`: "no particular cursive style – handwriting follows the printed forms more or less closely". `fsi-hindi`: "There is no distinction between 'printing' and cursive writing."
6. **Some handwritten shapes are simpler than print.** `fsi-hindi`: handwritten ह and झ. `snell-script`: the closed foot of printed ख "is not usually followed in handwriting". So ख written as र + व is not an error by hand.
7. **Small loops and knots turn clockwise** where a source says: the knot of म, the hook of ग, the dot of न, the loop of े, the sign ु (`fsi-hindi`).

**How the books count strokes differs.** `fsi-hindi` counts pen-downs with the top line: म 3, क 3, त 3, ल 3, य 3, प 3, व 3, ध 3, घ 3, ज 3, ह 3, स 4, ब 4, फ 4, द 2, ट 2, ड 2, छ 2, इ 2, उ 2. The drawings of `snell-script` and the animations show more stages (क 4, म 4, ब 5, द 3) because they show the neck, the body and the tail of one pen movement as separate stages. The order of parts is the same. Stroke count must therefore never be graded.

### Letters

"Ready" means the order of parts was compared in two independent sources and agrees. S = `snell-script`, J = `commons-jackpotte`, O = `commons-opiaterein`, F = `fsi-hindi` (a count or a sentence). Parts are in writing order; "upright" is top to bottom, "headline" is last.

| Letter | Parts in order | Compared in | Ready |
|---|---|---|---|
| क | left loop · upright · right hook · headline | S J O, F (3 strokes) | yes |
| ख | left part like र · belly · upright · headline | S J | yes |
| ग | left stroke downward, ending in a small clockwise hook · upright · headline | S, F (sentence) | yes |
| घ | curl at upper left · double bow · upright · headline closed across | S O, F (3) | yes |
| ज | hook at lower left · arm to the stem · upright · headline | S J, F ("the first stroke moves to the left") | yes |
| झ | neck · zigzag · arm · upright · headline with a gap | S J | yes |
| थ | small circle at upper left · bow · upright · headline (may stay open) | S, F (sentence) | yes |
| द | neck · round body · tail · headline | S J, F (2) | yes |
| ध | curl · double bow · upright · short headline, **open at the left** | S J, F (sentence) | yes |
| न | short bar from a clockwise dot · upright · headline | S, F (sentence) | yes |
| फ | left part as प · upright · right hook · headline | S J, F (4) | yes |
| ब | belly · upright · slanted bar inside · headline | S J, F (4) | yes |
| भ | curl with a bit of top line · bow and knot · upright · short headline, **open at the left** | S J, F (sentence) | yes |
| म | short left side downward · bottom with a clockwise knot · upright · headline | S J, F (sentence) | yes |
| र | neck · bend and leg · headline | S, F ("like the first strokes of स") | yes |
| व | belly · upright · headline | S J, F (3) | yes |
| स | left part like र · bar to the stem · upright · headline | J, F (4) | yes |
| अ | two bows like a 3 · bar to the stem · upright · headline | S J | yes |
| आ | अ · second upright · headline carried on | S J F | yes |
| उ | two bows like a 3 · headline | S J, F (2) | yes |
| ऊ | उ · curl at the right · headline | S J (they differ on curl before or after the headline) | yes |
| ए | neck · slanted body · headline | S J | yes |
| ऐ ओ औ | the base letter complete · then the stroke or strokes above | S J | yes |
| त प य ल | curve or left part · upright · headline | S, and only the count from F | no |
| ट ड छ | neck · body · headline | S, and only the count from F | no |
| ङ च ञ ठ ढ ण श | as drawn in S (see `ductus.json`) | S only | no |
| इ ई | neck · zigzag · headline; ई adds the hook above | S, and only the count from F for इ | no |
| ऋ | left part · upright · right hook · headline | S J, too small to compare | no |
| ह | neck · upper bow · lower hook · headline | J, and only the count from F | no |
| ष | by analogy with प and ब | none | no |

For the 19 letters not ready, a second source very probably exists already: the JackPotte animations for ग घ इ ई य ल न प र त च छ थ ट श ड ढ ञ ण ष ठ were listed but refused by the server, and four more Opiaterein animations (ख ग ङ च) were not opened.

## 6. Devanagari: headline, matras, signs, conjuncts

**Headline in a word.** Full table and quotations in `words.md` §2. In short: per syllable for learners (`snell-script`, `mcgregor`), once per word after all letters (`fsi-hindi`, and `snell-script` for fluent writers), sometimes left out (`shapiro`). Default: per syllable; accept all.

**Matras.**

| Sign | What the sources say | Status |
|---|---|---|
| ा | An upright, top to bottom, then the headline carried over it (`fsi-hindi`). | Two sources (F, and S J for आ) |
| ि | Stands left of the consonant; by the left-to-right rule (`mcgregor`) it is written first. No sentence says so. | Not settled |
| ी | "The vertical stroke is drawn first; then the upper curve is added, from right to left" (`fsi-hindi`). | One source |
| ु ू | Under the consonant, after it; ु is "a single clockwise stroke" (`fsi-hindi`). Under the upright if the letter has one (`mcgregor`). That र takes them at its side (रु रू) is background knowledge. | One source each |
| े ै | "The consonant letter is written first, and then े is added above it"; it begins with a small clockwise loop; ै is two such strokes (`fsi-hindi`). | One source |
| ो ौ | Upright first, then the upper stroke, then the top line "when the word is finished" (`fsi-hindi`). | One source |
| ृ | Not described in any source opened. | Open |

**Before or after the headline?** `mcgregor`: "next, any subscripts or superscripts; finally, the headstroke." `lambert`: "The vowel signs are added to the character before the headstroke is written." Against this, the drawings of `snell-script` and `commons-jackpotte` for ई ऐ ओ औ show the upper stroke as the last stage, after the letter's own headline. Default for the demo: body, signs below, signs above, headline (two books say so in words); accept the other order.

**Other signs.** Anusvara is a dot above the line (`fsi-hindi`); visarga is written without a headline (`snell-script`); nukta is a dot under the letter, often left out by writers (`snell-hindi`, `fsi-hindi`); the virama is a short slanted stroke at the foot (background). When each is written is not stated; "after the body" follows from the rule for signs. Candrabindu and candra ॉ: nothing found.

**Conjuncts.** `lambert`: "The general rules already given for the order of strokes ... apply also to the conjunct characters. The vowel signs are added to the character before the headstroke is written." How conjuncts are built (a first member without its upright, stacked members, repha above the line, subscript र) is background knowledge here: the conjunct unit of `snell-script` and the figures of `lambert` were not opened. No per-conjunct diagram was compared, so none of the pack's 12 conjuncts is ready. By the rule: left member, right member, signs, headline. क्ष त्र ज्ञ श्र are single shapes and need their own drawings.

## 7. Devanagari letters that beginners mix up

| Pair | What separates them | Source |
|---|---|---|
| घ / ध | घ is closed across the top; ध has a gap in the headline at the left. | `snell-script`, `fsi-hindi` |
| भ / म | भ is open at the top left; म is closed. | `snell-script`, `fsi-hindi` |
| थ / य | थ begins with a small circle; its top may stay open. | `fsi-hindi` |
| ब / व | ब has the slanted bar inside the belly. | `fsi-hindi` |
| व / च | The belly is round in व; च is a bar with a curve hanging under it. | `snell-script` (shapes only; the pair itself is background) |
| ख / रव | Printed ख has a closed foot; by hand the two look alike. | `snell-script` |
| ड / ड़, ढ / ढ़ | The dot below; "rarely omitted" for these two. | `fsi-hindi` |
| ड / ङ | The dot at the right of ङ. | `snell-script` (drawing) |
| उ / ऊ, इ / ई | The extra curl at the right; the hook above the line. | `snell-script` (shapes only) |
| प / ष, म / स, त / न | Bar inside; the left part; curve against bar with a dot. | Background only; not in a source opened |

The content pack already lists म/भ, प/ष, व/ब, ध/घ, ड/ड़/ङ. It lacks थ/य and ख/रव.

For grading: **the headline is a distinguishing feature** in two of the commonest pairs. A grader that fills or ignores headline gaps cannot tell घ from ध or म from भ.

## 8. Open data and fonts, with licences

Licences were checked at the source named. "GPL" means: may a GPL-3.0 app ship it?

| Item | What it is | Licence, where checked | GPL-3.0 |
|---|---|---|---|
| `how-to-write-letters`, `docs/data/hebrew.json` (and Latin print and cursive) | Ordered strokes with direction and arrows for 27 Hebrew block letters, built by walking hand sketches along a font's ink | MIT, LICENSE file in the repository | Legally compatible. The Arabic research recorded that MIT is not an accepted data licence in this project; that is a project decision. Its order has no stated source, so it should be evidence, not a reference set |
| Commons, JackPotte Devanagari GIFs (about 43) | Raster animations, about 60 px | CC BY-SA 3.0, Commons API per file | Not compatible with GPL-3.0 as part of the work (only BY-SA 4.0 is one-way compatible). Could ship as a separate attributed asset, but it is raster and too small to trace. Evidence only |
| Commons, "Devanagari अ stroke order.svg" and 13 more (vowels and झ) by Saurmandal | SVG diagrams | CC BY-SA 3.0, Commons API | As above. Not opened as pictures |
| Commons, Opiaterein GIFs (6) | Raster animations, 200 px | CC BY 3.0, Commons API | Attribution only; raster. Evidence only |
| Commons, Etams PNGs (4), after handwriting samples by Dan Pelleg | Cursive Hebrew letters with arrows | Public domain (PD-user), Commons API | Free to use. Four letters only |
| Omniglot | Pen traces with timing for 50 alphabets, among them Hebrew and Sanskrit (Devanagari), 20 drawers per character | README read; **licence file not opened** (server error) | Not judged. The drawers were Mechanical Turk workers copying characters they did not know, so the order is not a writer's order |
| FSI *Written Hindi* and *Hebrew Basic Course* | Books | Works of the US government | Text is free to quote; they hold no machine-readable strokes |
| CIIL *Hindi Script Work Book* (1977) | A stroke-first workbook for adults; only its introduction was read | The archive.org item is marked CC BY-NC 4.0 | No (non-commercial) |
| All other books | | All rights reserved | Read as evidence, nothing copied |

**No recordings of native writers were found for either script.** Hugging Face has only image datasets for Hebrew and Devanagari handwriting. Papers on online Devanagari recognition use their own collections (25 native writers in Santosh and others 2012, abstract only); none was found for download.

So the reference strokes have to be original work again, as for Arabic and Hangul: a researched order walked along the font's centreline. `ductus.json` is original and copies no dataset.

**Open fonts for Hebrew cursive.**

| Font | Licence, where checked | Note |
|---|---|---|
| Gveret Levin (AlefAlefAlef) | SIL OFL 1.1: `ofl/gveretlevin/OFL.txt` and `METADATA.pb` in google/fonts; category "handwriting"; added 2025-11-14 | The best candidate. That its letters are the school cursive is background knowledge: the description page returned an error and the glyphs were not rendered |
| Playpen Sans Hebrew (TypeTogether) | SIL OFL 1.1: `ofl/playpensanshebrew/OFL.txt` in google/fonts; category "handwriting" | Whether its Hebrew is cursive or an informal block was not checked |
| Solitreo | SIL OFL 1.1: `ofl/solitreo/OFL.txt` in google/fonts | The Sephardi cursive for Ladino, not the Israeli hand. Not suitable |
| Ktav Yad CLM (Culmus), Dana Yad (AlefAlefAlef) | **Not checked**: the sites could not be reached | Known by name only |

An OFL font may be bundled with a GPL-3.0 app, as the fonts in `assets/fonts/script` already are.

## 9. Where the sources disagree

| Topic | Versions | Default and reason |
|---|---|---|
| Headline in a word | Per syllable (`snell-script`, `mcgregor`); once per word (`fsi-hindi`; `snell-script` as the fluent form) | Per syllable: two beginner books against one, and one of them names the other form as the later short-cut. Accept both |
| Signs above the line | Before the headline (`mcgregor`, `lambert`); after it (drawings in `snell-script`, `commons-jackpotte`) | Before: stated in words by two books. Accept both |
| Upright | Top down (`fsi-hindi`); upward for a right-handed writer with a broad nib (`coulson`) | Top down: the demo is for a pen or a finger, not a reed |
| Headline first | "Often the horizontal stroke is made first, and the perpendicular stroke added without raising the pen" (`perry`, 1885) | Last. Do not fault the other |
| Stroke count | Pen-downs (`fsi-hindi`) against stages (`snell-script`, animations) | Show parts; never grade a count |
| ऊ | Curl before the headline (`snell-script`) or after (`commons-jackpotte`) | Before, with the body |
| Block ק and cursive ק | Descender first (`motizzle-hebrew`, block); head first (`rosen-course`, cursive) | Head first in both until a second block source is found |
| Cursive ח | Two strokes (`rosen-course`); one stroke (background) | Two, accept one |
| Hebrew: which hand to write | Print first in Israeli schools (Hebrew Wikipedia; one study abstract); do not practise print at all (`rosen-course`) | A short block stage, then cursive (§3) |

## 10. What could not be verified

- **Hebrew block print:** one source, without a source of its own. No school authority, textbook or university course with block stroke order could be opened. Two PDFs that look like exactly this (C. Abzug, James Madison University, "Alef-Bet Instructions for Writing" and "CURSIVE Aleph-Bet Instructions for Writing") appeared in search results and could not be reached.
- **Hebrew cursive:** one school source for 23 letters, and for 7 of those (ג ט ל מ ף ץ ש) its arrow could not be read with certainty. The English Wikibooks page that explains the four Commons pictures could not be reached, so their order rests on Rosen's numbers.
- **No Israeli Ministry of Education document** and no Israeli schoolbook was opened. What schools do comes from Hebrew Wikipedia and one abstract.
- **No survey** of how adults in Israel write; four sources state it without numbers.
- **Devanagari:** no NCERT or other Indian schoolbook was opened; the Central Hindi Directorate standard says nothing on stroke order. The per-letter evidence is one British textbook, one American course and two sets of Commons animations whose own sources are unknown. Lambert's and the FSI course's figures were not opened as pictures. Page 28 of `snell-script` (ष स ह) was not read.
- **The order of ि, ृ, candrabindu, nukta, virama and repha**, and every conjunct, rest on general rules.
- **Direction inside curved parts** (which way a loop of क or व turns) is not stated anywhere except the clockwise notes of `fsi-hindi`; the stage drawings show order, not direction.
- **Spacing** of letters and words: no measured data for either script.
- **Left-handed writers:** only `coulson` mentions them (strokes from the opposite ends).
- The glyphs of Noto Sans Hebrew and Noto Sans Devanagari were not rendered, so nothing here is checked against the model fonts' own shapes.

Every "no" and every low row should be on the review sheet first.

## Sources

Opened and read:

- R. Snell, *Beginner's Hindi Script*: https://archive.org/details/beginners-hindi-script-by-snell-rupert
- J. W. Stone, *An Introduction to Written Hindi* (FSI 1965, ERIC ED012900): https://archive.org/details/micro_IA41153615_0012
- H. M. Lambert, *Introduction to the Devanagari Script*: https://archive.org/details/in.gov.ignca.3374
- R. S. McGregor, *Outline of Hindi Grammar*: https://archive.org/details/OutlineOfHindiGrammar
- R. Snell, S. Weightman, *Teach Yourself Hindi*: https://archive.org/details/TeachYourselfHindiCompleteRupertSnell
- R. P. Goldman, S. J. Sutherland Goldman, *Devavanipravesika*: https://archive.org/details/devavanipravesika-ocr
- M. Coulson, *Teach Yourself Sanskrit*: https://archive.org/details/TeachYourselfSanskrit
- E. D. Perry, *A Sanskrit Primer*: https://archive.org/details/sanskritprimerba00perruoft
- M. C. Shapiro, *A Primer of Modern Standard Hindi*: https://archive.org/details/OtJv_a-primer-of-modern-standard-hindi-by-michael-c-shapiro-motilal-banarasidas
- IS 16500:2012: https://archive.org/details/gov.in.is.16500.h.2012
- V. Reddy, *Hindi Script Work Book* (CIIL 1977), introduction only: https://archive.org/details/dli.language.2362
- Commons, Devanagari stroke order: https://commons.wikimedia.org/wiki/Category:Devanagari_stroke_order_(GIF) , https://commons.wikimedia.org/wiki/Category:Devanagari_stroke_order_(SVG) , https://commons.wikimedia.org/wiki/File:Deva-%E0%A4%95-order.gif
- Rosen School of Hebrew, *Curso de Hebreo*: https://archive.org/details/443631957-curso-de-hebreo-instituto-rosen-pdf
- Commons, Hebrew: https://commons.wikimedia.org/wiki/File:Aleph_stroke_order.png , https://commons.wikimedia.org/wiki/File:Bet_stroke_order.png , https://commons.wikimedia.org/wiki/File:He_stroke_order.png , https://commons.wikimedia.org/wiki/File:Tav_stroke_order.png
- M. Sorkin, how-to-write-letters: https://github.com/motizzle/how-to-write-letters
- J. A. Reif, H. Levinson, *Hebrew Basic Course* (FSI 1965): https://archive.org/details/micro_IA41153612_0002
- G. Etzion, *The Routledge Introductory Course in Modern Hebrew*: https://archive.org/details/the-routledge-introductory-course-in-modern-hebrew-second-edition-giore-etzion-dick-beutick
- Wikipedia: https://en.wikipedia.org/wiki/Cursive_Hebrew , https://he.wikipedia.org/wiki/%D7%9B%D7%AA%D7%91_%D7%A2%D7%91%D7%A8%D7%99_%D7%A8%D7%94%D7%95%D7%98 , https://en.wikipedia.org/wiki/Hebrew_alphabet , https://en.wikipedia.org/wiki/Devanagari
- Omniglot, README only: https://github.com/brendenlake/omniglot
- Fonts: https://github.com/google/fonts/tree/main/ofl/gveretlevin , https://github.com/google/fonts/tree/main/ofl/playpensanshebrew , https://github.com/google/fonts/tree/main/ofl/solitreo

Abstract only:

- J. J. Goodnow, S. L. Friedman, M. Bernbaum, E. B. Lehman, "Direction and Sequence in Copying: The Effect of Learning to Write in English and Hebrew", *Journal of Cross-Cultural Psychology* 1973: https://doi.org/10.1177/002202217300400301
- V. Vaknin-Nusbaum, A. Chen Lahav, "Does It Really Matter? The Effect of Script Instruction on First Graders' Reading Performance in Hebrew", *Learning Disabilities Research and Practice* 2026: https://doi.org/10.1177/09388982261416136
- K. C. Santosh, C. Nattee, B. Lamiroy, "Relative Positioning of Stroke-Based Clustering", *International Journal of Image and Graphics* 2012: https://doi.org/10.1142/s0219467812500167
- I. Nachshon, M. Alek, "The Development of Directional Preferences: Cross-Cultural Differences", *Psychologia* 1981: https://doi.org/10.2117/psysoc.1981.86

Seen only as search-result snippets, not opened:

- IU Pressbooks, *Hindi script*: https://iu.pressbooks.pub/hindiscript/?p=215
- Google patent US9251412, segmentation of Devanagari handwriting: https://patents.google.com/patent/US9251412
- C. Abzug, James Madison University: https://users.cs.jmu.edu/abzugcx/Public/Biblical-Hebrew/HEBR-&-REL-131/Alef-Bet-Instructions-for-Writing.pdf , https://users.cs.jmu.edu/abzugcx/public/Biblical-Hebrew/CURSIVE-Aleph-Bet-Instructions-for-Writing.pdf
- McCloskey Lab, Johns Hopkins, "Principles governing stroke patterns in writing": https://sites.krieger.jhu.edu/mccloskey-lab/current-projects/reading-and-writing-words/principles-governing-stroke-patterns-in-writing
- https://jewfaq.org/alephbet.htm , https://elon.io/grammar/hebrew/pronunciation/print-vs-cursive , https://www.hebrewversity.com/?p=5603
