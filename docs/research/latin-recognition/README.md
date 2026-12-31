# Judging Latin handwriting, and either hand from the first card

Research, 2026-12-31, for `plan/notebook-flow.md`. Files beside it: `measurements.txt` (all raw numbers), `letters-today.png` (real letters, red = rejected today), `experiment.patch` (the tests and scripts, to repeat it).

## Answer

- **Latin fails because the app compares ink with the outline of one print font.** On real letters by 60 adults it rejects 66% of right ones. The repository's own tests say 0%, because their "hands" are traced from the same font they are judged against.
- **The iPad's own recognition cannot be used from a web page.** Safari offers only Scribble, which types text into text fields. A native app could use `PKStrokeRecognizer` (iPadOS 27).
- **Recommended:** judge single letters by elastic matching against real people's letters (right letters rejected: 5%), and words with the small open text-line model PP-OCRv6 tiny (right words accepted: 91%, today 3%). Both run on the device, in the browser. Keep today's comparison for the correction marks and the beauty scores.
- **Fallback:** several model fonts per letter, no new runtime. It halves the problem (26 to 29% rejected) and does not solve joined words.

## 1. Why Latin fails

| Cause | Evidence |
|---|---|
| One font is the only accepted shape. Latin tracks are judged against Noto Sans (`trackStyle`, `lib/app/script_info.dart`; `modelStyle`, `lib/app/services.dart`). | Rejected by letter: a 98%, h 96%, q 96%, n 91%, g 88%, u 87%. Noto's `a` has two storeys; almost nobody writes that. Every other single font tried does about as badly (59 to 86%). |
| The tests cannot see it. `variant_harness.dart` and `word_harness.dart` trace the ink from the model font, or from strokes fitted to it. | Latin "false reject 0.0%" in `error-highlighting.md` §3.5, against 66% on real letters. The same table's "other hands rejected 22.6%" was the warning. |
| The harness never tests i and l. `looksLikeTofu` takes Noto's straight i and l for missing glyphs. | Checked: it flags exactly `i` and `l`. |
| Words multiply the error. A word passes when every letter passes, or when the whole outline fits. | Real letters set in a line: 3% of right words accepted in Noto Sans, 14% in Kalam. |
| Joined writing has no path. Latin has no second hand; `otherHandsOf` covers `hebr` and `cyrl` only; `splitLetters` needs at least one stroke per letter. | Simulated joined words: 11% accepted against Noto Sans. |
| No look-alikes are listed for Latin (`confusables` is empty for all 47 letters in `latin.json`). | Explains wrong words passing in `measured.md`: 9 to 22% one letter off. |
| No recogniser helps. `trainedScripts` holds only Han, kana and Hangul. | `lib/grading/neural_recognizer.dart:84` |

