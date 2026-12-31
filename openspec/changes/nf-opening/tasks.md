# Tasks

## 1. Art and layout

- [x] 1.1 Copy the files of design D8 into `assets/cover/` with a `NOTICE.txt`; list them in `pubspec.yaml`
- [x] 1.2 `ClosedCoverLayout` and the table test (design D11 item 1)

## 2. The page

- [x] 2.1 `#cover` in `web/index.html`: desk, placeholder, cover, press with its inlined stroke mask, coils; `coverRect(w, h)`; resize and rotation
- [x] 2.2 The drawing and the glint as CSS animations; `window.__escribaCover` with `rect()`, `up()`, `finish()`; the three cases of D3
- [x] 2.3 Early loading of the one pair; the 8 s slip; the engine failure with tap to reload; reduced motion
- [x] 2.4 `web/sw.js`: cache first for `assets/assets/cover/`; `test/offline_wiring_test.dart`

## 3. The app

- [x] 3.1 `CoverOpening` draws the closed notebook and hands over from the page (D4)
- [x] 3.2 The turn in landscape and portrait (D5), tabs sliding out, the shadow
- [x] 3.3 `open.last`; landing on the stored mode or a scribble; speech and checking held until the turn ends
- [x] 3.4 Failed data start with retry; `LoadingNotebook` removed

## 4. Proof

- [x] 4.1 `test/app/opening_test.dart` items 2 to 8
- [x] 4.2 End-to-end screenshots at three sizes; nothing but the desk changes at the hand-over
- [ ] 4.3 (owner) On the iPad, from the home screen: the cover reads on a dim screen, and nothing jumps when it opens
