/// A small classifier of Latin letters, trained by `tool/uji/train.dart` on
/// the same letters the elastic judge compares with (openspec change
/// `r2-latin-words`). Pure Dart.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'elastic.dart';
import 'geometry/geometry.dart';

class LetterNet {
  LetterNet(this.names, this.hidden, this.first, this.second);

  /// The letters it tells apart, a code unit each; [marked] is any letter with
  /// a mark, [junk] none.
  final String names;
  static const junk = '\u0000', marked = '\u0001';

  /// Units of the middle layer, and the weights to it and from it: per unit
  /// the bias, then one for each input.
  final int hidden;
  final Float64List first, second;

  static const points = 20, cells = 5, ways = 4, inputs = points * 4 + 4 + cells * cells * ways;

  /// What the net is shown of an ink: its line as one, how wide it is for its
  /// height, how many strokes it has, and, whatever the order of these, how
  /// much of it runs which way in each cell of a grid.
  static Float64List look(ElasticInk ink, List<List<P2>> strokes) {
    final x = Float64List(inputs);
    const step = ElasticConfig.points ~/ points;
    for (var i = 0; i < points; i++) {
      for (var c = 0; c < 4; c++) {
        x[i * 4 + c] = ink[(i * step + (i >= points ~/ 2 ? step - 1 : 0)) * 4 + c] * (c < 2 ? 2 : 1);
      }
    }
    final b = Bounds.of(strokes.expand((s) => s))!;
    final m = math.max(math.max(b.width, b.height), 1e-6);
    x[points * 4] = math.log((b.width + 0.05 * m) / (b.height + 0.05 * m));
    for (var n = 1; n <= 3; n++) {
      if (strokes.length == n || n == 3 && strokes.length > 3) x[points * 4 + n] = 1;
    }
    _spread(x, points * 4 + 4, strokes, b, m);
    return x;
  }

  static void _spread(Float64List x, int from, List<List<P2>> strokes, Bounds b, double m) {
    double scale(double side) => side > 0.15 * m ? 1 / math.sqrt(side * m) : 1 / m;
    final sx = scale(b.width) * (cells - 1), sy = scale(b.height) * (cells - 1);
    const middle = (cells - 1) / 2;
    for (final s in strokes) {
      for (var i = 1; i < s.length; i++) {
        final dx = (s[i].x - s[i - 1].x) * sx, dy = (s[i].y - s[i - 1].y) * sy;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d < 1e-9) continue;
        // Up and down are one way; between two ways it counts for both.
        final a = (math.atan2(dy, dx) / math.pi + 1) * ways, w = a.floor(), part = a - w;
        final steps = (d / 0.25).ceil();
        for (var t = 0; t < steps; t++) {
          final k = (t + 0.5) / steps;
          final cx = ((s[i - 1].x - b.centerX) * sx + dx * k + middle).clamp(0.0, cells - 1.001);
          final cy = ((s[i - 1].y - b.centerY) * sy + dy * k + middle).clamp(0.0, cells - 1.001);
          final c = cx.floor(), r = cy.floor(), u = cx - c, v = cy - r, ink = d / steps;
          for (final (cell, share) in [(r * cells + c, (1 - u) * (1 - v)), (r * cells + c + 1, u * (1 - v)), ((r + 1) * cells + c, (1 - u) * v), ((r + 1) * cells + c + 1, u * v)]) {
            x[from + cell * ways + w % ways] += ink * share * (1 - part);
            x[from + cell * ways + (w + 1) % ways] += ink * share * part;
          }
        }
      }
    }
    for (var i = from; i < x.length; i++) {
      x[i] = math.sqrt(x[i]);
    }
  }

  /// How strongly each of [names] is seen in what [look] gave.
  Float64List read(Float64List x, [Float64List? middle]) {
    final h = middle ?? Float64List(hidden);
    var w = 0;
    for (var j = 0; j < hidden; j++) {
      var s = first[w++];
      for (var i = 0; i < inputs; i++) {
        s += first[w++] * x[i];
      }
      h[j] = s > 0 ? s : 0.05 * s;
    }
    final out = Float64List(names.length);
    w = 0;
    for (var k = 0; k < out.length; k++) {
      var s = second[w++];
      for (var j = 0; j < hidden; j++) {
        s += second[w++] * h[j];
      }
      out[k] = s;
    }
    return out;
  }

  static const _magic = 0x45534E31;

  /// The file: a magic number, the letters, the units, and per layer its
  /// largest weight in thousandths and the weights as signed bytes of it.
  Uint8List encode() {
    final out = BytesBuilder();
    void u16(int v) => out.add([v >> 8 & 255, v & 255]);
    u16(_magic >> 16);
    u16(_magic & 0xffff);
    out.addByte(names.length);
    names.codeUnits.forEach(u16);
    u16(hidden);
    for (final layer in [first, second]) {
      final row = layer.length ~/ (identical(layer, first) ? hidden : names.length);
      for (var at = 0; at < layer.length; at += row) {
        var most = 1e-3;
        for (var i = 0; i < row; i++) {
          most = math.max(most, layer[at + i].abs());
        }
        final unit = (most * 1000).ceil();
        u16(unit);
        for (var i = 0; i < row; i++) {
          out.addByte((layer[at + i] * 1000 / unit * 127).round() & 255);
        }
      }
    }
    return out.toBytes();
  }

  factory LetterNet.parse(ByteData d) {
    if (d.getUint32(0) != _magic) throw const FormatException('not a letter net');
    final n = d.getUint8(4), names = String.fromCharCodes([for (var i = 0; i < n; i++) d.getUint16(5 + 2 * i)]);
    var at = 5 + 2 * n;
    final hidden = d.getUint16(at);
    at += 2;
    Float64List layer(int rows, int row) {
      final out = Float64List(rows * row);
      for (var r = 0; r < rows; r++) {
        final unit = d.getUint16(at) / 1000 / 127;
        at += 2;
        for (var i = 0; i < row; i++) {
          out[r * row + i] = d.getInt8(at++) * unit;
        }
      }
      return out;
    }

    return LetterNet(names, hidden, layer(hidden, inputs + 1), layer(n, hidden + 1));
  }
}
