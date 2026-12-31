# Tasks

Starts after wave 0 of `nf-practice-page`.

## 1. Real ink first

- [ ] 1.1 `tool/uji/import.lua`: held-out test file and template file; `NOTICE.txt` with the CC BY 4.0 credit; attributions entry
- [ ] 1.2 `test/grading/real_ink_test.dart` printing today's numbers (expect about 66% rejected)
- [ ] 1.3 `looksLikeTofu` by `.notdef`; all 26 letters tested

## 2. The judge

- [ ] 2.1 `elastic.dart`: prepare, banded DTW, nearest per letter
- [ ] 2.2 `tool/uji/limits.lua`: the absolute limit `A`; write it into `ElasticConfig` and into design.md
- [ ] 2.3 **Gate:** the four bars of design D3. If one fails: `enabled = false`, record the numbers, stop after group 1 and 2
- [ ] 2.4 Accented letters and letters without templates (D3)

## 3. Routing, marks, quality

- [ ] 3.1 `latin_judge.dart` and the call in `pipeline.dart`; lazy load of the templates
- [ ] 3.2 Marks by the table of D5; `ownShape`
- [ ] 3.3 Quality: best form; null features; renormalised mean
- [ ] 3.4 `test/grading/elastic_test.dart` and design D12 items 4 to 8
