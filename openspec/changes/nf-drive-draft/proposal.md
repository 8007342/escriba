# Proposal: A draft button for Google Drive

## Why

The owner wants learners to see that keeping progress in their own Google Drive is coming, before any sign-in exists (brief: `plan/notebook-flow.md`, "Sign-in"; research `docs/research/google-sign-in/README.md`, plan `plan/google-sign-in.md`).

## What changes

- One row on the Settings page: "Keep my progress in Google Drive", marked "coming soon", which does nothing.

## What this replaces in other changes

Nothing. `design-learning-runtime` learner-profile "No data leaves the device by default" stands untouched.

## Out of scope

Any sign-in, any Google script, any network request, any client id or secret. Those belong to `plan/google-sign-in.md`.

## Capabilities

### New capabilities
- `drive-draft`: the row.

## Impact

`lib/notebook/pages/settings/drive_draft.dart` and one test.
