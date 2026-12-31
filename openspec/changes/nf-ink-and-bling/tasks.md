# Tasks

Starts after wave 0 of `nf-practice-page`.

## 1. Inks

- [x] 1.1 `InkColor`: the sixteen of design D1, old names kept
- [x] 1.2 `InkDrop` and the row at three sizes; `test/app/ink_drops_test.dart`

## 2. Backoff and levels

- [x] 2.1 `reward_backoff.dart` with the rule of D5; `test/learning/reward_backoff_test.dart` asserting 3 effects in 30 cards (3, 9, 21) and 5 in 120 (3, 9, 21, 45, 93)
- [x] 2.2 `rewards.dart`: levels of D2, effect choice, `shown` counters, stored state
- [x] 2.3 `toneFeedback`: the levels replace "excellent"; all features used even with calligraphy feedback off

## 3. Praise

- [x] 3.1 `praise.json` from the research table with the changes of D3 (Arabic whole note, Spanish, French)
- [x] 3.2 Choice of the note, running averages, `bestBeauty`, the gloss; `praise_note.dart` for good and woah
- [x] 3.3 Settings: the beta line for praise languages

## 4. Effects

- [x] 4.1 `bling_layer.dart`: one controller; effects 1 to 4
- [x] 4.2 Effects 5 to 9; the seal's mark from `engraving-body.svg`
- [x] 4.3 The wait (10); input ends an effect; auto-advance waits
- [x] 4.4 Still versions for reduced motion; the "shine" setting

## 5. Fire and thermometer

- [x] 5.1 `fire_layer.dart` reading `vm.fire`; the backoff; off for children
- [x] 5.2 `thermometer.dart` and its stored best-10 lists
- [x] 5.3 `test/app/rewards_test.dart` (design D13 items 3, 5 to 12)

## 6. Words (wave 2, after `nf-pace-and-hands` and `nf-latin-letters`)

- [ ] 6.1 `Assessment.letters` from `WordGrader`; word levels by D2; test item 4

## 7. Owner

- [ ] 7.1 (owner) On the iPad: does a woah look clearly different from a pass? Is the fire subtle enough? Check the English, Spanish and French notes
