import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/scribbles/library.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scribble_helpers.dart';

void main() {
  late ScribbleLibrary library;
  setUpAll(() => library = loadShippedLibrary());

  test('every drawing unpacks inside its box, in its inks', () {
    for (final a in library.art) {
      final layers = library.layers(a.id);
      expect(layers, isNotEmpty, reason: a.id);
      final box = Rect.fromLTWH(0, 0, a.width, a.height).inflate(math.max(a.width, a.height) * 0.05);
      for (final l in layers) {
        final b = l.path.getBounds();
        expect(b.isEmpty && l.pen == 0, isFalse, reason: a.id);
        expect(box.contains(b.topLeft) && box.contains(b.bottomRight), isTrue, reason: '${a.id} $b in $box');
        if (a.fullColour) expect(l.colour, isNotNull, reason: a.id);
      }
    }
  });

  /// Paths of M, L, H, V, C, S, Q and Z only, absolute and relative: enough to
  /// read a traced drawing again without the build step.
  Path? read(String svg) {
    if (RegExp(r'<(g|circle|ellipse|rect|line|poly)|transform=').hasMatch(svg)) return null;
    final all = Path();
    for (final m in RegExp(r'\bd="([^"]*)"').allMatches(svg)) {
      final t = [for (final x in RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)(?:e-?\d+)?').allMatches(m[1]!)) x[0]!];
      var i = 0, x = 0.0, y = 0.0, sx = 0.0, sy = 0.0, c = '', lead = Offset.zero;
      double n() => double.parse(t[i++]);
      while (i < t.length) {
        if (RegExp('[A-Za-z]').hasMatch(t[i])) c = t[i++];
        final r = c == c.toLowerCase(), ox = r ? x : 0.0, oy = r ? y : 0.0;
        final smooth = lead;
        lead = Offset.zero;
        switch (c.toUpperCase()) {
          case 'M':
            all.moveTo(sx = x = ox + n(), sy = y = oy + n());
            c = r ? 'l' : 'L';
          case 'L':
            all.lineTo(x = ox + n(), y = oy + n());
          case 'H':
            all.lineTo(x = ox + n(), y);
          case 'V':
            all.lineTo(x, y = oy + n());
          case 'C':
            final p = [for (var k = 0; k < 3; k++) Offset(ox + n(), oy + n())];
            all.cubicTo(p[0].dx, p[0].dy, p[1].dx, p[1].dy, x = p[2].dx, y = p[2].dy);
            lead = p[2] - p[1];
          case 'S':
            final a = Offset(x, y) + smooth;
            final p = [for (var k = 0; k < 2; k++) Offset(ox + n(), oy + n())];
            all.cubicTo(a.dx, a.dy, p[0].dx, p[0].dy, x = p[1].dx, y = p[1].dy);
            lead = p[1] - p[0];
          case 'Q':
            final p = [for (var k = 0; k < 2; k++) Offset(ox + n(), oy + n())];
            all.quadraticBezierTo(p[0].dx, p[0].dy, x = p[1].dx, y = p[1].dy);
          case 'Z':
            all.close();
            x = sx;
            y = sy;
          default:
            return null;
        }
      }
    }
    return all;
  }

  test("packed lines lie within a pixel of the artist's, at 700 px", () {
    var compared = 0;
    for (final a in library.art.where((a) => !a.fullColour)) {
      final svg = File('docs/research/scribbles/library/${a.id}.svg').readAsStringSync();
      final view = [for (final v in RegExp(r'viewBox="([^"]+)"').firstMatch(svg)![1]!.split(RegExp('[ ,]+'))) double.parse(v)];
      final own = read(svg);
      final layers = library.layers(a.id);
      if (own == null || layers.length != 1) continue;
      final k = 700 / math.max(view[2], view[3]), p = 700 / math.max(a.width, a.height);
      final mine = layers.single.path.computeMetrics().toList(), theirs = own.computeMetrics().toList();
      if (mine.length != theirs.length) continue;
      compared++;
      for (var i = 0; i < mine.length; i++) {
        for (final t in const [0.0, 0.31, 0.77]) {
          final m = mine[i].getTangentForOffset(mine[i].length * t)!.position * p;
          // The nearest point of the same stretch: rounded lengths add up
          // along a long line, and that is no fault.
          final whole = theirs[i].length;
          var near = double.infinity;
          for (var at = whole * (t - 0.02); at <= whole * (t + 0.02); at += 0.5 / k) {
            final o = (theirs[i].getTangentForOffset(at.clamp(0, whole))!.position - Offset(view[0], view[1])) * k;
            near = math.min(near, (m - o).distance);
          }
          expect(near, lessThan(1), reason: '${a.id}, line $i');
        }
      }
    }
    expect(compared, greaterThan(60));
  });

  test('only the drawings last used stay unpacked', () {
    final l = loadShippedLibrary();
    final first = l.layers(l.art.first.id);
    expect(identical(l.layers(l.art.first.id), first), isTrue);
    for (final a in l.art.skip(1).take(l.kept)) {
      l.layers(a.id);
    }
    expect(identical(l.layers(l.art.first.id), first), isFalse);
  });

  test('the download stays small', () {
    var disk = 0, sent = 0;
    for (final f in Directory('assets/scribbles').listSync().whereType<File>()) {
      final b = f.readAsBytesSync();
      disk += b.length;
      sent += gzip.encode(b).length;
    }
    // The small drawings came with r3-doodles: 0.35 MB, 0.2 MB sent.
    // The help with the sentences came with r4-content, for each pair of
    // languages: a learner loads one or two of its files (`help_test.dart`).
    // Then 3,900 further missing words and romaji for Japanese: 5.25 MB.
    // r4-plenty: about 600 sentences a language, two or three gaps each, and
    // romaji for Japanese: 6.8 MB, 2.9 MB sent. What one learner loads is
    // measured below.
    expect(disk, lessThan(7.2e6));
    expect(sent, lessThan(3.1e6));
  });

  test('what one learner loads stays small', () {
    // The sentences of the language and the help in one other. The largest is
    // Japanese with French: 672 KB, 264 KB sent.
    (int, int) size(File f) {
      final b = f.readAsBytesSync();
      return (b.length, gzip.encode(b).length);
    }

    final files = Directory('assets/scribbles').listSync().whereType<File>().toList();
    String name(File f) => f.uri.pathSegments.last;
    for (final lang in scribbleLangs) {
      final own = size(files.singleWhere((f) => name(f) == '$lang.json'));
      final help = [for (final f in files) if (RegExp('^$lang\\.[a-z]+\\.json\$').hasMatch(name(f))) size(f)];
      expect(help, isNotEmpty, reason: lang);
      expect(own.$1 + help.map((h) => h.$1).reduce(math.max), lessThan(700e3), reason: lang);
      expect(own.$2 + help.map((h) => h.$2).reduce(math.max), lessThan(280e3), reason: lang);
    }
  });

  test('every template has its place and every kind enough of them', () {
    final t = library.templates;
    expect(t.where((t) => t.detailed), hasLength(22));
    expect(t.where((t) => !t.detailed && t.id != 'plain').length, greaterThanOrEqualTo(30));
    expect(t.map((t) => t.id).toSet(), hasLength(t.length));
    for (final x in t) {
      expect(x.rows.where((r) => r.type == 'body'), hasLength(1), reason: x.id);
    }
  });
}
