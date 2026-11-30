# Spec Delta

## Purpose

Describes every writing system Escriba teaches, and every language it uses as a reference, as data: scripts, glyphs and their forms, names, sounds, example words and translations, packaged as versioned content packs.

## ADDED Requirements

### Requirement: Script-agnostic glyph model
Each teachable item SHALL be a glyph in one script, with a stable id. It SHALL carry its visible form(s), its name, its sound or reading, a transliteration, and at least one example word with meanings in each reference language.

#### Scenario: Arabic letter with positional forms
- **WHEN** the catalog loads the Arabic letter beh
- **THEN** it exposes isolated, initial, medial and final forms, its name, its transliteration "b", and an example word with English, French and Spanish meanings

#### Scenario: Chinese character in two sets
- **WHEN** the catalog loads the character 学
- **THEN** it exposes simplified 学, traditional 學, pinyin xué, the stroke count of each form, and meanings in en/fr/es

### Requirement: Supported scripts
The catalog SHALL support at least: Latin (en, fr, es, including accented letters), Arabic, Cyrillic (Russian), Han Simplified, Han Traditional, Japanese hiragana, katakana and kanji, Hebrew, Devanagari (Hindi), and Korean Hangul (jamo and syllable blocks).

#### Scenario: Script list
- **WHEN** the learner opens the Alphabets page
- **THEN** every script above is listed, with its native name and direction (LTR or RTL)

#### Scenario: Hangul jamo and blocks
- **WHEN** the catalog loads the Korean consonant ㄱ and the syllable block 가
- **THEN** ㄱ exposes its name 기역 (giyeok), its Revised Romanization "g / k", its stroke count 1 and an example word with English, French and Spanish meanings, and 가 exposes its jamo ㄱ + ㅏ, its romanization "ga" and its stroke count 3

### Requirement: Default selection
On first run the known (reference) languages SHALL default to English, French and Spanish. The target scripts SHALL default to Arabic, Simplified Chinese, Traditional Chinese, Russian, Japanese, Hebrew, Hindi and Korean (Hangul). The learner SHALL be able to change both.

#### Scenario: Fresh install
- **WHEN** the app starts with no stored profile
- **THEN** the known languages are en, fr and es, and the eight target scripts above are selected

#### Scenario: Deselecting a target
- **WHEN** the learner deselects Hebrew on the Languages page
- **THEN** no further Hebrew prompts are scheduled, and existing Hebrew progress is kept

### Requirement: Cross-script anchors
A glyph SHALL be able to declare an anchor glyph in a reference script (nearest sound or shape) and SHALL flag "false friends": glyphs that look like a reference glyph but sound different.

#### Scenario: Cyrillic false friend
- **WHEN** the prompt card shows Cyrillic Р
- **THEN** it is marked as a false friend of Latin P, and its reference anchor is Latin R

### Requirement: Versioned content packs
Content SHALL be loaded from bundled, versioned data packs that declare their sources and licences, so that content can be extended without changing code.

#### Scenario: Pack licence metadata
- **WHEN** a content pack is loaded
- **THEN** its version, sources and licence identifiers are available for display on an attributions page
