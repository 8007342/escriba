import '../scribbles/model.dart' show ScribbleSentence;

/// A word explained beside a Scribbles sentence, for the regular cards.
class SentenceWord {
  const SentenceWord({required this.text, required this.meanings, required this.topics, this.sound = ''});

  final String text;
  final Map<String, String> meanings;
  final List<String> topics;

  /// In Latin letters; empty for a language written in them.
  final String sound;
}

/// The single words the writers explained beside [sentences], the easiest
/// sentences first.
///
/// Where the alphabet is another one ([needsSound]), only words whose sound is
/// certain: in kana, which say it themselves, or standing in the sentence as
/// they are, when its reading has as many words and joins no article or
/// preposition to it (ha-tanur).
List<SentenceWord> wordsOfSentences(List<ScribbleSentence> sentences, {required bool needsSound}) {
  final out = <String, SentenceWord>{};
  for (final s in [...sentences]..sort((a, b) => a.level.compareTo(b.level))) {
    List<String>? said, read;
    for (final w in s.words) {
      if (w.text.contains(RegExp(r'\s')) || out.containsKey(w.text)) continue;
      final meanings = {for (final e in w.meanings.entries) e.key: shortMeaning(e.value)};
      if (meanings.containsValue(null) || _kana.hasMatch(w.text) && w.text.length > _mostKana) continue;
      var sound = '';
      if (needsSound) {
        said ??= [for (final t in s.full.split(_gap)) ?_bare(t)];
        read ??= [for (final t in (s.reading ?? '').split(_gap)) ?_bare(t)];
        final at = said.length == read.length ? said.indexOf(w.text) : -1;
        sound = kanaSound(w.text, verb: w.meanings['en']?.startsWith('to ') ?? false) ??
            (at < 0 || !_latin.hasMatch(read[at]) ? '' : read[at].toLowerCase());
        if (sound.isEmpty) continue;
      }
      out[w.text] = SentenceWord(text: w.text, meanings: {for (final e in meanings.entries) e.key: e.value!}, topics: s.topics, sound: sound);
    }
  }
  return out.values.toList();
}

/// A card asks for a word by its meaning in one line, on a phone too: the
/// first senses of [meaning] that are still readable there, null when not even
/// the first is.
String? shortMeaning(String meaning) {
  String? out;
  for (final sense in meaning.split(_senses)) {
    final next = out == null ? sense : '$out, $sense';
    if (next.length > _longestMeaning) break;
    out = next;
  }
  return out;
}

const _longestMeaning = 24;

/// Commas outside brackets.
final _senses = RegExp(r',\s*(?![^(]*\))');

/// More kana than this get too small in the writing box of a phone.
const _mostKana = 5;
final _kana = RegExp(r'[\u3040-\u30ff]');
final _gap = RegExp(r'\s+');
final _latin = RegExp("^[\\p{Script=Latin}\\p{M}ʿʾʼ'’]+\$", unicode: true);
final _edge = RegExp(r'^[^\p{L}\p{M}]+|[^\p{L}\p{M}]+$', unicode: true);

/// [token] without what stands around it; null when nothing is left.
String? _bare(String token) {
  final t = token.replaceAll(_edge, '');
  return t.isEmpty ? null : t;
}

const _rows = {
  'a': 'あ', 'i': 'い', 'u': 'う', 'e': 'え', 'o': 'お', //
  'ka': 'か', 'ki': 'き', 'ku': 'く', 'ke': 'け', 'ko': 'こ', 'ga': 'が', 'gi': 'ぎ', 'gu': 'ぐ', 'ge': 'げ', 'go': 'ご', //
  'sa': 'さ', 'shi': 'し', 'su': 'す', 'se': 'せ', 'so': 'そ', 'za': 'ざ', 'ji': 'じ', 'zu': 'ず', 'ze': 'ぜ', 'zo': 'ぞ', //
  'ta': 'た', 'chi': 'ち', 'tsu': 'つ', 'te': 'て', 'to': 'と', 'da': 'だ', 'de': 'で', 'do': 'ど', //
  'na': 'な', 'ni': 'に', 'nu': 'ぬ', 'ne': 'ね', 'no': 'の', //
  'ha': 'は', 'hi': 'ひ', 'fu': 'ふ', 'he': 'へ', 'ho': 'ほ', 'ba': 'ば', 'bi': 'び', 'bu': 'ぶ', 'be': 'べ', 'bo': 'ぼ', //
  'pa': 'ぱ', 'pi': 'ぴ', 'pu': 'ぷ', 'pe': 'ぺ', 'po': 'ぽ', 'ma': 'ま', 'mi': 'み', 'mu': 'む', 'me': 'め', 'mo': 'も', //
  'ya': 'や', 'yu': 'ゆ', 'yo': 'よ', 'ra': 'ら', 'ri': 'り', 'ru': 'る', 're': 'れ', 'ro': 'ろ', 'wa': 'わ', 'n': 'ん',
};
final _romaji = {for (final e in _rows.entries) e.value: e.key};

/// The Hepburn reading of [text]; null when it is not all kana this knows.
/// A [verb] keeps the う it ends in (omou).
String? kanaSound(String text, {bool verb = false}) {
  final b = StringBuffer();
  var doubled = false;
  for (final r in text.runes) {
    // Katakana sounds like the hiragana 0x60 below it.
    final c = String.fromCharCode(r >= 0x30a1 && r <= 0x30f6 ? r - 0x60 : r);
    final so = b.toString();
    if (c == 'っ') {
      doubled = true;
      continue;
    }
    if (c == 'ー') {
      if (so.isEmpty) return null;
      b.write('\u0304');
      continue;
    }
    final small = const {'ゃ': 'a', 'ゅ': 'u', 'ょ': 'o'}[c];
    if (small != null) {
      if (!so.endsWith('i') || so.length < 2) return null;
      b.clear();
      final stem = so.substring(0, so.length - 1);
      b.write(stem.endsWith('sh') || stem.endsWith('ch') || stem.endsWith('j') ? '$stem$small' : '${stem}y$small');
      continue;
    }
    final sound = _romaji[c];
    if (sound == null) return null;
    if (doubled) b.write(sound.startsWith('ch') ? 't' : sound[0]);
    doubled = false;
    b.write(sound);
  }
  if (doubled || b.isEmpty) return null;
  var out = b.toString();
  final end = verb && out.endsWith('ou') ? 'ou' : '';
  out = out.substring(0, out.length - end.length);
  for (final e in const {'ou': 'ō', 'oo': 'ō', 'uu': 'ū', 'a\u0304': 'ā', 'i\u0304': 'ī', 'u\u0304': 'ū', 'e\u0304': 'ē', 'o\u0304': 'ō'}.entries) {
    out = out.replaceAll(e.key, e.value);
  }
  return '$out$end';
}
