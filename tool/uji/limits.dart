/// Where the numbers of `ElasticConfig` come from:
///
///     dart run tool/uji/limits.dart ujipenchars2.txt
///
/// Only the 40 writers of the templates are read, each judged without their
/// own letters. The 20 held-out writers are for `real_ink_test.dart` alone.
library;

import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:escriba/grading/elastic.dart';
import 'package:escriba/grading/latin_judge.dart';

import 'import.dart' show inksOf, letters;
import 'uji.dart';

final _plain = letters.split('');
final _track = '$lettersàâáçéèêíìîñóòôúùûü'.split('');

/// One pair of a letter written and a letter asked.
typedef _Pair = ({String written, String asked, double distance, double ratio, bool? right});

Future<void> main(List<String> args) async {
  final writers = {for (final s in readUji(args.single)) if (!s.heldOut) s.writer}.toList();
  final pairs = <_Pair>[];
  const side = 8;
  for (var i = 0; i < writers.length; i += side) {
    final some = [for (final w in writers.skip(i).take(side)) Isolate.run(() => _judge(args.single, w))];
    for (final p in await Future.wait(some)) {
      pairs.addAll(p);
    }
  }
  String pct(Iterable<_Pair> of, bool Function(_Pair) f) => '${(100 * of.where(f).length / of.length).toStringAsFixed(2)}%';
  bool isPlain(_Pair p) => letters.contains(p.written) && letters.contains(p.asked);
  final right = [for (final p in pairs) if (isPlain(p) && p.written == p.asked) p]
    ..sort((a, b) => a.distance.compareTo(b.distance));
  final wrong = [for (final p in pairs) if (isPlain(p) && p.written != p.asked) p];
  stdout.writeln('${right.length} right letters, as written');
  for (final q in [0.5, 0.95, 0.98, 0.99]) {
    stdout.writeln('  ${(q * 100).round()}% are nearer than ${right[(right.length * q).floor()].distance.toStringAsFixed(3)}');
  }
  for (final r in [1.0, 1.1, 1.2, 1.3]) {
    bool ok(_Pair p) => p.ratio <= r && p.distance <= ElasticConfig.absolute;
    stdout.writeln('  within $r of the nearest: right rejected ${pct(right, (p) => !ok(p))}, wrong accepted ${pct(wrong, ok)}');
  }
  stdout.writeln('the judge, among ${_track.length} letters');
  for (final marked in [false, true]) {
    final of = [for (final p in pairs) if (letters.contains(p.written) != marked && p.right != null) p];
    final yes = of.where((p) => p.written == p.asked), no = of.where((p) => p.written != p.asked);
    stdout.writeln('  ${marked ? 'marked' : 'plain'}: right rejected ${pct(yes, (p) => !p.right!)} (n=${yes.length}), '
        'wrong accepted ${pct(no, (p) => p.right!)} (n=${no.length})');
  }
  final slips = <String, int>{};
  for (final p in pairs) {
    if (p.right != null && p.right != (p.written == p.asked)) {
      final k = p.written == p.asked ? '${p.written} refused' : '${p.written} as ${p.asked}';
      slips[k] = (slips[k] ?? 0) + 1;
    }
  }
  final most = slips.keys.toList()..sort((a, b) => slips[b]! - slips[a]!);
  stdout.writeln('  most often: ${most.take(50).map((k) => '$k ${slips[k]}').join(', ')}');
}

List<_Pair> _judge(String path, String writer) {
  final samples = [for (final s in readUji(path)) if (!s.heldOut) s];
  final inks = inksOf(samples.where((s) => s.writer != writer));
  final judge = LatinJudge.parse(LatinJudge.encode(inks).buffer.asByteData());
  final mine = [for (final s in samples) if (s.writer == writer) s];
  return [
    for (final s in [...mine, ...putTogether(mine)])
      if (_track.contains(s.char)) ..._pairs(s, inks, judge),
  ];
}

Iterable<_Pair> _pairs(UjiSample s, Map<String, List<ElasticInk>> inks, LatinJudge judge) {
  final ink = prepareElastic(s.strokes)!;
  final d = {
    for (final l in _plain) l: inks[l]!.fold(double.infinity, (m, t) => math.min(m, elasticDistance(ink, t, limit: m))),
  };
  final least = d.values.reduce(math.min);
  return [
    for (final l in _track)
      (
        written: s.char,
        asked: l,
        distance: d[l] ?? double.infinity,
        ratio: (d[l] ?? double.infinity) / least,
        right: judge.judge(s.strokes, l, competitors: _track)?.right,
      ),
  ];
}
