# Tasks

Each group ships on its own and leaves the app working.

## 0. The path
- [x] 0.1 Research English cursive against Arabic (`cursive-bridge.md`)
- [x] 0.2 Letter order that opens joined words early
- [x] 0.3 Words with an unwritten joined form start at trace
- [x] 0.4 Movement hints on trace and copy cards; pieces of a word in two inks
- [ ] 0.5 "Same letter, new neighbours": words in a row that share a letter in different positions
- [ ] 0.6 Dots-only card: the bodies are drawn, the learner adds the dots
- [ ] 0.7 "Where does the pen lift?": tap the gaps of a word, never graded

## 1. Isolated letters
- [x] 1.1 Template format and builder (`tool/refs/arabic/`): paths walked along the Amiri centreline, a review sheet, a report of what does not fit
- [x] 1.2 25 of 32 isolated letters; ف ق ك ه ة ء لا wait for a second agreeing source
- [x] 1.3 Record two agreeing sources per form; forms without them get no demo
- [x] 1.4 `assets/refs/arab/`, demo-only `ScriptInfo` reference set, demo on letter cards; order kept out of legibility and mastery
- [ ] 1.4b Next-stroke hint at trace, without the grader's stroke matcher
- [x] 1.5 Tests: directions, one stroke per piece, dots last, nothing reaches the grader

## 2. Joined forms
- [ ] 2.1 Initial, medial and final templates (about 80), reviewed the same way
- [ ] 2.2 Show the four forms with their strokes on the Alphabets page

## 3. Words
- [x] 3.1 Rust builder with `rustybuzz`: shape each practice word, place templates, join the pieces, list what has no demo
- [ ] 3.2 Templates for the ligatures the word list uses
- [x] 3.3 Word demo on the practice page: 57 of 244 words; most others wait for ف ق م ة in joined form, or for أ

## 4. Order notes
- [ ] 4.1 Match strokes to pieces, allowing lifts and both dot conventions; notes for the three faults
- [ ] 4.2 Release gate: 100 correct and 100 faulty recordings from at least two writers; at most 5 wrong notes per 100 correct attempts
- [ ] 4.3 Let order count toward mastery only after 4.2
