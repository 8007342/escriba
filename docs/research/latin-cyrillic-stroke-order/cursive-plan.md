# School cursive for Latin and Russian: a plan

Written on 2026-12-28 beside `ductus.md`, which covers the printed letters. This is a plan, not a ductus: almost nothing about joins could be read at a school source from this forge (see `ductus.md` §1 for what could and could not be opened). Each statement below says where it comes from. "Background" means the researcher's own knowledge, unchecked.

## 1. What is known, and from where

| Statement | Source | Checked? |
|---|---|---|
| School cursive is not one hand. It may be upright or slanted, fully or partly joined, with looped or plain ascenders, with ornate capitals or print capitals. | Playwrite README (TypeTogether, from the Primarium research) | Read in full |
| TypeTogether reduced the national models to 8 structural variants of the small letters and 3 of the capitals, and wrote down which variant each of 53 models uses. | Playwrite `sources/data/models-all.csv` | Read in full |
| "Formal cursive is generally joined, while casual cursive combines joins with pen lifts." | Wikipedia, *Cursive* | Read through a summarising tool |
| In UK school cursive, letters finish on the writing line except o, r, v and w, which leave from the top. "Continuous cursive" adds an entry stroke from the line to every letter. | Wikipedia, *Cursive* (its reference 14) | Same |
| In italic cursive not all letters join; g, j, q and y do not join onward. | Wikipedia, *Cursive* (tagged there as failing verification) | Same |
| England prescribes no single script; a school chooses one style and keeps to it. | Wikipedia, *Cursive* (its reference 12) | Same |
| France has two ministry models, A and B, and replaced the old cursive capitals with capitals derived from print. | fr.wikipedia, *Écriture cursive* (marked "référence souhaitée"); the ministry document it cites could not be opened | Same |
| The US teaches print first, then cursive; Zaner-Bloser and D'Nealian are the two main programmes; D'Nealian changes 13 letters between print and cursive. | Wikipedia, *D'Nealian*, *Zaner-Bloser* | Same |
| Russian children learn cursive in the first year of school, and adults write it. Cursive т looks like Latin m, д like g or ∂, п like n, и like u. | Wikipedia, *Russian cursive*; ru.wikipedia (unreferenced since 2011) | Same |
| In fast Russian cursive и, л, м, ш, щ, ы are built from the same hook and become hard to tell apart; some writers put a line over т and under ш. | Wikipedia, *Russian cursive* | Same |
| Adults lift far more than the school model says, and they add dots when they finish a piece, not when they finish the word. | Measured for Arabic in `docs/research/arabic-stroke-order/ductus.md` (ADAB pen data) | Project's own earlier research |
| Spanish adults asked for one printed letter often write the joined shape: l, b, f, u started from the line. | UJI pen data, `ductus.md` | Measured |

Nothing else about joins was verified. In particular, no source opened says which Latin letters lift in which country, and none says anything about Russian joins.

## 2. The model per country, and its licence

**Playwrite** is the open model for Latin. Licence: SIL Open Font License 1.1, read in the repository's `OFL.txt` ("Copyright 2023 The Playwrite Project Authors"). Google Fonts carries 52 Playwrite families, each also as a *Guides* version with ruled lines. A GPL-3.0 app may bundle the font files with their licence text. Strokes traced from the outlines are a modified version of the font and stay under the OFL: ship them as a separate OFL asset with the notice, not as GPL data.

