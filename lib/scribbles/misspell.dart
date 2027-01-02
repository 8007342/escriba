/// The mistakes people really make when they spell a language, for the notes
/// that strike one out (`r2-scribbles` D6): letters that sound alike, silent
/// and double letters, forgotten accents, characters that look alike.
library;

/// One mistake: [right] is taken for [wrong].
typedef _Slip = (String right, String wrong);

/// By language, the most typical first; each is applied at one place of a word.
const Map<String, List<_Slip>> _slips = {
  'en': [
    (r'(?<=[a-z])ie(?=[a-z])', 'ei'),
    (r'(?<=[a-z])ei(?=[a-z])', 'ie'),
    (r'^kn', 'n'),
    (r'^wr', 'r'),
    (r'(?<=[a-z])ght', 'gt'),
    (r'(?<=[a-z])tion$', 'sion'),
    (r'(?<=[a-z])ph', 'f'),
    (r'^ph', 'f'),
    (r'(?<=[a-z])mb$', 'm'),
    (r'^wh(?=[ae])', 'w'),
    (r'(?<=[a-z])ea(?=[a-z])', 'ee'),
    (r'(?<=[a-z])ee(?=[a-z])', 'ea'),
    (r'(?<=[a-z])ll(?=[a-z])', 'l'),
    (r'(?<=[a-z])rr(?=[a-z])', 'r'),
    (r'(?<=[a-z])tt(?=[a-z])', 't'),
    (r'(?<=[a-z])pp(?=[a-z])', 'p'),
    (r'(?<=[a-z])mm(?=[a-z])', 'm'),
    (r'(?<=[a-z])nn(?=[a-z])', 'n'),
    (r'(?<=[a-z])ff(?=[a-z])', 'f'),
    (r'(?<=[a-z])dd(?=[a-z])', 'd'),
    (r'(?<=[a-z]{2})or$', 'er'),
    (r'(?<=[a-z])ou(?=[a-z])', 'ow'),
    (r'(?<=[a-z])ai(?=[a-z])', 'ay'),
    (r'(?<=[a-z]{2})le$', 'el'),
    (r'(?<=[a-z]{4}[tvsr])e$', ''),
  ],
  'es': [
    (r'^h', ''),
    (r'(?<=[a-záéíóúñ])b(?=[aeiouáéíóúlr])', 'v'),
    (r'v', 'b'),
    (r'll', 'y'),
    (r'(?<=[a-záéíóú])y(?=[aeiou])', 'll'),
    (r'g(?=[eiéí])', 'j'),
    (r'j(?=[eiéí])', 'g'),
    (r'z(?=[aouáóú])', 's'),
    (r'c(?=[eiéí])', 's'),
    (r'(?<=[aeiou])rr(?=[aeiou])', 'r'),
    (r'^b', 'v'),
    (r'á', 'a'),
    (r'é', 'e'),
    (r'í', 'i'),
    (r'ó', 'o'),
    (r'ú', 'u'),
    (r'(?<=[aeiou])s(?=[ei])', 'c'),
  ],
  'fr': [
    (r'eau', 'au'),
    (r'ph', 'f'),
    (r'(?<=[a-zé])nn(?=[a-zé])', 'n'),
    (r'(?<=[a-zé])mm(?=[a-zé])', 'm'),
    (r'(?<=[a-hj-zé])ll(?=[aeouéè])', 'l'),
    (r'(?<=[a-zé])tt(?=[a-zé])', 't'),
    (r'(?<=[a-zé])rr(?=[a-zé])', 'r'),
    (r'(?<=[a-zé])pp(?=[a-zé])', 'p'),
    (r'(?<=[aeiouéè])ss(?=[aeiouéè])', 's'),
    (r'ç', 'c'),
    (r'ê', 'è'),
    (r'è', 'é'),
    (r'é(?=[a-z]{2})', 'e'),
    (r'(?<=[a-z]{2})é$', 'er'),
    (r'(?<=[a-zé]{3})er$', 'é'),
    (r'â', 'a'),
    (r'î', 'i'),
    (r'ô', 'o'),
    (r'û', 'u'),
    (r'(?<=[a-z])en(?=[tdcs])', 'an'),
    (r'(?<=[a-z])an(?=[tdcg])', 'en'),
    (r'^h(?=[aeiouéèô])', ''),
    (r'(?<=[a-zé]{2}[aeiouéèn])t$', ''),
    (r'(?<=[a-z])ai(?=[a-mo-z])(?!ll)', 'è'),
  ],
  'ar': [
    (r'ة$', 'ه'),
    (r'^أ', 'ا'),
    (r'^إ', 'ا'),
    (r'(?<=.)أ', 'ا'),
    (r'(?<=.)ئ(?=.)', 'ي'),
    (r'(?<=.)ؤ(?=.)', 'و'),
    (r'ى$', 'ا'),
    (r'(?<=.)ي$', 'ى'),
    (r'ض', 'ظ'),
    (r'ظ', 'ض'),
    (r'ذ', 'د'),
    (r'ث', 'ت'),
    (r'(?<=.)اء$', 'ا'),
  ],
  'he': [
    (r'(?<=.)ט', 'ת'),
    (r'^ט', 'ת'),
    (r'(?<=.)ת(?=.)', 'ט'),
    (r'(?<=.)כ(?=.)', 'ח'),
    (r'(?<=.)ח(?=.)', 'כ'),
    (r'(?<=.)ע(?=.)', 'א'),
    (r'(?<=.)א(?=.)', 'ע'),
    (r'ק', 'כ'),
    (r'(?<=.)ב(?=.)', 'ו'),
    (r'ה$', 'א'),
    (r'(?<=.)יי(?=.)', 'י'),
    (r'(?<=.)ס(?=.)', 'ש'),
  ],
  'ja': [
    (r'(?<=[ぁ-ゖ])っ(?=[ぁ-ゖ])', ''),
    (r'(?<=[ァ-ヺ])ッ(?=[ァ-ヺ])', ''),
    (r'(?<=[ァ-ヺ])ー', ''),
    (r'(?<=[こそとのほもよろごぞどぼぽょ])う', 'お'),
    (r'(?<=[くすつぬふむゆるぐずづぶぷゅ])う', ''),
    (r'シ', 'ツ'),
    (r'ツ', 'シ'),
    (r'ソ', 'ン'),
    (r'(?<=.)ン', 'ソ'),
    (r'ぬ', 'め'),
    (r'(?<=.)め', 'ぬ'),
    // Not at the end: that would be an order (たべろ).
    (r'(?<=.)る(?=.)', 'ろ'),
    (r'ね', 'れ'),
    (r'わ', 'ね'),
    (r'(?<=.)さ', 'き'),
    (r'(?<=.)じ', 'ぢ'),
    (r'(?<=.)ず', 'づ'),
    (r'(?<=.)が', 'か'),
    (r'(?<=.)ば', 'は'),
    (r'(?<=.)で', 'て'),
    (r'(?<=.)ク', 'ワ'),
    (r'末', '未'),
    (r'未', '末'),
    (r'土', '士'),
    (r'待', '持'),
    (r'持', '待'),
    (r'休', '体'),
    (r'体', '休'),
    (r'牛', '午'),
    (r'午', '牛'),
    (r'白', '日'),
    (r'石', '右'),
    (r'右', '石'),
    (r'氷', '水'),
    (r'鳥', '烏'),
    (r'間', '問'),
    (r'問', '間'),
    (r'開', '閉'),
    (r'千', '干'),
    (r'天', '夫'),
    (r'矢', '失'),
    (r'入', '人'),
    (r'人', '入'),
    (r'目', '日'),
    // The one sound with two spellings, a letter that looks like another, the
    // marks of a voiced letter forgotten, a tail too short (新い).
    (r'じ', 'ぢ'),
    (r'ず', 'づ'),
    (r'(?<=[一-龥])しい', 'い'),
    (r'れ', 'ね'),
    (r'わ(?=.)', 'ね'),
    (r'(?<=.)ど', 'と'),
    (r'(?<=.)だ', 'た'),
    (r'(?<=.)が', 'か'),
    (r'(?<=.)ぶ', 'ふ'),
    (r'(?<=.)び', 'ひ'),
  ],
};

