# Open answers: more than one right word

2027-01-02, for requests 61 and 62 of `plan/notebook-round-four.md`. A Scribble asks for one missing word. Often another
word is just as right. This note says how well models on our own computer judge that, what shipped, what every further
word costs the handwriting reader, and what a model on the learner's own device could add.

**In short**

- Shipped: lists. Every gap whose sentence allows it has up to five other words, read one by one by me. No model runs in the app.
- No model we have is accurate enough to accept or refuse a word alone. The best way (14B, rules and examples) takes one
  wrong word in four as right, and refuses one right word in fourteen.
- The same model is good at **ranking**: in 94 of 100 pairs it puts the word that fits above the one that does not. That
  is enough to propose words to a person, and for "that could fit", never for "wrong".
- A model small enough for a browser tab (0.5B) says yes to nearly everything. Asked for the likelihood of the sentence
  instead, it ranks 74 of 100 pairs rightly. Too weak.
- The next step was tried the same day, with the owner's yes: a small fill-in-the-blank model (mmBERT-small, 177 MB, MIT).
  It ranks 76 to 78 of 100 pairs rightly. The bar was 90. So no trial on an iPad; stay with lists.

Markers: **[opened]** I read the source; **[search]** seen in search results only, not relied on.

## 1. How well models judge

### The test

Five languages (en, es, fr, ar, ko), made by hand: `tool/scribbles/also/trial/<lang>.txt`. Each gap has words of seven kinds:

| Sign | Kind | Should be |
|---|---|---|
| `=` | means the same | accepted |
| `+` | another meaning, still a good sentence | accepted |
| `~` | near in meaning, but not what one says there | refused |
| `-` | opposite, or against the rest of the text | refused |
| `g` | wrong gender, number or article | refused |
| `x` | wrong form or kind of word | refused |
| `0` | nonsense | refused |

1,033 answers. Every second gap was kept apart: limits were set on the first half, and the table shows only the other
half (122 words that fit, 394 that do not). Made by one person, so a few points up or down mean nothing; Arabic (12 that
fit) and Korean (14) are thin.

The ways of asking: **plain**: does it fit as well? **same**: do both sentences mean the same? **rules**: the rules of a
kind teacher. **shots**: those rules and nine examples. **split**: grammar and sense asked apart, the lower counts.
**think**: one sentence about each first (only 18 gaps of en, es, fr). **weigh**: nothing is asked, the likelihood
of the finished sentence is compared with that of the original (en). **words**, **texts**: how alike an embedding finds
the two words, or the two sentences.

### Results

"At one half": yes is likelier than no. "Strict": the limit that let through at most 2% on the first half. "Order": how
often a word that fits ranks above one that does not, in the same gap; 50% is chance.

| Way | Wrong accepts | Wrong refusals | Strict: wrong accepts | Strict: wrong refusals | Order |
|---|---|---|---|---|---|
| 14B plain | 0% | 83% | 3% | 56% | 76% |
| 14B same | 2% | 59% | 2% | 59% | 78% |
| 14B rules | 27% | 12% | 2% | 69% | 92% |
| **14B shots** | **26%** | **7%** | 2% | 65% | **94%** |
| 14B split | 0% | 97% | 4% | 86% | 89% |
| 14B think | 24% | 10% | - | - | 83% |
| 7B plain | 1% | 79% | 2% | 71% | 74% |
| 7B shots | 41% | 10% | 1% | 82% | 87% |
| **7B split** | **18%** | **20%** | 4% | 63% | **94%** |
| 3B plain | 1% | 96% | 4% | 75% | 75% |
| 3B shots | 51% | 10% | 2% | 94% | 78% |
| 3B split | 10% | 53% | 2% | 89% | 93% |
| 3B weigh (en) | - | - | 6% | 93% | 80% |
| 0.5B plain | 100% | 0% | 2% | 94% | 56% |
| 0.5B shots | 91% | 1% | 3% | 93% | 67% |
| 0.5B weigh (en) | - | - | 1% | 100% | 74% |
| bge-m3, words / texts | - | - | 1% / 5% | 98% / 100% | 51% / 58% |
| qwen3-embedding 4B, words / texts | - | - | 1% / 3% | 100% / 100% | 53% / 62% |
| 14B and 7B shots, both yes | 20% | 15% | 0% | 87% | |
| 14B shots and split, both yes | 0% | 97% | 0% | 98% | |

