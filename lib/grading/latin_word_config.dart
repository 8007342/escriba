/// The numbers of the word judge, chosen by `tool/uji/words.dart` on the
/// writers of the templates.
library;

abstract final class WordConfig {
  /// Off: Latin words are judged against the model font only, as before.
  static const enabled = true;

  /// More letters than those of `latn-uji.bin`, and the net that tells them
  /// all apart; both written by `tool/uji/words.dart`.
  static const letters = 'assets/grading/latn-uji-words.bin', net = 'assets/grading/latn-net.bin';

  static const plain = ['a', 'b', 'c', 'd', 'e', 'f', 'g', 'h', 'i', 'j', 'k', 'l', 'm', 'n', 'o', 'p', 'q', 'r', 's', 't', 'u', 'v', 'w', 'x', 'y', 'z'];

  /// Inks of a letter compared in full after the coarse look.
  static const looks = 4;
  static const farthest = 0.4;

  /// Parts of one letter lie no farther apart, and one letter is no wider, in
  /// heights of an x.
  static const split = 0.35, widest = 2.6;

  /// Most pieces of one letter.
  static const pieces = 10;

  static const perDistance = 15.0, perNet = 1.1, mostNet = 10.0, ruledOut = 6.0, perPlace = 0.4, mostPlace = 6.0, most = 25.0;
  static const noDot = 2.0, noMark = 3.5, notThisMark = 3.5, oneMore = -3.0, oneLess = 5.0, link = 0.5, cut = 1.0;
  static const cutFrom = 0.9, reach = 2.0;
  static const rivals = 8;

  /// What a letter in the case that was not asked costs: at the start of a
  /// word, big inside it, and a big I there. And by how much the other case
  /// must be nearer to be named; and how near two small letters must be to
  /// the ink of a big one to be meant (`r4-capitals`).
  static const caseCost = 0.5, caseInside = 2.5, caseOfI = 5.0, caseSure = 4.0, caseTwice = 2.0;

  static const rightMargin = 2.5, rightMean = 6.5, rightWorst = 13.0;
  static const wrongMargin = 5.0, wrongMean = 9.0, wrongWorst = 17.0;

  /// Top and bottom of each letter over the line, in heights of an x, each
  /// with how much people differ.
  static const places = <String, (double, double, double, double)>{
    "'": (1.35, 0.27, 0.94, 0.28),
    '-': (0.56, 0.15, 0.50, 0.15),
    'A': (1.22, 0.24, 0.04, 0.14),
    'B': (1.19, 0.17, 0.03, 0.13),
    'C': (1.07, 0.22, 0.13, 0.13),
    'D': (1.12, 0.22, 0.03, 0.14),
    'E': (1.13, 0.20, 0.06, 0.13),
    'F': (1.13, 0.23, 0.05, 0.14),
    'G': (1.13, 0.21, 0.09, 0.14),
    'H': (1.16, 0.25, 0.08, 0.13),
    'I': (1.13, 0.22, 0.06, 0.12),
    'J': (1.15, 0.28, 0.02, 0.13),
    'K': (1.12, 0.26, 0.05, 0.13),
    'L': (1.05, 0.20, 0.01, 0.14),
    'M': (1.09, 0.22, 0.04, 0.12),
    'N': (1.09, 0.18, 0.11, 0.14),
    'O': (0.96, 0.22, 0.11, 0.14),
    'P': (1.12, 0.21, 0.08, 0.13),
    'Q': (1.05, 0.21, 0.01, 0.14),
    'R': (1.15, 0.24, 0.05, 0.12),
    'S': (1.09, 0.26, 0.05, 0.13),
    'T': (1.09, 0.22, 0.09, 0.14),
    'U': (1.04, 0.21, 0.12, 0.14),
    'V': (1.08, 0.20, 0.05, 0.12),
    'W': (1.06, 0.21, 0.04, 0.15),
    'X': (1.08, 0.25, -0.00, 0.14),
    'Y': (1.11, 0.20, -0.05, 0.17),
    'Z': (1.10, 0.20, 0.05, 0.13),
    'a': (0.91, 0.14, 0.06, 0.14),
    'b': (1.45, 0.16, 0.01, 0.13),
    'c': (0.80, 0.11, 0.03, 0.14),
    'd': (1.43, 0.14, 0.02, 0.13),
    'e': (0.78, 0.12, -0.01, 0.12),
    'f': (1.41, 0.19, -0.68, 0.28),
    'g': (0.76, 0.11, -0.74, 0.13),
    'h': (1.51, 0.14, 0.02, 0.13),
    'j': (0.72, 0.15, -0.70, 0.13),
    'k': (1.24, 0.23, -0.04, 0.13),
    'l': (1.41, 0.15, -0.05, 0.14),
    'm': (0.72, 0.13, 0.01, 0.14),
    'n': (0.72, 0.12, 0.06, 0.12),
    'o': (0.75, 0.12, 0.07, 0.13),
    'p': (0.73, 0.13, -0.52, 0.17),
    'q': (0.73, 0.12, -0.64, 0.17),
    'r': (0.75, 0.12, 0.04, 0.11),
    's': (0.79, 0.12, -0.01, 0.13),
    't': (1.36, 0.19, 0.05, 0.14),
    'u': (0.74, 0.12, 0.06, 0.11),
    'v': (0.77, 0.11, 0.04, 0.11),
    'w': (0.75, 0.14, 0.02, 0.12),
    'x': (0.82, 0.13, -0.00, 0.12),
    'y': (0.74, 0.15, -0.63, 0.19),
    'z': (0.84, 0.11, 0.00, 0.10),
    'ß': (1.08, 0.20, -0.02, 0.14),
    'æ': (0.92, 0.14, -0.04, 0.10),
    'đ': (1.43, 0.14, 0.02, 0.13),
    'ı': (0.76, 0.13, 0.07, 0.11),
    'œ': (0.81, 0.10, -0.02, 0.10),
  };
}
