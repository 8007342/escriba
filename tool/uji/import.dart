/// Writes the letters of UJI Pen Characters v2 for the app and its tests:
///
///     dart run tool/uji/import.dart ujipenchars2.txt
///
/// * `assets/grading/latn-uji.bin`: a to z by the 40 writers the donors call
///   "trn", plus the app's own stroke demos (what a learner copies);
/// * `test/grading/data/uji/held_out.json`: letters by the other 20 writers.
///   They are never shipped, and never used to choose anything.
///
/// The data: https://archive.ics.uci.edu/dataset/177, CC BY 4.0.
library;

import 'dart:convert';
import 'dart:io';

import 'package:escriba/grading/elastic.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/latin_judge.dart';
import 'package:escriba/grading/latin_marks.dart';

import 'uji.dart';

const letters = 'abcdefghijklmnopqrstuvwxyz';

/// Also held out: the marked letters, and what other marks are put together
/// from (a comma under a letter, an arrowhead over it).
const extra = 'áéíóúüñ,<';

/// The inks of the shipped file, from [samples].
Map<String, List<ElasticInk>> inksOf(Iterable<UjiSample> samples) {
  final inks = {for (final l in letters.split('')) l: <ElasticInk>[]};
  final dotless = inks[LatinJudge.dotless] = [];
  for (final s in samples) {
    if (s.char.length != 1 || !letters.contains(s.char)) continue;
    inks[s.char]!.add(prepareElastic(s.strokes)!);
    if (s.char == 'i') {
      final split = splitMark(s.strokes);
      if (split != null) dotless.add(prepareElastic(split.body)!);
    }
  }
  for (final l in letters.split('')) {
    final j = jsonDecode(File('assets/refs/latn/${l.codeUnitAt(0).toRadixString(16).padLeft(4, '0')}.json').readAsStringSync());
    inks[l]!.add(
      prepareElastic([
        for (final s in j['strokes']) [for (final p in s['median']) P2((p[0] as num).toDouble(), (p[1] as num).toDouble())],
      ])!,
    );
  }
  return inks;
}

void main(List<String> args) {
  final samples = readUji(args.single);
  final inks = inksOf(samples.where((s) => !s.heldOut));
  final bin = File('assets/grading/latn-uji.bin')..createSync(recursive: true);
  bin.writeAsBytesSync(LatinJudge.encode(inks));

  final held = [
    for (final s in samples)
      if (s.heldOut && s.char.length == 1 && '$letters$extra'.contains(s.char))
        jsonEncode({
          'char': s.char,
          'writer': s.writer,
          'session': s.session,
          'strokes': [
            for (final l in s.strokes) [for (final p in l) ...[(p.x * 100).round(), (p.y * 100).round()]],
          ],
        }),
  ];
  File('test/grading/data/uji/held_out.json')
    ..createSync(recursive: true)
    ..writeAsStringSync('[\n${held.join(',\n')}\n]\n');
  stdout.writeln('${inks.values.fold(0, (n, l) => n + l.length)} inks in ${bin.lengthSync()} bytes; ${held.length} held out');
}
