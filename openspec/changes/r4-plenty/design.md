# Design

## D1 What is remembered

`profile.settings['scribble.deck'].seen`: for each language, six bytes for each gap shown (its number, the hour), the newest last. 1000 gaps are 8 KB. `scribble.done` stays as it was. The bits of a 1.3.0 deck are read once as "shown when that deck was last used"; an answered gap without a time counts as shown long ago.

A sentence is known by its full text, so two gaps of one sentence, and the same gap grown over its neighbour words (`steps.dart`), are one sentence without any new field.

## D2 The order

1. sentences never shown; 2. a sentence that rested 3 days, with another word missing; 3. a gap that rested, 7 days when it was not answered, 21 when it was. First of the topic, then of its neighbours (topics met in the same sentence), then of any topic. Then what was shown in the last days, the longest ago first, an answered one counted as shown later than it was; then what was shown in the last 4 hours. Within one rank the level, the task's share and "not like the one before" decide as before.

`ScribbleConfig.enough`, which mixed neighbours into a small topic from the start, is gone: D2 does it when needed.

With several languages each comes as often as the other, whatever the number of its sentences, as long as it has something rested.
