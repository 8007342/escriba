# Spec Delta: Edge tags

## Purpose

Keeps the run's page notes out from under the palm.

## ADDED Requirements

### Requirement: Run tags on the tab edge
While Practice is open, the notes "start", "so far", "now" and "calligraphy" SHALL be tags on the lower third of the edge that carries the section tabs, below them, smaller than the section tabs. The bottom edge of the notebook SHALL carry no note. The tag of the open page SHALL stick out further.

#### Scenario: Practice is open
- **WHEN** the learner opens Practice on an iPad in landscape
- **THEN** four tags are on the lower right edge and the bottom edge is bare

### Requirement: Tag tap areas
Each tag SHALL have a tap area at least 44 px wide and 44 px tall that overlaps no other tap area.

#### Scenario: Phone
- **WHEN** Practice is open at 390 by 844
- **THEN** each of the four tags can be tapped in an area of at least 44 by 44 px

### Requirement: Tags mirror for a left hand
For a left hand in landscape the tags SHALL be on the lower left edge of the left page. In portrait, where the spiral is on the left edge, they SHALL stay on the right edge.

#### Scenario: Left hand, landscape
- **WHEN** the pen is set to the left hand on an iPad in landscape
- **THEN** the four tags are on the left edge and the section tabs stay on the right