/// Nothing that holds one of these is ever written, in any language's list.
/// Whole words for those that also stand inside harmless ones.
final Map<String, (RegExp inside, Set<String> whole)> _rude = {
  'en': (
    RegExp('fuck|shit|cunt|cock|dick|piss|puss|tits|slut|whor|hore|bitch|fag|nig|penis|penus|vagin|anus|rape|porn|bast[ae]rd|damn|crap|sex|bum|cum|nazi|retard|dyke|spic|kik|twat|wank'),
    {'ass', 'arse', 'hoe', 'ho', 'tit', 'fat', 'gay', 'hell', 'fart', 'pee', 'poo', 'pis', 'dam', 'sit', 'but', 'dum', 'kil', 'kill', 'hel', 'suk', 'turd', 'die'},
  ),
  'es': (
    RegExp('put[aoe]|mierd|miérd|coñ|cojo|cojer|coger|coje|joder|culo|culi|pene|verg|berg|polla|poya|poyo|pija|pich[aoe]|chinga|cabr[oó]n|marica|zorr|sorra|zora|teta|pend[ei]j|huev|uev|guev|cag|caca|mear|pedo|follar|foyar|sexo|cono'),
    {'ano', 'anos', 'pito', 'meo', 'pis', 'pajas', 'paja', 'pajero', 'orto', 'cola', 'bolas', 'bola', 'tonto', 'gay', 'negro', 'moro', 'pena', 'peo', 'raja', 'cajeta', 'concha', 'conchas'},
  ),
  'fr': (
    RegExp(r'merd|put[ea]|puta|bite|bitt|couil|chatte|chate|salop|encul|nique|nike|foutr|conn[aei]|conar|cona|cone|pédé|péd|pute|bais[eé]|bèse|bèz|bordel|cul[oe]?t?$|zob|nègr|negr|branl|chier|chié|pénis|penis|anus|sexe|seins?'),
    {'con', 'cons', 'cul', 'pd', 'queue', 'pet', 'pisse', 'pise', 'pis', 'caca', 'pine', 'gland', 'baisser', 'baiser', 'trou', 'verge', 'sale', 'nain', 'chien', 'chienne', 'chiene', 'rapé', 'viol'},
  ),
  'ar': (
    RegExp('طيز|تيز|نيك|شرمو|قحب|عاهر|خرا|زبي|لوطي|منيو|عرص|سكس|حيوان'),
    {'كس', 'الكس', 'كسي', 'زب', 'الزب', 'خول', 'كلب', 'الكلب', 'حمار', 'الحمار', 'بول', 'بز', 'بزاز', 'فرج'},
  ),
  'he': (
    RegExp('זין|אונן|משגל|שכור|שיכור|נאצ|זיון|זונ|שרמוט|כוס|קוס|תחת|טחת|חרא|כרא|חרה|קקי|ככי|כקי|קכי|ציצי|דפק|דפוק|מניא|מזדי|פות|שתן|סקס|שקס|הומו|כושי|קושי|מוות|רצח'),
    {'גז', 'פין', 'אנס', 'מת', 'מתה', 'מט', 'שד', 'שדיים'},
  ),
  'ko': (
    RegExp('시발|씨발|씨팔|시팔|병신|븅신|새끼|세끼|좆|좃|보지|자지|섹스|섹쓰|지랄|똥|씹|젖|창녀|창년|미친|죽|게새|개새|엿먹|후장|고자|변태'),
    {'년', '놈', '좀', '갈보', '빙신', '씨', '게자식', '개자식'},
  ),
  'ja': (
    RegExp('しぬ|ちんこ|ちんぽ|ちんち|チンコ|チンポ|チンチ|まんこ|マンコ|うんこ|うんち|ウンコ|ウンチ|しね|死|ころす|殺|ばか|バカ|あほ|アホ|くそ|クソ|おっぱい|けつ|ケツ|しり|尻|えっち|エッチ|セックス|せっくす|きんたま|レイプ|れいぷ|ぶす|ブス|でぶ|デブ|くさい|ちび|チビ|おなら|しっこ|はげ|ハゲ|きちがい|ころし'),
    {'いく', 'いぬき', 'かんこ', 'はか'},
  ),
};