Models: qwen2.5 (14B, 7B, 3B, 0.5B) in Ollama. "Weigh" is a rough measure, as Ollama cuts the forced text into
pieces a little differently.

By language, 14B shots (wrong accepts / wrong refusals / order): en 23 / 7 / 97, es 24 / 3 / 97, fr 25 / 6 / 95,
ar 38 / 17 / 81, ko 24 / 14 / 88. Hebrew and Japanese were added later and are not in the tables (275 answers more, 131 of
them kept apart; few fit, 14 and 21): **he 47 / 14 / 88, ja 14 / 10 / 97**. In Hebrew the model passes half of the wrong
words, above all a wrong gender, number or article. So there its proposals need the strictest reader.

By kind, how many were judged rightly at one half:

| Way | `=` same | `+` other, fits | `~` near | `-` opposite | `g` gender | `x` form | `0` nonsense |
|---|---|---|---|---|---|---|---|
| 14B plain | 36% | 1% | 99% | 100% | 99% | 100% | 100% |
| 14B shots | 95% | 94% | 72% | 33% | 68% | 82% | 94% |
| 7B split | 86% | 80% | 76% | 72% | 82% | 90% | 94% |
| 3B split | 49% | 36% | 89% | 88% | 81% | 93% | 98% |
| 0.5B shots | 98% | 98% | 4% | 14% | 5% | 7% | 17% |

### What this means

- **Accurate enough:** nonsense (94% and more, from 3B up with the right question), and words that mean the same when a
  miss is harmless.
- **Not accurate enough:** opposites and words that contradict another part of the text (33%), gender and number (68%),
  near words nobody says there (72%). These are just what a learner must be told rightly.
- **Combining does not help:** whenever wrong accepts come near zero, nine of ten right words are refused.
- **Embeddings cannot do it at all.** To bge-m3 a word in the wrong gender is nearer (0.78) than one that means the same
  (0.68), and an opposite hardly further (0.59).
- Small models know more than they say: 3B hardly ranks by its plain answer (75%), but well by two narrow questions (93%).

## 2. What shipped: lists

The words are made by hand in `docs/research/scribbles/also/<lang>.txt`, checked by `tool/scribbles/also/build.lua`, and
shipped as `assets/scribbles/<lang>.also.json`. A gap that is not listed asks for its exact word. Sayings, proverbs,
tongue twisters, puns, jokes and verses never have other words.

The build refuses a list when an id is gone, the missing word has changed, a word stands in the sentence or is shown
before the answer, or it does not go with what stands beside the gap (a or an, l' and d', Korean particles). That last
check found over thirty mistakes of mine. Gender and number it cannot see; those rest on the reader.
For Hebrew it also knows the article, the letters that change at the end of a word, and points; for Japanese the honorific
お, な after a word in い, small signs at the start, and which single signs look alike. `checks_test.lua` tries these.

