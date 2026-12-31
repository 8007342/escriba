# Spec Delta: Paper rules

## Purpose

Lets the paper read as ruled paper without its rules arguing with the guidelines of the writing box.

## ADDED Requirements

### Requirement: Lighter rules
The paper's blue rules SHALL be lighter than before on every page and SHALL still be visible as ruling.

#### Scenario: Any page
- **WHEN** a page is shown
- **THEN** its rules are drawn in the lighter blue

### Requirement: Rules stop around a writing box
Inside every writing box, and within 10% of the box's height around it, no paper rule SHALL be drawn. A rule SHALL fade out over a short distance where it meets that area. This SHALL hold for single letters, words, two slots on one page, the calligraphy try-out box and a tilted box on a Scribbles page. The red margin line SHALL NOT be interrupted.

#### Scenario: A word box
- **WHEN** a word card is shown
- **THEN** no blue rule crosses the box or the band around it, and the rules on either side fade toward it

#### Scenario: The margin line
- **WHEN** the cleared band reaches over the red margin line
- **THEN** the red line is unbroken

### Requirement: The clearing follows the box
When a box is resized or moved the cleared area SHALL follow it in the same frame. Clearing SHALL schedule no frame on an idle page.

#### Scenario: Writing size changes
- **WHEN** the learner changes the writing size
- **THEN** the rules are cleared around the box's new rectangle and no frame is scheduled afterwards

### Requirement: Guidelines by script
Inside the box only the box's own guidelines SHALL show: a baseline with x-height, ascender and descender lines for Latin, Cyrillic and Greek; a baseline with height lines for Arabic and Hebrew; the headline for Devanagari; a square cell with a centre cross for Chinese, Japanese and Korean. Heights SHALL be measured from the model font of the hand asked.

#### Scenario: Devanagari
- **WHEN** a Devanagari letter is asked
- **THEN** the box shows its headline as the strongest line
