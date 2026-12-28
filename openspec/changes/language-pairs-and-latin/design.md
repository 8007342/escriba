# Design: Language pairs and Latin

## What is there today

Read from the code and the bundled data on 2026-12-28.

- `Profile` stores `knownLanguages` (`en`, `fr`, `es`) and `targetScripts` (`jpan`, `arab`, `hans`, `hant`, `cyrl`, `hebr`, `deva`, `hang`). Item states are keyed by item id (`arab.noon`, `han.u4eba`, `word.arab.بيت`), proficiency records by script id.
- `latin.json` has role `reference`: 47 letters (26 base, 21 accented), 4 formation families and one "accented" group, no stroke data, no `tts`, no sound anchors.
- `SessionPlanner` plans per script id. `ScriptInfo` maps a script id to fonts, hands and guides. `LanguagesPage` draws two checklists.
- The pages hold about 290 English string literals. There is no translation table.
- Meanings already fall back to English when the chosen language has none (`practice_controller.dart`, `buildWordCard`).

The Local Experts' index was not reachable in the planning session (embedding endpoint down), so this was read from the files.

## D1. Language, track, script

Three words, three meanings:

| Term | What it is | Examples |
|---|---|---|
| **Language** | What the learner ticks. A BCP 47 tag. | `en`, `fr`, `es`, `ja`, `ar`, `zh-Hans`, `zh-Hant`, `ru`, `he`, `hi`, `ko` |
| **Track** | What is practised and scheduled. This is the planner's "script id", unchanged. | `arab`, `cyrl`, `jpan`, `hans`, `latn-en` |
| **Writing system** | How it looks: fonts, hands, guides, brush, grading profile. | `latn`, `arab`, `hani`, `jpan` |

Each language has exactly one track. Each track names one writing system and one or more packs.

| Language | Track | Packs | Writing system |
|---|---|---|---|
| en / fr / es | `latn-en` / `latn-fr` / `latn-es` (new) | `latin`, filtered by the item's `languages` | `latn` |
| ja | `jpan` | `hira`, `kana`, `jpan-kanji` | `jpan` |
| zh-Hans / zh-Hant | `hans` / `hant` | `hans` / `hant` | `hani` |
| ar, ru, he, hi, ko | `arab`, `cyrl`, `hebr`, `deva`, `hang` | as today | as today |

**Chinese.** Two rows, as today: 简体中文 and 繁體中文, next to each other. It is one language, but the hand has to choose a character set, the stored progress is already split, and shared characters already count once (`sharedId`). Understanding either one counts as understanding Chinese for meanings: the data has both spellings for all 220 topic words.

**Japanese.** One row. The learner does not choose between hiragana, katakana and kanji: the `jpan` track keeps its three packs in their order.

**Languages that share Latin.** One pack of letters, three tracks. A letter has one state (`latin.a`) whichever track taught it, the same way a Han character shared by both sets has one. So French after English starts at `à â æ ç …`. Words do not share: 20 of the topic words are spelled the same in two of the three languages, so a Latin word id carries its track (`word.latn-fr.pain`).

**Rejected:**
- *Rename tracks to language tags everywhere.* Every stored item state, proficiency record, preference model and pinned script would need rekeying, for no gain the learner can see.
- *One `latn` track for all three languages.* Words, accents, sounds and cursive models differ per language; pausing French would pause English.
- *Language and script as two separate choices in the table.* The owner asked for one row per language. Only Chinese needs two rows.

## D2. The table, and what each tick means

- **I understand**: this language may be used to explain things. Meanings, names, sound hints, examples and page text come from the understood languages, in the order of the table.
- **I'm learning**: this language's track gives writing exercises.

Rules:
- Any combination is allowed, both ticks on one row included.
- At least one language stays ticked under "I understand" (the rule that exists today).
- No tick under "I'm learning" is allowed; Practice then says so and points to the table.
- Unticking "I'm learning" pauses the track. Progress is kept (as today).
- Understanding a language says the learner can read it. It is taken as a strong hint, not proof, that they can write it (D5).

