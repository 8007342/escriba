# Browser check: 2026-11-29, headless Chromium (software rendering), 1280×720 dpr 1

Build: `integration` @ 542968b, `flutter build web --release`, served by the local wrangler preview; `?e2e=1`, driven with `tool/e2e/strokes.js`.

| Step | Result |
|---|---|
| Boot | `catalog loaded scripts=8`, `repository opened idb` |
| Calibration (6 letters) | stored; slow renderer (~11 s/letter), so the clamp applied: `lpm=10.0 unusual raw=6.0` |
| Cards, fresh adult, 7 targets | rotated arab → hans (basic stroke 横) → cyrl → jpan (hiragana), then the ladder demo → trace; no exceptions |
| Synthetic wrong shapes | graded `legible=false` (expected) |
| Correct alif (one vertical stroke) | graded `legible=true`; red-pen ✓, pace note, one circled hint |

Not covered yet (task 10.3 stays open): phone portrait run, a card from every one of the 7 scripts in one session (hant, hebr and deva arrive in the second session by design), and real pen hardware (`docs/devices.md`).
Small UI issue seen: on 1280×720 the feedback line is clipped under the thumbs doodles ("nice and qu…"). Fixed since (task 11.1): the verdict line has the full width and shrinks to fit.
Performance note: software rendering costs ~0.3 s per frame, so each pen sample is slow here; idle pages render no frames.
