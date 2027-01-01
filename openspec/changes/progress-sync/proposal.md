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

- The paid Apple Developer Program: the owner joined on 2027-01-01.
- The iCloud capability and a container, `iCloud.escriba.tlatoani.net`. Our notes say that a container can never be renamed or deleted.
- iOS 17 for Apple's sync engine. Escriba supports iOS 15: older devices keep working, without sharing.
- A change to the store answers and the privacy policy, which plan for an app without network use.

## The owner's answers, 2027-01-01

- The container is `iCloud.escriba.tlatoani.net`.
- Sharing is on from the start, with a switch in Settings. Languages and alphabets are shared; pen, hand side and text size stay on each device.
- "Erase everything" erases on all devices.

Uploads to TestFlight for internal testing need no further question. The App Store does.