Row order is fixed so rows never move under the finger: English, Español, Français, 日本語, العربية, 简体中文, 繁體中文, Русский, עברית, हिन्दी, 한국어. Each row shows the language's own name, and under it the name in the first understood language.

**First run.** Open question 1. The plan assumes: a new profile ticks "I understand" for the device languages that are among the eleven (read locally from the browser, never sent), else English. Existing profiles are not touched.

## D3. Stored profiles: no rename, no rekeying

The stored shape does not change:

- `knownLanguages` keeps its name and meaning. It may now hold any of the eleven tags.
- `targetScripts` keeps its name. It holds track ids. The eight existing ids mean exactly what they meant. Three new ids can appear.
- Item states, attempts, proficiency records, preference models and "more of …" choices keep their keys.
- `storageSchemaVersion` stays 2. There is no migration step that could lose data, because there is no migration step.

Language is a view computed from the track table in D1. The table ships as data (`languages.json`).

**Risks, each with a test in `tasks.md`:**

| Risk | Why | Guard |
|---|---|---|
| A stored profile from every earlier version must load to the same ticks | the page reads the profile through a new view | fixture profiles (v1, v2, defaults, all unticked but one) map to the expected rows |
| Latin letters gain states for the first time | calibration and the known-slot wrote attempts with `latin.*` ids; if any path also wrote an item state, the new track would start part-learned | a test that a calibrated v2 profile has no `latin.*` item state; if one is found in the wild, states written before the track existed are ignored for mastery |
| An older cached app version reads a newer profile | a PWA can serve an old bundle once | old code drops unknown track ids (`Services.targets` filters by catalog) and falls back to English meanings; verified by a test that parses a new profile with the old defaults |
| `catalog.script('latn-en')` is null today | `targets`, `ScriptInfo.of`, placement and the alphabets page look scripts up by id | one lookup, `catalog.track(id)`, used everywhere a track id is resolved |
| Preference and style models split three ways | they are keyed by script id | Latin tracks key them by writing system (`latn`) |
| Tests and e2e use `known-box-…` / `learning-box-<script>` keys | the page changes | new keys `understand-box-<lang>` / `learn-box-<lang>`; the e2e harness is updated in the same task |

## D4. What "I understand" changes on a card

For every text shown, in this order:

1. the first understood language that has it;
2. for a topic word, the spelling in an understood language (the data has all 220 words in all eleven languages: the three Latin ones as `meanings`, the other eight as `spellings`);
3. English, marked with a small `en` tag, **only for text the learner needs to go on** (a meaning, an instruction);
4. nothing. Etymology, morphology, notes and idioms that are not translated are left out, not shown in a language the learner did not tick.

When no understood language uses Latin letters:

- **Calibration** uses six simple glyphs of the first understood language's own script, not `a n d m e s`. Baseline speed is about a familiar hand.
- **The known-script slot** shows the meaning in the understood language. It does not ask for a Latin transliteration.
- **Sound** is carried by audio first, then IPA. A romanisation is shown only if an understood language is Latin-script, or the track being learned is Latin.
- **Sound hints** ("like the *oo* in *moon*") appear only in a language they were written for. There are 399 such hints today, each in en, fr and es only.
- **Names of languages and scripts** come from Unicode CLDR.
- **Page text** comes from a string table (D9). Until a language is translated, rule 3 applies.

A language can be ticked under "I understand" before it is fully translated. The row then carries a pencil note: "partly translated". Open question 4 asks whether that is acceptable.

## D5. The learner who already writes the alphabet

A track whose writing system is also the writing system of an understood language starts with the self-report already set to "I can write it". The self-report page is not shown for it. The existing placement probe (at most 8 cards for an adult) then confirms, starting at the word band, and places the letter groups it confirms. Nothing is acquired on the tick alone.

After placement a Latin track has five stages. Stages 2 to 5 are open together once stage 1 is placed or acquired; the planner mixes them.

