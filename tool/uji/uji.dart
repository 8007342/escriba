/// Reads the donors' file of UJI Pen Characters v2 (ujipenchars2.txt from
/// https://archive.ics.uci.edu/dataset/177, CC BY 4.0).
library;

import 'dart:io';

import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/latin_marks.dart';

class UjiSample {
  UjiSample(this.char, this.writer, this.session);
  final String char, writer;
  final int session;

  /// Millimetres from the top left of the writing box: the x-height line at
  /// 7.5, the baseline at 12.7.
  final List<List<P2>> strokes = [];

  /// One of the 20 writers the donors set apart for tests.
  bool get heldOut => writer.startsWith('tst');
}

List<UjiSample> readUji(String path) {
  final out = <UjiSample>[];
  for (final line in File(path).readAsLinesSync().map((l) => l.trim())) {
    if (line.startsWith('WORD ')) {
      final f = line.split(' '), dash = f[2].lastIndexOf('-');
      out.add(UjiSample(f[1], f[2].substring(0, dash), int.parse(f[2].substring(dash + 1))));
    } else if (line.startsWith('POINTS')) {
      final v = line.substring(line.indexOf('#') + 1).trim().split(RegExp(r'\s+')).map(int.parse).toList();
      final perMm = out.last.writer.contains('UPV') ? 152 : 100;
      final s = <P2>[];
      for (var i = 0; i + 1 < v.length; i += 2) {
        final p = P2(v[i] / perMm, v[i + 1] / perMm);
        if (s.isEmpty || s.last != p) s.add(p);
      }
      out.last.strokes.add(s);
    }
  }
  return out;
}

/// Marked letters the donors did not collect, put together from one writer's
/// own ink ([samples]): à è ì ò ù with the acute turned over, â ê î ô û with
/// the "<" stood on its feet, ç with the comma under a c.
List<UjiSample> putTogether(Iterable<UjiSample> samples) {
  final by = <(String, int), Map<String, UjiSample>>{};
  for (final s in samples) {
    (by[(s.writer, s.session)] ??= {})[s.char] = s;
  }
  final out = <UjiSample>[];
  Bounds box(Iterable<List<P2>> ink) => Bounds.of(ink.expand((s) => s))!;
  void add(UjiSample from, String char, List<List<P2>> ink) =>
      out.add(UjiSample(char, from.writer, from.session)..strokes.addAll(ink));

  for (final set in by.values) {
    for (final (acute, grave, circumflex) in const [('á', 'à', 'â'), ('é', 'è', 'ê'), ('í', 'ì', 'î'), ('ó', 'ò', 'ô'), ('ú', 'ù', 'û')]) {
      final s = set[acute], split = s == null ? null : splitMark(s.strokes);
      if (s == null || split == null) continue;
      final m = box(split.mark), b = box(split.body);
      add(s, grave, [...split.body, for (final l in split.mark) [for (final p in l) P2(2 * m.centerX - p.x, p.y)]]);
      final hat = set['<'];
      if (hat == null) continue;
      final h = box(hat.strokes), size = 0.45 * (b.width > b.height ? b.width : b.height);
      final k = size / h.height;
      add(s, circumflex, [
        ...split.body,
        for (final l in hat.strokes)
          [for (final p in l) P2(b.centerX - (p.y - h.centerY) * k, b.minY - 0.8 - (h.maxX - p.x) * k)],
      ]);
    }
    final c = set['c'], comma = set[','];
    if (c == null || comma == null) continue;
    final b = box(c.strokes), h = box(comma.strokes), k = 0.35 * b.height / (h.height > 0.2 ? h.height : 0.2);
    add(c, 'ç', [
      ...c.strokes,
      for (final l in comma.strokes) [for (final p in l) P2(b.centerX + (p.x - h.centerX) * k, b.maxY + 0.2 + (p.y - h.minY) * k)],
    ]);
  }
  return out;
}
