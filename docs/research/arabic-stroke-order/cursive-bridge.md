# Arabic through English cursive: does the bridge hold?

Research note for the `arabic-stroke-order` change, 2026-12-27.

The owner's observation: writing Arabic feels like English cursive. Letters join inside a word, and what matters in a stroke is often how it changes with its neighbours and where the pen is coming from. This note tests that idea against evidence and turns what survives into exercises and a card order.

Per-letter stroke order is **not** covered here. It is in `ductus.md` (same folder).

## How to read the evidence marks

| Mark | Meaning |
|---|---|
| **[A]** | I opened the publisher's abstract (through Crossref or Semantic Scholar records) |
| **[F]** | I opened the full page (Wikipedia, arXiv) |
| **[S]** | Search-engine summary only. The publisher's site could not be reached from this environment, so the claim is not checked against the paper |
| **[B]** | My background knowledge, not checked against a source in this session |
| **[I]** | My own inference |

Most journal sites (PubMed Central, PLOS, Springer, Sage, Frontiers, Taylor & Francis) were blocked from here. Anything marked [S] or [B] should be opened by a person before it is quoted outside this note.

## 1. Verdict in short

1. **The bridge is real for structure, false for movement.** Cursive and Arabic share the same *rules of the game*: join inside a word, give each letter an entry and an exit, finish the body first and add dots and bars later, lift only at fixed places. They do not share *movements*: Arabic runs the other way and its curves turn the other way. A cursive writer brings knowledge, not a trained hand. [I], supported by section 4.
2. **The most useful single transfer is "body first, dots after".** Handwriting-recognition engineers use one name, *delayed strokes*, for the i-dot and t-cross in English and for the dots in Arabic [F][B].
3. **The most dangerous transfer is "dots are decoration".** In English a missing i-dot costs nothing. In Arabic the dots are the letter: 15 of the 28 letters in `arab.json` have dots, and ب ت ث ن ي share one joined body.
4. **Joins are where Arabic learners really fail**, in the one child study that counted (ligaturing and letter-shape errors lead the visual error types [A]). So the owner's instinct to teach joining early and explicitly is supported, more than the analogy itself is.
5. **No study has tested this analogy.** I found none that teaches Arabic (or any right-to-left script) by comparing it to Latin cursive. The recommendation below rests on indirect evidence and should be measured in the app.
6. **The analogy must be optional.** Many adults write print or a mixed hand. Every explanation below also works with print habits everybody has: dotting an i, crossing a t, signing a name.

## 2. English cursive in brief

### 2.1 Origins

- **Pen and speed.** Joined writing appears wherever people write fast with a pen that drags if lifted. Cursive forms were already in English charters before the Norman Conquest, and secretary hand served everyday writing in the 1500s [F: Wikipedia, Cursive].
- **Italic.** Renaissance chancery italic, written with a broad-edged quill, joins with short diagonal strokes and no loops [F].
- **Round hand.** English writing masters (Ayres, Banson, later Bickham, Shelley, Snell) turned italic into round hand from the 1660s. It spread to North America and became copperplate [F: Wikipedia, Round hand]. The pointed flexible pen gave thin upstrokes and thick downstrokes [B].
- **Spencerian.** Platt Rogers Spencer, about 1840: oval-based, strongly slanted, the US business hand from about 1850 to 1925 [F: Wikipedia, Spencerian script].
- **Palmer.** Austin Palmer, about 1888, published 1894: a plainer, faster Spencerian, written with the arm rather than the fingers and drilled as rhythmic elliptical motion. It lost ground from the 1950s to Zaner-Bloser [F: Wikipedia, Palmer Method].
- **Zaner-Bloser** (about 1904) teaches print first, then cursive [F: Wikipedia, Zaner-Bloser].
- **Decline.** By the 2006 SAT only 15% of essays were in cursive. The US Common Core standards (2009–2011) left cursive out; several states have required it again since 2013 [F: Wikipedia, Cursive].

### 2.2 How it works

