# Spec Delta

## Purpose

Grades handwritten attempts locally and offline, in stages. It decides whether an attempt is legible and correctly formed, scores how well it matches a chosen calligraphy style, and learns the learner's own taste from thumbs-up feedback.

## ADDED Requirements

### Requirement: Local, offline grading
All grading SHALL run on the device without network access, and attempts SHALL NOT leave the device in order to be graded.

#### Scenario: Grading in airplane mode
- **WHEN** an attempt is submitted with no network
- **THEN** it is graded and feedback appears

### Requirement: Legibility gate
Every attempt SHALL receive a pass or fail legibility verdict for its target glyph, based on shape similarity to the reference after normalisation. A scribble, a tap or a different glyph SHALL fail.

#### Scenario: Correct letter
- **WHEN** the learner writes a recognisable Cyrillic Ж for the target Ж
- **THEN** the verdict is legible

#### Scenario: Confusable glyph
- **WHEN** the target is Arabic ت and the learner writes ث (three dots)
- **THEN** the verdict is not legible and the feedback names the dots

### Requirement: Structured per-criterion scores
Grading SHALL return scores from 0 to 1 per criterion (shape, proportion, position against baseline and box, and stroke count, order and direction when they apply), plus feedback keys. It SHALL NOT return a single opaque number only.

#### Scenario: Feedback shown
- **WHEN** an attempt is graded
- **THEN** the learner sees which criteria were good and at most two things to improve

### Requirement: Stroke order and direction
For glyphs that have reference stroke data, grading SHALL check stroke count, stroke order and stroke direction, and SHALL accept alternative orders that the reference declares valid. For glyphs without reference strokes, order and direction SHALL NOT be graded.

#### Scenario: Reversed stroke in a Chinese character
- **WHEN** the learner writes 十 with the vertical stroke first
- **THEN** the attempt is marked legible with an order error on stroke 1

#### Scenario: Arabic delayed dots
- **WHEN** the learner writes the body of ب and adds the dot last
- **THEN** no order error is reported

### Requirement: Calligraphy quality score
A legible attempt SHALL receive a quality score against the active calligraphy style, from proportions, baseline adherence, slant, smoothness and stroke-width rhythm. An illegible attempt SHALL NOT receive a quality score.

#### Scenario: Neat but small
- **WHEN** a legible attempt is half the expected height
- **THEN** the proportion criterion is low and the feedback suggests writing larger

### Requirement: Personal preference learning
The learner SHALL be able to give a thumbs-up or thumbs-down to their own attempts and to style exemplars. The system SHALL adapt its quality scoring to these ratings locally. Preference SHALL NOT make an illegible attempt pass.

#### Scenario: Preference never overrides legibility
- **GIVEN** the learner has given thumbs-up to many quick, loose attempts
- **WHEN** a new attempt fails the legibility gate
- **THEN** it is still reported as not legible

### Requirement: Versioned grader
Each assessment SHALL record the grader version that produced it, so that stored attempts can be re-graded when graders improve.

#### Scenario: Re-grading
- **WHEN** a new grader version ships
- **THEN** stored attempts keep their original assessment and can be re-assessed with the new version

### Requirement: Completion estimate
After each pen-up the grader SHALL estimate, cheaply and without producing a verdict, whether the attempt is complete, as one of the classes complete, plausible, incomplete or overfull. An estimate SHALL never be a verdict: it only chooses how long the practice card waits before grading.

#### Scenario: Estimate is not a verdict
- **WHEN** an estimate says complete but the grader later finds the attempt illegible
- **THEN** the attempt is reported as not legible

### Requirement: Completion of glyphs with reference strokes
For Han, kana, kanji and Hangul glyphs with reference strokes, the estimate SHALL be complete when every reference stroke is assigned to a learner stroke that passes the stroke matcher (or is covered by a declared merge) and the stroke count reaches the expected count less the merges used; incomplete when fewer strokes than the expected count less the mergeable strokes are written; overfull when more strokes than expected are written; plausible otherwise.

#### Scenario: Three-stroke kanji
- **WHEN** the learner writes the three strokes of 川 and each matches its reference stroke
- **THEN** the estimate is incomplete after the first and second strokes and complete after the third

### Requirement: Missing parts of glyphs without reference strokes
For Arabic, Cyrillic, Hebrew, Devanagari and Latin glyphs the estimate SHALL be incomplete when fewer non-dot strokes are written than the reference has connected components, when the attempt has fewer dots than the reference, when coverage is below half the minimum, or, for Devanagari glyphs with a headline, when the top band of the box is covered below 0.6.

#### Scenario: ب without its dot
- **WHEN** the learner has written the body of ب and no dot
- **THEN** the estimate is incomplete, however well the body matches

#### Scenario: i before its dot
- **WHEN** the learner has written the stem of i and no dot
- **THEN** the estimate is incomplete

#### Scenario: Devanagari headline written last
- **WHEN** the learner has written the body of क without its headline
- **THEN** the estimate is incomplete

### Requirement: Matching shape of glyphs without reference strokes
For glyphs without reference strokes the estimate SHALL be overfull when the attempt has more dots than the reference or too much extra ink; complete when the shape passes the legibility thresholds with the same dot count and no confusable is a superset of the target (more dots or components); plausible when such a superset confusable exists or the match reaches 0.6 of the threshold; incomplete otherwise.

#### Scenario: Superset confusable
- **WHEN** the learner has written a matching ب with its dot and the confusable ت (ب with more dots) exists
- **THEN** the estimate is plausible, not complete

