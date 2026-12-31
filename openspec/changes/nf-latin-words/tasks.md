# Tasks

Wave 2: starts when `nf-latin-letters` is merged. May be dropped from the release: nothing else depends on it.

## 1. Model and scoring

- [ ] 1.1 `tool/linemodel/cut.py`: PP-OCRv6 tiny cut to Latin; licence files; `manifest.json` with lengths
- [ ] 1.2 `ctc_score.dart` and `test/grading/ctc_score_test.dart`
- [ ] 1.3 `line_model.dart`: render the ink, run the session in the worker, release it

## 2. Bars

- [ ] 2.1 `test/grading/real_ink_words_test.dart`: the four accuracy bars of design D3
- [ ] 2.2 Timed run in the host browser: the speed and load bars
- [ ] 2.3 **Gate:** if any bar fails, `enabled = false`, record the numbers in design.md, finish groups 4 and 5 only

## 3. Fetching

- [ ] 3.1 States of D6; fetch when the first Latin word is eligible; retries; length check
- [ ] 3.2 `web/sw.js`: cache first for `models/`; `precache.sh` skips `models/`
- [ ] 3.3 The Settings line

## 4. Fallback

- [ ] 4.1 Letter by letter with the elastic judge; the neutral verdict in `toneFeedback`; nothing recorded
- [ ] 4.2 `test/app/latin_words_fallback_test.dart`

## 5. Proof

- [ ] 5.1 Design D11 items 3, 5, 6, 7
- [ ] 5.2 (owner) On the iPad: the time in Settings is under 120 ms; write about 50 joined words to keep as test ink, if willing
