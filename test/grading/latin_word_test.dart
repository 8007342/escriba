import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:escriba/grading/grading.dart';
import 'package:escriba/grading/latin_word_config.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../tool/uji/print_words.dart';
import 'real_ink.dart';

/// The judge of Latin print words, on one held-out writer's letters. How
/// often it is right is `print_words_test.dart`'s to say.
void main() {
  ByteData dataOf(String asset) => File(asset).readAsBytesSync().buffer.asByteData();
  final judge = LatinWordJudge(realJudge(), LatinJudge.parse(dataOf(WordConfig.letters)), LetterNet.parse(dataOf(WordConfig.net)));
  final hands = handsOf(heldOut()).entries.toList();

  /// The first word a writer wrote that is read as [word].
  PrintWord read(String word) {
    for (final h in hands) {
      final w = printWord(word, h.key, h.value, math.Random(1));
      if (w != null && w.touching == 0 && judge.judge(w.strokes, word)?.answer == WordAnswer.right) return w;
    }
    throw StateError('nobody wrote $word');
  }

  test('a right word: every letter is read, and all the ink is shared out', () {
    final w = read('garden'), v = judge.judge(w.strokes, 'garden')!;
    expect([for (final l in v.letters) l.letter].join(), 'garden');
    expect(v.letters.every((l) => l.right && l.looksLike == null), isTrue);
    expect([for (final l in v.letters) ...l.ink].length, w.strokes.length);
  });

  test('one wrong letter: that one is named, with what it is instead', () {
    final v = judge.judge(read('garden').strokes, 'gasden')!;
    expect(v.answer, WordAnswer.wrong);
    expect([for (final l in v.letters) l.right], [true, true, false, true, true, true]);
    expect(v.letters[2].looksLike, 'r');
    expect(v.letters[2].ink, isNotEmpty);
    expect(v.nearest, 'garden');
  });

  test('a letter left out, one too many, another word, a scribble', () {
    final ink = read('garden').strokes;
    for (final asked in ['gardten', 'garen', 'window', 'g']) {
      expect(judge.judge(ink, asked)!.answer, WordAnswer.wrong, reason: asked);
    }
    final r = math.Random(3);
    for (var i = 0; i < 100; i++) {
      final scribble = [
        for (var s = 0; s <= i % 4; s++) [for (var p = 0; p < 15; p++) P2(s * 8 + r.nextDouble() * 12, r.nextDouble() * 8)],
      ];
      expect(judge.judge(scribble, 'cat')!.answer, isNot(WordAnswer.right));
    }
  });

  test('accents, capitals, signs and letters of their own are known', () {
    for (final w in ['éléphant', 'niño', 'garçon', 'straße', 'știință', 'đak', 'cœur', "l'eau", 'l’eau', 'Paris', 'NIÑO', 'tēōtl', 'šećer', 'arc-en-ciel', 'mãe']) {
      expect(judge.knows(w), isTrue, reason: w);
    }
    expect(judge.knows('łódź'), isFalse);
    expect(judge.judge(const [], 'cat'), isNull);
  });

  test('the size and place of the word do not matter', () {
    final w = read('water');
    for (final k in [0.1, 40.0]) {
      final v = judge.judge([for (final s in w.strokes) [for (final p in s) P2(p.x * k + 500, p.y * k - 300)]], 'water')!;
      expect(v.answer, WordAnswer.right);
    }
  });
}
