# Tasks

Each group ships on its own and leaves the app working.

## 1. Isolated letters
- [ ] 1.1 Template format and builder (`tool/refs/arabic/`): waypoints snapped to the Amiri centreline, a printable review sheet, a report of waypoints off the line and ink left uncovered
- [ ] 1.2 Templates for the 18 letter bodies, dots by family: 32 isolated letters
- [ ] 1.3 Review the sheet with a person who writes Arabic; record approval per form
- [ ] 1.4 `assets/refs/arab/`, `ScriptInfo` reference set, demo and next-stroke hint on letter cards; order kept out of legibility and mastery
- [ ] 1.5 Tests: every letter's strokes cover its model, start and end where the template says, and dots come last; the false-reject rate of `variant_harness` does not rise

## 2. Joined forms
- [ ] 2.1 Initial, medial and final templates (about 80), reviewed the same way
- [ ] 2.2 Show the four forms with their strokes on the Alphabets page

## 3. Words
- [ ] 3.1 Rust builder with `rustybuzz`: shape each practice word, place templates, join the pieces, list ligatures without a template
- [ ] 3.2 Templates for the ligatures the word list uses
- [ ] 3.3 Word demo on the practice page; words without a clean composition go without and are listed

## 4. Order notes
- [ ] 4.1 Match strokes to pieces, allowing lifts and both dot conventions; notes for the three faults
- [ ] 4.2 Release gate: 100 correct and 100 faulty recordings from at least two writers; at most 5 wrong notes per 100 correct attempts
- [ ] 4.3 Let order count toward mastery only after 4.2
