# Design: speech

## D1. What went wrong in the browser, and the answer

| cause | answer |
|---|---|
| The silent word that unlocks iOS was cancelled at once by the first real word, which then came too late for the gesture | A real word spoken in the tap unlocks by itself; the silent one is spoken only if none came |
| A word right after a cancel is dropped (WebKit) | 120 ms pass after any cancel, and nothing is cancelled when nothing speaks |
| 15 s limit per utterance, then the next part cancelled the rest | The limit follows the length of the text |
| A voice that never starts but claims to speak held everything for 15 s | 2.5 s without a start: cancel, wake, try again, then another voice |
| `onend` never comes | A quiet synthesizer ends the word |
| "not allowed" or "interrupted" was taken for a bad voice | Only a real failure costs the voice its place |
| Voices arrive late, or in two batches | Waiting for the language, not only for any voice |
| Left paused or stuck after the page was away | The queue is emptied and woken on return |
| Chrome stops long utterances | Parts end at sentences, then clauses; none is long |

## D2. The voice

Region asked for, then the pack's fallbacks, then any region. Within one, best quality first: premium, enhanced, natural, ordinary, compact. Poor voices (eSpeak, Eloquence) come after every ordinary voice of the language. Joke voices are never used. Cantonese does not read Mandarin.

Voices that say they are not local (Chrome's "Google", Edge's "Online") send the text to a server. They are the last choice, after every voice on the device and after Piper, and only with a network (`BrowserSpeech.online`). Only the app's own lesson text is ever spoken: every caller of `SpeechScheduler.speakText` takes it from the packs, the scribbles or the cloze scenes, and the app has no text field. Settings says so in one line.

## D3. Speed and pauses

A whole sentence is not stretched as a single word may be: its rate stays between 0.85 and 1.15. A text of up to 160 characters is one utterance, so the voice makes its own pauses; longer ones are cut after a sentence, 220 ms apart. Piper leaves 220 ms after a sentence.

## D4. The word being spoken

Offsets are into the request's own text; what is taken out before speaking (invisible marks, blanks, line breaks) is counted back in. Where words have no spaces they are cut by `Intl.Segmenter`, or by script.

- Browser: boundary events, if they are in range, at a new word and never backwards. Between and without them an estimate, `certain: false`: words weigh by their letters, punctuation adds a pause, and the speed is learned per voice.
- iOS: `willSpeakRangeOfSpeechString`.
- Piper: the model's own durations. The files keep them inside; naming that value as an output takes 20 bytes added to the end of the file in memory.

## D5. Piper

`tool/tts/runtime.sh` puts onnxruntime-web (MIT) and eSpeak NG (GPL-3) beside the worker when the site is built, pinned by checksum. Without them the browser's voices speak and nothing is offered. A word that is not ready after 1.5 s is spoken by the browser's voice, and is ready the next time.

Arabic without its vowels is left to the browser's voice: Piper would say only the consonants.

## D6. Downloading

The page asks for one piece of 4 MB at a time and only when idle, for the languages ticked and spoken in this session (a new profile has many ticked), so a pen is never in its way and a lost connection costs one piece. Finished files are checked against their SHA-256.

| connection | |
|---|---|
| Wi-Fi or cable, data saving off | by itself |
| Wi-Fi with data saving, or not told (Safari, Firefox, Chrome and Edge on computers) | one tap |
| mobile, or shared from a phone | never |

At least three times the file must be free. Failures are tried again after 30 s, 2 and 10 minutes, then at the next start.
