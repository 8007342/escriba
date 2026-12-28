# Arabic ductus: how the pen moves

Research for the `arabic-stroke-order` change, written on 2026-12-27. The same ductus is in `ductus.json` as data. Nobody who writes Arabic has reviewed this. It is evidence for the review sheet, not a replacement for the review.

## 1. What this rests on

Most handwriting sites could not be opened from this forge (connections were reset), so the evidence is narrower than planned but stronger in one place: real pen recordings.

| Id | Source | What it gave | Opened? |
|---|---|---|---|
| `adab-kour` | ADAB online handwriting database, sets 1–3: tablet pen traces of Tunisian place names by about 130 writers. G. Kour's thesis repository holds 7,470 of these words cut by hand into letters (55,807 letters, 27,423 connected pieces). | Start point, direction, pen lifts, timing of dots and late strokes, measured for this research with Lua scripts | Yes, data downloaded and measured |
| `wightwick-gaafar` | Wightwick and Gaafar, *Mastering Arabic Script: A Guide to Handwriting* (2005), models by Prof. Mohammed Hamaam, Cairo | Written instructions per letter. It teaches ruqʿah and compares it with naskh. | Yes, full text |
| `awde-samano` | Awde and Samano, *The Arabic Alphabet: How to Read and Write It* (1986) | Written instructions per letter, naskh shapes | Yes, full text |
| `ghali` | Ghali, *Write It in Arabic* (workbook) | Written instructions per letter, naskh shapes | Yes, full text |
| `arabic-ink` | `docs/motion.md` of the arabic-ink project | Notes on lam-alif, joins and dot timing, checked by its author against ADAB traces | Yes |
| Wikipedia | History of the Arabic alphabet, Arabic diacritics, Ibn Muqla, Naskh, Ruqʿah, Arabic alphabet | History | Yes |

The books are scans without their figures, so only their sentences count here, not their arrow diagrams.

**Limits of the pen data.** The writers are Tunisian adults writing everyday handwriting on a tablet, not school naskh. Kour's files hold the letter bodies only, so dots and late strokes were recovered by matching them against the raw traces and assigning each leftover stroke to the nearest letter; that step is approximate. Percentages are over samples, not balanced per writer, unless stated. The set has no isolated or final kaf, no lam-alif (measured separately on the raw traces) and few final ayn, jim and sad.

**Not opened, so not used as evidence:** *Alif Baa* (Georgetown; the archive.org copy is lending-only), the Sakkal naskh chart with arrows, university letter animations, ministry schoolbooks, alifbatourguide.com. Where a search-result snippet from one of these is mentioned below, it is marked as a snippet.

## 2. Origins, where they explain the hand

- **From Nabataean cursive.** The Arabic alphabet is traced to the cursive form of Nabataean Aramaic, written quickly with joined letters on papyrus, through a transitional "Nabataeo-Arabic" stage (3rd to 5th century). Joining is inherited from that everyday hand, which is why the join runs along the baseline and the pen moves right to left without lifting. (Wikipedia, History of the Arabic alphabet.)
- **Six letters do not join forward.** The count is right: ا د ذ ر ز و join only to the letter before. Every book opened says so. Hamza ء joins on neither side. A non-joining letter ends the connected piece, so the next letter starts a new pen-down. Why exactly these six is not explained in any source opened; from background knowledge, their strokes end by running down and away from the baseline, which leaves nothing to carry on from.
- **Dots came later.** The inherited letters had merged into about 15 distinct shapes for 28 sounds. Dots (iʿjām) were added to tell them apart; the first dated document with dots is a papyrus of 643, and they became obligatory much later. Early Qur'ans have none. (Wikipedia.) This is why the hand still treats dots as additions to a finished skeleton.
- **Reed pen and proportion.** The classical tool is the cut reed (qalam). Ibn Muqla (Baghdad, born 885/886) or his brothers are credited with the "proportioned script": every letter is measured by the rhombic dot of the pen, the height of the alif, and a circle whose diameter is that alif. (Wikipedia, Ibn Muqla.) This is the dot-measured system the proposal leaves out of scope. A broad pen held at a fixed angle also explains why calligraphers pull strokes downward and leftward and lift the pen more often than a ballpoint writer does.
- **Naskh and ruqʿah.** Naskh is the book hand and the base of printing type; Arab children learn it first. Ruqʿah was standardised by Ottoman calligraphers in the 19th century as the fast everyday hand, and pupils move to it at about 11 or 12 (Wightwick and Gaafar). Ruqʿah sits on the line where naskh drops below it, smooths the teeth of س, merges two dots into a dash and three into a caret, and joins letters into ج ح خ from above. The ADAB writers mix both. For an Amiri model the naskh versions below apply; ruqʿah habits are listed as variants.

