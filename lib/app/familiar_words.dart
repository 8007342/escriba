import 'dart:math' as math;

/// How much a word sounds like one the learner already knows for the same
/// thing (0 to 1): музыка, "muzyka", to someone who knows "music" or
/// "música"; סוכר, "sukar", to someone who knows "sukkar".
///
/// [sound] is the word in Latin letters, [known] the words for it in the
/// languages the learner understands, in Latin letters too. As the meaning is
/// the same, a likeness is a shared word and not a false friend.
double familiarityOf(String sound, Iterable<String> known) {
  final a = _plain(sound);
  if (a.length < 2) return 0;
  var best = 0.0;
  for (final k in known) {
    // "yarn (wool)", "to eat"
    final b = _plain(k.replaceAll(RegExp(r'\([^)]*\)'), '').replaceFirst(RegExp(r'^to '), ''));
    if (b.length < 2) continue;
    var like = 1 - _distance(a, b) / math.max(a.length, b.length);
    final bones = _bones(a);
    if (bones.length >= 2 && bones == _bones(b)) like = math.max(like, 0.75);
    best = math.max(best, like);
  }
  return best;
}

const _marks = {
  'a': 'àáâãäåāăǎạ', 'e': 'èéêëēĕěẹə', 'i': 'ìíîïīĭǐịı', 'o': 'òóôõöōŏǒọø', 'u': 'ùúûüūŭǔụ', //
  'n': 'ñńṅṇň', 's': 'śšṣş', 't': 'ṭťţ', 'd': 'ḍďđ', 'h': 'ḥḫ', 'z': 'žẓżź', 'c': 'ćčç', 'r': 'ṛřṟ', 'l': 'ḷł', 'm': 'ṁṃ', 'y': 'ýÿ', 'g': 'ğġ', 'k': 'ḵ',
};

final Map<String, String> _bare = {
  for (final e in _marks.entries)
    for (final c in e.value.split('')) c: e.key,
};

/// The rough sound: marks off, letters that stand for one sound made one, and
/// those that languages swap (l and r, v and b) as well.
String _plain(String s) {
  var t = [for (final c in s.toLowerCase().split('')) _bare[c] ?? c].join().replaceAll(RegExp('[^a-z]'), '');
  for (final (from, to) in const [
    ('ph', 'f'), ('sch', 's'), ('sh', 's'), ('th', 't'), ('kh', 'h'), ('gh', 'g'), ('ck', 'k'), ('qu', 'k'), ('ts', 's'), ('x', 'ks'), //
    ('ce', 'se'), ('ci', 'si'), ('cy', 'si'), ('ch', 'c'), ('c', 'k'), ('q', 'k'), ('z', 's'), ('y', 'i'), ('j', 'i'), ('w', 'v'), ('v', 'b'), ('r', 'l'),
  ]) {
    t = t.replaceAll(from, to);
  }
  return t.replaceAllMapped(RegExp(r'(.)\1+'), (m) => m[1]!);
}

String _bones(String s) => s.replaceAll(RegExp('[aeiou]'), '');

int _distance(String a, String b) {
  var row = [for (var j = 0; j <= b.length; j++) j];
  for (var i = 1; i <= a.length; i++) {
    final next = [i];
    for (var j = 1; j <= b.length; j++) {
      next.add(math.min(math.min(next[j - 1], row[j]) + 1, row[j - 1] + (a[i - 1] == b[j - 1] ? 0 : 1)));
    }
    row = next;
  }
  return row.last;
}
