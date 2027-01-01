# Design

Read at `cfb93b0`. "Checked" means read in the code or in Apple's documentation; nothing here has run.

## What is stored now (checked)

- **Items**: one JSON document per letter or word: its step, FSRS cards, the last 20 answers, best beauty.
- **Attempts**: one per answer, with the strokes. The number is counted per device, so two devices use the same numbers. Nothing trims them.
- **Prefs**: practice days, proficiency per script, style votes, how the learner writes, their own letter shapes (marked "never uploaded").

## D1. An item's state is one unit; the newest change wins

States are never mixed field by field: a step from one device with a review date from another describes nobody.

Each state gets a stamp from a hybrid logical clock: the device's time, but never lower than any stamp the device has made or seen, a counter for equal times, and the device's id to break ties. So all devices choose alike, a stamp never runs backwards, and a device whose clock is slow still beats the state it had already seen. A clock far ahead would win for as long as it is ahead: a stamp more than a day in the future is not taken over into a device's own clock.

States from before the stamps get the time of their own last answer (or the last review of their card; without either, the oldest stamp there is), not the time of the update. So a device that was only updated last does not win over one that was practised more recently.

The stamp changes with every change of a state, not only with an answer: "I know this" and placement change it too. Saving the same state again is no change. The stamp is stored inside the record of its state, under `~at`, in one write: a crash cannot leave a new state with an old stamp, and the database keeps its format. The stamp of the languages lies in the profile's settings in the same way.

Cost: if the same item is practised on two devices before they meet, one of the two states is dropped. Its answers stay in the history (D2), but do not count toward the step or the review date.

Exception: `bestBeauty` is the larger of both.

**Not chosen: computing the state again from all answers.** It would lose nothing, but does not give the same result today:
- FSRS spreads its dates at random (`enableFuzzing`), so two devices would disagree.
- `rungSkip`, `quick`, `cruising`, `adult`, `schedule`, "I know this" and placement change a state and are not all stored with the answer.
- Every later change of the learning rules would move old progress.

It becomes possible if those inputs are stored and the spread gets a fixed seed. Nothing here prevents it.

## D2. What only grows is united

- **Practice days**: all of them, in one record.
- **Answers: not in the first version.** Nothing in the app reads the answers of another device, and no progress depends on them. They are never trimmed on the device, so they can be added later, without strokes, in one record per device and day.

## D3. Proficiency, languages, settings

- Proficiency per script: one unit per script, as D1.
- Languages and alphabets: one unit, as D1. Only a choice by the learner gets a stamp. A profile that is merely stored gets none, so a fresh install never wins; languages chosen before the stamps get the oldest stamp there is.
- Pen, hand side, text size, practice mode, how the learner writes: stay on the device.
- Style votes: later.

## D4. Erasing

Progress has a generation. "Erase everything" starts a new one, and everything of an older generation is dropped wherever it turns up. Practice on a device that did not yet know of the erasure is dropped too: erasing must win. The device's name and the new generation are written in the same step that erases the rest.

## D5. iCloud

- CloudKit, private database, one zone, through `CKSyncEngine` (iOS 17). Our own method channel in Swift, as for speech.
- One record per item, one per script, one for the languages, one for the practice days, one for the generation. Each says its format and its generation, for records arrive alone and in any order; the record's name is a hash, as CloudKit could read it. A record may hold 1 MB (checked); an item is a few kB (estimate).
- Two devices saving the same record: Apple reports `serverRecordChanged` and leaves the merge to us (checked). Merge by D1 into the server's record and save again.
- Fields go into `encryptedValues`. If the learner resets their iCloud Keychain, the zone is gone: upload again from the device.
- The device's own database stays the truth for the app. No page ever waits for iCloud.
- Apple chooses when it syncs; also ask at start and when the app goes to the background.
- No iCloud account: nothing happens and nothing is said. Another account: stop, and do not mix two people's progress.
- **Not chosen: iCloud key-value storage.** It holds 1 MB and 1024 keys in all, and keeps one side of a conflict without asking us.

## D6. Things to know

- Only named fields of a state are sent (`sharedStateFields`). A test fails when a state gets a new field, until someone has looked at it.
- The place up to which iCloud was read may be stored only after `adopt` is done; otherwise a crash between the two would lose changes.
- A document that arrived is sent back only if its stamp (or best beauty, or days) differs from ours, not if only its text does: two versions of the app could otherwise send one state to and fro without end.
- Without the iCloud entitlement `CKContainer` ends the app at once (seen in the simulator), and that cannot be caught. `tool/ios/build.sh export` refuses such an app.
- `sharingReady` in `bootstrap.dart` keeps all of it off until two devices have shared through the real iCloud.
- With sharing off, erasing starts no new generation. It would erase the other devices on the day sharing is switched on.
- Data deleted in the iCloud settings switches sharing off on that device; it is not put back by itself.

- Fields in the production database can never be removed. Keep each document in one versioned field.
- A newer app may write what an older one cannot read: the older one leaves such a record alone.
- `escriba.tlatoani.net.dev` (on the iPad now) and `escriba.tlatoani.net` (TestFlight) are separate apps with separate data. Sharing does not by itself carry today's progress over.

## Open

- How large are real items? Measure before the record types go into the production database.