## 3. Rules that hold for every letter

1. **Right to left, top to bottom.** A stroke that stands alone starts at its top or its right end. All sources.
2. **One connected piece is meant to be one stroke**, and the textbooks say so ("try not to take your pen off the page"). Real writers lift more: in ADAB a two-letter piece is one pen-down in 95% of cases, a three-letter piece in 77%, a piece of four or more letters in 41%. Lifts cluster before medial ج ح خ (79–86%), ص ض (74%), ط (67%), ك (54%), م (50%), ه (48%), ف ق (35%). These are the letters whose loop or roof starts by going against the writing direction. This supports design decision D4: lifts inside a piece must never be a fault.
3. **A joined letter that has an upright starts it from below and comes back down the same line**: final alif goes bottom-up; medial and final lam, medial ba-family teeth, final dal go up and retrace. All three textbooks and the pen data agree.
4. **Loops turn clockwise** (as seen on the page): و ف ق ص ض ط ظ and, for most writers, م. The pen data is 97–100% clockwise for all of these except mim. The font tracer had several of them backwards.
5. **Bowls that open to the right** (ج ح خ ع غ) are reached by a sweep down-left and finish to the right. Bowls of ن س ص ي ق ل finish by rising at the left.
6. **Late strokes**: the stem of ط ظ and the top stroke of initial and medial ك are separate strokes written after the body. Then dots, then hamza and other marks.

## 4. Dots and marks

**When.** The three textbooks agree: finish the whole word first, then add dots from right to left, then vowel signs from right to left. Wightwick and Gaafar add that this holds "even with non-joining letters" and compare it with crossing t's in English.

Real writers mostly do something else. In ADAB, taking single-word labels with at least two connected pieces and the dots of every piece but the last (5,194 dots): 84% were written before the word was finished, that is, after their own piece; 16% at the end of the word. Of 76 writers with at least five such dots, 51 dotted piece by piece at least 80% of the time, 25 were mixed, and none waited for the end of the word consistently. The arabic-ink notes report the same pattern from the same database (dots both delayed and in between).

So the open question in the design has two honest answers: **schoolbooks for learners say after the whole word; practised writers dot each piece as they finish it.** Both must be accepted. For the demo, either is defensible; after-the-word matches what the learner's textbook says, after-each-piece matches what the hand will do later.

**Order among dots.** Across letters, right to left (74% of consecutive pairs in ADAB; textbook rule). Within one letter:

- Two dots: no preferred order (2,641 right-first, 2,630 left-first). About a third of the time they are one short dash. Recommend right, then left, for consistency with the right-to-left rule.
- Three dots: the lower pair first, the top dot last (448 of 469). The pair is right-then-left in 61%. Many writers make a dash and a dot, or one caret.
- A dot is never written before its own letter's body (59 of about 37,000 leftover strokes came before their piece).

**Hamza and other marks.** Carrier first, then the hamza; in a word, the hamza goes on with the dots after the word (Wightwick and Gaafar). The stem of ط and the top stroke of ك are added "along with any dots". Which comes first, the stem of ظ or its dot, is not stated anywhere; stem first is assumed.

## 5. Isolated forms

One row per body. "Pen-downs" counts the body and late strokes; dots and marks come on top. Confidence: **high** means consistent pen data (90% or more, at least 50 samples) plus at least one textbook that agrees and none that disagrees; **medium** means one kind of source only, a sizeable minority variant, or few samples; **low** means the sources conflict or are thin.

