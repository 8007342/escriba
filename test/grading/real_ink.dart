/// Letters by the 20 writers nobody's templates or limits were made from
/// (`test/grading/data/uji/`, written by `tool/uji/import.dart`), and what is
/// needed to grade them as the app does.
library;

import 'dart:convert';
import 'dart:io';

import 'package:escriba/grading/grading.dart';

import '../../tool/uji/uji.dart';

List<UjiSample> heldOut() => [
  for (final j in jsonDecode(File('test/grading/data/uji/held_out.json').readAsStringSync()) as List)
    UjiSample(j['char'] as String, j['writer'] as String, j['session'] as int)
      ..strokes.addAll([
        for (final l in j['strokes'] as List)
          [for (var i = 0; i + 1 < (l as List).length; i += 2) P2((l[i] as int) / 100, (l[i + 1] as int) / 100)],
      ]),
];

LatinJudge realJudge() => LatinJudge.parse(File(LatinJudgeConfig.asset).readAsBytesSync().buffer.asByteData());

/// [s] in [frame]: the writers' x-height (5.2 mm) becomes Noto Sans's.
List<GradingStroke> inFrame(UjiSample s, GradingFrame frame) {
  final k = 0.536 / 5.2 * frame.unit;
  var t = 0;
  return [
    for (final l in s.strokes)
      GradingStroke([
        for (final p in l)
          GPoint(frame.box.centerX + (p.x - 6.8) * k, frame.baselineY + (p.y - 12.7) * k, tMicros: t += 8000),
      ]),
  ];
}

/// Right letters rejected and wrong letters accepted, counted per letter.
class InkRates {
  InkRates(this.name);
  final String name;
  int right = 0, rejected = 0, wrong = 0, accepted = 0;
  final Map<String, (int, int)> letters = {};

  void add(String written, String asked, bool legible) {
    if (written != asked) {
      wrong++;
      if (legible) accepted++;
      return;
    }
    right++;
    if (!legible) rejected++;
    final (no, n) = letters[written] ?? (0, 0);
    letters[written] = (no + (legible ? 0 : 1), n + 1);
  }

  double get rejectedShare => rejected / right;
  double get acceptedShare => wrong == 0 ? 0 : accepted / wrong;
  double shareOf(String l) => letters[l]!.$1 / letters[l]!.$2;

  /// As in docs/research/latin-recognition/measurements.txt.
  @override
  String toString() {
    final worst = letters.keys.toList()..sort((a, b) => shareOf(b).compareTo(shareOf(a)));
    return '${name.padRight(52)} right rejected ${(100 * rejectedShare).toStringAsFixed(1).padLeft(5)}% (n=$right)  '
        'wrong accepted ${(100 * acceptedShare).toStringAsFixed(2).padLeft(5)}% (n=$wrong)\n'
        '   ${worst.map((l) => '$l ${(100 * shareOf(l)).round()}').join(', ')}';
  }
}
