/// The English name a card's question uses for what is written: the language
/// for a word ("Russian"), the script for a letter ("Cyrillic"). The rest of
/// the question is English too.
library;

import '../content/content.dart' as content;

String askNameOf(content.Script script, {content.ContentPack? pack}) {
  final language = script is content.Track ? script.language?.names['en'] : null;
  final latin = script is content.Track && script.isLatin;
  final name = pack == null || latin
      ? language ?? script.name['en']
      : (script.packIds.length > 1 ? pack.name['en'] : pack.scriptName['en'] ?? script.name['en']);
  return (name ?? '').replaceFirst(RegExp(r' \(.*\)$'), '');
}