| Stage | Content | Who skips it |
|---|---|---|
| 1. Letters | 26 base letters, lower and upper | anyone placed |
| 2. Accents and special letters | fr: 16 (`à â æ ç é è ê ë î ï ô œ ù û ü ÿ`); es: 7 (`á é í ñ ó ú ü`); en: none | letters that an understood language also uses |
| 3. Words | topic words, the learner's interests first | no one |
| 4. Model hand | print, school hand, and the school hand of a country (D8) | optional; chosen with the thumbs, as today |
| 5. Joined writing | frequent letter pairs, then whole words without lifting | offered once 20 words are acquired |

**Same to same** (English to English, Japanese to Japanese). It works for every language by the same rule. Words are prompted by sound (dictation) and, at copy, by the model. No translation is shown, because there is none to show.

**A learner new to Latin** (Arabic only, say) gets stage 1 in the four formation families the pack already has, at the accelerated pace.

## D6. The accelerated path (adult default), against today's planner

Principle: **accuracy opens the door, speed sets how wide.** Speed is counted only on legible attempts, as today ("speed only ever helps"). Speed earns more new material. It does not shorten the days over which memory is checked: mastery still needs 3 separate days and fluency a 21-day interval, because spacing is what the research supports (`docs/research/pedagogy.md` §2.2).

"Cruising" below is today's accelerate zone: the last 10 graded cards (at least 6) more than 92% legible with a median time ratio of 1.0 or less.

| Rule | Today (`PacingConfig`) | Accelerated default |
|---|---|---|
| New-item batch | 4, adapting 3 to 6 | 4, adapting 3 to **8** |
| Batch grows | +1 after a batch with ≥ 95% first-try accuracy | same, **and** median time ratio ≤ 1.2 for the step from 6 upward |
| New items per session | 12 | 12, **+4 for each batch acquired clean and quick, up to 24** |
| Rung skip | first try, shape ≥ 0.9, ratio ≤ 1.2: skip 2 rungs (3 when cruising) | same thresholds; **when cruising, trace goes straight to recall** |
| Recalls to acquire a letter | 3, of which 2 interleaved; 2 and 1 after a probe-first | same; **when cruising, 2 and 1 for every letter** |
| Fewest cards to acquire a new letter | 2 (probe-first) or about 5 (ladder with skips) | 2, or **3** when cruising |
| Group test-out | 4 of the first 5 acquired at ≥ 90% first try: the rest are probed | same; **two groups in a row tested out or placed: the next group is offered probe-first** |
| Share of word cards | 25%; 50% when word proficiency is high | **50% when cruising** |
| Learner says "I know this" | only "I don't know" on probes | **one recall probe: legible places the item, else the normal ladder** |
| Learner says "not now" | none | **the item is set aside for the session, no penalty** |
| Due reviews | first, at least 70% of cards while due | unchanged |
| Legibility thresholds | fixed | unchanged; speed never buys a lower bar |
| Slowing down | below 78% over 10 cards: support zone; below 70% after 5 graded: no new items and a closing run | unchanged, except that one item cannot cause it (D7) |

All of this is numbers in `PacingConfig`, selected by `LearnerProfile`. The child column keeps today's values (batch 2 to 3, 4 new items a session, 1 rung skipped).

## D7. A failing item is set aside. It never blocks

Another session is fixing the present bug (one word that keeps failing blocks everything). This design states what must be true afterwards, however it is fixed.

Where one item can block today, read from `session_planner.dart`:

- `_gatesOpen`: every item still learning at session start must be acquired before a new batch opens;
- `_maybeRollBatch`: the whole batch must be acquired;
- the recall-accuracy gate (85% over 20 recalls) and the stop-new rule (session accuracy below 70%) count every failure of the same item;
- learning items come before new items and words in the priority order.

**Set aside.** An item is set aside when, in one session, it is illegible twice in a row, or has three attempts without moving up a rung, or the learner says "not now".

**The invariant.** For any item X, whatever happens on X, as long as the active tracks hold another item or word that is not yet acquired:

