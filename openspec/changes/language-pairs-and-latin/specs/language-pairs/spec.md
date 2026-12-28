# Spec Delta: Language pairs

## Purpose

Lets a learner say which languages they understand and which they are learning to write, in one table, and makes every explanation come from a language they understand.

## ADDED Requirements

### Requirement: Languages, tracks and writing systems
The catalog SHALL describe each selectable language by a language tag, its own name, its names in the other languages, its track and its writing system. Each language SHALL have exactly one track. The eight existing tracks SHALL keep their ids (`jpan`, `arab`, `hans`, `hant`, `cyrl`, `hebr`, `deva`, `hang`). English, French and Spanish SHALL each have a track (`latn-en`, `latn-fr`, `latn-es`) over the Latin pack.

#### Scenario: Japanese is one language
- **WHEN** the catalog loads
- **THEN** Japanese is one language whose track `jpan` holds hiragana, katakana and kanji in that order

#### Scenario: Chinese has two rows
- **WHEN** the catalog loads
- **THEN** `zh-Hans` has the track `hans` and `zh-Hant` has the track `hant`, and a character shared by both is one item

#### Scenario: A track id resolves
- **WHEN** code looks up `latn-fr` or `arab` as a track
- **THEN** it gets the track, its language, its packs and its writing system

### Requirement: Language table
The Languages page SHALL show one table with three columns: "I understand" (a tick), the language, and "I'm learning" (a tick). It SHALL have one row per language, in a fixed order. Each row SHALL show the language's own name and its name in the first understood language.

#### Scenario: Eleven rows
- **WHEN** the learner opens the Languages page
- **THEN** there are eleven rows, each with two ticks, and Español sits between English and Français in every session

#### Scenario: Name in an understood language
- **WHEN** the first understood language is Japanese
- **THEN** the Arabic row shows العربية and アラビア語

### Requirement: Any pair, same to same included
The learner SHALL be able to tick "I understand" and "I'm learning" in any combination, both on one row included. At least one language SHALL stay ticked under "I understand". Unticking "I'm learning" SHALL pause the track and keep its progress.

#### Scenario: Japanese speaker learns English
- **WHEN** the learner ticks "I understand" on 日本語 only and "I'm learning" on English only
- **THEN** Practice gives English writing exercises explained in Japanese

#### Scenario: English to English
- **WHEN** the learner ticks both columns on the English row
- **THEN** both ticks stay, and Practice gives English writing exercises

#### Scenario: Last understood language
- **WHEN** only one language is ticked under "I understand" and the learner unticks it
- **THEN** the tick stays

#### Scenario: Pause keeps progress
- **WHEN** the learner unticks "I'm learning" on Hebrew and ticks it again later
- **THEN** Hebrew continues where it stopped

### Requirement: Nothing to learn
When no language is ticked under "I'm learning", Practice SHALL say so and offer the way to the language table. It SHALL NOT show an empty or broken card.

#### Scenario: All unticked
- **WHEN** the learner unticks every "I'm learning" box and opens Practice
- **THEN** the page says no language is chosen and links to Languages

### Requirement: Stored profiles keep working
A profile stored by any earlier version SHALL load with the same understood languages and the same tracks being learned. No item state, attempt, proficiency record or preference SHALL be rekeyed, moved or dropped. Ticking a language in the table SHALL only add or remove language tags and track ids in the profile's existing lists.

#### Scenario: Upgrade
- **WHEN** a learner with progress in Arabic and Russian opens this version
- **THEN** العربية and Русский are ticked under "I'm learning", English, Français and Español are ticked under "I understand" as they were, and every mastery state and due date is unchanged

#### Scenario: Latin starts clean
- **WHEN** a learner who calibrated with Latin letters in an earlier version ticks "I'm learning" on English
- **THEN** no Latin letter counts as learned before placement

#### Scenario: Unknown ids are ignored
- **WHEN** a profile lists a track id or language tag the catalog does not have
- **THEN** the app starts, ignores that id for planning and display, and keeps it in storage

### Requirement: Explanations in an understood language
Every meaning, name, sound hint, example gloss and page text SHALL be shown in the first understood language that has it. For a topic word, the word's spelling in an understood language SHALL serve as its meaning. If no understood language has a text the learner needs to go on, it SHALL be shown in English with a visible language mark. Optional texts (etymology, morphology, notes, idioms) with no version in an understood language SHALL be left out.

#### Scenario: Meaning from a spelling
- **WHEN** the only understood language is Japanese and the card is the Arabic word أم
- **THEN** the meaning shown is お母さん

#### Scenario: Marked fallback
- **WHEN** an instruction has no Japanese version and the only understood language is Japanese
- **THEN** it is shown in English with an `en` mark

#### Scenario: Optional text left out
- **WHEN** a word's etymology exists in English only and the learner understands only Korean
- **THEN** the card shows no etymology

#### Scenario: Sound hints only where written
- **WHEN** a letter's sound hint exists for en, fr and es and the learner understands only Russian
- **THEN** no sound hint is shown; the sound is given by audio and IPA

### Requirement: No Latin assumed
When no understood language is written in Latin letters, calibration SHALL use familiar glyphs of the first understood language's own script, the known-script slot SHALL NOT ask for a Latin transliteration, and a romanisation SHALL be shown only on a Latin track.

#### Scenario: Calibration in kana
- **WHEN** a learner who understands only Japanese calibrates
- **THEN** the six glyphs to write are Japanese, and the baseline is stored as today

#### Scenario: No romanisation
- **WHEN** a learner who understands only Arabic practises a Russian word
- **THEN** the card shows the meaning in Arabic and plays the sound, and shows no Latin transliteration

### Requirement: Coverage is visible
The content build SHALL report, per language, how many texts of each kind exist, are missing and are unreviewed. A language whose required texts are not all present SHALL carry a "partly translated" note on its row.

#### Scenario: Build report
- **WHEN** the content tool runs
- **THEN** it prints, for each of the eleven languages, counts of present, missing and unreviewed texts, and fails if a count drops below the committed figure

#### Scenario: Note on the row
- **WHEN** Hindi lacks some required texts
- **THEN** the हिन्दी row shows the note next to its "I understand" tick

### Requirement: Table layout on small and wide pages
The table SHALL fit its page without overflow from 360 px wide upward, in portrait and in landscape. Tick targets SHALL be at least 44 × 44 px. The name column SHALL be at least 120 px wide; a header that does not fit SHALL wrap rather than narrow it. When the rows do not fit the page height they SHALL scroll under a header row that stays visible. Names SHALL be centred in their column whatever their direction.

#### Scenario: 360 px portrait
- **WHEN** the page is 360 × 640
- **THEN** all three columns are visible, nothing overflows, and all eleven rows can be reached

#### Scenario: Phone landscape
- **WHEN** the page is 640 × 360
- **THEN** the table is on the left page, the header stays visible while rows scroll, and interests are on the right page

#### Scenario: Right-to-left name
- **WHEN** the row is עברית
- **THEN** its name is centred and its two ticks are in the same columns as every other row
