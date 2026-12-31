/// The Piper voices the site may use: one for each language, each with a
/// licence that allows this use, commercial or not (read in the MODEL_CARD of
/// each voice, 2026-12-31).
///
/// Left out: Hebrew (the recordings' licence is their own, and it needs a
/// phonemizer of its own), Japanese and Chinese (the recordings are free, but
/// the phonemizers do not run in a browser), Korean (not for commercial use),
/// Croatian and Macedonian (no voice exists). For them the browser speaks.
library;

import 'voice_choice.dart' show voiceTag;

class PiperVoice {
  const PiperVoice(this.path, {required this.size, required this.sha256, required this.licence, required this.source});

  /// In `rhasspy/piper-voices`, without `.onnx`.
  final String path;

  /// Bytes to download.
  final int size;
  final String sha256;
  final String licence;

  /// The recordings, to be named with the voice.
  final String source;

  String get id => path.split('/').last;
  String get url => 'https://huggingface.co/rhasspy/piper-voices/resolve/$_revision/$path.onnx';

  static const _revision = '8d2c956a41f53fda9e69322732b123196795ab29';

  /// The voice that reads [locale], or null.
  static PiperVoice? of(String locale) => all[voiceTag(locale).split('-').first];

  /// Whether a voice can say [text]: Arabic is read as it is written, so
  /// without its vowels it would come out as a row of consonants. The voices
  /// of browsers and systems supply them.
  static bool canSay(String text) {
    final letters = RegExp('[\u0621-\u064a]').allMatches(text).length;
    return letters == 0 || RegExp('[\u064b-\u0652\u0670]').allMatches(text).length >= letters * 0.3;
  }

  static const all = <String, PiperVoice>{
    'en': PiperVoice(
      'en/en_US/joe/medium/en_US-joe-medium',
      size: 63221984,
      sha256: 'abf4b998e34045cbd00eaf050de2de620f81ded6eb8b85a24b022a1c2b3f08d2',
      licence: 'CC0',
      source: 'OHF-Voice voice-datasets, Joe',
    ),
    'es': PiperVoice(
      'es/es_ES/davefx/medium/es_ES-davefx-medium',
      size: 63221984,
      sha256: 'd2c9224e122321aac3c33343957fff4d0f465226cb74c66b0f520ca3f8c0dd07',
      licence: 'CC0',
      source: 'OHF-Voice voice-datasets, davefx',
    ),
    'fr': PiperVoice(
      'fr/fr_FR/siwis/medium/fr_FR-siwis-medium',
      size: 63221984,
      sha256: 'b1d946fd68d0347155fa59bce0a018924abbef3c1561181db45ca463d83963ef',
      licence: 'CC BY 4.0',
      source: 'SIWIS French Speech Synthesis Database, University of Edinburgh',
    ),
    'ar': PiperVoice(
      'ar/ar_JO/clartts/medium/ar_JO-clartts-medium',
      size: 63221984,
      sha256: '51b34b7b88800a6c76ec6e7ea9a6f968b7c8a76803ca7cf4410b0fc801bc8a09',
      licence: 'CC BY 4.0',
      source: 'ClArTTS, Classical Arabic Text-to-Speech Corpus',
    ),
    'ru': PiperVoice(
      'ru/ru_RU/natasha/medium/ru_RU-natasha-medium',
      size: 63221984,
      sha256: 'e8b6fda373e043e0e45d806c92eb782aec3b92e7c04633f44eecde6cd9538b7e',
      licence: 'CC BY 4.0',
      source: 'SOVA TTS dataset, Natasha',
    ),
    'hi': PiperVoice(
      'hi/hi_IN/rasa_female/medium/hi_IN-rasa_female-medium',
      size: 63221984,
      sha256: 'f382df5e397ec90d051731e5eb96c3489a5b0485c45e719b947007d50fb76f55',
      licence: 'CC BY 4.0',
      source: 'Rasa, AI4Bharat',
    ),
    'it': PiperVoice(
      'it/it_IT/paola/medium/it_IT-paola-medium',
      size: 63221984,
      sha256: 'f9b8658aa8c01f8280aa88488f6e7643a639b6225a81514c40440a01f6364a20',
      licence: 'CC0',
      source: 'OHF-Voice voice-datasets, Paola',
    ),
    'pt': PiperVoice(
      'pt/pt_BR/cadu/medium/pt_BR-cadu-medium',
      size: 63221984,
      sha256: 'd5a662e3f606d5a49dd29ba9ce90c304ae45dd9543f8b0c773bcb0de282499de',
      licence: 'CC0',
      source: 'OHF-Voice voice-datasets, Cadu',
    ),
    'el': PiperVoice(
      'el/el_GR/rapunzelina/medium/el_GR-rapunzelina-medium',
      size: 63221984,
      sha256: '02d4d1ad78f26f6931672536b77034efdc55dbc827ce3cdbedec14fbf8d0288d',
      licence: 'CC0',
      source: 'CSS10 Greek, read for LibriVox by Rapunzelina',
    ),
    'ro': PiperVoice(
      'ro/ro_RO/mihai/medium/ro_RO-mihai-medium',
      size: 63221984,
      sha256: 'ac9e1be65c059279c53500f11e8c276657c7e48a2d33b733add35dbe75748e29',
      licence: 'CC0',
      source: 'OHF-Voice voice-datasets, Mihai',
    ),
    'te': PiperVoice(
      'te/te_IN/padmavathi/medium/te_IN-padmavathi-medium',
      size: 63516050,
      sha256: '414aa5960d91ceb6e45bbdf8c27fdc71af09f205130d7be4e99470f3c2cfa57d',
      licence: 'CC BY 4.0',
      source: 'IndicVoices-R, AI4Bharat',
    ),
  };
}
