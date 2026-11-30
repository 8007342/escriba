# Spec Delta

## Purpose

Lets learners aim for beautiful handwriting. It offers several exemplar calligraphy styles per script and lets the learner choose, through thumbs-up feedback, which appearance they want their own writing to grow toward.

## ADDED Requirements

### Requirement: Styles per script
Each script SHALL offer at least one exemplar style, and the system SHALL support several. Each style SHALL declare its ink model and its proportions. Planned styles include:
- Arabic: naskh, with ruqʿa later;
- Chinese: kaishu, regular script;
- Russian: print, then school cursive;
- Hebrew: block, then cursive;
- Japanese: textbook kana;
- Devanagari: a standard book hand;
- Korean: a handwriting-style print (Gowun Dodum).

#### Scenario: Style metadata
- **WHEN** a style is loaded
- **THEN** its name, script, ink model, proportions and source font licence are available

### Requirement: Style thumbs-up
When a glyph or word is shown, the learner SHALL be able to see it in the alternative styles of its script and give each a thumbs-up or thumbs-down. The most-liked style SHALL become the default model hand for that script.

#### Scenario: Choosing a model hand
- **WHEN** the learner gives a thumbs-up to the ruqʿa rendering of a word, twice more than naskh
- **THEN** later Arabic models are shown in ruqʿa

### Requirement: Calligraphy is optional
Calligraphy quality feedback (the "notes on my calligraphy" setting: style notes on shape, size and slant) SHALL be optional and separate from correctness. It SHALL be on by default, for new profiles and for existing profiles that never changed it. Turning it off SHALL NOT affect mastery decisions, which depend on legibility, stroke order and speed only.

#### Scenario: Calligraphy notes by default
- **WHEN** a learner who never changed the setting writes a legible but slanted letter
- **THEN** the feedback includes the style note "keep it upright"

#### Scenario: Calligraphy off
- **WHEN** the learner disables calligraphy feedback
- **THEN** attempts show correctness feedback only, and mastery progress is unchanged