As a last look the 14B model judged all 2,654 listed words. It refused 149; I read those again and took out 20, among
them a real mistake in Arabic (a cat's sentence given to a dog). The other 129 I kept: one more reason to
let it point, not decide.

Hebrew has only words I was sure of; the doubtful ones wait for a native reader in
`docs/research/scribbles/also/he.doubtful.txt`, which does not ship. Japanese is short on purpose (146 gaps, 9 KB): the
learner of Japanese already loads the largest files.

For new sentences: `propose.lua` lets the 14B model propose and rank words, a person reads them, `build.lua` ships them.

## 3. What every further word costs the reader

Measured with `tool/scribbles/also/candidates_test.dart`: 120 words for each language, written once tidy and once
careless, then compared with the asked word and up to eight others. Latin ink is from real writers no limit was made
from; Arabic and Korean are simulated hands. Times are from this computer, not from an iPad.

Time until the verdict, in ms, middle / slowest 5%:

| Further words | 0 | 1 | 2 | 3 | 5 | 8 |
|---|---|---|---|---|---|---|
| English | 22 / 50 | 47 / 93 | 70 / 140 | 91 / 189 | 137 / 280 | 205 / 410 |
| Spanish | 28 / 78 | 56 / 167 | 88 / 250 | 119 / 310 | 181 / 449 | 274 / 672 |
| French | 22 / 58 | 44 / 105 | 66 / 159 | 90 / 217 | 140 / 343 | 209 / 505 |
| Arabic | 5 / 11 | 10 / 21 | 16 / 31 | 21 / 39 | 33 / 53 | 51 / 73 |
| Korean | 12 / 51 | 28 / 86 | 45 / 107 | 62 / 132 | 95 / 188 | 143 / 285 |
| Hebrew | 25 / 58 | 51 / 113 | 76 / 165 | 101 / 227 | 155 / 324 | 232 / 481 |
| Japanese | 13 / 32 | 27 / 58 | 41 / 83 | 56 / 111 | 83 / 166 | 129 / 241 |

A quite different wrong word taken for one of them, tidy writing: English, Spanish and French 0% at any number; Arabic 0%
up to five, 1.7% at eight; Korean 0.8% with one, 1.7% with three, 2.5% with five, 4.2% with eight. Careless writing: at
most 0.8% in Latin letters, 2.5% in Arabic with five. Japanese: none at any number.

**Hebrew is the exception**: 2.5% with no further word, 6.7% with two, 9.2% with three, 10.8% with five (tidy; careless
0.8, 5.0, 5.8, 10.0%). Each further word adds about two points, as the reader of Hebrew words is loose.

### A word one letter off

A first test swapped random letters, in Korean even a whole syllable for a bare letter, and accepted 12 to 22% in Korean
and 6 to 9% in Arabic. It could not say whether the lists were to blame. So `near_test.dart` takes the shipped lists
themselves: every Korean and Arabic gap with other words, the asked word and one of the others, each with one letter
changed into one that is easily taken for it. About 408 Korean and 426 Arabic pieces of ink in each box, simulated hands.

| One letter off, accepted in the end | Korean, tidy | careless | Arabic, tidy | careless |
|---|---|---|---|---|
| The asked word, no lists | **35.5%** | **12.5%** | **0.5%** | **0.7%** |
| The same ink, with the lists | 36.8% | 13.5% | 0.7% | 1.4% |
| Another word, judged alone | 38.0% | 13.0% | 2.3% | 2.1% |
| Another word, with the whole list | 38.5% | 13.2% | 2.6% | 2.8% |

Korean is as loose for the asked word alone: the lists add about one point. The reader of Korean words is loose, not the
lists. In Arabic all is low; the rows are too few wrong accepts (2 to 12) to tell apart well.

Being stricter with the lists alone was tried on the same ink and costs more than it gives. Korean, other words:

| Rule for the other words | One letter off, tidy / careless | Right, tidy / careless |
|---|---|---|
| as now | 38.5% / 13.2% | 95.8% / 43.9% |
| no second look | 34.3% / 7.8% | 95.3% / 30.9% |
| and a match of 0.80 | 30.9% / 2.5% | 88.7% / 18.4% |
| and a match of 0.85 | 21.8% / 0.5% | 76.0% / 7.4% |

Hebrew and Japanese, measured the same way when their lists were made (about 305 and 100 pieces of ink in each box):

| One letter off, accepted in the end | Hebrew, tidy | careless | Japanese, tidy | careless |
|---|---|---|---|---|
| The asked word, no lists | **43.1%** | **15.5%** | **8.7%** | **5.8%** |
| The same ink, with the lists | 44.4% | 17.8% | 8.7% | 5.8% |
| Another word, judged alone | 41.3% | 18.0% | 10.1% | 6.1% |
| Another word, with the whole list | 43.9% | 20.7% | 10.1% | 6.1% |

Hebrew is like Korean: loose without the lists, one to three points looser with them.

Leaving out every word with a real word one letter away would drop 115 of 436 Korean words and 221 of 417 Arabic ones,
and the asked words have such neighbours too. So nothing was changed here. The remedy is the reader of Korean, and of Hebrew.

So: about 25 ms and almost no wrong accepts for each further word. Five is a good limit. The app pays it only when
the ink is not plainly the word asked for, and the lists mostly have one to three.

**For open answers this is the real wall.** The reader compares ink with words it is given; it does not read freely.
A model can only judge a word somebody has guessed first. With hundreds of candidates a verdict would take seconds and
wrong accepts would grow. So a model would have to propose its words *before* the learner writes.

## 4. A model on the learner's device

### Without a download

| | Where | Languages | Needs | On iPad |
|---|---|---|---|---|
| Edge, Prompt API **[opened]** [1] | developer preview; Windows 10/11, macOS 13.3+, Linux from Edge 159 | en, de, es, pt, it, fr, zh, ja; not Arabic, not Korean | 20 GB free, 3 GB graphics memory | no |
| Chrome, Prompt API **[opened]** [2][3] | experimental; desktop, from 138 | not read at the source | 22 GB free, more than 4 GB graphics memory or 16 GB of memory (third-party page) | no |
| Apple's own model | see [apple-on-device-model.md](apple-on-device-model.md), measured on a Mac with this same test set | | | only from the native app |

Edge's model is Aion Instruct, 2.3B, MIT, and its page says data never leaves the device. By section 1 a model of that
size ranks well when asked narrow questions and must not decide alone. Chrome's own pages could not be opened from here.
That note on Apple's model is written by the Mac session and arrives on its own branch. The test set has not changed
its format.

### With a download, in the browser

- **WebGPU** is on by default in Safari 26 on iPadOS, in Chrome on desktop and Android, and in Firefox on Windows and
  Mac **[opened]** [4].
- **Memory is the wall, not speed.** A tab on iOS was killed at 2,048 MB; while it loads, a model takes about twice its
  size, unless it is streamed from the tab's own storage. 0.8 GB fitted that way, 1.09 GB did not **[opened]** [5].
  The same limit is open against ONNX Runtime Web 1.31.1, the version we ship **[opened]** [6].
- WebKit's memory also grows from answer to answer with WebGPU (0.5 to about 5 GB over ten); a setting helps **[opened]** [7].
- Our worker runs voices of about 63 MB on WASM, one thread. It can carry an encoder of 100 to 150 MB in the same way.
  A chat model of 500 MB would need WebGPU, streaming and its own worker, beside the page's own memory.

| Model | Download | Languages | Licence | Verdict |
|---|---|---|---|---|
| mmBERT-small, int8 | 143 MB and a 34 MB tokenizer | over 1,800 | MIT | tried: 76 to 78% order, not enough |
| multilingual-e5-small, int8 | 118 MB | many | not seen | embedding: section 1 rules the kind out |
| Qwen2.5 0.5B, q4f16 | 483 MB | many | Apache 2.0 | too weak (56 to 74% order) |
| Qwen3 0.6B, q4f16 | 570 MB | over 100 | Apache 2.0 | not measured; same class |
| Qwen2.5 1.5B, q4f16 | 1.22 GB | many | not seen | over the iPad's limit |
| Qwen2.5 3B | larger | many | research only | licence rules it out |

Sizes are from the models' pages **[opened]** [8]. Time to first answer on an iPad: nobody has measured it for us, and I
found no source I could open. One paper gives about 42 tokens a second for the 0.5B on a Mac in Safari **[search]**.

### Lists or a model?

| | Lists (shipped) | Small model on the device |
|---|---|---|
| Size | about 15 KB for each language | 177 MB and more |
| Time | 25 ms for each word, for the reader | the same, and the model's own time |
| Memory | nothing to speak of | 0.3 to 2 GB while it loads |
| Languages | those somebody has read | many, unevenly: Arabic and Korean worst |
| Wrong answers | only mistakes of the reader of the list | one in four, for the best model of 9 GB |
| New sentences | need a person | work at once |

## 5. How open answers could work

A second opinion, never a judge:

1. The asked word and the list decide, as now.
2. While the page is idle, a model ranks words of the sentence's own topic for the gap and keeps the best few. The
   reader needs these, since it cannot read freely.
3. If the ink is surely one of these, the page says "that could fit. the sentence had: meal". It does not
   count as an error, nor as the word learnt.
4. Everything else stays as it is. The model never refuses, and never says "right".

It would be a switch, off until wanted, and not shown where the device cannot do it. The app works fully without it and
offline, and the writing stays on the device: the model only ever sees the printed sentence and words from our own lists.

### The next step, tried: mmBERT-small

The step proposed here was to run **mmBERT-small** over the 1,033 answers on this computer, and to go on to an iPad only if
it ranked at least 90 of 100 pairs rightly in English, Spanish and French. The owner agreed, and it was done.

| Way (the half kept apart) | en | es | fr | ar | ko | all |
|---|---|---|---|---|---|---|
| The word hidden at once | 80% | 68% | 83% | 71% | 79% | 76% |
| One piece of the word hidden at a time | 82% | 76% | 82% | 68% | 57% | 76% |
| One piece of the whole sentence at a time | 89% | 75% | 83% | 61% | 61% | 78% |
| For comparison: 14B shots | 97% | 97% | 95% | 81% | 88% | 94% |

**The bar is not met**, in any language or by any way. By kind (the word hidden at once, all answers), it ranks the
right word above nonsense in 92% of pairs and above a wrong form in 85%, but above a word that says the opposite in only
61% and above a wrong gender or number in 72%: the same weak places as the large model, only worse.

- **The file is a conversion.** It is `onnx/model_int8.onnx` of `onnx-community/mmBERT-small-ONNX`, revision 80c30b2, made
  smaller (int8) by that group, not the authors' own file (theirs, `jhu-clsp/mmBERT-small`, is a pickle, which we do not
  load). Part of the poor result may be the conversion, not the model. It was not compared with the full-size file.
