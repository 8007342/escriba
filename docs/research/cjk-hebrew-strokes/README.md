# Stroke order for Chinese, Japanese and Hebrew block letters: what to build

Research of 2026-12-31 for `plan/notebook-flow.md`. No code, asset or spec was changed. Nobody who writes Chinese, Japanese or Hebrew has reviewed the stroke data.

**In short**

1. **No character taught today lacks strokes.** The "89 of 167" in the plan counts every Han character that appears in the pack file, including radicals, other-script forms and example words that are never asked for.
2. Words show no strokes because of the code. The only missing data are **six small kana** (ゃゅょャュョ), which 38 of 322 Japanese words need.
3. Traditional uses the mainland order today. AnimCJK's Taiwan set differs for **4 of the 67** taught characters: 我 國 學 花.
4. Deriving order from components is **not needed**: Make Me a Hanzi and KanjiVG cover everything, also if the packs grow to all their own topic words.
5. Hebrew: `motizzle-hebrew` is MIT and has all 27 letters. All 27 fit Noto Sans Hebrew with the existing `print-refs` tool; four needed waypoints placed by hand.

| Import | Files | JSON bytes | Licence |
|---|---|---|---|
| Six small kana, from KanjiVG r20250816 | 6 | 6,105 | CC BY-SA 3.0 |
| Taiwan order for 我 國 學, from AnimCJK | 3 | 2,712 | Arphic Public License |
| Hebrew block, 27 letters | 27 and an index | 22,825 | own fit; keep the MIT notice of the source |
| **Now** | **36** | **about 32 KB** | |
| Later, only if more characters are taught: Han, both scripts | 370 | 448,826 (110 KB gzipped together) | Arphic Public License |
| Later: kanji | 181 | 718,931 at 24 points a stroke | CC BY-SA 3.0 |

## 1. What is taught, and what covers it

Counted from the packs with a Lua copy of the rule in `wordEntriesFor` (`lib/app/adapters.dart`). The Dart itself could not be run (section 8). A word is only offered when every part of it is a taught item, so words can hardly bring new characters.

| | Items | Characters in items | Without strokes | Words | Words with every stroke |
|---|---|---|---|---|---|
| Simplified | 67 characters, 21 basic strokes | 88 | 0 | 56 | 56 |
| Traditional | 67 characters, 21 basic strokes | 88 | 0 | 56 | 56 |
| Japanese | 145 kana, 66 yōon, 51 kanji | 202 | 6 (small kana) | 322 | 284 |

The six small kana exist inside the composed yōon files (`きゃ`), but a word needs `ゃ` for its own cell. KanjiVG has all six. The stroke counts in the packs agree with the shipped files for every Japanese item and every Chinese character.

**If the packs grow.** The owner wants more characters sooner. The packs' own topic and short words need these characters that are not taught today (`growth-characters.tsv`):

| | Not taught yet | Make Me a Hanzi | AnimCJK | KanjiVG |
|---|---|---|---|---|
| Simplified | 265 | 265 | 265 (ZhHans) | not a source for Chinese |
| Traditional | 265 | 265 | 250 (ZhHant) | not a source for Chinese |
| Japanese | 181 | not a source for Japanese | not counted for this set | 181 |

Simplified and Traditional together are 370 different characters. For kanji, resample to fewer points than 24: they take most of the bytes.

**Two defects found on the way**

- **Each Chinese track offers words of the other script.** Simplified gets 門口 火車 女兒 中國 學生 看見, and Traditional gets 门口 火车 女儿 中国 学生 看见. `wordEntriesFor` reads `it.examples` without looking at the example's script, and accepts both forms of an item. Fix: use `it.examplesFor(iso)`, and only the forms of the track.
- `jpan` lists `han` as its last reference set, so a new kanji without its own file would silently show the Chinese order. No taught kanji does today. Remove `han` from that list when kanji are added.

## 2. Traditional: Taiwan or mainland