| Body | Letters (ids) | Pen-downs | Path | Then | Confidence and support |
|---|---|---|---|---|---|
| alif | `arab.alef` | 1 | Top → straight down to the baseline. | hamza after, for أ إ | **High.** ADAB: 98% end at the bottom (n=5,174). All three textbooks say top to bottom. |
| ba | `arab.beh` `arab.teh` `arab.theh` | 1 | Right tip → short drop → long shallow run left → small rise at the left end. | ب one dot below; ت two above; ث three above | **High.** ADAB n=350, 86% start at the right, 81% end top left. Wightwick–Gaafar, Awde–Samano. |
| nun | `arab.noon` | 1 | Top right → down → round bowl under the baseline → up to the top left. | one dot above | **High.** ADAB n=470, 93% start right, 94% end top left. |
| ya | `arab.yeh` `arab.alif-maqsura` | 1 | Top right → short stroke left → back right and down (an S bend) → wide bowl to the left → rise at the left end. | ي two dots below; ى none | **High.** ADAB n=749, 90% start right. Awde–Samano note the several changes of direction. |
| jim | `arab.jeem` `arab.hah` `arab.khah` | 1 | **Top left** → right along the roof → sharp turn back → sweep down-left → round the bottom → finish to the right, bowl opening right. | ج one dot inside the bowl; خ one above | **High.** ADAB n=179: 75% start top left (90% with top centre), 91% end bottom right, 98% one stroke. Wightwick–Gaafar: start a little above the line, loop round clockwise, add the curved tail. Snippet only, not opened (Beard): first stroke rightward, acute turn, wide arc. |
| dal | `arab.dal` `arab.thal` | 1 | Top → down, leaning right → turn at the baseline → run left. | ذ one dot above | **High.** ADAB n=809, 96% start at the top, 90% end left. Awde–Samano: a downstroke and a base stroke. |
| ra | `arab.reh` `arab.zain` | 1 | Top right → curve down-left under the baseline. | ز one dot above | **High.** ADAB n=1,627, 94% start top right, 95% end bottom left. |
| waw | `arab.waw` | 1 | Right side of the head, where head and tail meet → left under the head → up and over the top, **clockwise** → down through the start → tail sweeping down-left. | | **High.** ADAB n=710, 97% clockwise, 86% start top right. Ghali: a circle written clockwise that starts and ends on the line, then the tail. |
| sin | `arab.seen` `arab.sheen` | 1 | Top right → three teeth, each down and up → down into the bowl → sweep left → rise at the left end. | ش three dots above | **High.** ADAB n=222, 95% start right, 93% end top left. Wightwick–Gaafar. |
| sad | `arab.sad` `arab.dad` | 1 | **Left end of the loop, on the baseline in the middle of the letter** → up and right over the top, clockwise → back left along the baseline → small tooth → bowl → sweep left → rise. | ض one dot above | **High.** ADAB n=55, 100% clockwise. Wightwick–Gaafar: start the loop on the left, in the centre of the letter; the tooth after the loop is essential. Awde–Samano also insist on the tooth. |
| ta | `arab.tah` `arab.zah` | 2 | **Loop first**: left end of the loop on the baseline → up and right over the top, clockwise → back left along the baseline. **Then the stem**, from the top straight down. | ظ one dot above the loop | **High.** ADAB: the stem is a separate later stroke, drawn downward in 555 of 571 cases and almost never before the body. Wightwick–Gaafar: loop at the bottom first, clockwise, then the vertical stroke downwards. Awde–Samano: loop first, downstroke last. |
| ayn | `arab.ain` `arab.ghain` | 1 | **Top right tip of the small head** → left over the top → down → right to close the "c" → turn back and sweep down-left → round the big bowl → finish to the right. | غ one dot above | **High** for order and direction. ADAB n=26: 84% start top centre or right, 92% end bottom right, 25 of 26 in one stroke. Both textbooks: the head is a large hamza, the tail sweeps below. Awde–Samano teach two strokes (see §7). |
| fa | `arab.feh` | 1 | Right of the head, where head and body meet → left under the head → up and over the top, **clockwise** → down through the start → onto the baseline → long shallow run left → rise at the left end. | one dot above the head | **Medium.** ADAB n=226: 99% clockwise, 84% start at the right. No textbook opened states the direction. |
| qaf | `arab.qaf` | 1 | Head as fa → deep round bowl under the baseline → up to the top left. | two dots above the head | **Medium.** Same data (ADAB groups ف and ق). |
| kaf | `arab.kaf` | 1 + mark | Top right → straight down → turn → run left along the baseline → small rise. Then the small hamza-like mark inside. | the mark | **Medium.** No pen data. Awde–Samano and Ghali: the mark inside is a hamza shape and part of the letter. Order by the general rule "main shape first"; body path by analogy with lam. |
| lam | `arab.lam` | 1 | Top → straight down below the baseline → round hook to the left → rise at the left end. | | **High.** ADAB n=243, 92% start top right. Awde–Samano. |
| mim | `arab.meem` | 1 | Lower left of the head, on the line → up and right over the top, **clockwise** → back left under the head → a short way further left → turn down into the straight tail. | | **Medium.** Disagreement, see §7. ADAB n=199: 73% clockwise. Wightwick–Gaafar: clockwise. Ghali: counter-clockwise. |
| ha | `arab.heh` `arab.taa-marbuta` | 1 | Top → down the left side → round the bottom → up the right side → close at the top (counter-clockwise). | ة two dots above | **Low.** Disagreement, see §7. ADAB n=749: 66% this way. Wightwick–Gaafar: clockwise. |
| hamza | `arab.hamza` | 1 | Top right → left over the top → down → right to close the small "c" → straight tail back to the lower left. | | **Medium.** ADAB n=102: 85% start top right or centre, 94% end bottom left, one stroke in 100 of 103. Textbooks describe the shape, not the direction. |
| lam-alif | `arab.lam-alif` | 2 | **Lam first**: top right → down, leaning left → round the foot to the left. **Then the alif**: top left → down-right to the foot. | | **Medium.** ADAB raw traces of the word أولاد (about 140 samples): the lam starts at the top right in about 90%; where the alif was found as its own stroke (83 samples) it was drawn downward every time. arabic-ink reads Amiri's glyph the same way. Not independent of each other; no textbook sentence. |

