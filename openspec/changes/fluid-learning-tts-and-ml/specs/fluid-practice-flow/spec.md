# Spec Delta: Fluid Practice Flow

## Purpose

Makes writing practice effortless, continuous, and naturally accelerating: collapses redundant known-script scaffolding as fluency rises, scales transition speed to comfort, supports uninterrupted ruled-line strips, and removes artificial completion stalls.

## ADDED Requirements

### Requirement: Known-script slot auto-collapse and reference fading
After baseline calibration completes, Practice SHALL auto-collapse the ungraded known-script writing slot so the writing area is devoted to the target script. The prompt SHALL show a known-script reference while an item is new or learning, and SHALL fade and omit it on mastered and fluent items (keeping an on-demand hint).

#### Scenario: First card after calibration
- **WHEN** a learner finishes baseline calibration and enters target-script practice
- **THEN** only the target-script writing surface is shown
- **AND** the prompt still shows the known-script reference for new and learning items

#### Scenario: Fluent item prompts in target script only
- **WHEN** a learner receives a mastered or fluent item in a target script
- **THEN** the card prompts using only the target script, meaning, or audio without the known-script crutch unless hint is requested

### Requirement: Fluency-scaled auto-advance
With auto-advance enabled (default), a legible attempt SHALL advance automatically after an adaptive settle pause shrinking smoothly from about 700 ms (new or slow) to about 220 ms (fast fluent). Auto-advance SHALL wait until any active auto-spoken audio finishes plus about 180 ms, SHALL pause on pen hover or inspection, and SHALL never fire on illegible verdicts.

#### Scenario: Fast fluent recall advances automatically
- **WHEN** a fluent learner writes a legible, quick recall with audio muted and lifts the pen
- **THEN** the verdict displays cleanly and the card advances automatically after roughly 220 ms without tapping next

#### Scenario: Auto-advance waits for spoken sample word
- **WHEN** a learner completes a single-letter card legibly and a 1.1-second sample word plays automatically
- **THEN** the card waits for the sample word to finish before advancing
- **AND** writing early or tapping next cancels audio immediately and advances at once

#### Scenario: Illegible attempt never auto-advances
- **WHEN** an attempt is graded not legible
- **THEN** the card stays open with error highlights and model comparison until the learner retries or advances manually

### Requirement: True Cover-Write-Compare cycle
At `coverWriteCompare`, the card SHALL show the target model initially, SHALL hide the model on pen-down (or after a brief preview window), and SHALL reveal the model overlaid on the ink upon commit for comparison.

#### Scenario: Model hides on pen-down during Cover-Write-Compare
- **WHEN** a card at `coverWriteCompare` appears and the learner touches the pen to the writing box
- **THEN** the target model fades away while writing and reappears overlaid on the ink after check

### Requirement: Continuous ruled-line fluency strips with spatial commit
Once a script has at least four mastered items (or on multi-word phrases), Practice SHALL support continuous ruled-line strips showing a stable lookahead sequence along the reading axis (LTR or RTL) with zero layout jumps. Starting a stroke past the character-advance boundary SHALL commit the prior glyph immediately without waiting for dwell.

#### Scenario: Writing across a ruled strip without stopping
- **WHEN** a fluent learner writes three prompted letters in sequence across a ruled strip
- **THEN** starting the second letter commits the first immediately with inline confirmation and no manual next tap

### Requirement: Dynamic completion tier and velocity scaling
`CompletionDetector` SHALL apply the active card's tier (`glyph`, `word`, or `strip`) dynamically on every card. Wait estimation SHALL seed from baseline calibration and adapt using both inter-stroke gaps and rolling stroke velocity so single-stroke letters shorten their wait as the learner speeds up.

#### Scenario: Single-stroke letter speeds up with the learner
- **WHEN** a learner writes quick single-stroke letters (such as ا or о) faster than baseline
- **THEN** the automatic check wait shrinks smoothly rather than staying at the cold-start default

### Requirement: Fair word completion and bounded hover-hold
Word completion SHALL NOT stall for the 3–8 second incomplete timeout solely because handwritten word width is under 85% of font width. Hover-hold SHALL trigger only when the stylus hovers inside or immediately around the active writing box (`box.inflate(0.35 * unit)`).

#### Scenario: Narrow handwritten word commits promptly
- **WHEN** a learner writes a complete Russian word at 72% of the model font's width and lifts the pen
- **THEN** completion detection commits promptly without waiting for the incomplete timeout