The shipped `han` set is Make Me a Hanzi, which follows the mainland order for traditional characters too. AnimCJK has a separate Taiwan set (`graphicsZhHant.txt`, 2,185 characters). Its README names the Taiwan ministry's stroke-order site among the sources used for cross-checking.

All medians were compared by machine; the four taught characters were also looked at as drawings.

| Character | Mainland (shipped) | Taiwan (AnimCJK) |
|---|---|---|
| 我 | falling stroke, then the dot last | dot second to last, falling stroke last |
| 國 | the same inside 或 | the same swap |
| 學 | left side of the top first, then the two crosses | the two crosses first |
| 花 | grass top in 3 strokes, 7 in all | grass top in 4 strokes, 8 in all |

The dot rule for 戈 is confirmed independently by English and Chinese Wikipedia; Chinese Wikipedia names 我 as its example. Chinese Wikipedia also lists a separate Taiwan order for the grass top. No second source was found for 學.

**So AnimCJK settles order for the taught set, but not the shape of 花.** LXGW WenKai TC, the app's Traditional model, draws the joined three-stroke grass top, and the pack says 7 strokes. Eight strokes would not lie on the grey letter. Import 我 國 學 only and keep 花 as it is, unless the owner chooses a model font with Taiwan forms.

Among the 265 later characters, 61 differ: 15 in stroke count, 37 in order, 9 only in direction or shape by the machine's threshold. The 15 count differences are mostly the grass top and the walking radical (過 進 道), which the model font again draws the mainland way. Another 15 are missing from AnimCJK's Taiwan set: 扣暴虹番茄鉤毯勺譜蹈笛薩檸檬素. All are in `taiwan-differences.tsv`.

**The learner is told off for this today.** Chinese references are graded, so the Taiwan order of 我 can earn "stroke order: watch the demo". It does not fail the attempt.

Build:

1. New folder `assets/refs/hant` with 我 國 學, the Taiwan order as canonical, and the mainland order accepted (0-based):
   - 我 `[0,1,2,3,4,6,5]`
   - 國 `[0,1,2,3,4,5,6,7,9,8,10]`
   - 學 `[4,5,6,7,0,1,2,3,8,9,10,11,12,13,14,15]`
2. `hant` gets `refSets: ['hant', 'han', 'strokes']`.
3. **Words need one more change.** `WordGrader` looks references up with `ScriptInfo.refSetsForGrading('hani')`, which returns the first match, the Simplified sets. Pass the track id (`c.script`) through `gradeWord` and `estimateWord` for the lookup, and keep `hani` for thresholds.

## 3. Deriving order from components

Not worth building. The gap it would fill is zero for taught characters and zero for the later ones. The only hole is Taiwan order for 15 characters that are not taught; there, show the mainland order with the beta mark or leave them out. Components would not settle Taiwan order anyway, because the regional differences are inside components (戈, the grass top, 臼).

## 4. Word cards

### Why nothing shows

1. `_show` and `switchHand` in `lib/app/practice_controller.dart` call `_loadDemo(c, _item?.glyph ?? (demoOnly ? _word?.text : null))`. Chinese and Japanese are not `demoOnly`, so the text is null and `_loadDemo` returns at once.
2. Passing the text would not be enough. `_loadDemo` looks for **one file named after the whole word**. Only Arabic has such files (153). Latin, Cyrillic, Greek and Devanagari words are passed through and still find nothing.

The painter needs no change to place a word: it already draws strokes outside the 0..1 em box, and the page accepts a demo whose `glyph` equals the card's text.

### What to build

In `_loadDemo`, when the card is a word of a square-cell script (`info.cjk`):

1. Split the text into characters, without spaces. Load each with `s.refs(char, info.refSets)`. If one is missing, show no demo: half a word misleads.
2. Fit each character by itself, as single cards do: `fitStrokes(strokes, await s.modelInk(char, font))`.
3. Move character `i` of `n` to its cell: add `i + 0.5 - n / 2` to every x. y stays. The grader's `cellFrames` uses the same cells: one em each, centred on the frame.
4. Join the lists in reading order, all strokes of one character before the next.
5. Set `_demo` with `glyph: word.text`, and `beta` if any one character is beta (`betaStrokes.contains(text)` tests a whole word wrongly). Check `identical(_card, c)` after each await.

