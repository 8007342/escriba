# Spec Delta: Progress shared between devices

## ADDED Requirements

### Requirement: The newest state of an item wins, whole
When two devices hold different states of an item, the merge SHALL keep the whole state with the higher stamp and SHALL NOT combine fields of both, except the best beauty, of which it keeps the larger. The result SHALL NOT depend on the order in which devices meet.

#### Scenario: A letter fell back
- **WHEN** a letter was mastered on the iPad, the iPhone has received that state, and the letter is then failed there and falls back a step
- **THEN** after sharing it is at the lower step on both

#### Scenario: A month without a network
- **WHEN** a device returns after a month with an older state of an item that was practised elsewhere since it last shared
- **THEN** the newer state stays

#### Scenario: Progress from before the stamps
- **WHEN** a device with old, little practice gets the update last
- **THEN** its states do not replace more recently practised ones from another device

#### Scenario: Any order
- **WHEN** three devices with different states share in any order, and more than once
- **THEN** all three end with the same states

### Requirement: Practice days are united
The practice days SHALL be those of all devices.

#### Scenario: Different days
- **WHEN** the learner practises on Monday on the iPad and on Tuesday on the iPhone
- **THEN** after sharing both show two practice days

### Requirement: An open round goes on from what arrives
When a state arrives during a practice round, the next answer to that item SHALL build on it and SHALL NOT bring back the state the round began with.

#### Scenario: Practised on the iPhone while the iPad is open
- **WHEN** a letter of the open round on the iPad was practised on the iPhone and has arrived
- **THEN** the next answer on the iPad counts on top of that practice

### Requirement: Handwriting stays on the device
Strokes, ink samples and the learner's own letter shapes SHALL NOT be sent.

#### Scenario: What is sent
- **WHEN** a state or a level is shared
- **THEN** only the fields named for sharing are in it, and it holds no points, strokes or pictures

### Requirement: Erasing wins
After "erase everything", progress from before it SHALL NOT come back from any device.

#### Scenario: An old device returns
- **WHEN** progress is erased on the iPad and an iPhone that was off at the time shares again
- **THEN** the erased progress is gone on both

#### Scenario: Erased with sharing off
- **WHEN** the learner switched sharing off on the iPad and erases everything there
- **THEN** the iPhone keeps its progress, and the iPad gets it if sharing is switched on again

### Requirement: The app never waits for sharing
Practice SHALL work the same without a network, without an iCloud account and on systems without support, and no page SHALL wait for iCloud.

#### Scenario: Not signed in
- **WHEN** the device has no iCloud account
- **THEN** progress is kept on the device as before, without a message

### Requirement: Two accounts are not mixed
When the iCloud account of the device changes, progress of the former account SHALL NOT be sent to the new one without the learner's consent.

#### Scenario: Another person signs in
- **WHEN** another account is signed in on the iPad
- **THEN** nothing is sent until the learner chooses
