/// The file the pen bench writes (docs/pen-bench.md): what one person wrote,
/// as the device gave it, with what the app said of it then. Pure Dart.
///
/// It is a person's handwriting: it stays on their computer, and is never
/// committed (`/recordings/` is ignored by git).
library;

import 'dart:convert';

import '../ink/model.dart';

/// What the writer says of an attempt.
enum Said {
  /// They wrote what was asked.
  right,

  /// They did not: by mistake, or to test the app.
  wrong,
}

/// One thing asked and written.
class BenchRecord {
  BenchRecord({
    required this.asked,
    required this.track,
    required this.at,
    required this.frame,
    required this.surface,
    required this.strokes,
    this.lines = true,
    this.undone = 0,
    this.said,
    this.input = const {},
    this.result = const {},
  });

  final String asked, track;
  final DateTime at;

  /// The box as the app sets it, and the size of the whole writing surface.
  final LessonFrame frame;
  final (double, double) surface;

  /// The lines were shown.
  final bool lines;
  final List<InkStroke> strokes;

  /// Strokes taken back before the check.
  final int undone;
  final Said? said;

  /// What the browser said of the pen, and the rate the strokes came at.
  final Map<String, Object?> input;

  /// What the app of that day said ([benchResult]).
  final Map<String, Object?> result;

  bool get isWord => asked.runes.length > 1;

  BenchRecord saying(Said s) => BenchRecord(
    asked: asked,
    track: track,
    at: at,
    frame: frame,
    surface: surface,
    strokes: strokes,
    lines: lines,
    undone: undone,
    said: s,
    input: input,
    result: result,
  );

  Map<String, Object?> toJson() => {
    'asked': asked,
    'track': track,
    'at': at.toUtc().toIso8601String(),
    'said': said?.name,
    'lines': lines,
    'undone': undone,
    'frame': {for (final e in frame.toJson().entries) e.key: _round(e.value as double, 2)},
    'surface': [_round(surface.$1, 1), _round(surface.$2, 1)],
    'strokes': [
      for (final s in strokes)
        {
          'kind': s.kind.name,
          if (s.cancelled) 'cancelled': true,
          // x, y, milliseconds, pressure, tilt and azimuth in radians.
          'samples': [
            for (final p in s.samples)
              _short([_round(p.x, 2), _round(p.y, 2), _round(p.tMicros / 1000, 2), _round(p.pressure, 3), _round(p.tilt, 3), _round(p.azimuth, 3)]),
          ],
        },
    ],
    'input': input,
    'result': result,
  };

  factory BenchRecord.fromJson(Map<String, Object?> j) {
    double? at(List p, int i) => i < p.length ? (p[i] as num?)?.toDouble() : null;
    final surface = j['surface'] as List;
    return BenchRecord(
      asked: j['asked'] as String,
      track: j['track'] as String,
      at: DateTime.parse(j['at'] as String),
      said: Said.values.asNameMap()[j['said']],
      lines: j['lines'] != false,
      undone: (j['undone'] as num?)?.toInt() ?? 0,
      frame: LessonFrame.fromJson((j['frame'] as Map).cast<String, Object?>()),
      surface: ((surface[0] as num).toDouble(), (surface[1] as num).toDouble()),
      strokes: [
        for (final s in (j['strokes'] as List).cast<Map>())
          InkStroke(
            InkPointerKind.values.byName(s['kind'] as String),
            cancelled: s['cancelled'] == true,
            samples: [
              for (final p in (s['samples'] as List).cast<List>())
                InkSample(
                  x: at(p, 0)!,
                  y: at(p, 1)!,
                  tMicros: ((at(p, 2) ?? 0) * 1000).round(),
                  pressure: at(p, 3),
                  tilt: at(p, 4),
                  azimuth: at(p, 5),
                ),
            ],
          ),
      ],
      input: (j['input'] as Map?)?.cast<String, Object?>() ?? const {},
      result: (j['result'] as Map?)?.cast<String, Object?>() ?? const {},
    );
  }

  static double? _round(double? v, int digits) => v == null ? null : double.parse(v.toStringAsFixed(digits));

  /// Without the nulls at the end.
  static List<double?> _short(List<double?> v) {
    while (v.isNotEmpty && v.last == null) {
      v.removeLast();
    }
    return v;
  }
}

/// One sitting: the device, and everything written.
class BenchFile {
  const BenchFile({required this.device, required this.records});

  static const format = 'escriba-pen', version = 1;

  final Map<String, Object?> device;
  final List<BenchRecord> records;

  /// One record a line, so that a file can be looked into.
  String encode() {
    final out = StringBuffer('{"format":"$format","version":$version,"device":${jsonEncode(device)},"records":[');
    for (final (i, r) in records.indexed) {
      out.write('${i == 0 ? '' : ','}\n${jsonEncode(r.toJson())}');
    }
    out.write('\n]}\n');
    return '$out';
  }

  factory BenchFile.parse(String text) {
    final j = jsonDecode(text) as Map<String, Object?>;
    if (j['format'] != format) throw const FormatException('not a file of the pen bench');
    return BenchFile(
      device: (j['device'] as Map?)?.cast<String, Object?>() ?? const {},
      records: [for (final r in j['records'] as List) BenchRecord.fromJson((r as Map).cast<String, Object?>())],
    );
  }
}