Hangul files use cell space (`isCellSpace`), where the box is 1/0.8 em. Convert those points first (`0.5 + (x - 0.5) / 0.8`, and y the same way), or leave Hangul out of the first step.

**Shown versus graded.** Leave `_refStrokes` null for words. Word grading does not use it: `WordGrader` already loads the references itself and judges order in each cell. The comment "no stroke order" in `_commitAttempt` is out of date. The word demo is therefore display only and changes no verdict. The six small kana do change something: their cells will be judged for order too.

**A second hand.** Keep the early return for `c.hand != null`: the data draws the first hand. No Chinese or Japanese track has a second hand. Hebrew and Russian cursive cards go on showing no demo.

**Length and numbers.** With today's timing 你好 takes 6 s, 日本語 10 s, 中国文学 (24 strokes) 12 s and 中國文學 (35 strokes) 16 s. The median word has 9 strokes in Simplified, 11 in Traditional and 7 in Japanese. Add the start index of each character to `StrokeDemoView`, so that numbers restart per character, finished characters lose their numbers, and the hint can play one character at a time. This also suits the owner's "fade in along the writing direction".

**Letters that are not in cells** (Hebrew, Latin, Cyrillic, Greek) can come second. Their files are centred on the letter's advance width, so offsets must come from the laid-out text, right to left for Hebrew. Skip the demo for words with vowel points: no source gives an order for those.

### Tests

- 學生 gives 21 strokes in two cells, and the first 16 lie in the left one.
- きょう finds its three characters.
- A word with a missing character shows no demo.
- `_refStrokes` stays null, and a word's verdict is the same with and without the demo.
- 我 in either order is accepted on the Traditional track, alone and in a word.
- Simplified has no word with a Traditional form, and the reverse.

## 5. Hebrew block letters

Source: `motizzle/how-to-write-letters`, commit `62dba106` (2026-11-05), `docs/data/hebrew.json`. The licence file is MIT, "Copyright (c) 2026 Moti Sorkin". The README says the order comes from hand-made sketches and names no source for it. The geometry is fitted to Heebo Bold, which is under the Open Font License.

All 27 letters were scaled into `print-refs` waypoints and fitted to the app's `NotoSansHebrew-Regular.ttf` with a scratch copy of the tool. The result was looked at as pictures.

- 24 passed as they were. One of these, א, still ran two strokes along the diagonal and was corrected.
- ו מ ש failed and were placed by hand. **Two of these add ink the source never describes:** the roof of ו and the base of מ, which Heebo's path leaves out.
- With those four corrections **all 27 pass**. The waypoints are in `templates-hebr.json`.

Import:

1. Copy `templates-hebr.json` to `tool/refs/print/`.
2. In `print-refs.rs`: add a `hebr` line to `SETS` (`NotoSansHebrew-Regular`, ductus `hebrew-devanagari`), let the array branch of `ready` take the letter range of the set (`א` to `ת` for Hebrew), and read `forms.block`.
3. In `ductus.json`: give the 27 block forms `"demo_evidence": "one source"`. Do not set `ready`.
4. Run the tool, look at the sheets, add `assets/refs/hebr/` to `pubspec.yaml`. Check the offline file list as well.
5. In `script_info.dart`, for `hebr`: `refSets: ['hebr']`, `demoOnly: true`, `demoFont: ScriptFontFamilies.notoSansHebrew`, and **all 27 letters in `betaStrokes`**. The loader marks only `general rule` as thin evidence, so "one source" alone would show no beta mark.

`demoOnly` keeps the set away from the grader and the automatic check.