1. **No gate is closed by X alone.** A set-aside item does not count toward "batch acquired", "carried learning acquired" or a word-unlock share, and counts at most twice in session accuracy and in the recall-accuracy window.
2. **Progress continues.** Within 12 cards of X being set aside, a card for a new item or a new word is issued (session caps permitting).
3. **X is not hammered.** After being set aside, X appears at most once more in the session, with one rung more help, and not within 10 cards.
4. **The session does not end because of X.** The closing run cannot be triggered by one item's failures.
5. **It is remembered.** The set-aside mark survives a reload. X returns next session with more help. After three sessions set aside, X moves to a "hard for now" list on the Progress page, where the learner can retry it. It still blocks nothing.
6. **Nothing depends on it.** A word with a set-aside letter is skipped; other words go on. A set-aside word never holds back letters.

**The test.** A simulated learner fails X every time and passes everything else at 95%. They must finish the letters of the track within the cards a learner without X needs, plus a fixed allowance (20 cards). Run for X as a first-batch letter, a later letter, a word, a joined-form word, and a shared Han character.

## D8. Hands and cursive for Latin

- Today's Latin hands stay: school hand, print, quick hand.
- Country school hands come from **Playwrite** (TypeTogether), verified at the source as SIL OFL 1.1 (`OFL.txt` in the repository: "Copyright 2023 The Playwrite Project Authors … SIL Open Font License, Version 1.1"). The family has per-country models, among them US Trad, US Modern, GB S, GB J, FR Trad, FR Moderne, ES, ES Deco, MX. Open question 3 picks which ones.
- Fonts load only when a Latin track is ticked, like the other script fonts.
- Joined writing is graded for legibility by the existing word grader. Join order is shown, never judged, as for Arabic (`arabic-stroke-order` D4).
- Latin has no stroke data at all: 94 glyph forms (47 letters, lower and upper). Letter demos need it; trace and copy work without it, as they do for Cyrillic, Hebrew and Devanagari. Templates are written by hand per letter and fitted to the model font, the method `arabic-stroke-order` D1 chose. No open stroke set for Latin school hands was found.

## D9. Content: what exists, what is missing

Counted with a Lua script over `assets/content/*.json`.

**Translations in today's data (en / fr / es).** 2 949 language-keyed texts. Missing: en 0, fr 59, es 68, all of them glosses of Latin example words. On top of that, 595 texts exist in English only and are shown to French and Spanish speakers as they are: enrichment 338, letter notes 137, group and variant labels 120.

**For each new understood language** (ja, ar, zh-Hans, zh-Hant, ru, he, hi, ko: all at zero today):

| Text | Count | How it is filled |
|---|---|---|
| Topic word meanings | 220 | already in the data as `spellings`: nothing to do |
| Example word meanings | 1 796 | translated and reviewed (hans and hant share most of 176) |
| Sound hints | 399 | written for that language, or left out (D4) |
| Short-word meanings | 257 | translated and reviewed |
| Character meanings | 185 | translated and reviewed |
| Latin letter names | 47 | written |
| Topic names | 22 | translated |
| Pack and script names | 23 | CLDR |
| **Language-keyed total** | **2 729** | × 8 languages = 21 832 |
| English-only texts | 595 | optional; hidden until translated |
| Page text | about 290 | string table; × 10 languages = about 2 900 |

**For the three Latin tracks:**

| Need | Have | Missing |
|---|---|---|
| Letters with forms | 47 | 0 |
| Stroke data | 0 | 94 glyph forms |
| `tts` cues per letter and language | 0 | 26 + 42 + 33 = 101 |
| Sound hints for Latin letters, per understood language | 0 | 47 per language |
| Example words, 3 per letter per language | 101 (en 26, fr 42, es 33) | 202 of 303 |
| Topic words usable as practice words (one word, 2 to 7 letters) | en 182, fr 190, es 187 of 220 | 38 / 30 / 33 are phrases ("to eat") or long; verbs can be cleaned |
| Short frequent words | 0 (other languages have 22 to 57) | about 40 per language |
| Phrases, cloze scenes, enriched words | 0 (other tracks have 2–3, 1–2, 1–5) | to write |
| Letter pairs for joined writing | 0 | about 40 per language |

**Sources and licences.** "Verified" means the licence text was read at the source on 2026-12-28. Three hosts refused connections from the planning session, so their licences are stated from memory and must be checked before anything is taken from them (task 9.1).