Lost Pencil strokes are a separate possible cause: Scribble can swallow quick strokes ([Flutter #172865](https://github.com/flutter/flutter/issues/172865), open). `web/index.html` already has the known workaround. Quick test on the iPad: turn off Settings > Apple Pencil > Scribble and see whether Latin gets better.

## 2. Measured

**Data.** UJI Pen Characters v2: 60 adults, stylus on a tablet PC, each character twice, CC BY 4.0 ([UCI 177](https://archive.ics.uci.edu/dataset/177)). Used here: a to z, 3,120 samples. "Held out" means 20 writers whose letters were not used as templates or to choose fonts.

### Single letters

| Method | Right rejected | Wrong accepted | Writers |
|---|---|---|---|
| Today: Noto Sans | 66.3% | 0.98% | all 60 |
| Kalam (school hand) | 65.4% | 1.27% | all 60 |
| 5 fonts as accepted forms | 35.5% | 2.02% | held out |
| 10 fonts | 26.1 to 29.0% | 2.1 to 2.3% | held out |
| All 27 forms | 20.6% | 3.33% | held out |
| **Elastic matching, 40 writers' letters** (accept within 1.2 times the nearest) | **5.2%** | **0.95%** | held out |
| PP-OCRv6 tiny alone (within 1 nat) | 10.4% | 1.18% | held out |
| Elastic (1.05) or PP-OCRv6 tiny (best guess) | 2.9% | 1.00% | held out |

"Wrong accepted" counts every other letter of the alphabet as the letter asked. Lowering today's threshold does not help: with 10 fonts, 18.8% rejected already costs 3.6% wrong.

### Words

| Method | Real letters in a line, right accepted | Joined, right accepted | One look-alike letter wrong, accepted | One random letter wrong, accepted |
|---|---|---|---|---|
| Today: Noto Sans | 3% | 11% | 1% / 6% | 0% / 1% |
| Today, judged against the very font that was traced | – | 91% | 23% | 7% |
| Today, judged against another cursive font | – | 3 to 18% | 1 to 6% | 0 to 3% |
| **PP-OCRv6 tiny, 2.3 MB** (3 nats) | **91%** | **96%** | 4% / 4% | 0% / 0% |
| PP-OCRv6 small, 12.4 MB (3 nats) | 94% | 98% | 2% / 1% | 0% / 0% |
| Rnote's fine-tuned model, 21 MB (3 nats) | 95% | 99% | 4% / 1% | 0% / 0% |

180 words of real letters, 160 joined words. Pairs are "letters in a line / joined". The model is never asked "what does this say?". It scores the asked word against every word one letter away, and the asked word passes when it is within 3 nats of the best. That is what makes a small model good enough: read freely, tiny gets 73 and 78% of the words exactly.

### Russian, same method, simulated ink only

`eslav_PP-OCRv5_mobile_rec` (7.9 MB, 3 nats): print 100% accepted, none wrong; cursive (Marck Script) 96% accepted, 4% look-alikes and 2% random letters accepted. It reads cursive poorly on its own (8% exact), so check it with real writing before use. Its letters could be cut down as was done for Latin; not tried.

### What these numbers do not show

- **No real joined writing was tested.** Joined ink was traced from ten open fonts, and those or similar fonts may be in the models' training data. Real cursive will score lower.
- The "words" are single letters of one writer that I set in a line. Nobody wrote them as words.
- The writers are Spanish adults who saw no model. Someone copying the grey Noto letter is rejected less often than 66%.
- The acceptance limits were read off the held-out writers. Set them again on other data.
- Capitals, accents and digits were not scored. UJI has capitals, digits, ñ, ü and the acute vowels; French and German letters need another source.
- Scribbles and half-written letters were not tested. Elastic matching needs an absolute limit on distance, not only a ratio.
- Nothing was timed on an iPad. On this computer the line model takes about 1 ms a word (tiny) and 2 to 4 ms (small).

## 3. What the platforms offer

| | From a web page | Offline | Scores | Languages | Licence and privacy |
|---|---|---|---|---|---|
| **Safari on iPadOS: Scribble** | Yes, but only into text fields. The page gets text; no strokes, no scores, no control over language | Not confirmed this session | No | "several"; list not found | System feature |
| **Handwriting Recognition API** | On by default in ChromeOS only, since 99; behind a flag elsewhere in Chromium. Safari and Firefox have none, and WebKit has no position request ([MDN data, Dec 2026](https://github.com/mdn/browser-compat-data/pull/31388)) | Meant to work offline; cloud allowed | Ranking only, by design ([explainer](https://github.com/WICG/handwriting-recognition/blob/main/explainer.md)) | Asked per device | Browser's |
| **Apple `PKStrokeRecognizer`**, iPadOS 27 | No | Yes, model comes with the system | No. One best text, or all candidates run together; also `search` for a word ([docs](https://developer.apple.com/documentation/pencilkit/pkstrokerecognizer), [WWDC26 203](https://developer.apple.com/videos/play/wwdc2026/203/)) | 29; read `supportedLanguages` on the device for Hebrew and Russian | System framework; stays on the device |
| **Apple Vision** `RecognizeTextRequest` | No | On the device (memory) | Yes, a confidence and top candidates | List on the device | Reads pictures, not strokes. The page read does not mention handwriting |
| **Google ML Kit Digital Ink** | No, Android and iOS only | Yes, after a download of about 20 MB per language | Ranked candidates with a confidence ([docs](https://developers.google.com/ml-kit/vision/digital-ink-recognition)) | 300+, with Hebrew, Russian, German | Closed. Ink stays on the device, but usage metrics go to Google ([terms](https://developers.google.com/ml-kit/terms)) |

The iPad (A16) runs iPadOS 27. In a later native app `PKStrokeRecognizer` is a fair second opinion on words: `search(word)` asks nearly the right question. It gives no score, its answers change with the system version, and it says nothing about shape or order. ML Kit's download and metrics go against `native-apps` D6 and the promise that nothing leaves the device.

**So one grader of our own should serve web and native.**

## 4. Open models and data: what the 2026-12-28 survey left open

| Item | Finding |
|---|---|
| PP-OCR on handwriting ("worth one measured trial") | Done above. The survey's "not useful as is" holds for free reading, not for checking a known word |
| PP-OCRv6 tiny and small, [ONNX](https://huggingface.co/PaddlePaddle/PP-OCRv6_tiny_rec_onnx) | Apache-2.0. Cutting the output layer to Latin shrinks tiny from 4.5 to 2.3 MB and small from 21 to 12.4 MB with the same results. Simple int8 (0.7 and 3.3 MB) makes tiny clearly worse; 16-bit storage was not tried. No Cyrillic, Hebrew or Arabic. Training data not read |
| Cyrillic, Greek, Arabic, Devanagari | PP-OCRv5 variants, Apache-2.0, about 8 MB each. None for Hebrew |
| [Rnote's model](https://github.com/anyhowfeel/rnote-handwriting-model) | Weights Apache-2.0, but trained on BRUSH (non-commercial), whose authors allowed release "for note-taking applications". No better than the plain model here. **Not needed** |
| UJI Pen Characters v2 | CC BY 4.0, confirmed at the source; the donors' file adds no terms. Confirmed usable |
| EMNIST | The NIST page states no licence. Not needed |
| Open pen data of joined words | None found with a usable licence |
| Handwriting fonts | 52 Playwrite school hands and many casual ones, OFL. Good as models to show, poor as judges: each accepts 3 to 18% of the others' words |

## 5. Options

| Option | Gain (measured) | Download | Effort | Measure with |
|---|---|---|---|---|
| A. Several fonts per letter | 66 → 26 to 29% rejected; wrong accepted doubles to 2% | 50 to 350 KB a font | Small | Harness, plus UJI ink |
| B. **Elastic matching on UJI letters**, pure Dart | 66 → 5% | about 170 KB for a to z (estimate: 2,080 letters, 40 points, 2 bytes) | Medium | Same |
| C. **PP-OCRv6 tiny on words** | 3 → 91%; joined 11 → 96% (simulated) | 2.3 MB, plus ONNX Runtime Web: about 3.8 MB compressed as reported by one project, less with a custom build | Medium to large: the worker exists, but no runtime is shipped today | `word_harness.dart`, plus UJI words |
| D. PP-OCRv6 small | 94%; joined 98% | 12.4 MB, plus the runtime | As C | As C |
| E. A classifier of our own trained on UJI | Not measured (the training library could not be downloaded) | under 200 KB (survey's estimate) | Medium | As B |
| F. Apple's recogniser, native app only | Not measured | 0 | Medium, Swift | On a device only |

## 6. Recommended path

1. **Real ink in the harness first.** Add UJI letters and words as test data, with the limits in this note. Fix the i and l gap. Without this no change can be judged.
2. **Letters: option B.** Pass when the asked letter is within 1.2 times the nearest letter and under an absolute distance. Ship the templates as one small file with the UJI credit.
3. **Words: option C.** Score the asked word against its one-letter neighbours. Load the model when a Latin language is first used, and keep it offline. Move to D if real cursive needs it and the iPad is quick enough.
4. **Either hand.** Because both judges accept print and cursive alike, "which hand?" becomes information, not a condition: it chooses the model shown, never the verdict.
   - Russian: the grader already recognises a letter in the other hand (`OtherHand`, `hands.dart`); it only has to count as right. Words with the Cyrillic model once tried on real ink.
   - Hebrew: no line model, and none needed. Neither hand joins, so accept either form letter by letter. Each form passed 162 of 162 in its own hand (`measured.md`).
5. **Today's stage 0 stays** for the correction marks and the quality scores. When it disagrees with a pass, show no error marks.

**Fallback**, if the runtime is too heavy for the web app: B for letters and for words written apart (letters shared out by `word_letters.dart`, each judged by B; not measured), A to widen it, and joined words offered as trace and copy without a verdict.

## 7. Existing plans: reuse and conflicts

**Reuse**

- `personal-hand`: "Several accepted forms per letter" is exactly the owner's wish, as is its rule that nothing learned about a learner changes the verdict. Its rule that a recogniser must be measured before it overturns stage 0 is met by section 2 for Latin.
- `writing-hands`: progress per hand, `HandGrading`, the hand tag, joined words, the Russian and Hebrew fonts and look-alikes.
- `language-pairs-and-latin` D8: Playwrite as the cursive models shown.

**Conflicts with "either hand from the first card"**

| Where | Rule today | Needed |
|---|---|---|
| `writing-hands` spec, second hand opens; `handOpensAfter: 8` (`pacing_config.dart:94`), `isOpen` and `_ready` (`hand_path.dart`) | Cursive opens after 8 print letters and 80% of the first group; children: after all | Open from the first card |
| Same spec, 30% share; `handShare`, `handShareAfter` | Cursive at most 30% of cards | No limit on the hand the learner chooses |
| Same spec, words | A word in cursive only when all its letters are acquired in cursive | Accept any word in either hand |
| Same spec, other hand; `answeredInOtherHand` | The right letter in the other hand records nothing and asks for a retry | Counts as right |
| `hand-grading` spec: "A pass SHALL use only the forms of the hand asked" | Contradicts `personal-hand` ("SHALL NOT depend on the active style") | `personal-hand` wins; the wrong-accept bar stays |
| `language-pairs-and-latin` D5 and `latin-writing` spec | Joined writing after 20 words, starting with letter pairs | Accepted at once; pairs become optional teaching |
| `ScriptInfo` for `latn`; `otherHandsOf` | No second hand for Latin | Add one |
| `personal-hand` D9 and group 8 (sample export) | Planned | Already cancelled by `reads-your-hand` |

The reason for print first was research on children learning to read (`evidence.md` §1). It found no study of adults, so the owner's decision contradicts no evidence about them. Children may deserve the old order.

## 8. Questions for the owner

1. May the web app download about 6 MB once, the first time a Latin language is used, so that joined words can be judged?
2. Would you write about 50 words in your own cursive on the iPad, and allow them to be kept as test data? No open set of real joined writing exists, and this is the largest gap in the numbers.
3. When a card shows print and the learner writes cursive, does it count fully (assumed here), or only as knowing the word?
4. Is one look-alike slip in 25 acceptable (for example `n` for `h`) in exchange for far fewer right words refused? Stricter limits are possible: at 1 nat, 2% slip through and 82% of right words pass.
5. Should children also start with either hand, or keep print first?
