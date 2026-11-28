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