### The letters the font tracer got wrong

| Letter | Tracer | Correct |
|---|---|---|
| ا | bottom-up | Top-down when isolated. Bottom-up **only** when joined to the letter before. |
| ج ح خ | backwards | Start top left, roof to the right, then the sweep. The design's guess was right. |
| ع غ | backwards | Start at the top right tip of the head; the bowl comes last and ends to the right. |
| م | backwards, loop lost | Start at the head, not the tail; the tail is last and goes down. Head direction is disputed (§7). |
| ف ق و | backwards | Start at the head, turn it clockwise, then the body or tail. |
| ط ظ | stem first | Loop first, clockwise; stem second, top to bottom. |

## 6. Joined forms, by body

"Enter" means the stroke arrives from the letter on the right, on the baseline. "Leave" means it runs on to the left on the baseline.

| Body | Initial | Medial | Final | Confidence |
|---|---|---|---|---|
| alif | – | – | Enter → short run left → **straight up** to the top. | **High.** ADAB n=2,810: 99% start bottom right. Awde–Samano and Ghali say bottom to top. |
| ba, nun, ya (tooth) `arab.beh` `arab.teh` `arab.theh` `arab.noon` `arab.yeh` | Top of the tooth → down → leave. Dots sit at the tooth. | Enter → up the tooth → back down the same line → leave. | ba family: enter → tiny rise → shallow bowl → rise at the left. nun: enter → round bowl → up to the top left. ya (and `arab.alif-maqsura`): enter → S bend → wide bowl → rise at the left. | **High.** ADAB: initial n=2,132, medial n=1,406; the letter starts at the top right in 67% and at the top in 90%. |
| jim | Top left → right along the roof → sharp turn back → diagonal down-left to the baseline → leave. | **Two pen-downs.** Connector: enter and stop where the diagonal will land. Lift. Then top left → roof to the right → turn back → diagonal down-left through the end of the connector → leave. | **Two pen-downs.** Connector to the right end of the roof. Lift. Then top left → roof to the right → turn back → sweep into the bowl → finish to the right. | Initial **high** (ADAB n=1,273, 97% end bottom left; Wightwick–Gaafar). Medial and final **medium**: see §7 for the join from above. |
| dal | – | – | Enter → up to the top → back down → run left along the baseline. | **High.** ADAB n=1,478. |
| ra | – | – | Enter → tiny rise → curve down-left under the baseline. | **High.** ADAB n=3,553. |
| waw | – | – | Enter → left under the head → up and over, clockwise → down through the entry → tail. | **High.** ADAB n=2,168, 100% clockwise. |
| sin | Top right → three teeth → leave. | Enter → three teeth, each up and down → leave. | Enter → three teeth → bowl → rise at the left. | **High.** ADAB n=1,461 / 1,121 / 346. In ruqʿah the teeth flatten into a line; not for a naskh model. |
| sad | Left end of the loop on the baseline → up and right over the top, clockwise → back left along the baseline → tooth → leave. | Enter **along the baseline under the loop** to its left end → up and right over the top, clockwise → down → back left → tooth → leave. The bottom of the loop is drawn twice. | As medial, then the bowl. | **High.** ADAB n=154 / 487 / 32, 100% clockwise. Wightwick–Gaafar: joined sad needs no pen lift. 74% of ADAB writers lift before the loop anyway. |
| ta | Loop as initial sad without the tooth → leave. Stem afterwards. | Enter under the loop → loop clockwise → leave. Stem afterwards. | As medial, ending at the left. Stem afterwards. | **High.** ADAB n=184 / 490 / 51. Stem timing: straight after its own piece in most cases, after the whole word in about 4%. Textbooks: after the whole word. |
| ayn | Top right tip → left over the top → down → **right along the foot of the "c"** → turn back → left along the baseline → leave. | Enter → **rise to the top left corner** → right across the flat top → turn back → down-left across the entry line → leave. A small closed triangle, one stroke. | As medial, then sweep down-left into the big bowl → finish to the right. | Initial and medial **high** (ADAB n=733 / 760; 83% clockwise, lift in 5%; Wightwick–Gaafar: curve up slightly, loop back to the right, then down again to the left; Awde–Samano: three movements, two changes of direction). Final **medium** (ADAB n=17). |
| fa, qaf | Right of the head → left under it → up and over, clockwise → down to the baseline → leave. | Enter → up the left side of the head → right over the top, clockwise → down the right side → leave. | Enter → head clockwise → fa: shallow run left and rise; qaf: deep bowl and rise. | **Medium.** ADAB n=1,050 / 824 / 118: 97–100% clockwise. No textbook sentence on direction. |
| kaf | **Body first**: top of the stem (the upper left corner) → down-right to the baseline → turn → leave. **Top stroke last**: from its upper right tip down-left to the top of the stem. | Enter → up-left along the stem → back down the same line → leave. Top stroke last. | Enter → up to the top → back down → run left → small rise. Then the mark inside. | **Medium.** See §7. Final has no pen data. |
| lam | Top → straight down → leave. | Enter → up to the top → back down the same line → leave. | Enter → up → back down → below the baseline → round hook → rise. | **High.** ADAB n=4,347 / 849 / 256. Wightwick–Gaafar: take the pen to the top first, then return. |
| mim | Left of the head on the baseline → up and right over the top, clockwise → back left under the head → leave. | Enter to the left side of the loop → up → right over the top → down the right side → leave. | Enter → small loop → a short way left → straight down into the tail. | Initial **medium** (ADAB n=1,229, 78% clockwise). Medial and final **low**: see §7. |
| ha | Top left → right over the top and down the right side (a large backwards C) → left along the baseline → curl up and round inside the C → leave. | Enter → upper loop → lower loop under the line → leave (the naskh "bow"). | Enter → up the short stem → left over the top → down the left side → back right along the bottom to close. `arab.taa-marbuta` final is the same with two dots. | Initial **low** (one textbook; ADAB writers vary). Medial **low** (not resolved). Final **medium** (ADAB n=2,688, 67% this way). |
| lam-alif | – | – | Lam: enter → up to the top → back down → round the foot. Lift. Alif: top left → down-right to the foot. | **Medium.** arabic-ink notes on ADAB; lam rule from the textbooks. |

