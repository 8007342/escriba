# Tasks

Starts after wave 0 of `nf-practice-page` (the stubs of these files exist).

## 1. Timing

- [x] 1.1 `HintTimingConfig`, `HintInputs`, `hintWaits`; `test/learning/hint_timing_test.dart` (design D13 item 1)
- [x] 1.2 `fullShown` in the item state: +1 at `full`, −1 on a miss, clamped 0 to 3, stored

## 2. Sequence

- [x] 2.1 `HintSequence`: timers, `model` and `sweep`, pen down, pen rest, tap, pause and resume with the card
- [x] 2.2 `reached`, with the race rule for `fadeIn`
- [x] 2.3 Wire it in the controller at the wave-0 lines; remove `hintAfter` and `markModelRevealed`

## 3. Layers

- [x] 3.1 `breath_layer.dart`: the grey model with the flash and the directional sweep, per script direction and for square cells
- [x] 3.2 Strokes as step 6, replay on the pencil
- [x] 3.3 `wipe_layer.dart`: the ellipse, the kept centres, the `dstOut` pass
- [x] 3.4 The 180 ms fade at the commit; `finish()` completes for `nf-ink-and-bling`

## 4. Credit and reading

- [x] 4.1 `creditFor` and its table; `help` in the attempt's meta; `strains`
- [x] 4.2 `readInk` and the faint drawing of unread strokes
- [x] 4.3 `HandReader` feed (D9)

## 5. Proof

- [x] 5.1 `test/app/hint_sequence_test.dart` (items 2 to 5, 9, 11)
- [x] 5.2 `test/app/ink_wipe_test.dart` (items 6 to 8)
- [x] 5.3 Idle frames (item 10)
- [ ] 5.4 (owner) On the iPad: are the waits right for a new letter and for a known word? Tune `HintTimingConfig`
