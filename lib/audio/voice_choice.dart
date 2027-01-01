/// Which voice reads a language.
library;

/// A voice as a browser lists it.
class BrowserVoice {
  const BrowserVoice({
    required this.name,
    required this.lang,
    this.local = true,
    this.uri = '',
    this.isDefault = false,
    this.handle,
  });

  final String name;
  final String lang;

  /// False: it speaks on a server, which would be sent the text.
  final bool local;
  final String uri;
  final bool isDefault;

  /// The browser's own object.
  final Object? handle;

  String get id => uri.isEmpty ? '$name|$lang' : '$uri|$lang';
}

/// [lang] as the usual tag: Android writes `ar_SA`, some engines `cmn-CN`
/// or `iw`. Cantonese is a language of its own here: it must not read
/// Mandarin, though browsers call it `zh-HK`.
String voiceTag(String lang) {
  final t = lang.toLowerCase().replaceAll('_', '-');
  if (t.startsWith('cmn')) return 'zh${t.substring(3)}';
  if (t.startsWith('iw')) return 'he${t.substring(2)}';
  if (t == 'zh-hk' || t == 'zh-mo' || t.startsWith('zh-hant-hk') || t.startsWith('zh-yue')) return 'yue-hk';
  return t;
}

String _primary(String tag) => tag.split('-').first;

/// How well a voice of [lang] suits [locales] (most wanted first): 0 is the
/// first of them; null when it speaks another language than the first.
int? regionRank(String lang, List<String> locales) {
  if (locales.isEmpty) return null;
  final have = voiceTag(lang), want = _primary(voiceTag(locales.first));
  if (_primary(have) != want) return null;
  for (final (i, l) in locales.indexed) {
    final tag = voiceTag(l);
    if (have == tag) return i;
    // `es-ES-x-abc`, but not a dialect such as `zh-CN-liaoning`; a bare
    // `es` in the list only says "any".
    if (tag.contains('-') && have.startsWith('$tag-x-')) return i;
  }
  return locales.length + (have.split('-').length > 2 ? 1 : 0);
}

enum VoiceQuality { premium, enhanced, natural, ordinary, compact, poor, never }

/// Apple's joke voices, as Chrome and Safari list them on a Mac.
const _jokes = {
  'albert', 'bad news', 'bahh', 'bells', 'boing', 'bubbles', 'cellos', 'deranged', 'good news', 'hysterical', 'jester', 'organ',
  'pipe organ', 'superstar', 'trinoids', 'whisper', 'wobble', 'zarvox',
};

/// Old, tinny voices: only when a language has no other.
const _poor = {'eddy', 'flo', 'grandma', 'grandpa', 'reed', 'rocko', 'sandy', 'shelley', 'fred', 'junior', 'kathy', 'ralph'};

final _enhanced = RegExp(r'enhanced|mejorad|amélior|erweitert|ottimizzat|aprimorad|улучшен|拡張|优化|增強|고품질');

VoiceQuality voiceQuality(BrowserVoice v) {
  final name = v.name.toLowerCase(), uri = v.uri.toLowerCase();
  final first = name.split(RegExp(r'\s*[(（]')).first.trim();
  if (_jokes.contains(first)) return VoiceQuality.never;
  if (uri.contains('eloquence') || _poor.contains(first)) return VoiceQuality.poor;
  if (name.contains('espeak') || uri.contains('espeak')) return VoiceQuality.poor;
  if (uri.contains('.premium.') || name.contains('premium')) return VoiceQuality.premium;
  if (uri.contains('.enhanced.') || _enhanced.hasMatch(name)) return VoiceQuality.enhanced;
  if (name.contains('natural') || name.contains('neural')) return VoiceQuality.natural;
  if (uri.contains('super-compact')) return VoiceQuality.compact;
  return VoiceQuality.ordinary;
}

/// The best of [voices] for [locales]; null when none may read them.
/// [skip]: ids of voices that failed. [online]: also voices that speak on a
/// server, each of them after every voice on the device.
BrowserVoice? chooseVoice(List<BrowserVoice> voices, List<String> locales, {Set<String> skip = const {}, bool online = false}) {
  BrowserVoice? best;
  var bestScore = 1 << 30;
  for (final v in voices) {
    if (skip.contains(v.id) || (!v.local && !online)) continue;
    final rank = regionRank(v.lang, locales);
    final quality = voiceQuality(v);
    if (rank == null || quality == VoiceQuality.never) continue;
    final score =
        (v.local ? 0 : 1000000) + (quality == VoiceQuality.poor ? 100000 : 0) + rank * 1000 + quality.index * 10 + (v.isDefault ? 0 : 1);
    if (score < bestScore) {
      bestScore = score;
      best = v;
    }
  }
  return best;
}