/// Korean: what sounds alike, one jamo of a syllable for another (vowels by
/// their number, then finals).
const _vowels = [(1, 5), (5, 1), (10, 11), (11, 10), (15, 11), (3, 7), (7, 5)];
const _finals = [(20, 19), (6, 4), (15, 8), (9, 1), (11, 8), (18, 17), (2, 1), (26, 17), (23, 22), (25, 19), (24, 1), (22, 19), (27, 19)];

/// Syllables that the shipped Korean font (a subset) cannot draw; a test finds
/// those the shipped words need.
const _undrawn = '갓깍깟꺽끈널넛넹놉놋늣떼뚤랏릅멥벡뻬삿샌섹셍쇄쌋얏엥왠잇쩨찻쳉탤텍헷헹홰';

Iterable<String> _jamoOff(String word) sync* {
  final all = word.runes.toList();
  for (final (list, step, count) in const [(_finals, 1, 28), (_vowels, 28, 21)]) {
    for (final (from, to) in list) {
      final at = all.indexWhere((c) => c >= 0xAC00 && c <= 0xD7A3 && (c - 0xAC00) ~/ step % count == from);
      if (at < 0) continue;
      final other = all[at] + (to - from) * step;
      if (!_undrawn.contains(String.fromCharCode(other))) yield String.fromCharCodes([...all]..[at] = other);
    }
  }
}

