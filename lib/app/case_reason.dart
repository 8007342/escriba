/// Why a word is written with a big letter or a small one, and how to say
/// beforehand that it is (`r4-capitals` D5).
library;

import '../grading/letter_case.dart';
import '../grading/teacher_note.dart' show CaseReason, SpeltWord;

const _days = {
  'en': 'Monday Tuesday Wednesday Thursday Friday Saturday Sunday',
  'es': 'lunes martes miércoles jueves viernes sábado domingo',
  'fr': 'lundi mardi mercredi jeudi vendredi samedi dimanche',
};
const _months = {
  'en': 'January February March April May June July August September October November December',
  'es': 'enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre',
  'fr': 'janvier février mars avril mai juin juillet août septembre octobre novembre décembre',
};
const _languages = {
  'en': 'English Spanish French German Italian Portuguese Greek Dutch Russian Arabic Hebrew Chinese Japanese Korean Hindi Turkish',
  'es': 'inglés español francés alemán italiano portugués griego neerlandés ruso árabe hebreo chino japonés coreano hindi turco',
  'fr': 'anglais espagnol français allemand italien portugais grec néerlandais russe arabe hébreu chinois japonais coréen hindi turc',
};

/// Only what surely is one: everything else with a capital is "a name".
const _countries = {
  'en': 'Argentina Australia Austria Belgium Bolivia Brazil Canada Chile China Colombia Cuba Denmark Ecuador Egypt Ethiopia Finland France Germany Greece Hungary Iceland India Indonesia Ireland Israel Italy Japan '
      'Jordan Kenya Lebanon Mexico Morocco Nepal Norway Paraguay Peru Poland Portugal Russia Senegal Spain Sudan Sweden Switzerland Thailand Turkey Uruguay',
  'es': 'Alemania Argentina Australia Austria Bélgica Bolivia Brasil Canadá Chile China Colombia Cuba Dinamarca Ecuador Egipto España Etiopía Finlandia Francia Grecia Hungría India Indonesia Irlanda Islandia Israel Italia '
      'Japón Jordania Kenia Líbano Marruecos México Nepal Noruega Paraguay Perú Polonia Portugal Rusia Senegal Sudán Suecia Suiza Tailandia Turquía Uruguay',
  'fr': 'Allemagne Argentine Australie Autriche Belgique Bolivie Brésil Canada Chili Chine Colombie Cuba Danemark Égypte Équateur Espagne Éthiopie Finlande France Grèce Hongrie Inde Indonésie Irlande Islande Israël Italie '
      'Japon Jordanie Kenya Liban Maroc Mexique Népal Norvège Paraguay Pérou Pologne Portugal Russie Sénégal Soudan Suède Suisse Thaïlande Turquie Uruguay',
};

bool _in(Map<String, String> lists, String lang, String word) => ' ${lists[lang] ?? ''} '.contains(' $word ');

/// The word of [text] its letter [at] belongs to (spaces not counted), and the
/// rule for the case of that letter. [lang]: the language (`en`). [atStart]:
/// [text] begins a sentence.
SpeltWord speltWord(String text, int at, {required String lang, bool atStart = false}) {
  var from = 0;
  for (final (i, word) in text.split(' ').indexed) {
    if (at >= from + word.length) {
      from += word.length;
      continue;
    }
    final place = at - from, letter = word[place];
    SpeltWord because(CaseReason r) => SpeltWord(word, place, r, lang);
    if (isBig(letter)) {
      if (lang == 'en' && word == 'I') return because(CaseReason.pronoun);
      if (place > 0) return because(CaseReason.big);
      return because(_in(_countries, lang, word)
          ? CaseReason.country
          : _in(_days, lang, word)
          ? CaseReason.day
          : _in(_months, lang, word)
          ? CaseReason.month
          : _in(_languages, lang, word)
          ? CaseReason.language
          : i == 0 && atStart
          ? CaseReason.sentence
          : word.length == 1
          ? CaseReason.big
          : CaseReason.name);
    }
    if (place > 0) return because(CaseReason.inside);
    return because(_in(_days, lang, word)
        ? CaseReason.smallDay
        : _in(_months, lang, word)
        ? CaseReason.smallMonth
        : _in(_languages, lang, word)
        ? CaseReason.smallLanguage
        : CaseReason.small);
  }
  return SpeltWord(text, 0, CaseReason.small, lang);
}

final _start = RegExp(r"""(^|[.!?…\n])["”»)\s\u00a0\u202f]*["“«‘'—–\-¿¡(\s\u00a0\u202f]*$""");

/// Whether what comes after [before] begins a sentence.
bool startsSentence(String before) => _start.hasMatch(before);

/// What to say of [text] before it is written (null: it is all small, or its
/// alphabet has one case). [letter]: only one letter is missing.
String? caseCue(String text, {bool letter = false}) {
  if (text.isEmpty || !isBig(text)) return null;
  if (letter) return 'a big letter';
  final words = text.split(' ');
  final big = [for (final w in words) if (w.isNotEmpty && isBig(w[0])) w];
  if (words.length == 1 && big.length == 1 || big.length == 1 && identical(big.single, words.first)) return 'with a big first letter';
  return big.isEmpty ? null : 'with a big ${big.map((w) => w[0]).toSet().join(' and ')}';
}
