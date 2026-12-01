# Spec Delta: Adaptive Mastery & Kinematic Velocity

## Purpose

Measures genuine handwriting automaticity (initiation latency, inter-stroke rhythm, and kinematic smoothness) and uses a continuous 85% Zone-of-Proximal-Development controller to organically accelerate scaffolding fade, pacing, and fluency drills.

## ADDED Requirements

### Requirement: Per-script expected pace calculation
Expected time calculation (`_expectedFor`) SHALL count mastered items strictly within the active card's script rather than globally across all scripts.

#### Scenario: Multi-script mastery does not skew expected pace
- **WHEN** a learner has mastered 30 Cyrillic letters and begins their first Arabic letter
- **THEN** Arabic's expected time uses Arabic's novelty factor (0 mastered) rather than Cyrillic's mastered count

### Requirement: Kinematic fluency telemetry and fluent promotion
Every committed attempt SHALL record initiation latency (card ready to first pen-down), inter-stroke rhythm variance, and kinematic smoothness (velocity-peak count / log-dimensionless jerk). Promotion to `MasteryState.fluent` SHALL require kinematic smoothness stability alongside median speed (`timeRatio <= 1.2`) and FSRS interval (`>= 21 days`).

#### Scenario: Slow choppy tracing does not earn fluent status
- **WHEN** a learner passes 3 recalls with jagged, multi-pause strokes
- **THEN** the item stays `mastered` until stroke smoothness stabilizes

### Requirement: Continuous 85% ZPD adaptive controller
`SessionPlanner` SHALL maintain a rolling 10-card recall accuracy and latency window targeting the ~85% optimal learning zone. Above 92% accuracy with low latency, it SHALL accelerate hint fading (`trace → ghost → start-dot → blank`) and word/phrase share; below 78%, it SHALL gently restore lightweight ghost cues and hold new introductions.

#### Scenario: High accuracy and low latency accelerate scaffolding fade
- **WHEN** a learner scores 95% over the last 10 recalls at under 1.0× expected time
- **THEN** new items skip redundant trace repetitions and transition faster into blank recall and words

### Requirement: Group test-out
If a learner passes 4 of 5 consecutive probe or recall cards in a teaching group at `>= 90%` shape quality and quick pace, the planner SHALL probe the remaining items of that group immediately instead of stepping through trace ladders.

#### Scenario: Proficient writer tests out of a teaching group
- **WHEN** a learner passes 4 of 5 cards in a Cyrillic group at high shape quality and quick pace
- **THEN** the remaining letters in that group are scheduled as quick probes to credit them directly

### Requirement: Burst speed drills and fluent batch summaries
Accurate-but-slow items (`legible` with median `timeRatio > 1.8`) SHALL receive lightweight 3-rep rhythmic burst strips (`"write 3× smoothly"`). On continuous fluent strips of 3–5 items, the UI SHALL show inline marks per glyph and a single compact summary at line end instead of halting after every character.

#### Scenario: Burst speed drill builds rhythm on a slow accurate letter
- **WHEN** a learner writes Cyrillic Ж accurately across reviews but averages 2.3× expected time
- **THEN** the planner schedules a 3-glyph ruled strip of Ж encouraging smooth continuous execution
