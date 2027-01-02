# Scribbles: topics and sentences

Written 2026-12-31 for the content writers, the artist and the designer. The brief is "Scribbles" in `notebook-flow.md`.

The owner wants an endless roll: many topics, plenty of sentences in each, mixed by metadata and landing in random templates. A learner who ticks one or two topics must still have plenty, and one preparing a business meeting must find the right vocabulary.

## Topics

The 23 of `assets/content/domains.json` keep their ids: people_family, food, home, body_health, nature, animals, colors_shapes, numbers_math, time_calendar, travel_places, work, school_science, feelings, clothing, weather, actions, gardening, crochet_knitting, cooking, music, sports, astronomy, world.

New ones:

| id | Name | For example |
|---|---|---|
| chemistry | Chemistry | beakers, elements, reactions, lab jokes |
| physics | Physics | forces, light, sound |
| biology | Biology | cells, plants, how bodies work |
| countries | Countries | capitals, flags, foods, landmarks, greetings |
| business | Business | meetings, offers, deadlines, e-mails, polite requests |
| technology | Technology | computers, phones, code jokes |
| money_shopping | Money & shopping | prices, markets, receipts |
| art_books | Art & books | painting, stories, haiku and short poems |
| holidays | Celebrations | birthdays and festivals of many cultures |
| sea | The sea | waves, fish, boats |

## Sentences

One JSON object per line in `docs/research/scribbles/content/<lang>.jsonl`.

| Field | Meaning |
|---|---|
| id | `<lang>.<topic>.<number>` |
| text | the note, with `{}` where the blank is |
| answer | what is written in the blank |
| blank | always `word`: one or more whole words are missing, never a single letter (request 66) |
| item | id of the taught word, or null |
| kind | reminder, list, recipe, fact, joke, pun, riddle, tongue_twister, proverb, saying, haiku, poem, dialogue, email, sign, diary |
| topics | one or more topic ids, the main one first |
| level | 1 (a few easy words) to 5 (native) |
| mood | funny, calm, warm, excited, serious, poetic |
| title | short heading for the page, or null |
| reading | reading aid for the whole text (romanization, or kana for kanji), or null |
| gloss | the full text in `en`, `es` and `fr` (without its own language) |
| words | 2 to 5 context words, each with its `en`, `es`, `fr` meaning; never the answer |
| related | one easier related sentence with its `en`, `es`, `fr`; never containing the answer |
| draw | tags of drawings that suit it, and `avoid`: tags that would give the answer away |
| check | for a fact: where it can be checked; else null |
| beta | true for every language but English, Spanish and French |
| gaps | optional: further words of the same sentence that may be asked for, each `{"id": "b", "answer": "..."}` (`openspec/changes/r4-content/design.md` D7) |
| translit | optional: romaji for each part between two spaces or signs, Japanese only (D8) |
| title_translit | optional: the same for the title |

`gloss` contains the answer's meaning, so the app may show it only at Hints Lots.

## Rules

- Exactly one sensible answer. If a second word would fit, change the sentence.
- Written fresh in each language. A joke must be funny in that language; it is not a translation.
- Original, or a traditional saying, riddle or tongue twister in the public domain. No song texts, no quotes from living authors, no brands.
- Kind to everybody: no stereotypes of countries or peoples, no politics, religion only as neutral festival facts, no medical or legal advice, nothing scary, suitable for children.
- Facts stay true for years: no records, prices, office holders or population figures.
- Business sentences are ones a person really says or writes at work, polite in the way of that language.

## Amounts

At least 320 sentences in each of the first six languages (English, Spanish, French, Arabic, Japanese, Hebrew): at least 10 with each topic as the main one, and at least 20 for food, travel_places, business, countries, chemistry and animals. About a third at levels 1 and 2, a third at 3, a third at 4 and 5. A whole word is missing in every sentence.
Also 12 words for each new topic, in `content/words-<lang>.jsonl`: topic, word, reading, `en`, `es`, `fr`. The concepts are the same in every language: the shared list is `content/concepts.json`.

## State of the beta languages

Arabic, Hebrew, Japanese and Korean are beta.

**Korean** (31 December 2026): 401 sentences and 120 words, written by an agent. **No native speaker has checked them.** The agent read every sentence a second time: 50 were changed, none dropped. 10 more were changed after they were seen on drawn pages. The other languages: `docs/research/scribbles/other-languages.md`.
