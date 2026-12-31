# Tasks

Starts after wave 0 of `nf-practice-page`. Order as in the research note, §7.

## 1. Small kana

- [x] 1.1 `refs.lua`: the six small kana in `kana_set`; build; files in `assets/refs/kana/`

## 2. Word demo and the word fix

- [x] 2.1 `loadDemo` for square-cell words (design D2); `charStarts` used by `StrokeOrderDemo`
- [x] 2.2 `wordEntriesFor`: `examplesFor(iso)` and the track's forms only
- [x] 2.3 `test/app/word_demo_test.dart` (design D11 items 1 to 4, 6)

## 3. Taiwan order

- [x] 3.1 `assets/refs/hant` with 我 國 學 and their accepted orders; `modified` in every Arphic-derived file
- [x] 3.2 `hant` ref sets; the track id passed to `gradeWord` and `estimateWord`
- [x] 3.3 `test/grading/taiwan_order_test.dart` (item 5)

## 4. Hebrew

- [x] 4.1 `templates-hebr.json` into `tool/refs/print/`; `print-refs.rs` and `ductus.json` as in D5; run it and look at the sheets
- [x] 4.2 `assets/refs/hebr/` with `NOTICE.txt`; `script_info.dart`; the licensing note's one line
- [x] 4.3 Test: demo with beta mark, never judged (item 7)

## 5. Kanji fallback and proof

- [x] 5.1 Remove `han` from `jpan`'s ref sets; test (item 8)
- [x] 5.2 Asset list, notices, precache (item 9)
