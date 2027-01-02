# Can Apple's on-device model judge another word in a gap?

Measured on 2027-01-01 on a Mac (M5, 16 GB, macOS 27.3). Research only; nothing of it is in the app.

## Answer

**No, not as a judge that says "that could fit too".** In the four languages of the
trial that it supports, the most useful wording accepted **43 %** of the wrong words
(139 of 320) on the gaps kept apart, among them "cold" for a soup that is too *hot*.
Stricter wordings refuse most of the good words instead. And:

- the owner's iPad (A16) is not on Apple's list of devices for it;
- Arabic and Hebrew are not supported;
- its safety filter stops on harmless words, above all in Korean.

The lists of alternates remain the way to go. The model may be worth another trial
when Apple changes it; `tool/ios/gap_judge/main.swift` repeats this one.

## 1. Where it runs

| Question | Answer | Source |
|---|---|---|
| This Mac | Available. It reports the variant "AFM 3 Core Advanced", context 8192 tokens | `gap_judge about` |
| Which iPads | iPad mini (A17 Pro, A20 Pro) and iPads with M1 or later. **The iPad with A16 is not listed** | [A] |
| Which system | The framework starts at iPadOS 26.0. The model changes with the system: 26.0 to 26.3, 26.4, 27.0 | [B] |
| Languages | English, Danish, Dutch, French, German, Italian, Norwegian, Portuguese, Spanish, Swedish, Turkish, Vietnamese, Chinese, Japanese, **Korean**. Not Arabic, not Hebrew; the Mac says the same | [A], `gap_judge about` |
| Conditions | Apple Intelligence switched on; device and Siri set to the same supported language, so an iPad set to Arabic or Hebrew does not qualify | [A], [C] |
| Size | Up to 14 GB on iPads with M4 or later and at least 12 GB of memory, up to 8 GB on the others. This is all of Apple Intelligence, downloaded by the system, not by the app | [A] |
| Not ready | The app is told why: device not eligible, not switched on, or model not ready (still downloading, for example) | [B], [D] |
| Does anything leave the device? | Not with this model: Apple describes it as on-device and available offline. Apple's server model (Private Cloud Compute) is a separate class with an entitlement of its own; the trial did not use it. I did not watch the network | [C], [E] |

There are two variants, Core and Core Advanced [F]. This Mac has the larger one.
Apple's pages do not say which device gets which; the two storage sizes suggest that
iPads with M1 to M3 and the iPad mini get the smaller one. **The smaller one was not
measured**, and I would not expect it to do better.

## 2. How well it judges

The trial set is `tool/scribbles/also/trial` at a939eeb. Wordings were chosen on the
odd gaps; the table shows the **even** ones, each run once. Every question had a new
session, the most likely answer was taken (greedy), and the answer was a typed yes/no.

- **plain**: the seeded word, the learner's word, "does it fit as well?"
- **parts**: the seeded word and the rules; grammar and meaning as two fields, both must be true
- **apart**: two questions that don't know of each other or of the seeded word. The best
  on the odd gaps, of six wordings

"Refused" counts fitting words (`=` `+`), "accepted" wrong ones (`~ - g x 0`).
Words stopped by the safety filter are left out of both and counted under "stopped".

| | plain: refused | accepted | parts: refused | accepted | apart: refused | accepted | apart: stopped |
|---|---|---|---|---|---|---|---|
| English | 29/30 | 1/93 | 13/30 | 18/93 | 6/30 | 23/92 | 1 |
| Spanish | 28/33 | 0/99 | 24/33 | 10/99 | 0/33 | 46/97 | 2 |
| French | 33/33 | 1/98 | 31/33 | 3/97 | 0/33 | 49/93 | 6 |
| Korean | 14/14 | 0/51 | 14/14 | 2/51 | 0/10 | 21/38 | 17 |
| **These four** | **104/110** | **2/341** | **82/110** | **33/340** | **6/106** | **139/320** | **26** |
| Arabic (not supported) | 12/12 | 1/42 | 7/12 | 21/50 | 1/4 | 19/33 | 27 |

- *plain* says no to nearly everything, even "lunch" for "meal". The seeded word seems
  to become the only right one. It is harmless but useless.
- *apart* accepts opposites: "cold" soup, "awake" after a night without sleep. Of the
  opposites in the four languages it judged 14 of 51 rightly.
- On the odd gaps, three more wordings did no better: with examples, with a written
  thought first, and "is this a correct and natural sentence?". Nor did any pair of
  *apart* with another: fewest wrong accepts in English were 7 of about 90, with 11 of 40
  good words refused.
- For *food* in "We had a big ___ at noon", the trial counts it as a near miss. Some
  entries are a matter of opinion; "cold", "green" and "Tuesday" are not.

**A trap.** Asked for a bare `Bool`, the plain question got *true* for all 131 English
words, "blue" for "meal" included. The same question with a named field, a yes/no
choice or free text got *no*. The tables use named fields only.

**The safety filter.** "May contain unsafe content" stopped ordinary words: 우산
(umbrella) sentences with 아침밥 (breakfast), 빨리 (quickly) sentences with 노란
(yellow), French "impolis", Spanish "tacaña", English "avoid". Apple's milder setting
works only for free text, not for typed answers [G].

## 3. Time

With nothing else running, in seconds for one word:

| | first | later |
|---|---|---|
| plain | 0.7 (1.2 in an earlier run) | 0.24 |
| parts | not measured apart | 0.38 |
| apart | not measured apart | 0.52 |
| a written thought first | not measured apart | 1.0 |

The first answer after a restart of the device was not measured, nor any iPad. Five
programs at once made each answer about five times slower. One answer in the first
trials ran on until the context was full, so the program now limits the length.

## Compared with qwen2.5:14b

The only comparison so far is the forge's first try: it too refused *food* and *hogar*.
For a fair one, run `trial.lua` and read the same even gaps.

## Sources

Read on 2027-01-01.

- [A] Apple Support, How to get Apple Intelligence: <https://support.apple.com/en-us/121115>
- [B] SystemLanguageModel: <https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel>
- [C] Apple Newsroom, September 2025: <https://www.apple.com/newsroom/2025/09/apples-foundation-models-framework-unlocks-new-intelligent-app-experiences/>
- [D] UnavailableReason: <https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel/availability-swift.enum/unavailablereason>
- [E] Foundation Models: <https://developer.apple.com/documentation/foundationmodels>
- [F] Variant: <https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel/variant-swift.struct>
- [G] Improving the safety of generative model output: <https://developer.apple.com/documentation/foundationmodels/improving-the-safety-of-generative-model-output>