**Where the pen retraces or lifts**, in short: teeth and uprights of joined letters are retraced (ba family, lam, dal, kaf stem). The bottom of a joined ص ض ط ظ loop is drawn twice. Joined ج ح خ need a lift (or a join from above). ك and ط ظ always have a late stroke. Medial ه is the one shape this research could not resolve.

## 7. Where the authorities disagree

| Topic | Versions | Recommendation for an Amiri (naskh) model |
|---|---|---|
| **Dots: after each piece or after the word** | After the whole word, right to left: Wightwick–Gaafar, Awde–Samano, Ghali (general rule). After each piece: 84% of dots in ADAB; no writer consistently waited. | Teach the textbook rule in the demo, say in the note that writers often dot each piece, and accept both. |
| **Mim head** | Clockwise, starting where the head meets the line: Wightwick–Gaafar (isolated and initial), 73–78% of ADAB. Counter-clockwise: Ghali ("usually"), 22–27% of ADAB. | Clockwise, accept both. Medium. |
| **Medial and final mim** | ADAB: a small clockwise loop on the line (75% and 65%), often after a lift. Naskh type hangs a bead at or under the line; no opened source says how to trace it. | Not resolved. Ask the reviewer. |
| **Ha, isolated (and ة)** | Counter-clockwise from the top: 66% of ADAB. Clockwise: Wightwick–Gaafar. | Counter-clockwise, accept both. Low. |
| **Ha, initial and medial** | Wightwick–Gaafar describe the initial form (backwards C, then loop back inside). ADAB shapes are too varied to summarise. Medial: naskh bow against several handwritten shapes. | Initial as described; medial not resolved. Ask the reviewer. |
| **Jim family joined from the right** | (a) Along the baseline, lift, then the roof from the left: 79–100% of ADAB writers lift here. (b) From above: the previous letter is raised and runs diagonally into the top left of the roof, no lift. Wightwick–Gaafar teach (b) for ruqʿah; a Sakkal snippet (not opened) says traditional naskh calligraphy does the same. | (a) for the plain medial and final glyphs. (b) only where Amiri actually stacks the pair in a ligature; those ligatures need their own templates anyway (design D2). |
| **Kaf, initial and medial** | Two strokes, top stroke last: Wightwick–Gaafar, Awde–Samano, Ghali. One zigzag stroke from the tip of the top stroke: about half of ADAB (only 0.49 extra strokes per initial kaf, 0.72 per medial). Direction of a separate top stroke: downward (Wightwick–Gaafar) or upward, about equal in ADAB. | Two strokes, top stroke last, drawn downward. Accept the one-stroke form and either direction. |
| **Ayn, isolated** | One stroke: 25 of 26 in ADAB. Two strokes (head, lift, tail): Awde–Samano. | One stroke; a lift between head and tail is not a fault. |
| **Stem of ط ظ, top stroke of ك: when** | After the whole word: all three textbooks. Straight after the piece or even the letter: most of ADAB. | Same answer as for dots. |
| **Lam-alif** | Two strokes, lam first, alif downward: most of ADAB. One stroke: a minority (17 of 71 writers never showed a separate alif, but the detection is rough). | Two strokes; accept one. |
| **Two dots, three dots** | Separate dots (naskh type) against dash and caret (ruqʿah and most handwriting). | Separate dots, right then left, top dot last; never fault a dash. |

