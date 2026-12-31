# Tasks

Starts after wave 0 of `nf-practice-page`.

## 1. Real ink first

- [x] 1.1 `tool/uji/import.dart`: held-out test file and template file; `NOTICE.txt` with the CC BY 4.0 credit; attributions entry
- [x] 1.2 `test/grading/real_ink_test.dart` printing today's numbers (67.1% of the held-out writers' rejected)
- [x] 1.3 `looksLikeTofu` by `.notdef`; all 26 letters tested

## 2. The judge

- [x] 2.1 `elastic.dart`: prepare, banded DTW, nearest per letter
- [x] 2.2 `tool/uji/limits.dart`: the absolute limit `A`; write it into `ElasticConfig` and into design.md
- [x] 2.3 **Gate:** the four bars of design D3. If one fails: `enabled = false`, record the numbers, stop after group 1 and 2
- [x] 2.4 Accented letters and letters without templates (D3)

## 3. Routing, marks, quality

- [x] 3.1 `latin_judge.dart` and the call in `pipeline.dart`; lazy load of the templates
- [x] 3.2 Marks by the table of D5; `ownShape`
- [x] 3.3 Quality: best form; null features; renormalised mean
- [x] 3.4 `test/grading/elastic_test.dart` and design D12 items 4 to 8