| Source | Use | Licence | Status |
|---|---|---|---|
| Playwrite fonts | school and cursive hands | SIL OFL 1.1 | verified |
| Unicode CLDR | language and script names, alphabets per language | Unicode License V3 | verified |
| hermitdave/FrequencyWords | frequency rank for short words (facts: which words are common) | code MIT, content CC BY-SA 4.0 | verified |
| KanjiVG (already used) | kana and kanji strokes | CC BY-SA 3.0 | verified, unchanged |
| Wikidata lexemes and labels | draft translations | CC0 (to confirm) | **not verified: host unreachable** |
| Tatoeba | example sentences | CC BY 2.0 FR, part CC0 (to confirm) | **not verified: host unreachable** |
| JMdict / EDRDG | Japanese glosses | CC BY-SA 4.0 (to confirm) | **not verified: host unreachable** |
| `wordfreq` | — | data CC BY-SA 4.0, but its README says the code "is not licensed for use with, or by, generative AI" | **rejected** |
| Own writing | sound hints, notes, page text, stroke templates | GPL-3.0, as the seed | — |

Translations are drafted from open data, then reviewed by a person who reads the language. An unreviewed text is flagged `verify: true` (the field exists) and counted in the build report. Open question 6.

## D10. Layout

One table on the left page (or the single page in portrait). Interests stay where they are.

```
 I understand │        language         │ I'm learning
──────────────┼─────────────────────────┼──────────────
      ☑       │        English          │      ☐
      ☐       │        日本語            │      ☑
              │        Japanese         │
```

- **Columns.** Each tick column is as wide as its header on one line, at least 48 px and at most 30% of the row. The name column takes the rest and is never under 120 px.
- **360 px wide.** The paper is roughly 300 px inside the tabs and margin (to be measured in the layout test). 84 + 132 + 84 fits. If a header is wider (larger text, another language) it wraps onto two rule lines rather than shrinking the name.
- **Names** are centred, so a right-to-left name does not swing the row. The second name sits beside the first when there is room; under 400 px it goes under it and each language takes two rule lines.
- **Ticks** are at least 44 × 44 px to the finger and at least 8 px apart from the name.
- **Header** stays in view while the rows scroll, when eleven rows do not fit (phone landscape, 640 × 360).
- **Landscape spread.** The table is the left page, interests the right page, as today.
- Tested at 360 × 640, 640 × 360, 390 × 844, 844 × 390, 800 × 1280 and 1280 × 720: no overflow, every row reachable, header visible.

## D11. Nothing blocks a children's path

- Pace numbers stay in `PacingConfig`, chosen by `LearnerProfile`. A test fails if `lib/` compares the age band anywhere else.
- The Latin pack keeps its formation families (curly caterpillar, long ladder, one-armed robot, zig-zag), the order `pedagogy.md` §4.4 recommends for children. The adult track may place them all at once; it does not remove or reorder them.
- A track can declare more than one teaching order. Only the adult one is filled now.
- Cards keep room for a picture where a translation would be (the same-to-same word card already has no translation).

## Order of delivery

1. Language model and table, with the eight existing tracks only. No behaviour change for a stored profile.
2. Understood-language fallback and calibration in the learner's own script.
3. Latin tracks: placement, accents, words.
4. Accelerated path and the never-blocked test.
5. Hands and cursive.
6. Translations, language by language, each behind its own coverage report.

Each step leaves the app working.

## Open questions for the owner

1. **First start.** Should a new learner see their phone's language already ticked under "I understand" (a Japanese phone starts with Japanese), or English, French and Spanish ticked for everyone, as now?
2. **Chinese.** Keep two rows (simplified, traditional), or one "Chinese" row with the choice inside?
3. **Cursive models.** Which school handwriting should English, French and Spanish use: United States or Britain; France; Spain or Mexico?
4. **Half-translated languages.** Until all hints exist in, say, Japanese, may the missing ones appear in English with a small mark? Or should a language stay unavailable under "I understand" until it is complete?
5. **English to English.** Is the goal neater handwriting and cursive only, or spelling as well (writing words from hearing them)?
6. **Who checks the translations?** Drafts can come from open dictionaries, but a person who reads each language should review them. Is there someone for each of the eight?
