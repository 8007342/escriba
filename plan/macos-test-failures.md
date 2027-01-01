# Tests that fail on macOS

Flutter 3.50.4 on macOS, at `381c404` and at `25974a2`. On Linux they pass. They draw, read or lay out letters. Why they differ has not been looked into.

- `test/app/practice_page_layout_test.dart`: the guide heights are current
- `test/app/word_strokes_test.dart`: hang: the strokes of a word lie on it, and leave none of it bare
- `test/grading/beta_words_test.dart`: cyrl-mk words: letters of uneven size and spacing pass
- `test/grading/beta_words_test.dart`: telu words: natural hands pass, a wrong letter fails
- `test/grading/demo_strokes_test.dart`: letters written as their stroke demo shows are accepted
- `test/grading/hand_words_test.dart`: cursive words cyrl-cursive words: natural hands pass, a wrong letter fails
- `test/grading/hand_words_test.dart`: cursive words latn-fr: joined words
- `test/grading/hebrew_leaning_test.dart`: leaning Hebrew letters are not taken for their look-alikes
- `test/grading/other_hand_test.dart`: latn-cursive: read as its own hand, never as a wrong letter
- `test/grading/quality_preference_test.dart`: half-height attempt: low proportion, suggests writing larger
- `test/grading/reading_test.dart`: arab: untidy words are read, unfinished and wrong ones are not
- `test/grading/reading_test.dart`: hebr: untidy words are read, unfinished and wrong ones are not
- `test/grading/word_apart_test.dart`: cyrl words: letters of uneven size and spacing pass
- `test/grading/word_line_test.dart`: hebr words: natural hands pass, a wrong letter fails
- `test/notebook/arabic_layout_test.dart`: no Arabic letter or word is cut by its box
- `test/scribbles/real_judge_test.dart`: arab: neat, ugly, unfinished, wrong
- `test/scribbles/real_judge_test.dart`: latn-en: neat, ugly, unfinished, wrong
