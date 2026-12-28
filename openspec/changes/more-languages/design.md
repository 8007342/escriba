# Design

**D1. A pack of its own, not more columns.** `latin.json` serves English, French and Spanish by listing in each letter who uses it. Eight more languages there would mean editing 47 letters eight times. A beta language is an ordinary pack whose items name the letter they equal (`stateId`), and progress is kept under that name.

**D2. Topic words are joined, not copied.** A word names its topic word (`food.water`), so meanings in every language the learner understands come for free. Words of the language's own carry their meanings.

**D3. The checker refuses, the app does not guess.** Unknown letters in a word, words of the wrong length, missing meanings, names or sources stop the build. A test asks that each letter and word is in the model font; another writes every letter with simulated hands and asks that the grader accepts it.

**D4. Beta is a fact, not a switch.** `"beta": false` in the file, after a native writer has read it, moves the language to the main table.

**D5. The second hand stays Russian.** Macedonian cursive has other shapes for г п т ѓ ќ; it gets print only.
