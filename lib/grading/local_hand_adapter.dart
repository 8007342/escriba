/// Strictly local-only personal-hand prototype bank & opt-in CC0 anonymous
/// stroke exporter (zero automatic upload, zero personal IDs or timestamps).
library;

import 'dart:convert';
import 'dart:math' as math;

import 'input.dart';

/// One privacy-scrubbed, normalized handwriting prototype (`0..1` coordinates,
/// no timestamps, no user/device IDs).
class AnonymousStrokeSample {
  const AnonymousStrokeSample({
    required this.script,
    required this.targetGlyph,
    required this.strokes,
  });

  final String script;
  final String targetGlyph;

  /// Normalized `[x, y]` strokes in `0..1`.
  final List<List<List<double>>> strokes;

  Map<String, Object?> toCc0Json() => {
    'license': 'CC0-1.0',
    'script': script,
    'targetGlyph': targetGlyph,
    'strokes': strokes,
  };

  factory AnonymousStrokeSample.fromJson(Map<String, Object?> j) => AnonymousStrokeSample(
    script: j['script'] as String,
    targetGlyph: j['targetGlyph'] as String,
    strokes: [
      for (final st in (j['strokes'] as List? ?? const []))
        [
          for (final pt in (st as List))
            [(pt[0] as num).toDouble(), (pt[1] as num).toDouble()],
        ],
    ],
  );
}

/// Normalizes [strokes] into a `0..1` unit square with 4-decimal rounding and
/// drops all timestamps, pressure, and device identifiers.
List<List<List<double>>> normalizeAnonymousStrokes(List<GradingStroke> strokes) {
  var minX = double.infinity;
  var minY = double.infinity;
  var maxX = double.negativeInfinity;
  var maxY = double.negativeInfinity;
  for (final st in strokes) {
    for (final p in st.points) {
      if (p.x < minX) minX = p.x;
      if (p.y < minY) minY = p.y;
      if (p.x > maxX) maxX = p.x;
      if (p.y > maxY) maxY = p.y;
    }
  }
  if (!minX.isFinite) return const [];
  final span = math.max(math.max(maxX - minX, maxY - minY), 1e-4);
  double round4(double v) => (v * 10000).round() / 10000.0;
  return [
    for (final st in strokes)
      if (st.points.isNotEmpty)
        [
          for (final p in st.points)
            [round4((p.x - minX) / span), round4((p.y - minY) / span)],
        ],
  ];
}

/// Manages strictly on-device personal-hand prototypes and manual CC0 NDJSON
/// export. Never sends data over the network.
class LocalHandAdapter {
  LocalHandAdapter({this.maxSamples = 250});

  final int maxSamples;
  final List<AnonymousStrokeSample> _samples = [];

  List<AnonymousStrokeSample> get samples => List.unmodifiable(_samples);

  /// Records a legible personal-hand sample locally.
  void record({
    required String script,
    required String targetGlyph,
    required List<GradingStroke> strokes,
  }) {
    final norm = normalizeAnonymousStrokes(strokes);
    if (norm.isEmpty) return;
    _samples.add(AnonymousStrokeSample(
      script: script,
      targetGlyph: targetGlyph,
      strokes: norm,
    ));
    if (_samples.length > maxSamples) _samples.removeAt(0);
  }

  /// Exports all collected samples as privacy-scrubbed CC0-1.0 NDJSON (one
  /// JSON object per line containing ONLY `license`, `script`, `targetGlyph`,
  /// and normalized `strokes`).
  String exportCc0Ndjson() => _samples.map((s) => jsonEncode(s.toCc0Json())).join('\n');

  void clear() => _samples.clear();

  List<Map<String, Object?>> toJsonList() => [for (final s in _samples) s.toCc0Json()];

  void loadFromJsonList(List<Object?> raw) {
    _samples.clear();
    for (final item in raw) {
      if (item is Map) {
        try {
          _samples.add(AnonymousStrokeSample.fromJson(item.cast<String, Object?>()));
        } catch (_) {}
      }
    }
  }
}