### Requirement: Completion of words
For a word card, whose target is a sequence of glyphs, the estimate SHALL be incomplete when the ink spans less than 0.55 of the reference word's extent along the writing direction or has fewer dots than the word is spelled with; complete when it spans at least 0.65, matches the word and has its dots; plausible otherwise. In square-cell scripts the estimate SHALL be complete when every character's is. Pen-ups between the letters of a word SHALL therefore not commit it.

#### Scenario: Half a word
- **WHEN** the learner has written the first two letters of a four-letter word and pauses
- **THEN** the estimate is incomplete

### Requirement: Words graded letter by letter
A word SHALL be legible when each of its letters is, whatever the learner's spacing. In square-cell scripts each character SHALL be graded as on its own card, with its stroke order noted but not required. In other scripts ink and model SHALL be compared at a scale that does not depend on the word's length. Arabic dots SHALL be counted from the word's spelling.

#### Scenario: 二十
- **WHEN** the learner writes 二 and 十 closer together or farther apart than the font does
- **THEN** the word is legible

#### Scenario: A letter too many
- **WHEN** the learner writes 三十 for 二十
- **THEN** the word is not legible

### Requirement: Shape compared relative to the letter
Stage 0 SHALL judge the shape of an attempt, not the hand's size, placement or slant. Shapes SHALL be compared relative to the letter's own size (tolerances are a share of the letter, not of the box). The attempt's width and height SHALL be fitted partly independently, and slants of about ±8.5° SHALL be tried, for the target and every confusable alike. Size, proportion and position SHALL still be scored as feedback.

#### Scenario: Variant harness
- **WHEN** the variant harness writes sampled letters of Latin, Cyrillic, Arabic, Hebrew, Devanagari, kana and Han in plausible correct variants (size, width, height, slant, rotation, offset, wobble, proportions, dots moved or written as dashes, a dot pair as one dash, and random mixes)
- **THEN** at most 2% of the correct variants are graded not legible overall, and at most 5% in any script

#### Scenario: A slanted hand
- **WHEN** the learner writes Hebrew ו slanted by about 10°
- **THEN** the verdict is legible

### Requirement: Reference strokes as a second model
For glyphs with reference strokes, the shape the reference strokes draw SHALL count as a second valid model besides the style font, and the attempt SHALL be graded against the one it fits best, since a learner who follows the stroke-order demo writes that shape.

#### Scenario: Following the stroke-order demo
- **WHEN** the learner writes 人 the way the reference strokes draw it, which differs from the kai brush font
- **THEN** the verdict is legible

### Requirement: Listed confusables by the better fit
A listed confusable SHALL make an attempt illegible only when it fits the attempt at least as well as the target. The fit SHALL also weigh where the ink sits in the box (its top and bottom against each reference's), so that letters which share a shape and differ in placement (ו and ן) are told apart, while a pair within a hand's natural variation (ר and ד) does not reject a correct letter.

#### Scenario: Near-identical pair
- **WHEN** the target is ר and the learner writes ר as shown, which ד matches almost as well
- **THEN** the verdict is legible

#### Scenario: Confusables on the variant harness
- **WHEN** the variant harness writes each sampled letter's listed confusables with a distinct shape instead of it
- **THEN** at most 10% of them are graded legible

### Requirement: The script's other letters as competitors
Grading SHALL also weigh the attempt against the script's other letters near the target in teaching order. One of them SHALL make the attempt illegible only when it fits clearly better than the target, by more than a lead margin, and the feedback SHALL name it.

#### Scenario: Another letter that is not a listed confusable
- **WHEN** the target is Latin c and the learner writes o
- **THEN** the verdict is not legible and the feedback names o

#### Scenario: Other letters on the variant harness
- **WHEN** the variant harness writes three other letters of the script instead of each sampled letter
- **THEN** at most 2% of them are graded legible

### Requirement: Dots carry the letter
For an Arabic or kana reference with dots (nuqta, dakuten) and no reference strokes, a legible attempt SHALL have the same number of dots, counted from the ink, from the learner's taps and short dashes (a dash two or three dots long is a pair or a triple), or as one learner mark per reference mark. A wrong number SHALL fail with "check the dots".

#### Scenario: An extra dot
- **WHEN** the target is ب and the learner writes the body with two dots below
- **THEN** the verdict is not legible and the feedback says to check the dots

#### Scenario: A dot pair as one dash
- **WHEN** the target is ت and the learner writes its two dots as one short dash
- **THEN** the dots count as two

### Requirement: Short strokes of letters without dots
In the completion estimate, a short learner stroke SHALL count as a dot only when the reference has dots, or when it is a tap. For a reference without dots, a short tick, crossbar or ear SHALL count as part of the body, so a finished letter is not estimated overfull and kept waiting.

#### Scenario: The ear of g
- **WHEN** the learner writes g with its short ear as a separate stroke
- **THEN** the estimate is complete, not overfull

### Requirement: Error regions
Every stage-0 assessment SHALL carry its error regions in the slot's coordinates, from the same comparison as the verdict: the runs of the learner's ink farther than the tolerance from the best fitting model, the parts of the model with no ink near them, and the learner strokes the stroke matcher rejected. Regions SHALL NOT be stored with the attempt.

#### Scenario: A missing leg
- **WHEN** the learner writes П without its right leg
- **THEN** a missing region lies to the right of the written ink

#### Scenario: An extra stroke
- **WHEN** the learner writes П with an extra diagonal inside it
- **THEN** the extra region lies on that diagonal

### Requirement: Model placement on the ink
Every stage-0 assessment SHALL carry the placement of the model on the learner's ink: the same centre, size, aspect and slant as the fit the grader used.

#### Scenario: Written small and off-centre
- **WHEN** the learner writes Ж small and off to the left of the box
- **THEN** the placement maps the reference onto the bounds of the learner's ink
