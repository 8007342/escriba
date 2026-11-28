# Device checklist: stylus input on real hardware

Automated tests cover the ink pipeline with synthetic pointer events
(`test/ink/`). This list is the manual check on real devices, which tests
cannot replace. Record the date, browser version and result for each item.

Status: **all items pending.** No hardware run has been done yet. A release web build (`flutter build web --release`) with the `web/index.html` workarounds succeeded on 2026-11-28.

## How to check

1. Open the deployed build (or `flutter run -d web-server` on the LAN) on the device.
2. Go to Practice and write in the writing area.
3. For pressure and capability items, export an attempt (or read
   `InkController.toAttempt(...).caps` in a debug build) and check
   `pressureVaries`, `sampleRateHz`, `hasTilt` and `hasHover`.

What each check means:

- **Pressure**: pressing harder widens the stroke; `pressureVaries` is true
  for pen strokes and false for finger strokes.
- **Palm rejection**: rest the palm on the screen before and during a pen
  stroke. No palm ink appears, the pen stroke is unbroken. After the first
  pen use, finger touches do not ink until touch writing is re-enabled.
- **Scribble**: (iPad only) fast short strokes and dots with Apple Pencil
  are all captured; no strokes go missing and no handwriting-to-text popup
  appears. Covered by the `touchmove` workaround in `web/index.html`
  (flutter/flutter#172865).
- **No page interference**: fast diagonal strokes across the area don't
  scroll, zoom or select the page; a long press opens no context menu.
- **Sample rate**: `sampleRateHz` is above the display rate (for example
  about 240 Hz on iPad with Safari 18.2+), so coalesced samples arrive.
- **Latency**: the ink follows the pen tip without visible lag. If in doubt,
  film the pen at 240 fps and count frames between tip and ink.
- **Eraser**: (pens with an eraser end) flipping the pen and touching undoes
  the last stroke.

## Devices

| Device | Browser | Pressure | Palm rejection | Scribble | No page interference | Sample rate | Latency | Eraser | Date / notes |
|---|---|---|---|---|---|---|---|---|---|
| iPad + Apple Pencil (iPadOS 18.2+) | Safari | pending | pending | pending | pending | pending | pending | n/a | |
| Windows 2-in-1 + pen (Surface / Windows Ink) | Edge or Chrome | pending | pending | n/a | pending | pending | pending | pending | |
| Android tablet + S Pen | Chrome | pending | pending | n/a | pending | pending | pending | n/a | |
| Linux laptop + pen (e.g. Lenovo Yoga, Fedora) | Chrome | pending | pending | n/a | pending | pending | pending | pending | Check the pressure range per device |
| Any device, finger only | default | n/a (speed width) | n/a | n/a | pending | pending | pending | n/a | Touch inks until a pen is seen |
| Desktop, mouse | Chrome / Firefox | n/a | n/a | n/a | pending | pending | pending | n/a | Only the primary button inks |

## Known platform limits (Flutter web)

- Tilt is approximated as `max(|tiltX|, |tiltY|)`; azimuth, twist and
  contact size are not passed to Flutter. A `dart:js_interop` side channel
  for them is a deferred follow-up.
- The eraser end arrives as a stylus with `buttons & 32`
  (flutter/flutter#187532); escriba maps it to undo.
- Predicted events (`getPredictedEvents`) are not exposed.