final _compiled = {
  for (final e in _slips.entries)
    e.key: [for (final (from, to) in e.value) (RegExp(from, unicode: true), to)],
};

bool isRude(String lang, String text) {
  final rude = _rude[lang];
  if (rude == null) return false;
  final low = text.toLowerCase();
  return rude.$1.hasMatch(low) || low.split(RegExp(r"[\s'’]")).any(rude.$2.contains);
}

/// The ways [text], a word or a few, is easily misspelt in [lang], the most
/// typical first: one mistake each, never rude, and none for a language
/// without a list.
List<String> mistakesOf(String lang, String text) {
  // A name begins with a capital; the mistake is not in it.
  final out = <String>{};
  // The mistake is in the longest word: nobody misspells "to".
  final words = text.split(' ');
  if (words.length > 3) return const [];
  final at = words.indexed.reduce((a, b) => b.$2.length > a.$2.length ? b : a).$1;
  final word = words[at];
  final least = lang == 'ja' || lang == 'ko' ? 2 : 4;
  if (word.runes.length < least) return const [];
  if (lang == 'ko') {
    for (final wrong in _jamoOff(word)) {
      final whole = ([...words]..[at] = wrong).join(' ');
      if (!isRude(lang, whole)) out.add(whole);
    }
  }
  for (final (from, to) in _compiled[lang] ?? const <(RegExp, String)>[]) {
    final m = from.firstMatch(word);
    if (m == null) continue;
    final wrong = word.replaceRange(m.start, m.end, to);
    if (wrong.runes.length < least - 1 || wrong == word) continue;
    final whole = ([...words]..[at] = wrong).join(' ');
    if (!isRude(lang, whole)) out.add(whole);
  }
  return out.toList();
}
