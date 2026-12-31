# Tasks

Starts after wave 0 of `nf-practice-page`.

## 1. Chinese order

- [ ] 1.1 `hans.json`, `hant.json`: the order of design D2 and eight teaching groups
- [ ] 1.2 `_easiestFirst`: window 2 and no stroke evidence for square-cell scripts
- [ ] 1.3 `test/learning/chinese_order_test.dart`

## 2. Intake

- [ ] 2.1 `PacingConfig` numbers of D3 for adults; children unchanged
- [ ] 2.2 `met`: frees a place; the cap of 12
- [ ] 2.3 Stroke order "not judged" in `stepMastery`; wrong order costs no rung
- [ ] 2.4 Rebuild the simulator with Simplified Chinese in `test/learning/sim/`; the three bars of D3. If a bar fails, tune `metAfterCards` and `wordShareMeeting` first and record the numbers in design.md
- [ ] 2.5 `test/learning/intake_test.dart`

## 3. Known, untidy

- [ ] 3.1 **Gate.** Run `knownUntidy` over the wrong-letter tests of every script (and the UJI letters once `nf-latin-letters` has them). Per script: under 1% of wrong letters called untidy and none for a listed look-alike pair, else leave the script out of `untidyScripts`. Record the measured rate per script in design.md. If no script passes, ship without the rule and leave tasks 3.2 and 3.3 undone
- [ ] 3.2 `untidy.dart`, the branch in `record()`, the amber verdict in `toneFeedback`
- [ ] 3.3 Tests (design D13 item 4)

## 4. Helped answers and heat

- [ ] 4.1 The four rows of D5 in the planner
- [ ] 4.2 `heat.dart`; auto-advance factor; closing card; `wantsMore`; "nice and quick" needs match 0.85; `PracticeViewModel.fire`
- [ ] 4.3 Tests (items 5 and 6)

## 5. Either hand

- [ ] 5.1 `hand_path.dart`: no opening rule, no share, no word rule; the better hand for gates; `handOpensAfter`, `handShareAfter`, `handGap` removed
- [ ] 5.2 `record()`: the hand written gets the credit; `answeredInOtherHand` and the other-hand feedback removed
- [ ] 5.3 `hand.<script>` and the model that follows after two answers; the tag from card one
- [ ] 5.4 `tool/fonts/playwrite.lua`; three fonts with their OFL files; `latn` second hand
- [ ] 5.5 `test/app/either_hand_test.dart`; the tests of `writing-hands` that assert the removed rules are rewritten
