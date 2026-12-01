# Spec Delta: Language Bridge, Organic Card Enrichment & Polyglot Grounding

## Purpose

Turns Escriba into a multi-script language launchpad: eliminates early-word dead zones, unlocks Day-1 cognates, moves past transliteration via multi-facet FSRS, and organically enriches cards with IPA, etymology, polyglot cross-script echoes, examples, and idioms.

## ADDED Requirements

### Requirement: Algorithmic Hangul jamo word unlocking
In `hang-ko`, `spellWith` SHALL decompose Hangul syllable blocks (`U+AC00..U+D7A3`) algorithmically into `(initial, medial, final)` jamo keys so all 220 domain words unlock as soon as their constituent jamo are acquired.

#### Scenario: Hangul unlocks domain words from jamo
- **WHEN** a learner acquires the constituent jamo for a Korean domain word whose block is not in the 68 starter blocks
- **THEN** `wordEntriesFor` includes that word and schedules it once its jamo are acquired

### Requirement: Early-word interleaving for Devanagari and Chinese
`deva-hi` SHALL interleave core vowels/mātrās (`अ आ इ ई`, `ा ी`) with simple consonants (`क म न र ल`) and include `ॉ` (`U+0949`). `hans` and `hant` SHALL interleave core basic strokes with 1–3 stroke characters and expand starter coverage for domain-word characters so real words unlock within the first 5–8 items.

#### Scenario: Devanagari unlocks words before item 12
- **WHEN** a learner acquires the first 5 Devanagari items in teaching order
- **THEN** at least 3 real Hindi words are already unlockable

### Requirement: Cognate-first bridge words
Content packs and `domains.json` SHALL tag cognates and internationalisms relative to `knownLanguages` (`en`, `fr`, `es`) and prioritize them among each script's earliest word cards so learners decode meaningful words immediately with near-zero semantic load.

#### Scenario: Day-1 Cyrillic cognate word
- **WHEN** a learner acquires their first 5–6 Cyrillic letters
- **THEN** early word cards prioritize recognizable cognates (such as кофе, такси, метро, радио) alongside high-frequency native words

### Requirement: Multi-facet FSRS cards beyond transliteration
Word items SHALL track separate FSRS recall facets: `form` (transliteration + audio while acquiring), `dictation` (audio + optional meaning), `meaningToWrite` (meaning only, transliteration hidden), and `reading` (target script → recall sound/meaning). Word recalls SHALL softly credit their component letters.

#### Scenario: Acquired word progresses past transliteration
- **WHEN** a learner reviews an acquired Russian word such as мама
- **THEN** the card hides `"mama"` and prompts from meaning `"mother"` (or audio dictation) so the learner recalls the Russian word from memory

### Requirement: Mastery-gated organic card enrichment
Practice cards SHALL stay minimal on first encounter (`new`/`learning`: glyph + sound + gloss only) and SHALL expand organically by mastery: `acquired` words reveal **IPA phonetic transcription**; `mastered` items reveal concise **etymology/word origin** and **morphology**; `fluent` items reveal **contextual usage examples** and **idioms**.

#### Scenario: First encounter stays uncluttered
- **WHEN** a learner sees Arabic ب or a new word for the first time
- **THEN** the card omits etymology, idioms, and cross-script notes

#### Scenario: Mastered word surfaces IPA and etymology
- **WHEN** a learner reviews a mastered word card
- **THEN** the card shows its IPA transcription and a concise margin note with its word origin or root

### Requirement: Polyglot cross-script echoes
`domains.json` and packs SHALL carry `cognateGroup` links across language families (Semitic `ar`/`he`, Sino-Xenic `zh`/`ja`/`ko`, Indo-European `en`/`fr`/`es`/`ru`/`hi`, and global *Wanderwörter* like tea/coffee/sugar). On acquired/mastered cards, a margin echo SHALL ground the word against cognates ONLY in languages the learner already knows or has encountered in Escriba.

#### Scenario: Arabic and Hebrew learner sees Semitic root echo
- **WHEN** a learner studying both Arabic and Hebrew has seen Hebrew בית and writes Arabic بيت
- **THEN** the margin shows a concise echo linking `بيت ↔ בית (house)`

#### Scenario: Inactive scripts are never shown
- **WHEN** a learner studies only Cyrillic and Latin
- **THEN** Polyglot Echoes on Russian words show only Latin/English/French/Spanish links and omit unstudied scripts

### Requirement: Confusable-contrast drills, joining bridges, and micro-phrase tiers
Once both members of a `confusables` or `falseFriendOf` pair are acquired, `SessionPlanner` SHALL schedule brief interleaved contrast cards. Content SHALL also populate `ContentTier.formsInContext` (Arabic joining pairs, Devanagari consonant+mātrā, Hangul CV/CVC) and Tiers 6–7 (`phrases`, `sentences`) with 2–4 word survival phrases and everyday idioms.

#### Scenario: Confusable contrast triggers after both letters are acquired
- **WHEN** a learner has acquired both Katakana シ and ツ
- **THEN** the planner schedules interleaved contrast recalls pairing シ and ツ until distinguished cleanly

#### Scenario: Phrase tier unlocks survival micro-phrases
- **WHEN** a learner unlocks the `phrases` tier in a script
- **THEN** Practice schedules 2–4 word contextual micro-phrases written across a ruled line with audio and meaning

### Requirement: Morphological word-builder mini-lines
Once a learner acquires words sharing a productive root or grammatical pattern, Practice SHALL offer 3-word morphological mini-lines written across a single ruled line (such as Arabic trilateral root families, Russian singular/plural shifts, Japanese particle frames, or Korean polite stem shifts) so one written pattern unlocks a family of related forms.

#### Scenario: Arabic trilateral root mini-line
- **WHEN** a learner has acquired Arabic letters for كتب and unlocks morphological mini-lines
- **THEN** Practice presents a ruled line stepping through related forms such as كتب → كتاب → مكتب with concise glosses and audio

### Requirement: Notebook cloze sentences, illustrated scenes, and margin-circle reading
At Tiers 6–8 (`phrases`, `sentences`, `shortParagraphs`), Practice SHALL support cloze fill-in-the-blank sentences (including curated illustrated scenes such as Tlatoani & Macron scenes with questions about the scene) scaling organically from one short blank to deeper sentences with longer words or multiple blanks at once. Circling an unfamiliar word on reading texts SHALL trigger TTS pronunciation and a handwritten margin gloss.

#### Scenario: Cloze sentence scales from one word to multiple blanks
- **WHEN** a learner advances in fluency from early phrases to deeper sentence cloze cards
- **THEN** cards progress from a single missing word (`"Я пью ____"`) to richer illustrated scene sentences requesting longer words or multiple missing words in sequence

#### Scenario: Circling an unfamiliar word in a reading sentence
- **WHEN** a learner circles an unfamiliar word in a Tier 7 text with their stylus
- **THEN** the app pronounces that word and reveals a compact margin gloss without leaving the page