Recipes for the languages Escriba teaches, from `models-all.csv` (slant in degrees; "speed" is Playwrite's axis for curve tension and how strokes connect):

| Model (Google Fonts family) | Slant | Capitals | Small letters, in Playwrite's terms |
|---|---|---|---|
| Spain (Playwrite ES) | 0 | Print capitals | Fully joined: e, f, p, r, s in the full-cursive form; loops on h, k, l; small knots on b, o, v, w; joined descenders on g, j, q, y |
| Spain, decorative (Playwrite ES Deco) | 0 | Cursive and decorative capitals | As Spain |
| Mexico (Playwrite MX) | 18 | Cursive and decorative capitals | Fully joined, with knots on b, f, v, w and a curved-entry r |
| Argentina, Chile, Colombia, Peru, Cuba (Playwrite AR, CL, CO, PE, CU) | 0 to 18 | Cursive and decorative capitals | Fully joined, each with its own f, p, q and w |
| France, traditional (Playwrite FR Trad) | 0 | Cursive and decorative capitals, several of them French-only shapes | Fully joined, very long ascenders and descenders (among the tallest of all models, with Wallonia), loops on b, f, h, k, l |
| France, modern (Playwrite FR Moderne) | 0 | Print capitals | Semi-joined: the print-like shapes, with joined forms only for b, p, s |
| Belgium, Wallonia (Playwrite BE WAL) | 0 | – | Close to France traditional in proportions |
| England, semi-joined (Playwrite GB S) | 0 to 7 | Print capitals | Semi-joined throughout; looped k |
| England, joined (Playwrite GB J) | 0 to 7 | Print capitals | As above, with joined b, f, g, j, p, q, s, y |
| USA, modern (Playwrite US Modern) | 0 | Print capitals | Semi-joined; curved entry on m, n, r |
| USA, traditional (Playwrite US Trad) | 18 | Cursive and decorative capitals | Fully joined with loops: the Palmer and Zaner-Bloser family |
| Canada, Ireland (Playwrite CA, IE) | 18 | Cursive capitals | Fully joined with loops |
| Australia by state, New Zealand | 9 to 18 | Print capitals (seen for New Zealand; the Australian rows were not examined) | Not examined in detail. The *Edu AU* and *Edu NSW ACT / QLD / SA / TAS* fonts (OFL) are the matching beginner print. |

What the variant names mean (README): *modern* is the unjoined shape set to join partly; *fully joined modern cursive* adds loops to descenders and joining strokes to letters that otherwise stop; *full cursive* changes the build of the letter to a continuous one; *speed loops* go on ascenders; *curved entry stroke* changes how a letter is entered at x-height; *mirrored loops* and *microloops* mark a change of direction.

A default per language, with the reason:

- **Spanish: Playwrite ES.** Upright, print capitals, fully joined. It is the plainest of the Spanish-language models and the capitals are already taught in the print lessons. Mexico's slanted model with cursive capitals is the main alternative.
- **French: Playwrite FR Trad for the small letters.** France is the one country here where joined cursive is still the first hand taught (background), so the traditional small letters matter. The ministry is reported to have replaced the cursive capitals with print-derived ones, which Playwrite FR Moderne has. Which mix matches the ministry's models A and B needs the ministry document.
- **English: Playwrite GB S or US Modern, semi-joined.** No single English model exists; semi-joined is the least to learn after print and is what adults mostly write (background).

**Russian has no open school model.** What was found:

| Font | What it is | Licence | Fit |
|---|---|---|---|
| Playwrite | No Russian or other Cyrillic model in the README list or the recipe file | – | None |
| ParaType *Propisi* | Designed in 1997 for Russian primary copybooks, by the report of font shops | Commercial (search result only, not opened) | The right model, not open |
| *Russkopis* (MihailJP, GitHub, archived) | Russian cursive, old and new spelling, built on Symbola | "X11 License", read in its `LICENSE` | Open, but a calligraphic hand, not today's school model |
| Caveat (already bundled), Marck Script, Bad Script | Casual handwriting with Cyrillic, in Google Fonts | OFL (Caveat's is in the repository; the others not checked) | Not school cursive: letters are not built for the copybook joins |
| "School Cursive", "Precursive" on fontlibrary.org | Named in a search result | Not opened | Unknown |
| Hershey `cyrillic`, `cyrilc_1` | Single-line upright Russian | Free with acknowledgement (`ductus.md` §6) | Print, not cursive |

So Russian cursive needs either original templates drawn for Escriba or a licence for a school font. Original templates are the same route Hangul took.

## 3. What a cursive ductus has to record

The Arabic work is the pattern: a letter has forms that depend on its neighbours, a connected piece is meant to be one stroke, and marks come late. For Latin and Russian cursive the pieces are:

1. **Entry.** Where the letter is entered: from the baseline (most letters), at x-height (after o, v, w, and after b and r in some models), or not at all (a capital that does not join).
2. **Body.** The print ductus of `ductus.json` with the retraces kept: this is why the print default there is the continuous form.
3. **Exit.** On the baseline, at x-height, or none. Exit height times entry height gives a small table of join shapes; it is the same idea as Arabic's initial, medial and final forms, and Playwrite's contextual alternates already draw each case.
4. **Lifts inside a word.** Which letters the model breaks after or before. Models differ, and adults lift more than any model. From the Arabic finding, a lift inside a word must never be a fault.
5. **Delayed strokes.** The dot of i and j, the bar of t, the cross of x, accents, the tilde of ñ, the cedilla, the dots of ё and the mark of й. School rule (background): finish the word, then add them from left to right. Real writers (Arabic data; nothing measured yet for Latin words): often after each piece. Both must be accepted, and the demo should follow the school rule.
6. **Capitals.** Print capitals that do not join (Spain, England, US modern, France modern) need nothing new. Cursive capitals (France traditional, Mexico, US traditional, Russian) are a second alphabet with their own entries.

Expected lift points, **background only, to be checked against a source before use**:

- Semi-joined English hands commonly do not join after b, g, j, p, q, s, x, y, z, and lift before the round letters a, c, d, g, o, q when the join would have to travel back over the top.
- French and Spanish school cursive join every small letter; the pen lifts only for delayed strokes and, in practice, before round letters.
- Russian school cursive joins every small letter in a word. Joins are taught by height (upper, middle, lower). о, в, ь, ъ, ю, ф, б leave or arrive high; л, м, я start with a small hook on the line.

## 4. Steps

1. **Read the sources that would not open here.** From an open network: the French ministry's document on cursive models A and B (cited by fr.wikipedia); the English national curriculum and the DfE writing framework; New Zealand's *Teaching Handwriting* (2025), which is said to use Playwrite New Zealand; one Spanish and one Mexican primary handbook; a Russian first-year copybook (Горецкий, or Илюхина) and its teacher's guide; the Primarium country pages for Spain, France, England, the USA and Mexico. Record per letter: entry, exit, lifts, delayed strokes.
2. **Get word-level pen data** to learn what adults do: IAM-OnDB for English, and any Spanish, French or Russian online set. None was reachable; licences are research-only as far as known, so measure and do not redistribute, as with ADAB.
3. **Latin, one model first (Spanish, Playwrite ES).** Extend `ductus.json` with a `cursive` form per letter holding entry class, exit class and delayed strokes. Reuse the Arabic tool's method: shape the word with the font's own OpenType rules, draw it, thin it to the centreline, and walk the template along it. Playwrite is a variable font with one instance per model, so the tool must set the model's axis values (slant, vertical extension, speed) and the alternates from the recipe. Check on a preview sheet that a walked path covers the ink of twenty common words before any asset is written.
4. **Second and third Latin models** (French traditional, English semi-joined) reuse the join table with different entries.
5. **Russian.** First decide the model: commission or draw original centreline templates from a copybook with a Russian writer, or license a school font. Only then the same steps. Print-to-cursive pairs that change shape (т, д, г, и, п, ш, б, в, з) need a side-by-side view, like the Arabic "pieces visible" lesson.
6. **Show, do not judge.** Cursive stays `demoOnly` in `ScriptInfo`, as Arabic is: the demo shows the school order; the grader accepts any order and any lifts. The only fact from the print study that carries over as safe to praise is the anticlockwise turn of the round letters.

## 5. Open questions for a reviewer

- French: models A and B, and whether accents go on after the letter or after the word.
- Spanish: is Playwrite ES close enough to what a Spanish or a Mexican adult remembers from school, or should Mexico have its own default?
- English: semi-joined or joined as the default; with or without entry strokes from the line.
- Russian: which copybook; whether to teach the line over т and under ш; whether adults should learn the print-like т and д that many Russians use in fast handwriting.
- All: should the demo dot and cross at the end of the word (school rule) or after each piece (what the hand does)? The Arabic research left the same question open and chose the school rule.

## Sources

- Playwrite: https://github.com/TypeTogether/Playwrite (README, `OFL.txt`, `sources/data/models-all.csv`); Google Fonts copies under https://github.com/google/fonts/tree/main/ofl (playwritees, playwriteesdeco, playwritemx, playwritefrtrad, playwritefrmoderne, playwritegbs, playwritegbj, playwriteusmodern, playwriteustrad and others; directory listing read; the first lines of `OFL.txt` read for five of them)
- Edu AU fonts: https://github.com/googlefonts/VICWANTSchoolhandAustralia
- Russkopis: https://github.com/MihailJP/Russkopis
- Wikipedia: https://en.wikipedia.org/wiki/Cursive , https://en.wikipedia.org/wiki/Russian_cursive , https://en.wikipedia.org/wiki/D%27Nealian , https://en.wikipedia.org/wiki/Zaner-Bloser_(teaching_script) , https://fr.wikipedia.org/wiki/%C3%89criture_cursive , https://ru.wikipedia.org/wiki/Русское_рукописное_письмо
- Not opened: Primarium (https://primarium.info); French ministry, "Les écritures cursives A et B" (https://cache.media.eduscol.education.fr/file/premier_degre/05/9/Document_accompagnement_polices_de_caracteres_cursives_V2_295059.pdf); New Zealand Ministry of Education, *Teaching Handwriting* 2025 (https://eng.mataurangamaori.tki.org.nz/content/download/3401/20997/file/Teaching-handwriting-Nov-2025.pdf); ParaType Propisi (https://www.myfonts.com/collections/propisi-font-paratype); fontlibrary.org School Cursive (https://fontlibrary.org/en/font/school-cursive)
