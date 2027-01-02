/// Big and small letters (`r4-capitals`): which two are one letter, and which
/// of them can be told apart by more than their size. Pure Dart.
library;

import 'latin_marks.dart';

/// [letter] in its other case (null: it has none, or not one letter).
String? turnedCase(String letter) {
  final small = letter.toLowerCase(), big = letter.toUpperCase();
  final o = letter == small ? big : small;
  return o == letter || o.runes.length != 1 || letter.runes.length != 1 ? null : o;
}

bool isBig(String letter) => letter != letter.toLowerCase();

/// Letters whose two cases differ in size or place alone.
const _alike =
    'ckopsuvwxyzœ' //
    'вгджзийклмнопрстуфхцчшщъыьэюяєђћіїјљњѓќѕџ' //
    'θικοπρτφχψς';

const _greekMarks = {'ό': 'ο', 'ί': 'ι', 'ϊ': 'ι', 'ΐ': 'ι', 'ύ': 'υ', 'ϋ': 'υ', 'ά': 'α', 'έ': 'ε', 'ή': 'η', 'ώ': 'ω'};

/// Whether the two cases of [letter] are two shapes, and not one in two sizes.
bool twoShapes(String letter) {
  if (turnedCase(letter) == null) return false;
  final small = letter.toLowerCase();
  return !_alike.contains(markedLetter(small)?.base ?? _greekMarks[small] ?? small);
}

/// The other case of a [letter] written by itself, where it is no letter of
/// its own: a big I is a small l (null: none).
String? turnedAlone(String letter) => const {'i', 'і', 'ι'}.contains(letter) ? null : turnedCase(letter);

/// [word] small, with a big first letter, and all big, without [word] itself:
/// how else somebody may write it.
List<String> inOtherCases(String word) {
  final small = word.toLowerCase(), big = word.toUpperCase();
  if (small == big || small.length != word.length || big.length != word.length) return const [];
  final first = big.substring(0, 1) + small.substring(1);
  return {small, first, big}.difference({word}).toList();
}

/// The places (spaces not counted) where [written] has the other case of
/// [asked] and that can be seen.
List<int> otherCases(String asked, String written) {
  final a = asked.replaceAll(' ', ''), w = written.replaceAll(' ', '');
  if (a.length != w.length) return const [];
  return [
    for (var i = 0; i < a.length; i++)
      if (a[i] != w[i] && turnedCase(a[i]) == w[i] && twoShapes(a[i])) i,
  ];
}
