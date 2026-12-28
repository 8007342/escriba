# Open weights and data for handwriting recognition and quality rating

Research note, 2026-12-28. Question: can Escriba (GPL-3.0, Flutter web PWA, grading on the device) ship an openly
licensed model, or train one from openly licensed data, that (1) recognises handwriting in Latin, Cyrillic, Hebrew
or Devanagari, or (2) rates handwriting quality or legibility?

Short answer:

- **Recognition.** No ready model fits. Nothing found recognises *online* handwriting (pen paths) in these four
  scripts under an open licence. The open *offline* (image) recognisers are 10 to 1,000 times too large for a
  per-script download, read text lines and not single letters, and the ones with handwriting in their name were
  trained on data whose terms forbid commercial use. What does exist is **openly licensed letter-image data** for
  three of the four scripts, enough to train a small classifier of our own as a second opinion.
- **Quality rating.** Nothing suitable exists: no open weights, and no open dataset of rated handwriting that an
  app could train on for these scripts. The realistic alternative is in section 4.

## How each claim was checked

Every row below carries one of these marks. Nothing is cited that was not at least found by a search this session.

| Mark | Meaning |
|---|---|
| **read** | I fetched the primary page or file this session (repository README through the GitHub API, model or dataset card from the hub, or the hub's metadata API) and read the lines quoted. I did not read whole repositories or papers. |
| **search** | The page could not be reached from this forge (connection reset: `fki.tic.heia-fr.ch`, `archive.ics.uci.edu`, `zenodo.org`, `kaggle.com`, `nist.gov`, `tc11.cvc.uab.es`, `lipitk.sourceforge.net`, `wict.pku.edu.cn`). The statement comes from a web search summary of that page. Re-check at the source before relying on it. |
| **memory** | From my own knowledge, not re-read. Treat as a lead. |

No paper was read in full. No model was downloaded or run. Sizes are file sizes reported by the hub API.

One finding about the marks themselves: **a licence tag on a hub is not the licence of the data.** Two examples
read this session: `Teklia/IAM-line` is tagged `mit`, and it is a copy of IAM, whose owners allow non-commercial
research only (search). `nastyboget/stackmix_hkr_large` is tagged `mit`, and its card says "Dataset generated from
HKR train set", while HKR's README says "can only be used for non-commercial research purpose" (both read). The
tag describes what the uploader wished; the terms follow the source.

## 1. Recognition models with published weights

| Model | Code | Weights | Training data | Size | Input | ONNX in a browser | Ship in Escriba |
|---|---|---|---|---|---|---|---|
| **TrOCR handwritten** (`microsoft/trocr-{small,base,large}-handwritten`) | MIT (`microsoft/unilm`, read) | base: `license: mit` in the card (read). small and large: no licence in the card or metadata (read) | "fine-tuned on the IAM dataset" (card, read). IAM: free for non-commercial research, registration asked (search) | small 234 MB, base 1,271 MB, large 2,125 MB (read). ONNX export `Xenova/trocr-small-handwritten`: encoder 22 MB + decoder 38 MB quantised (read) | Image of one text line, English | Yes, the export exists. 60 MB and an autoregressive decoder: seconds per line on a tablet (memory, not measured) | **No.** English only, far too large, and the weights rest on non-commercial data |
| **TrOCR Russian** `raxtemur/trocr-base-ru` | — | `apache-2.0` tag (read) | Three synthetic sets, one "generated from HKR" (read); HKR is non-commercial research only (read) | 1,273 MB (read) | Line image, Russian | Not published as ONNX | **No.** Size, and the data chain |
| **TrOCR Russian** `kazars24/trocr-base-handwritten-ru` | — | No licence stated (read) | Kaggle "Cyrillic Handwriting Dataset" (card, read); that dataset's licence was not reachable | 1,273 MB (read) | Line image | No | **No** |
| **PP-OCRv5** recognition (`PaddlePaddle/PP-OCRv5_mobile_rec`, and `cyrillic_`, `eslav_`, `latin_`, `devanagari_` variants) | Apache-2.0 (`PaddlePaddle/PaddleOCR`, read) | Apache-2.0 in each card (read) | **Not disclosed** in the cards read | Main mobile model 15 MB, server 80 MB, each script variant 7 MB (read) | Line image. The main model's card names handwriting, for Chinese and English. The Cyrillic and Devanagari cards claim "recognition of Cyrillic / Devanagari" with no word about handwriting (read). No Hebrew variant was looked for | Paddle format; conversion with `paddle2onnx` is the usual route (memory, not tried) | **Licence allows it** (Apache-2.0 is compatible with GPL-3.0, memory). **Not useful as is**: built for printed lines, handwriting unproven for our scripts, undisclosed data. Worth one measured trial on Cyrillic words, no more |
| **InkSight** `Derendering/InkSight-Small-p` | Apache-2.0 (read) | Apache-2.0 (read) | "mixture of publicly available datasets" (card, read); the list is in the paper, not read | 636 MB, TensorFlow SavedModel (read) | Photo of handwriting in, pen strokes out. "research prototype" (card) | No | **No.** Size. Interesting only as an offline tool to turn scanned samples into strokes |
| **kraken** | Apache-2.0 (read) | Per model, on Zenodo; not checked | Per model; mostly historical manuscripts (memory) | — | Line image | No, own format (memory) | **No.** Wrong material and format |
| **EasyOCR** | Apache-2.0 (read) | not checked | not checked | — | Printed text (memory) | — | Not a handwriting model |
| **Zinnia** (online, stroke based) | No licence in the repository metadata or README lines read; "BSD" is from memory | — | — | — | Pen strokes; Japanese and Chinese models only (memory) | — | Outside the four scripts |
| Google ML Kit Digital Ink, MyScript | Closed | Closed | — | — | Pen strokes | — | **No** (already ruled out in `stylus-and-grading.md`) |

Conclusion: **there is no model to download.** The only family with a licence that fits is PP-OCRv5, and it reads
printed lines.

## 2. Datasets we could train from

Escriba's ink is online (ordered points with time). Almost all open data is offline (images). An offline letter
set is still usable: draw the learner's ink into a 32×32 or 64×64 image and classify the picture. That gives a
classifier that does not care about stroke order, which is what a second opinion on legibility should be.

| Dataset | Script | What | Licence of the data | Checked | Usable |
|---|---|---|---|---|---|
| **CoMNIST** (`GregVial/CoMNIST`) | Cyrillic (33 Russian letters) and Latin (26) | 28,000+ letter images, 278×278, "hand-written on touch screen through crowd-sourcing" | **CC BY-SA 4.0** (badge in the README) | read | **Yes**, with attribution and share-alike. The best fit found: finger and stylus writing, single letters. Print forms mostly (memory) |
| **school_notebooks_RU** (`ai-forever/school_notebooks_RU`) | Cyrillic | Photos of Russian school notebook pages with line and word polygons and text | **MIT** in the card | read | Licence yes. It is children's schoolwork: check for names on pages before using. Cursive words, not letters; useful for testing a word grader, not for training a 30 KB model |
| **Cyrillic Handwriting Dataset** (Kaggle, SHIFT Lab CFT) | Cyrillic | Word and phrase crops. `stylus-and-grading.md` and one model card say 73,830; the project page found by search says 33,122 | `stylus-and-grading.md` says CC0. **Not verified**: Kaggle unreachable | search | Unknown until the page is read |
| **HKR** | Cyrillic (Russian, Kazakh) | ~63,000 sentences, ~200 writers | "can only be used for non-commercial research purpose"; no licence file | read | **No** |
| **EMNIST** (NIST) | Latin letters and digits | ~800,000 28×28 images (memory) | US government work, public domain (memory). Page unreachable | memory | Probably yes; confirm the terms first |
| **UJI Pen Characters v2** (UCI) | Latin, **online** | Pen x,y paths of single characters, no time or pressure; 60 writers (memory) | CC BY 4.0 per the UCI listing | search | Probably yes. The only open online set found for these scripts. UCI applies CC BY 4.0 to most donated sets (memory), so read the donors' own terms |
| **IAM**, **IAM-OnDB** | Latin | Lines, offline and online | "freely available for non-commercial research purposes", registration | search | **No** |
| **Devanagari Handwritten Character Dataset** (UCI 389) | Devanagari | 92,000 images, 32×32, 46 classes (36 consonants, 10 digits; no vowels, memory) | CC BY 4.0 per the UCI listing | search | Probably yes, same caveat as UJI. Pen on paper, native writers |
| LipiTk Devanagari, DohaScript | Devanagari | Online characters; Hindi handwriting | "only for research use"; "research and educational purposes only" (hub tag `other`, gated, read) | search / read | **No** |
| **HHD_v0** (Rabaev et al.) | Hebrew | ~5,000 single letter images from filled forms | Not seen on the Zenodo record. A hub mirror (`sivan22/hhd`) is tagged `cc-by-3.0` (read), which proves nothing about the original | search | Unknown. Small either way |
| **Calliar** | Arabic calligraphy, online | 2,500 samples | MIT (repository, read); provenance of the traced images not checked | read | Outside the four scripts |

No open online dataset was found for Cyrillic, Hebrew or Devanagari. That matches `stylus-and-grading.md` §4.5.

### What a model of our own would look like

A raster classifier per script, trained only on the "yes" rows plus our own synthetic letters drawn from the OFL
fonts and reference strokes already in the repository:

- Input 32×32 grey image of the ink, drawn with a fixed pen width. Two small convolution layers and one dense
  layer, 30 to 150 thousand parameters, **40 to 200 KB in int8**. Runs in pure Dart; `onnxruntime-web` (MIT, read)
  is optional at this size.
- Its job is narrow: among the script's letters, which one does this look like? It joins the "competitors" check
  in stage 0. It never replaces the shape and dot rules.
- Expected weakness: the data is print letters by native adults on paper or by finger; learners write larger,
  slower and with a stylus. It must be measured with the variant harness before it may change any verdict.

## 3. May a GPL-3.0 app in an app store ship them?

From memory; this is not legal advice, and the store question deserves a real check before a release.

- **MIT, Apache-2.0, CC0, CC BY 4.0, OFL data and weights**: yes, with the notices. Apache-2.0 works with GPL-3.0
  (not with GPL-2.0). The FSF lists CC BY 4.0 as compatible with the GPL.
- **CC BY-SA 4.0** (CoMNIST): yes. Creative Commons declared BY-SA 4.0 one-way compatible with GPL-3.0 in 2015.
  Whether trained weights are an adaptation of the images is unsettled; treating them as one and keeping the
  notice costs nothing here.
- **CC BY-SA 3.0** (KanjiVG, already used for `jpan.onnx`): only version 4.0 has the one-way compatibility. Ship
  the stroke data and anything built from it as separate files under CC BY-SA 3.0 with attribution, which is what
  `assets/models/manifest.json` already says. Do not relabel it GPL.
- **Non-commercial or research-only terms** (IAM, HKR, LipiTk, DohaScript, CASIA, KHATT): no. The GPL does not
  allow passing on extra restrictions, and a free app in a store is still distribution by a commercial operator.
  This includes weights trained on such data when the terms cover "use", which several do.
- **Undisclosed training data** (PP-OCRv5): the licence on the weights is what counts legally; the risk is the
  unknown.
- **Apple's App Store and the GPL**: the FSF's position is that the store's terms conflict with the GPL. An author
  who holds all the copyright can publish their own app anyway. Third-party GPL code inside it cannot be cleared
  that way; `fluid-learning-ml-and-tts.md` plans `piper1-gpl` and `espeak-ng`. The PWA and Google Play are not
  affected. This matters more than any model in this note.

## 4. Quality or legibility rating

What was found:

| Resource | What it is | Licence | Why it does not help |
|---|---|---|---|
| **HaLO** (`MarcoLents/HaLO`) | 1,907 sentences by 202 German schoolchildren, 19,070 "which is more legible?" judgments by 8 raters, plus 136 samples with 5-point ratings | MIT (card and metadata, read) | "only Pixtral 12B image embeddings … are released, not the raw images" (card, read). A model trained on it needs a 12-billion-parameter image model in front. Paper scans of whole sentences in German school hands |
| **CHAED** (Peking University, 2015) | 1,000 Chinese character images, each rated by 33 people | Not seen; page unreachable (search) | Chinese only, small, licence unknown |
| E3C (2023 paper) | Rated copies of Chinese calligraphy | No download found (search) | — |
| HCSU (2026) | Historical Chinese calligraphy with text descriptions | Academic, non-commercial (search) | No, and no scores |
| DiaGraMo (Zenodo, 2026) | Online handwriting of 276 Czech children with clinical test scores | Not seen (search) | Clinical screening of children, not quality of a learner's letter |
| Handwriting Legibility Scale and similar | Rating forms for teachers | Free to download (search) | A rubric, not data |

No published weights for rating handwriting were found for any script.

**Plain statement: nothing suitable exists.** There is no open model and no open labelled data from which Escriba
could ship a learned quality or legibility rater for Latin, Cyrillic, Hebrew or Devanagari.

One thing worth taking from HaLO's card: their pre-study "found that pairwise comparisons produce higher inter-
and intra-rater agreement" than absolute ratings. People agree on "this one is better than that one" more than
on "this is a 3".

**The realistic alternative** has three parts, all on the device and all explainable to the learner:

1. **Measured features, as now.** Stage 1 already measures size, aspect, baseline, slant, velocity peaks, jerk and
   pressure rhythm (`lib/grading/quality.dart`). These are the same quantities the rubrics describe. Keep them
   visible one by one; do not hide them in a learned score.
2. **Consistency in place of likeness.** Score how steady the learner's own size, slant, baseline and letter
   shapes are, inside the limits of legibility, and stop scoring distance to one font.
   Design: [personal-style.md](personal-style.md).
3. **The learner's own comparisons.** Ask "which of these two is better?" between two of their own legible
   attempts at the same letter, and fit the existing preference model on pairs. This replaces a missing public
   dataset with a small private one that is about the right hand.

A learned rater becomes possible only with our own labelled data, which is what the opt-in export in
`personal-style.md` §8 is for.

## 5. Claims in existing documents, checked against the repository and sources

Corrections are made here, not in the documents themselves.

| Where | Claim | What is true |
|---|---|---|
| `fluid-learning-ml-and-tts.md` §4; spec "Tiny client-side ONNX handwriting recognizer" | Models are a stroke encoder (1D convolution, BiGRU, CTC) plus a 64×64 CNN, 0.5–1.8 MB per script | The bundled models are **2.5 to 18 KB**. Each is one linear layer over a 64-number feature vector (`DequantizeLinear → MatMul → Add`, `tool/ml/train_export_onnx.lua`; `manifest.json` "Linear-Cosine"). One averaged prototype per letter |
| same; spec "CTC word and sentence grading" | CTC aligns letters in connected words | `LocalNeuralRecognizer.recognizeWord` cuts the ink into equal-width slices, one per expected letter, and classifies each slice. The CTC decode runs over those slices; nothing learns an alignment |
| `assets/models/LICENSE.txt`, `manifest.json` `source` | Arabic, Cyrillic, Devanagari and Hebrew weights come from "OFL font & parametric stroke prototypes" (Amiri, Noto, Caveat) | The trainer reads no font. For these four scripts (`refs = {}`, `refStrokeClasses: 0`) `synthetic_strokes_for` draws one to three **random curves seeded by a hash of the letter's bytes**. The prototypes have no relation to the letters' shapes. The licence statement is harmless (no third-party data is used at all) and the description is wrong: these four models cannot recognise anything. Caveat is not in `assets/fonts/` |
| `fluid-learning-ml-and-tts.md` §4 | Train on "Russian Cyrillic CC0" | The trainer uses no such data. The dataset's licence could not be verified; it is offline word crops and would not feed this model anyway |
| spec "Local hand adaptation" | A local prototype bank adapts recognition | Prototypes are added to `LocalNeuralRecognizer` in memory only (8 per letter). The saved bank is reloaded into `LocalHandAdapter` for export and never given back to the recogniser, so adaptation is lost on every reload. On the web the worker answers first and does not see the prototypes at all |
| `handwriting_grader.dart` (override when recognition is confident) | Confident recognition may pass legibility | For styles whose key contains `cursive`, a failed stage-0 verdict is turned into **legible** when the recogniser scores the target ≥ 0.72 with a margin ≥ 0.08. In the Dart fallback that score is `max(model, best personal prototype)`, and prototypes are added from every legible attempt. So an accepted shape can raise the score of the next similar one. With random base prototypes for four scripts, this path has no sound basis. Not measured here; `personal-style.md` §2 treats it as the first thing to close |
| `stylus-and-grading.md` §4.5 | HKR is CC BY-NC-ND 4.0 | Its README says "can only be used for non-commercial research purpose"; the repository has no licence file. Unusable either way |
| `stylus-and-grading.md` §5.1 | KanjiVG CC BY-SA 3.0 [unverified] | Confirmed in the repository README |
| `stylus-and-grading.md` §4.5 | Cyrillic Handwriting Dataset: 73,830 crops, CC0 | Count disputed (33,122 on the project page per search); licence not verified |
| `stylus-and-grading.md` §4.5 | IAM-OnDB non-commercial research | Consistent with search results; page not read |

## Sources

Read this session (primary):
- Hub cards and metadata: `microsoft/trocr-small-handwritten`, `microsoft/trocr-base-handwritten`,
  `microsoft/trocr-large-handwritten`, `Xenova/trocr-small-handwritten`, `raxtemur/trocr-base-ru`,
  `kazars24/trocr-base-handwritten-ru`, `PaddlePaddle/PP-OCRv5_mobile_rec`, `PP-OCRv5_server_rec`,
  `cyrillic_`, `eslav_`, `latin_` and `devanagari_PP-OCRv5_mobile_rec`, `Derendering/InkSight-Small-p`; datasets
  `ai-forever/school_notebooks_RU`, `nastyboget/stackmix_hkr_large`, `MarcoLents/HaLO`, `Teklia/IAM-line`,
  `sivan22/hhd`, `SIR-Lab/DohaScript` (all under https://huggingface.co/).
- Repository READMEs and licence fields: https://github.com/abdoelsayed2016/HKR_Dataset ,
  https://github.com/GregVial/CoMNIST , https://github.com/ARBML/Calliar , https://github.com/KanjiVG/kanjivg ,
  https://github.com/skishore/makemeahanzi , https://github.com/google-research/inksight ,
  https://github.com/PaddlePaddle/PaddleOCR , https://github.com/microsoft/unilm ,
  https://github.com/mittagessen/kraken , https://github.com/JaidedAI/EasyOCR ,
  https://github.com/microsoft/onnxruntime , https://github.com/taku910/zinnia .

Found by search, page not reachable:
- IAM and IAM-OnDB: https://fki.tic.heia-fr.ch/databases/iam-handwriting-database ,
  https://fki.tic.heia-fr.ch/databases/iam-on-line-handwriting-database
- UCI: https://archive.ics.uci.edu/dataset/389/devanagari+handwritten+character+dataset ,
  https://archive.ics.uci.edu/dataset/177
- HHD_v0: https://zenodo.org/record/4287442 , https://tc11.cvc.uab.es/datasets/HHD_v0_1
- LipiTk Devanagari: https://lipitk.sourceforge.net/datasets/dvngchardata.htm
- Cyrillic Handwriting Dataset: https://www.kaggle.com/datasets/constantinwerner/cyrillic-handwriting-dataset ,
  https://zackpashkin.github.io/Cyrillic-Handwriting-Dataset
- CHAED: https://www.wict.pku.edu.cn/zlian/representa/ijc015/index.htm , https://ijcai.org/proceedings/2015/356
- HCSU: https://huggingface.co/datasets/Tongji209/HCSU
- DiaGraMo: https://zenodo.org/records/18299327
- Handwriting Legibility Scale:
  https://www.brookes.ac.uk/research/units/hls/centres/centre-for-psychological-research/resources/handwriting-legibility-scale
- EMNIST: https://www.nist.gov/itl/products-and-services/emnist-dataset (not reached; details from memory)