## 8. Reusable stroke data and animations: none found

| Item | What it is | Licence | Usable? |
|---|---|---|---|
| Wikimedia Commons, "Arabic/Persian letters GIF" (`Arabic Jim.gif` and 47 others) | Looked like animations by name; the one opened is a single still frame of a typeset letter | CC0 1.0 | No stroke information |
| Wikimedia Commons letter categories | Handwriting samples and static diagrams; no stroke-order set like the CJK project's | per file | No |
| ADAB database | Real pen traces, words only | IEEE DataPort terms; the copy in Kour's repository carries no licence | Measure, do not redistribute |
| Kour's `ParsedADABWords` | The same traces cut into letters | No licence file | Measure, do not redistribute |
| Calliar | 2,500 calligraphy pieces traced by annotators into strokes | Repository says MIT; the arXiv page says CC BY 4.0 | MIT is not an accepted data licence here; strokes are annotators tracing images, not pen order |
| AOLAH (IEEE DataPort) | Isolated letters by 90 writers | "Free for academic and research purposes", login needed (search result only) | No |
| Online-KHATT, AltecOnDB | Online text databases | Not stated in what was seen (search result only) | Unknown |
| arabic-ink | Software that plans pen paths from a font | MIT; ships no traces | Its documentation is a source; no data to take |

The templates therefore have to be original work, as for Hangul. `ductus.json` is original: the waypoints were written by hand from the descriptions above and copy no dataset.

## 9. What could not be verified

- No ministry schoolbook, no *Alif Baa*, no university animation and no calligraphy manual with numbered strokes was opened. The naskh claims rest on two general textbooks, one ruqʿah-centred handwriting book and Tunisian pen data.
- **Medial ha** and **medial and final mim** in naskh: not resolved.
- **Isolated and final kaf**: no pen data; the order of body and inner mark follows the general rule only, and the direction of the mark is assumed to be that of a hamza.
- **Fa and qaf**: direction rests on pen data alone.
- **Lam-alif**: which arm is the lam is taken from stroke order in the data and from arabic-ink's reading of Amiri; no textbook sentence.
- **Stem or dot first in ظ**, and the position of each dot against the body in joined forms: assumed.
- How Amiri's own positional glyphs look could not be rendered here (the font has no presentation-form code points and no shaper was at hand), so joined-form waypoints follow the generic naskh shape, not Amiri's outlines. Only a few isolated glyphs (ك ه ج ع م ف و ط) were looked at in a render.
- Why exactly six letters do not join forward, and how the reed pen shapes each stroke, are stated from background knowledge.
- Left-handed writers: almost none in the data.