**Letters whose order looks doubtful.** These are judgements from the rules in `../hebrew-devanagari-stroke-order/ductus.md`, not findings of a Hebrew teacher.

| Letter | Doubt |
|---|---|
| מ | Runs up from the bottom right, against the downward rule. The tick comes last, and the base is our addition |
| ק | Leg before the head. Both cursive sources start with the head |
| ם | Runs from the top right, anticlockwise, while the similar ס runs clockwise |
| ס | The two cursive sources disagree about the direction |
| צ ץ | Right arm before the long diagonal |
| ט | One stroke from the inward curl, ending upward |
| ש | One stroke through the base and up the left arm, middle arm last |
| פ ף | Start at the inner tongue and go up; the cursive starts at the upper left |
| ו | The roof is our addition |

Nothing in the other 16 contradicts the sources read so far, but they too rest on one author.

## 6. Licences

Read against `../app-stores/licensing.md`. Not legal advice.

| Data | Duty | Effect |
|---|---|---|
| Arphic Public License (Make Me a Hanzi and AnimCJK's `graphics*.txt`) | Keep `ARPHICPL.TXT` unaltered. Offer changes under the same licence. **Put a notice in each changed file saying how and when it was changed** (section 2a) | Same class as the shipped `han` set. The shipped files have one `NOTICE.txt` and no notice per file: let `refs.lua` write a `modified` field with date and change into every file |
| CC BY-SA 3.0 (KanjiVG) | Attribution, licence text, share alike | Six more files in `assets/refs/kana`, covered by the notices already there |
| LGPL 3 (AnimCJK's other files) | Applies to its scripts and dictionaries | **Do not import them.** The Taiwan strokes come from `graphicsZhHant.txt`, which its `COPYING.txt` puts under the Arphic licence |
| MIT (`how-to-write-letters`) | Keep the copyright line and licence text | Add a `NOTICE.txt` to `assets/refs/hebr`. An earlier project note says MIT is not an accepted licence for data; the owner's decision to show this order needs that note changed |

Web and Google Play: nothing new. The App Store question in section 5 of `licensing.md` stays open. These imports add bytes to it, not a new kind of problem.

## 7. Order of work

1. Six small kana (`refs.lua`: add them to `kana_set`).
2. Word demo for Chinese and Japanese, and the fix for words in the other script.
3. `assets/refs/hant`, with the track id passed to word grading.
4. Hebrew.
5. More characters, only together with the decision on pace. `refs.lua` reads its Chinese and kanji lists from `docs/research/content-seed/`; let it read the packs instead, as it does for kana.

## 8. What was checked, and what was not

**Checked:** hanzi-writer-data 2.0.1, KanjiVG r20250816, AnimCJK commit `5bcfadee` and `how-to-write-letters` commit `62dba106`, all downloaded and counted. File sizes are of files really written in the shipped format, in scratch space.

**Not reached:** the Taiwan ministry's stroke-order site and the Hong Kong education bureau's list (connection reset). The Taiwan order rests on AnimCJK, and on Wikipedia for 戈.

**Not run:** the app and its tests. `flutter test` is refused outside the project folder, and another agent was working there. The word counts come from the Lua copy of the rule, and the word demo is a design, not a tried build.

**Limits:** the comparison of stroke order is done by a program that pairs strokes by shape. Of the rows in `taiwan-differences.tsv`, only the four taught ones and eleven others were looked at.

## Files

- `taiwan-differences.tsv`: every compared character that differs or is missing.
- `growth-characters.tsv`: characters the packs' topic words need and do not teach.
- `templates-hebr.json`: the Hebrew waypoints, ready for `tool/refs/print/`.

Sources: https://github.com/chanind/hanzi-writer-data , https://github.com/skishore/makemeahanzi , https://github.com/parsimonhi/animCJK , https://github.com/KanjiVG/kanjivg , https://github.com/motizzle/how-to-write-letters , https://en.wikipedia.org/wiki/Stroke_order , https://zh.wikipedia.org/wiki/筆順
