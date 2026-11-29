# Spec Delta

## Purpose

Captures handwriting from a stylus, a finger or a mouse with high fidelity. It renders the ink as natural variable-width strokes and records raw samples so that writing speed and fluency can be measured.

## ADDED Requirements

### Requirement: Multi-device input
The writing surface SHALL accept input from a stylus, from touch and from a mouse. It SHALL record the input kind for each stroke.

#### Scenario: Stylus stroke
- **WHEN** the learner draws with a pen on a tablet
- **THEN** a stroke is recorded with kind "pen"

### Requirement: Pressure and tilt
When the device reports varying pen pressure, the system SHALL record it per sample and use it for ink width. When the device does not, it SHALL record pressure as absent and derive a simulated width from pen speed. When the browser reports tilt, the system SHALL record it.

#### Scenario: Pressure-capable pen
- **WHEN** a pen with pressure support draws a stroke with increasing force
- **THEN** the recorded samples carry increasing pressure values and the rendered stroke widens

#### Scenario: Device without pressure
- **WHEN** a finger draws a stroke
- **THEN** the samples record pressure as absent and the stroke width still varies with speed

### Requirement: Palm rejection
Once a pen has been seen in the session, including hovering, touch input SHALL NOT create ink on the writing surface until the learner explicitly re-enables touch writing. A pen-down SHALL cancel any touch stroke in progress.

#### Scenario: Palm resting while writing
- **GIVEN** the learner has written with a pen
- **WHEN** the palm touches the screen during a pen stroke
- **THEN** no ink appears from the palm and the pen stroke continues

### Requirement: No page interference
Writing on the surface SHALL NOT scroll, zoom or select the page, and SHALL NOT open system context menus.

#### Scenario: Fast diagonal stroke
- **WHEN** the learner makes a fast stroke across the writing surface
- **THEN** the page does not scroll or zoom and the whole stroke is captured

### Requirement: High-rate sampling
The system SHALL capture every pointer sample that the platform delivers, including coalesced high-rate pen samples, in order.

#### Scenario: 240 Hz pen
- **WHEN** a pen reports samples faster than the display refresh rate
- **THEN** the recorded stroke contains the intermediate samples, not only one per frame

### Requirement: Raw sample logging
Each attempt SHALL record raw samples (position, timestamp in microseconds since the attempt started, pressure, tilt where available) per stroke. It SHALL also record pen-down and pen-up times, the time the prompt was shown, and a snapshot of device capabilities. Smoothing SHALL apply only to rendering.

#### Scenario: Measuring an attempt
- **WHEN** an attempt finishes
- **THEN** its duration, its time to first ink, its on-paper time and its in-air time can be computed from the stored data

### Requirement: Calligraphic ink rendering
Ink SHALL render as smooth variable-width strokes. Each script and style SHALL be able to choose its ink model, such as a monoline pen, a broad-edge nib or a pointed brush. Rendering SHALL keep up with input without visible lag on supported tablets.

#### Scenario: Broad-nib style
- **WHEN** the active style is an Arabic naskh exemplar with a broad-nib model
- **THEN** stroke width depends on the stroke direction relative to the nib angle

### Requirement: Undo and clear
The learner SHALL be able to undo the last stroke and clear the attempt before submitting it.

#### Scenario: Undo
- **WHEN** the learner taps Undo after three strokes
- **THEN** two strokes remain, and the undo is recorded in the attempt log

### Requirement: Writing activity events
The ink surface SHALL report each pen-down, pen-up, undo, clear and pen hover in its slot to the practice card as it happens, so that automatic checking can wait while the learner is still writing. While a pen hovers over the slot the pending check SHALL be held; when hover stops, the wait SHALL resume with the time it had left, and never less than the complete wait. Devices without hover SHALL rely on the timers alone.

#### Scenario: Hovering pen holds the check
- **WHEN** the learner lifts the pen after a stroke and keeps it hovering over the slot for three seconds while thinking
- **THEN** no check happens during the hover, and the check follows shortly after the hover stops

#### Scenario: Undo reported
- **WHEN** the learner undoes a stroke with the pen's eraser end
- **THEN** the practice card is told of the undo and the attempt log records it
