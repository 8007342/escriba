# Design: A draft button for Google Drive

## D1. Layout

One row in Settings, after the profile rows and before "What is beta", through the settings-rows seam of `nf-practice-page` D11 (`lib/notebook/pages/settings/drive_draft.dart`, `rows(context, vm)`).

- An empty rule first, so the row does not read as part of "Erase all my data".
- A hand-drawn box outline (`Hand`, pencil colour `7D838C`), one row high, as wide as its text plus 24 px: a small cloud drawn in pencil, then "Keep my progress in Google Drive" in Kalam at body size in pencil colour.
- After it, in Caveat pencil, turned −3°: "coming soon".
- Under it one small pencil line: "today everything stays on this device".

| Screen | Row height | Text size |
|---|---|---|
| iPad landscape | 36 (one rule), the note on the next rule | body 17 |
| iPad portrait | 57, note on the next | body 22 |
| phone | 35; the "coming soon" wraps under the box when it does not fit beside it | body 16, scaled down to fit the page |

Key `settings-drive-draft`. It is not a button for assistive technology: `Semantics(label: "Keep my progress in Google Drive, coming soon", enabled: false)`.

## D2. States

One state. A tap does nothing: no ripple, no dialog, no navigation. Not shown for child profiles.

## D3. Data

None. No setting is stored.

## D4. Files

**Owned:** `lib/notebook/pages/settings/drive_draft.dart`, `test/app/drive_draft_test.dart`. Nothing else is touched: not `web/index.html`, not `pubspec.yaml`.

## D5. Replaces

Nothing.

## D6. Reduced motion

Nothing moves.

## D7. Tests

1. The row is shown for an adult and not for a child profile, at three sizes, without overflow.
2. A tap changes nothing, and draws no more frames than a tap on bare paper (the page's scroll view answers any tap with one).
3. A search of `lib/`, `web/` and `pubspec.yaml` finds no `accounts.google.com`, `googleapis.com`, `gsi/client`, `google_sign_in` or `client_secret`.
