# Progress shared between devices

## Why

The owner, 2027-01-01: "use the apple ios libraries to store shared progress accross devices, since our progress is just forward we'll just merge forward progress to reconciliate differencies, so multiple signed in devices should share progress."

This replaces "No syncing of local progress" in `plan/notebook-round-two.md`, for Apple devices. Nothing is built before 1.3.0 is on the owner's iPad.

## What changes

- On an iPad or iPhone signed in to iCloud, Escriba keeps the learner's progress in their own private iCloud database. There is no account with us, no sign-in button, and nothing we can read.
- Practising on one device moves the others along, also after days without a network.
- The merge is plain Dart, without iCloud in it, so that the web and Android can use it later.
- "Erase everything" also erases the shared copy, and an older device cannot bring it back.

Not everything moves only forward. An item falls back after failed recalls, and its next review moves both ways, so "keep the higher one" would undo real changes. Answers, practice days and best scores only grow, and are united. See `design.md`, D1 and D2.

## Not in this change

- Handwriting. Strokes and the learner's own letter shapes never leave the device.
- The website. It could join through CloudKit JS, where the learner signs in with Apple (`plan/apple-sign-in.md`).
- Android. Apple has no CloudKit library for it.

## What it needs

- The paid Apple Developer Program: **the blocker today**; this Mac has only a free Personal Team.
- The iCloud capability and a container, for example `iCloud.escriba.tlatoani.net`. Our notes say that a container can never be renamed or deleted, so the owner confirms the name first.
- iOS 17 for Apple's sync engine. Escriba supports iOS 15: older devices keep working, without sharing.
- A change to the store answers and the privacy policy, which plan for an app without network use.

## Questions for the owner

1. Will you take the paid membership now? TestFlight needs it too.
2. First TestFlight build without sharing, then add it? Recommended: yes.
3. Is `iCloud.escriba.tlatoani.net` right as the permanent name?
4. Should sharing be on from the start, with a switch in Settings? Recommended: yes.
5. Should the chosen languages and alphabets be shared too? Recommended: yes. Pen, hand side and text size stay on each device.
6. Should "erase everything" erase on all devices? Recommended: yes, and the button says so.
