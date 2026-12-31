# Spec Delta: Scribbles

## ADDED Requirements

### Requirement: Scribbles in Korean
Scribbles SHALL exist in Korean, marked beta until a native reader has checked them, with one syllable block or one word missing. A word SHALL never be broken over two lines, and every syllable SHALL be in the bundled font.

#### Scenario: A learner of Korean
- **WHEN** a learner of Korean opens Scribbles
- **THEN** a Korean page is shown, and Settings says that a native reader has not checked it

#### Scenario: A missing syllable
- **WHEN** a syllable is missing in the middle of a word
- **THEN** the box is one square cell in its place, and the parts of the word stay on its line

### Requirement: A language is data
Adding a language to Scribbles SHALL need its sentences and words, one row in the build's list and one in the app's list of faces, and no change to a template or to the composer.

#### Scenario: Every template in every language
- **WHEN** a sentence of any language with scribbles is laid out on a page
- **THEN** any template that suits its kind can carry it