- It was checked that the model works as meant: it fills "The capital of France is ..." with Paris.
- **Size:** 143 MB, and 34 MB for the tokenizer. **Memory** in Python: about 1.3 GB after the first answers, 0.4 GB of it
  the tokenizer. In a browser it will differ, but that is near the limit of a tab on an iPad.
- **Time** for one word, one thread of this processor, while other work ran: 280 ms in the middle, 503 ms for the slowest
  5%. An iPad was not measured.

So: stay with lists, and use the large model only on our own computer, to propose words. Look again when a small model
comes that ranks above 90 on this test set. `tool/scribbles/also/fill.py` runs any model of this kind.

## Not known

- Time and memory of any of this on a real iPad.
- How the lists read to other native speakers. Arabic and Korean above all want one more reader.
- Whether qwen2.5 stands for newer models of its size. Nothing else was on this computer, and nothing was downloaded.

## Sources

1. learn.microsoft.com, Edge Prompt API, updated 2026-11-23
2. github.com/webmachinelearning/prompt-api, the explainer
3. github.com/Ar9av/gemini-nano-chrome, a third party's notes on Chrome's needs
4. github.com/gpuweb/gpuweb/wiki/Implementation-Status
5. github.com/huggingface/transformers.js issue 1827 (iPhone 16 Pro Max)
6. github.com/microsoft/onnxruntime issue 33793
7. github.com/Silinx-ISE, pull request 1094
8. huggingface.co, the pages of the models named
