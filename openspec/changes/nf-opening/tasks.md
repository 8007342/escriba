# Tasks

## 1. Art and layout

- [ ] 1.1 Copy the five files of design D8 into `assets/cover/` with a `NOTICE.txt`; list them in `pubspec.yaml`
- [ ] 1.2 `ClosedCoverLayout` and the table test (design D11 item 1)

## 2. The page

- [ ] 2.1 `#cover` in `web/index.html`: desk, placeholder, cover, press with its inlined stroke mask, coils; `coverRect(w, h)`; resize and rotation
- [ ] 2.2 The drawing and the glint as CSS animations; `window.__escribaCover` with `rect()`, `flutterUp()`, `finish()`; the three cases of D3
- [ ] 2.3 Preloads with `media`; the 8 s slip; the 20 s engine failure with tap to reload; reduced motion
- [ ] 2.4 `web/sw.js`: cache first for `assets/assets/cover/`; `test/offline_wiring_test.dart`

## 3. The app

- [ ] 3.1 `CoverOpening` draws the closed notebook and hands over from the page (D4)
- [ ] 3.2 The turn in landscape and portrait (D5), tabs sliding out, the shadow
- [ ] 3.3 `open.last`; landing on the stored mode or a scribble; speech and checking held until the turn ends
- [ ] 3.4 Failed data start with retry; `LoadingNotebook` removed

## 4. Proof

- [ ] 4.1 `test/app/opening_test.dart` items 2 to 8
- [ ] 4.2 End-to-end screenshots at three sizes; nothing but the desk changes at the hand-over
- [ ] 4.3 (owner) On the iPad, from the home screen: the cover reads on a dim screen, and nothing jumps when it opens