- **Stroke families.** Zaner-Bloser builds every lowercase letter from four strokes: undercurve, downcurve, overcurve and slant, and groups letters by their first stroke (undercurve: i t u w e l b h f k r s j p; downcurve: a d g o c q; overcurve: n m y x v z) [S: publisher's stroke and grouping sheets].
- **Entry and exit strokes.** Each letter starts with a lead-in from the baseline and ends with a tail that becomes the next letter's lead-in [B].
- **Joins.** Most joins travel along the baseline (diagonal joins). After b, o, v and w the pen ends at the midline, so the join is a short horizontal "bridge" and the next letter starts high. The same e looks different in "be" and in "he" [B]. The English national curriculum names these as the diagonal and horizontal joining strokes and asks pupils to learn which letters are best left unjoined [B: gov.uk could not be opened].
- **Delayed strokes.** The dot of i and j and the cross of t and x are added after the whole word is written [B].
- **Pen lifts.** Schoolbook cursive writes a word without lifting. Real adult hands lift often: in 600 pupils of grades 4 to 9, those writing a mixed print-cursive hand were faster than pure print or pure cursive writers, and mixed-mostly-cursive was the most legible [S: Graham, Weintraub & Berninger 1998].
- **Baseline and rhythm.** Letters sit on a baseline, share a slant, and are written to a steady beat; Palmer drilled ovals and push-pulls for this [F for rhythm; B for the drills].
- **Minims.** The short downstroke of i, m, n, u is a *minim*. A run of minims is hard to read ("minimum" in Gothic script is fifteen near-identical strokes), and the dot on i was invented to tell the strokes apart [F: Wikipedia, Minim].

### 2.3 How it is taught

Warm-up patterns, then letters grouped by first stroke, each letter with its lead-in and tail, then two-letter joins sorted by join type, then words [B][S]. Two cautions from research:

- Drilling movements without letters barely helps. A meta-analysis of handwriting teaching found legibility and fluency gains near 0.6 standard deviations for teaching letters, and about zero for motor-only practice (project note `pedagogy.md`, ref. 11: Santangelo & Graham 2016; title checked [A], numbers from the project note).
- Cursive is not better than print. Reviews find no clear speed or legibility advantage either way [S: Graham et al. 1998; Bara & Morin 2013 found cursive more legible but slower in French and Quebec pupils]. One trial found a second year of print served 7-year-olds better than switching to cursive [A: Wolf, Abbott & Berninger 2016]. One classroom study found cursive training helped Italian first-graders' reading and writing against usual teaching (N = 141), but it compares more training with less, not cursive with print [A: Semeraro et al. 2019].

## 3. Correspondences

"Closeness" is my judgement [I]. Arabic facts not otherwise marked are [B] and agree with `arab.json` (`forms`, `connectsLeft`, `dots`).

| # | English cursive | Arabic | Closeness | Caveat | One sentence for a beginner |
|---|---|---|---|---|---|
| 1 | Dot the i and j after the word | Dots are written after the body [F: Abdelaziz et al. 2014 call them strokes "written delayed"]; adults usually finish the word first [S] | **High** for timing | In English the dot is decoration; in Arabic it decides the letter. Both "after each piece" and "after the word" are in use (design D3) | "Write the line first, then go back and dot it, as you dot your i's; but here the dots are the spelling." |
| 2 | Cross the t and x afterwards | The bar of ك and the stem of ط ظ are late strokes in our design (D3) | **Medium** | Order is a convention awaiting approval by a person who writes Arabic. See `ductus.md` | "Some letters get a last stroke added after the line, like crossing a t." |
| 3 | Lead-in and tail on every letter | Initial form = tail only; medial = both; final = lead-in plus an ending; isolated = neither | **High** for ب ت ث ن ي ل س ص ف ق; **low** for ع غ ه ك, whose core changes too | In cursive you can still see the print letter. In Arabic some forms must simply be learned | "A letter has arms: it reaches for the letter before it, the letter after it, both or neither." |
| 4 | After b o v w the next letter starts high and changes shape | A letter's shape depends on its neighbours | **Medium** | English: a few joins, small change. Arabic: every letter, every word | "The same letter dresses differently depending on who stands next to it." |
| 5 | Letters often left unjoined; habitual pen lifts | Six letters never join forward: ا د ذ ر ز و. The pen must lift after them | **Medium to high** | In English where you lift is personal style. In Arabic it is fixed by spelling, and the gap inside a word is smaller than the gap between words | "Six letters refuse to hold hands with the next one, so the word breaks into pieces." |
| 6 | Minims: "minimum" is a row of identical strokes | Teeth: ب ت ث ن ي inside a word are one small tooth each; س ش have three | **High** | The cursive reader counts strokes; the Arabic reader counts teeth and reads dots. Three teeth may be one س or three letters | "Small bumps in a row are told apart by their dots, just as the dot saves the i in 'minimum'." |
| 7 | Loops (l, e, f, g) and retraced stems (t, d, a) | Closed loops (م ف ق و ه ص ط) and tall strokes reached from the join | **Medium** | Arabic loops are small and fill in easily; the prototype lost them (design, "What the prototype showed"). Direction is in `ductus.md` | "Some letters have a small eye; keep it open." |
| 8 | Letters sit on a baseline; g j y p q hang below | Joins travel along the baseline; deep bowls and tails (ن ي س ص ق ل ج ع م ر و) | **High** for the baseline, **medium** for descenders | English descenders belong to the letter everywhere. Arabic tails mostly appear only when nothing follows, so a tail marks the end of a piece | "A letter grows its tail only when it is last." |
| 9 | Steady rhythm, one word in one movement | One connected piece is one stroke in the taught order (D3) | **Medium** | Learners lift between letters at first, and that must stay legal (D4) | "Let each piece flow; stopping is allowed." |

### Real differences

| Difference | What it means for teaching |
|---|---|
| **Right to left** | The line, the join and the dotting pass all run leftwards. Adults who mastered both scripts still drew loops more readily left to right [A: Alhaddad, thesis abstract] |
| **Mirrored curves** | Cursive is built on the undercurve and the anticlockwise oval. Arabic bowls, drawn from the right, turn clockwise. The thesis above calls the two scripts opposite in writing direction and in sense of rotation [A]. A cursive hand has not practised these movements [I] |
| **The hand travels over the fresh ink** | A right-hander writing leftwards is in the position of a left-hander writing English [I]. Left-handers find leftward writing more natural [F: Wikipedia, Mirror writing, citing Schott 2004] |
| **Joining is obligatory** | English print is a legitimate hand. Unjoined Arabic is not: it is "always cursive", in print too [F: Wikipedia, Arabic alphabet]. Isolated forms are the exception in real text |
| **Dots distinguish letters** | See row 1. Early Arabic was written without dots, and 18 skeleton shapes carried 28 letters; the dots were added because the text was ambiguous [F: Wikipedia, Rasm]. This is the i-dot story again, with higher stakes |
| **No capitals** | One case. Nothing to learn, nothing to transfer [F: "unicameral"] |
| **One mandatory ligature** | ل + ا is written لا and nothing else [F]. Cursive has no forced ligature |
| **The letter can change beyond recognition** | ه ع غ ك. Cursive has mild cases (r, s, z, b against print) |

## 4. Evidence

### 4.1 What supports the idea

| Finding | Source and strength | What it gives us |
|---|---|---|
| Adults with no Arabic who practised by hand learned the letters faster than those who typed or watched, and transferred to reading, spelling and writing new words | Wiley & Rapp 2021, *Psychological Science*, N = 42 adults, randomised [A]; 20 letters [S]. Strong design, small sample, the owner's exact population | Handwriting is the right vehicle. The study did not use analogy and I could not check whether its words were joined |
| Children's Arabic spelling errors: visual-orthographic errors are over a quarter of all errors, led by **ligaturing** and letter-shape formation | Yassin, Share & Shalhoub-Awwad 2020, 96 pupils, grades 1, 2 and 4 [A]. Descriptive, native children | Joins and forms are the real difficulty, so teach them explicitly |
| Joined, position-specific forms may *help* learning a word's spelling (better spelling for connected items, no faster reading); many dots slowed reading | Dai, Ibrahim & Share 2013 [S and index summary]. One study, children, "modest support" in the authors' words | Teach the joined word as a whole; expect dots to cost effort |
| Skilled readers handle connected words at least as well as unconnected ones | Khateb, Taha and colleagues 2013–2014 [S]. Several studies, native readers | The joined form is the normal form, not a harder variant |
| Position-dependent letter form is part of what readers encode: readers with letter-position dyslexia almost never made errors that would change a letter's form | Friedmann & Haddad-Hanna 2012, 11 patients [A]. Small, clinical | Learn each form in its position, inside words |
| Skilled readers also see ع and ـعـ as the same letter | Carreiras, Perea & Abu Mallouh 2012 [index summary] | The goal: forms linked to one identity. "Same letter, new neighbours" aims at this |
| Dots are an early, essential feature in recognising Arabic letters | Perea et al. 2016 [S; title checked] | Dots deserve their own exercise |
| Readers recover how a letter was written from its finished shape and use it to recognise it; viewers predict the next cursive letter from how the current stroke is moving | Babcock & Freyd 1988 [index summary]; Kandel, Orliaguet & Boë 2000 [A]. Small lab studies, adults, Latin script | The owner's remark that the meaning lies in "where the stroke is coming from" has experimental support |
| Fine motor control carries over between scripts: children's untaught Latin handwriting improved with years of Cyrillic practice | Asselborn et al. 2021, 190 children, quasi-experiment [A]. Both scripts run left to right | General pen control transfers. Says nothing about mirrored movement |
| Writing knowledge is partly independent of the limb: overall shape survives a change of effector, fluency and detail do not | Castiello & Stelmach 1993 [index summary]; Wright 1990 [S] | Shape knowledge transfers; smooth execution has to be earned again |
| Analogy instructions help novices learn movements a little | Carnero-Díaz et al. 2025 meta-analysis, 16 trials, effect about 0.3 [S; title checked]. Sports skills; no handwriting study that I found | Weak, indirect support for explaining by analogy |

### 4.2 What speaks against it, or limits it

| Finding | Source and strength | Consequence |
|---|---|---|
| **No direct test exists.** I found no study teaching Arabic, Hebrew, Persian or Urdu handwriting through Latin cursive | Absence after searching; not proof | Treat the bridge as a hypothesis and measure it (section 8) |
| Writing habits leak into other drawing, most strongly while a script is being learned: US and Israeli copiers followed the stroke paths of their own letters | Goodnow, Friedman, Bernbaum & Lehman 1973 [A]; Lieblich, Ninio & Kugelmass 1975, 484 children: Arab children drew a horizontal line right to left, Jewish children left to right [A] | Direction is a trained habit. Expect English writers to draw Arabic pieces left to right and bowls anticlockwise. The three order notes in design D4 target exactly these |
| The left-to-right preference survives years of writing Arabic | Alhaddad thesis, adults writing Latin only or Latin and Arabic [A] | The mirrored movement will feel awkward for a long time. Do not call it "the same as cursive" |
| Motor-only drills do nothing measurable | Santangelo & Graham 2016, via `pedagogy.md` | Keep warm-ups to real letters and to a handful of cards |
| Fixing stroke order can hurt: children under 4½ recognised symbols worse after order-constrained practice | Merritt, Swain, Vinci-Booher & James 2020 [title checked; S]. Very young children only | Supports the existing decision: order is advice, never a failure |
| Cursive has no proven advantage, and many adults do not write it | Section 2.3; 15% cursive on the 2006 SAT [F] | The bridge cannot be a prerequisite |
| Novices see Arabic letters by raw visual features and are slower on letters with more features; experts weigh features differently | Wiley, Wilson & Rapp 2016 [A; detail S] | A beginner's sense of "this looks like cursive" is not yet a reader's knowledge |
| Analogies carried too far create misconceptions that are hard to undo | Spiro, Feltovich, Coulson & Anderson 1989 [title checked; B]. Medical students, concepts not movements | Say where each analogy stops, every time. The table's caveat column is for that |

### 4.3 Teaching positional forms: by shape family, or as connected wholes?

No controlled comparison found. What exists points the same way [I]:

- Shape families cut the load: 18 bodies carry 28 letters [F], and letters that differ only by dots are the ones children confuse (`pedagogy.md` 4.1).
- Forms belong inside words (Dai 2013; Friedmann 2012; Yassin 2020 above).
- A 2026 review cited in `pedagogy.md` (ref. 36) recommends moving from partly connected to fully connected forms. Not re-opened here.

So: group **letters** by shape family, and teach **forms** inside joined words, from words with few joins to words with many. This is what `pedagogy.md` 4.1 already says; the cursive bridge adds the wording and the exercises, not a new order.

### 4.4 Adults who never learned cursive

1. **Never require it.** No card should need cursive knowledge.
2. **Use the print version of each idea**, which every writer of English has: you dot your i after its stem; you cross your t last; you join letters when you sign your name; in "minimum" you count strokes.
3. **Ask once** ("Do you write joined-up?") and show the cursive wording only on yes. Or show it to everyone as a second line: cheaper, and harmless [I].
4. **Give non-cursive writers one more supported card** on the first fully joined word (trace twice instead of once). Their gap is in idea, not in movement, since nobody arrives with the leftward movement [I].

## 5. Recommended learning path

### 5.1 Principles

1. **Letters by shape family, forms inside words** (4.3).
2. **A joined word within the first twenty cards.** The first word should show a join, a lift and delayed dots at once. باب does: two pieces, two dots.
3. **From few joins to many.** Words whose letters never join (ورد, دب) come soon after, as the "print" case, then fully joined words (بيت, ليل).
4. **Dots get their own contrast cards** as soon as two letters share a body.
5. **Say the analogy once per idea, with its limit**, as a one-line hint on the first card that needs it. The table in section 3 has the sentences.
6. **Order never fails a legible attempt** (design D4). Every check below is shape and dots; everything about order, lifts and direction is a note or is silent.

### 5.2 Order of families

| Step | Letters (ids) | Bridge idea introduced | First words (all in the content files) |
|---|---|---|---|
| 1 | `arab.alef`, `arab.beh`, `arab.teh`, `arab.noon`, `arab.yeh`, then `arab.theh` | Body first, dots after. One tooth, many letters. First join, first lift | باب, ابن, بيت, ناي, اثنان |
| 2 | `arab.dal`, `arab.reh`, `arab.waw`, `arab.zain`, `arab.thal` | Letters that never join forward. Tails | يد, دب, نار, نور, ورد, رز, زر, زيت, بارد |
| 3 | `arab.lam`, `arab.meem`, `arab.lam-alif`, then `arab.kaf`, `arab.heh` | Fully joined words. The forced ligature. Late bar of ك. A letter that changes a lot (ه) | لا, من, دم, ليل, يوم, مال, نام, مدار, مدير |
| 4 | `arab.jeem`, `arab.hah`, `arab.khah` | A join that enters from above in some hands | — |
| 5 | `arab.seen`, `arab.sheen`, `arab.sad`, `arab.dad` | Three teeth as one letter; "minimum" | — |
| 6 | `arab.tah`, `arab.zah` | Late stem | — |
| 7 | `arab.ain`, `arab.ghain` | Core shape changes with position | — |
| 8 | `arab.feh`, `arab.qaf` | Loops; tail depth | — |
| 9 | `arab.hamza`, `arab.taa-marbuta`, `arab.alif-maqsura` | Marks after the dots | — |

Differences from today's data, both **small content changes**:

- `arab.noon` and `arab.yeh` before `arab.theh`: ث unlocks only اثنان among early words; ن and ي unlock ابن, بيت and ناي.
- `arab.lam`, `arab.meem` (group `arab.g.lam-mim-ha`) move from tenth to third, as `pedagogy.md` 4.1 already proposes. Today their `order` is 26 to 28.

One thing found while checking: words spelled with أ (أب, أم, أخ, أنا, أسد, أنف) need `arab.hamza`, because أ is listed as a variant of that item and `spellWith` in `lib/app/adapters.dart` maps it there. Hamza is in the last group, so the commonest two-letter words stay locked until the end. Worth a separate decision (**medium**).

### 5.3 When joined forms and words start

- **Joined forms:** with the first word, at card 16 below. No card teaches the four forms of a letter as a table.
- **First joined word starts at trace, not recall.** Today a new word is first written from its sound (practice-session spec, "Word cards"). That suits Russian print, where a word is its known letters side by side. An Arabic word contains shapes the learner has never written (initial ب, the join). For Arabic, until the letter's joined form has been written once in any word, start the word at trace (**medium**: a planner rule; the ladder itself exists as the "quick" ladder).

## 6. Exercises

Assistance levels are those of `lib/learning/assistance.dart`. Card purposes are those of `CardPurpose` in `session_planner.dart`.

### E1. Leftward warm-up, on real letters

- **Goal:** feel the right-to-left, clockwise movement once before it matters.
- **Sees and does:** a strip of three cells: ا, then ب ب ب written right to left without dots, then dotted.
- **App checks:** shape and dots only. A piece written left to right gets the one order note.
- **Carried by:** `CardPurpose.burst` with `stripCount: 3` on `arab.alef` and `arab.beh`, at copy level.
- **Evidence:** weak. Motor-only drills do nothing, so this uses letters and stays at two cards.
- **Size:** small (allow a burst strip on a new item). The dotless strip is medium.

### E2. Same body, only the dots change

- **Goal:** dots are the letter.
- **Sees and does:** writes ب, then ت, then ث from their names with no model; later ن ي, ر ز, د ذ.
- **App checks:** dots count and side ("Dots carry the letter" in the assessment spec). Body shape as usual.
- **Carried by:** `CardPurpose.contrast` at recall, using the `confusables` already listed on each item.
- **Stronger variant:** the grey body is already drawn; the learner adds only the dots. Medium: a new card variant, graded by the existing dots check.
- **Size:** small for contrast cards; medium for dots-only.

### E3. Same letter, new neighbours

- **Goal:** one letter, several forms; the tail appears only at the end.
- **Sees and does:** two or three word cards in a row that share a letter, the letter tinted in the model. For ن: نور (first), اثنان (middle and alone), ابن (last, joined).
- **App checks:** word legibility as now (whole word and sliding windows).
- **Carried by:** word cards at copy, then recall. The `position` field on letter examples already says initial, medial or final.
- **Size:** medium (choose words by letter position; tint one letter of the model).

### E4. One connected movement, dots afterwards

- **Goal:** the cursive idea itself.
- **Sees and does:** traces بيت as one line with three bumps, then adds five dots. Hint: "Write the line, then dot it, like the i's in 'minimum'. Here the dots are the spelling."
- **App checks:** legibility. Lifts between letters are fine. Dots before the body get the one note, at trace and copy only. Dots after each piece or after the word are both silent.
- **Carried by:** word card at trace, then copy. Demo when the word has approved strokes (design D2).
- **Size:** medium for trace-first; **needs new stroke data** for the demo (tasks 3.1 to 3.3).

### E5. Spot where the pen lifts

- **Goal:** the six letters that never join forward.
- **Sees and does:** the word is shown with its pieces in alternating tints; the learner copies it. Variant: before writing, the learner taps each gap.
- **App checks:** copy variant: legibility. Tap variant: taps against the breaks, which follow from `connectsLeft: false` in `arab.json`. No stroke data needed. A wrong tap shows the answer; nothing fails.
- **Carried by:** word card at copy. Best words: ورد (three letters, no join), دب, نار, بارد, then بيت (no lift at all) as the contrast.
- **Size:** medium (tinting pieces in the model; the tap variant is a new, ungraded interaction).

### E6. Three times, smoothly

- **Goal:** rhythm and fewer lifts, after the word is already legible.
- **Sees and does:** writes an acquired word three times in a strip.
- **App checks:** legibility. Speed is shown, never failed (the existing speed rule).
- **Carried by:** `CardPurpose.burst`, which exists for accurate-but-slow items.
- **Size:** small (let it apply to words).

## 7. The first 60 cards

Assumptions: an adult who passes first try. Letters follow the fast ladder (trace, cover-write-compare, three recalls, two of them spaced). ا is a single stroke and takes the quick ladder. Words take trace, copy, two recalls (5.3). Words appear only when all their letters are acquired and at least three letters are (the current gate). Cards 1 to 31 are a first session, 32 to 60 a second. The planner will reorder when attempts fail; this is the intended line.

Two places where the list is simpler than today's rules in `mastery.dart`: the rung skip lands on cover-write-compare, which asks for two passes, so each letter may take one more W card than shown (about eight cards over the list); and session 1 introduces five letters, the upper end of the adult batch, which `pedagogy.md` 3.6 allows for a family sharing one body.

Every id below was checked against `arab.json` (letters) and against `domains.json` `shortWords.ar`, domain words and letter examples (words, id `word.arab.<text>` as built by `wordEntriesFor`).

Levels: T trace, C copy, W cover-write-compare, R recall. Size: **S** small change or none, **M** medium, **D** needs new stroke data. Every trace card gains the stroke demo once its form is approved (D, tasks 1.x to 3.x); the card works without it today.

| # | Item | Level | Exercise and hint | Size |
|---|---|---|---|---|
| 1 | `arab.alef` | T | One downstroke | S |
| 2 | `arab.alef` | C | | S |
| 3 | `arab.beh` | T | E4 in small: "the line first, then its dot" | S |
| 4 | `arab.beh` | W | | S |
| 5 | `arab.alef` | R | | S |
| 6 | `arab.beh` | R | | S |
| 7 | `arab.teh` | T | E2: "same line, two dots on top" | S |
| 8 | `arab.teh` | W | | S |
| 9 | `arab.alef` | R | acquired | S |
| 10 | `arab.beh` | R | | S |
| 11 | `arab.teh` | R | | S |
| 12 | `arab.beh` + `arab.teh` | R | E2 as a contrast pair; ب acquired | S |
| 13 | `arab.teh` | R | | S |
| 14 | `arab.noon` | T | "one dot above, deeper bowl" | S |
| 15 | `arab.teh` | R | acquired; three letters known, words open | S |
| 16 | `word.arab.باب` | T | E4 + E5: "two pieces: ب holds ا; ا never holds the next letter; then two dots" | M |
| 17 | `arab.noon` | W | | S |
| 18 | `word.arab.باب` | C | pieces tinted | M |
| 19 | `arab.noon` | R | | S |
| 20 | `word.arab.باب` | R | | S |
| 21 | `arab.noon` | R | | S |
| 22 | `arab.yeh` | T | "two dots below" | S |
| 23 | `word.arab.باب` | R | acquired | S |
| 24 | `arab.noon` | R | acquired | S |
| 25 | `arab.yeh` | W | | S |
| 26 | `word.arab.ابن` | T | E3: "ن is last, so it keeps its tail" | M |
| 27 | `arab.yeh` | R | | S |
| 28 | `word.arab.ابن` | C | | S |
| 29 | `arab.yeh` | R | | S |
| 30 | `word.arab.ابن` | R | | S |
| 31 | `arab.yeh` | R | acquired; end of session 1 on a likely pass | S |
| 32 | `word.arab.بيت` | T | E4: "one line, three bumps, then five dots: your first fully joined word" | M |
| 33 | `word.arab.ابن` | R | acquired | S |
| 34 | `word.arab.بيت` | C | | S |
| 35 | `arab.theh` | T | E2: "three dots" | S |
| 36 | `word.arab.بيت` | R | | S |
| 37 | `arab.theh` | W | | S |
| 38 | `arab.teh` + `arab.theh` | R | E2 contrast pair | S |
| 39 | `word.arab.بيت` | R | acquired | S |
| 40 | `arab.theh` | R | | S |
| 41 | `word.arab.ناي` | T | E3 + E5: "ن first, ا ends the piece, ي stands alone with its tail" | M |
| 42 | `arab.theh` | R | acquired | S |
| 43 | `word.arab.ناي` | C | | S |
| 44 | `arab.beh` + `arab.yeh` | R | E2 contrast: dot below, two dots below | S |
| 45 | `word.arab.ناي` | R | | S |
| 46 | `arab.dal` | T | "a letter that never joins forward" | S |
| 47 | `arab.dal` | W | | S |
| 48 | `word.arab.ناي` | R | acquired | S |
| 49 | `arab.dal` | R | | S |
| 50 | `arab.reh` | T | "drops below the line; never joins forward" | S |
| 51 | `arab.dal` | R | | S |
| 52 | `arab.reh` | W | | S |
| 53 | `arab.dal` | R | acquired | S |
| 54 | `word.arab.يد` | T | "ي reaches د; د ends the piece" | M |
| 55 | `arab.reh` | R | | S |
| 56 | `word.arab.يد` | C | | S |
| 57 | `arab.reh` | R | | S |
| 58 | `word.arab.بيت` ×3 | C strip | E6: three times, smoothly | S |
| 59 | `arab.reh` | R | acquired | S |
| 60 | `word.arab.باب` | R | closing card, a likely pass | S |

Next in line, same pattern: `word.arab.يد` recalls; `word.arab.نار`; `word.arab.دب` (E5: "two letters, no join, like print"); `arab.waw`; `word.arab.ورد` (E5: three letters, three pieces); `word.arab.نور`; `arab.zain` (E2 against ر); `word.arab.رز`, `word.arab.زر`, `word.arab.زيت`; `arab.thal`; `word.arab.بارد`; `word.arab.اثنان` (E3 for ن); then step 3 with `word.arab.لا`, `word.arab.من`, `word.arab.دم`, `word.arab.ليل`, `word.arab.يوم`, `word.arab.مال`, `word.arab.نام`.

The only existing joined-form entry in `enrichment.json` is `ph.arab.join1` (باب), which matches card 16.

### Work this implies

| Size | Item |
|---|---|
| Small | Hint sentences per card (section 3). ن ي before ث; ل م moved to third. Burst strips on words. Contrast pairs already exist |
| Medium | Arabic words start at trace while a joined form is new. Tint the pieces, or one letter, in the word model. Dots-only card. Tap-the-gaps card. Hamza early, to unlock أ words |
| Needs stroke data | Every demo and next-stroke hint; the connected-stroke word demo. All of it is already in the change's tasks 1 to 3 |

Nothing here adds a way to fail. E2 fails only on wrong dots, which is legibility today.

## 8. Gaps

1. **No direct evidence** that a cursive analogy speeds Arabic learning. Measurable in the app: show the cursive hints to half of new Arabic learners and compare first-try legibility on cards 16, 32 and 41, and the rate of the three order notes.
2. **Wiley & Rapp's materials** (isolated letters or joined words) not checked; full text unreachable.
3. **Mirrored movement in adult learners.** I found drawing and loop studies, not studies of adults learning a right-to-left script. Whether left-handers find Arabic easier is plausible and untested here.
4. **Dots after each piece or after the word.** Sources say "delayed" and "usually after the word" [F][S], but none counts how native writers split. Both stay accepted.
5. **Late strokes of ك ط ظ** as "t-crosses" rest on design D3 and need the Arabic writer's approval. See `ductus.md`.
6. **Starting words at trace** is an inference from the join evidence, not a tested rule.
7. **Share of adults who write cursive** today: only the 2006 SAT figure. No current survey found.
8. **Not opened in full:** every source marked [S]. The joins and unjoined letters of the English curriculum and the Zaner-Bloser stroke names are from memory and search summaries.

## Sources

Opened as abstract [A] or full page [F]:

- Wiley, R. W., & Rapp, B. (2021). The effects of handwriting experience on literacy learning. *Psychological Science* 32(7). https://doi.org/10.1177/0956797621993111 [A]
- Wiley, R. W., Wilson, C., & Rapp, B. (2016). The effects of alphabet and expertise on letter perception. *JEP: Human Perception and Performance*. https://doi.org/10.1037/xhp0000213 [A]
- Yassin, R., Share, D. L., & Shalhoub-Awwad, Y. (2020). Learning to spell in Arabic: the impact of script-specific visual-orthographic features. *Frontiers in Psychology*. https://doi.org/10.3389/fpsyg.2020.02059 [A]
- Friedmann, N., & Haddad-Hanna, M. (2012). Letter position dyslexia in Arabic: from form to position. *Behavioural Neurology*. https://doi.org/10.3233/BEN-2012-119004 [A]
- Goodnow, J., Friedman, S. L., Bernbaum, M., & Lehman, E. B. (1973). Direction and sequence in copying. *Journal of Cross-Cultural Psychology* 4(3). https://doi.org/10.1177/002202217300400301 [A]
- Lieblich, A., Ninio, A., & Kugelmass, S. (1975). Developmental trends in directionality of drawing in Jewish and Arab Israeli children. *Journal of Cross-Cultural Psychology*. https://doi.org/10.1177/002202217564013 [A]
- Alhaddad, G. The biscriptual advantage in graphomotor control (doctoral thesis, abstract in French). https://doi.org/10.70675/2e9ecc92z5030z4e90z8b5dz6ae19fd3b48f [A]
- Asselborn, T., et al. (2021). The transferability of handwriting skills: from the Cyrillic to the Latin alphabet. *npj Science of Learning*. https://doi.org/10.1038/s41539-021-00084-w [A]
- Kandel, S., Orliaguet, J.-P., & Boë, L.-J. (2000). Detecting anticipatory events in handwriting movements. *Perception*. https://doi.org/10.1068/p2864 [A]
- Semeraro, C., Coppola, G., Cassibba, R., & Lucangeli, D. (2019). Teaching of cursive writing in the first year of primary school. *PLoS ONE*. https://doi.org/10.1371/journal.pone.0209978 [A]
- Wolf, B., Abbott, R. D., & Berninger, V. W. (2016). Effective beginning handwriting instruction. *Reading and Writing*. https://doi.org/10.1007/s11145-016-9674-4 [A]
- Salameh-Matar, A., Khoury Metanis, A., & Khateb, A. (2024). Early handwriting performance among Arabic kindergarten children. *Journal of Writing Research*. https://doi.org/10.17239/jowr-2024.16.01.03 [A] (background: orthographic knowledge outweighs motor skill for writing letters from dictation)
- Morin, M.-F., Lavoie, N., & Montésinos-Gelet, I. (2012). The effects of manuscript, cursive or manuscript/cursive styles on writing development in Grade 2. https://doi.org/10.20360/G21S3V [A; the abstract gives no direction of effect, so it is not used above]
- Abdelaziz, I., Abdou, S., & Al-Barhamtoshy, H. (2014). Large vocabulary Arabic online handwriting recognition system. https://arxiv.org/abs/1410.4688 [F, abstract page]
- Wikipedia: Cursive https://en.wikipedia.org/wiki/Cursive · Round hand https://en.wikipedia.org/wiki/Round_hand · Spencerian script https://en.wikipedia.org/wiki/Spencerian_script · Palmer Method https://en.wikipedia.org/wiki/Palmer_Method · Zaner-Bloser https://en.wikipedia.org/wiki/Zaner-Bloser_(teaching_script) · Minim https://en.wikipedia.org/wiki/Minim_(palaeography) · Arabic alphabet https://en.wikipedia.org/wiki/Arabic_alphabet · Rasm https://en.wikipedia.org/wiki/Rasm · Ruqʿah https://en.wikipedia.org/wiki/Ruq%CA%BFah · Mirror writing https://en.wikipedia.org/wiki/Mirror_writing [F]

Title and authors checked in an index; content from the index's one-line summary or a search summary [S]:

- Dai, J., Ibrahim, R., & Share, D. L. (2013). The influence of orthographic structure on printed word learning in Arabic. *Writing Systems Research*. https://doi.org/10.1080/17586801.2013.827563
- Taha, H., Ibrahim, R., & Khateb, A. (2012). How does Arabic orthographic connectivity modulate brain activity during visual word recognition. *Brain Topography*. https://doi.org/10.1007/s10548-012-0241-2 · Khateb et al. (2014), *Reading and Writing*. https://link.springer.com/doi/10.1007/s11145-014-9499-y
- Carreiras, M., Perea, M., & Abu Mallouh, R. (2012). Priming of abstract letter representations may be universal: the case of Arabic. *Psychonomic Bulletin & Review*. https://doi.org/10.3758/s13423-012-0260-8
- Perea, M., Abu Mallouh, R., Mohammed, A., Khalifa, B., & Carreiras, M. (2016). Do diacritical marks play a role at the early stages of word recognition in Arabic? *Frontiers in Psychology*. https://doi.org/10.3389/fpsyg.2016.01255
- Babcock, M. K., & Freyd, J. J. (1988). Perception of dynamic information in static handwritten forms. *American Journal of Psychology*. https://doi.org/10.2307/1422797
- Merritt, E., Swain, S. N., Vinci-Booher, S., & James, K. H. (2020). Constraining stroke order during manual symbol learning hinders subsequent recognition in children under 4½ years. *Frontiers in Psychology*. https://doi.org/10.3389/fpsyg.2020.00500
- Graham, S., Weintraub, N., & Berninger, V. (1998). The relationship between handwriting style and speed and legibility. *Journal of Educational Research* 91(5). https://doi.org/10.1080/00220679809597556
- Bara, F., & Morin, M.-F. (2013). Does the handwriting style learned in first grade determine the style used in the fourth and fifth grades… *Psychology in the Schools*. https://doi.org/10.1002/PITS.21691
- Santangelo, T., & Graham, S. (2016). A comprehensive meta-analysis of handwriting instruction. *Educational Psychology Review*. https://doi.org/10.1007/S10648-015-9335-1 (numbers from `docs/research/pedagogy.md`)
- Castiello, U., & Stelmach, G. E. (1993). Generalized representation of handwriting: evidence of effector independence. *Acta Psychologica*. https://doi.org/10.1016/0001-6918(93)90004-B · Wright, C. E. (1990). Generalized motor programs: reexamining claims of effector independence in writing. *Attention and Performance XIII*.
- Carnero-Díaz, Á., Pecci, J., Calvo-Lluch, Á., & Camacho-Lazarraga, P. (2025). Use your imagination for better performance: effects of analogy instruction in motor skills. *Psychology of Sport and Exercise*. https://doi.org/10.1016/j.psychsport.2024.102766 · Liao, C.-M., & Masters, R. S. W. (2001). Analogy learning: a means to implicit motor learning. *Journal of Sports Sciences*. https://doi.org/10.1080/02640410152006081
- Spiro, R. J., Feltovich, P. J., Coulson, R. L., & Anderson, D. K. (1989). Multiple analogies for complex concepts: antidotes for analogy-induced misconception in advanced knowledge acquisition. https://doi.org/10.1017/cbo9780511529863.023
- Zaner-Bloser stroke and letter-grouping sheets. https://www.zaner-bloser.com/texas/RG0123N_download_strokes.pdf · https://www.zaner-bloser.com/texas/RG0123N_download_groupings.pdf
- Alkadi, H. (2015). Orthographic errors of English-speaking learners of Arabic (PhD thesis, Newcastle): error types include letter shape, dots, letter form and writing direction. https://dspace.ncl.ac.uk/jspui/handle/10443/3098 (not used above; the closest study of the owner's population and worth opening)

Project files read: `openspec/changes/arabic-stroke-order/` (proposal, design, tasks, spec), `docs/research/pedagogy.md`, `docs/research/placement-and-progression.md` (outline), `openspec/changes/design-learning-runtime/specs/practice-session/spec.md`, `lib/learning/` (assistance, mastery, session planner, unlocks, models), `lib/app/adapters.dart`, `assets/content/arab.json`, `domains.json`, `enrichment.json`.