Every low and medium row should be on the review sheet first.

## Sources

- ADAB database: https://doi.org/10.21227/wpf8-dk19 ; copy and letter segmentation used: https://github.com/kourgeorge/arabic-icr/tree/2989a6fc1c71baa53ca8b6cebb7ca6af06437272/Data
- J. Wightwick, M. Gaafar, *Mastering Arabic Script: A Guide to Handwriting*, Palgrave Macmillan 2005: https://archive.org/details/mastering-arabic-script-a-guide-to-handwriting
- N. Awde, P. Samano, *The Arabic Alphabet: How to Read and Write It*, Saqi 1986: https://archive.org/details/05TheArabicAlphabetHowToReadAndWriteIt
- N. Ghali, *Write It in Arabic*: https://archive.org/details/02WriteItInArabicAWorkbookAndStepByStepGuideToWritingTheArabicAlphabet
- arabic-ink, motion notes (MIT): https://github.com/fawaz-alesayi/arabic-ink/blob/HEAD/docs/motion.md
- Calliar: https://github.com/ARBML/Calliar , https://arxiv.org/abs/2106.10745
- Wikimedia Commons, Category "Arabic/Persian letters GIF": https://commons.wikimedia.org/wiki/Category:Arabic/Persian_letters_GIF
- Wikipedia: https://en.wikipedia.org/wiki/History_of_the_Arabic_alphabet , https://en.wikipedia.org/wiki/Arabic_diacritics , https://en.wikipedia.org/wiki/Ibn_Muqla , https://en.wikipedia.org/wiki/Naskh_(script) , https://en.wikipedia.org/wiki/Ruq%CA%BFah_script , https://en.wikipedia.org/wiki/Arabic_alphabet
- Seen only as search-result snippets, not opened: Sakkal naskh chart (https://www.sakkal.com/articles/sakkal_arabic_alphabet.html), M. Beard's alphabet tour (https://alifbatourguide.com/the-arabic-alphabet/jim/), AOLAH (https://ieee-dataport.org/open-access/aolah-databases-online-arabic-characters-and-arabic-characters-strokes), AltecOnDB (https://arxiv.org/abs/1412.7626)

## Added on 2026-12-28: ف ق ك ه ء ة لا

These letters now have a demo. What decided each, and what a writer of Arabic should still check:

- **ف ق**: the head turns clockwise, like the head of و. ADAB pen traces, and Wightwick and Gaafar (unit 13: the body of ب or ن joined to the head of و; و loops round clockwise). For the joined forms their text shows arrows but does not put the direction in words: to be checked.
- **ك**: the body first (down, then left along the line), the mark last. Wightwick and Gaafar (unit 14: the movement of ا, then ب, then the hamza shape; in the joined forms the angled stroke last), Ghali (the base, then the top stroke), Awde and Samano. In ruqʿah the mark is joined to the body as a swirl; the model font draws the naskh mark apart, so it is a stroke of its own.
- **ه ة, isolated**: good hands differ. The school way is shown: clockwise from the top (Wightwick and Gaafar, unit 8; ة is written exactly like ه). Alternative on record: 66% of ADAB writers go counter-clockwise from the top. To be checked.
- **ه ة, final**: up the stem, then round to the left and back, counter-clockwise (67% of ADAB writers; the LibreTexts Arabic Level One course describes the same path). The LibreTexts pages were read through search excerpts only: to be checked.
- **ه, initial**: the path Wightwick and Gaafar describe; 73% of ADAB writers turn the same way.
- **ه, medial**: still no demo. No opened source gives the path of the naskh bow with two loops.
- **ء**: from its top right, round, then the tail to the lower left (ADAB pen traces; the textbooks show the shape, the head of ع made small).
- **لا**: two strokes, the lam first from the top right, then the alif downwards (ADAB; arabic-ink; LibreTexts, through search excerpts). Some writers make it one stroke. Which stroke owns the foot of the model font's figure is this research's reading of the drawing: to be checked.
