// Packed codec for ink: what storage persists and export emits.
//
// Layout (schema 1), matching lib/storage's StoredAttempt:
// - `samples`: Float32List, 4 floats per contact sample: x, y, t, p.
//   t is MILLISECONDS since the attempt's timeline origin (float32: exact to
//   1 µs only for the first ~4 s, ~7 µs at 60 s); p is NaN when absent.
// - `offsets`: Int32List of strokeCount + 1 sample indices (not floats);
//   stroke i covers samples offsets[i] .. offsets[i+1]-1.
// - `meta['ink']`: JSON-safe side data that does not fit the 4 floats:
//   per-stroke kind and cancelled flag, hover samples before each stroke
//   (flat [x, y, tMicros, ...]; hover pressure/tilt are not kept), and optional per-sample channels `tilt`,
//   `azimuth` (null = absent) and `buttons`, flat over all samples, present
//   only when some sample carries them.
//
// x, y, p, tilt and azimuth decode rounded to float32 precision; tMicros
// decodes rounded to the nearest microsecond of the float32 ms value.

import 'dart:typed_data';

import 'model.dart';

class PackedInk {
  const PackedInk({required this.samples, required this.offsets, required this.meta});

  /// x, y, tMs, p per sample (StoredAttempt.samples).
  final Float32List samples;

  /// StoredAttempt.strokeOffsets.
  final Int32List offsets;

  /// JSON-safe; ink side data under `meta['ink']`.
  final Map<String, Object?> meta;

  int get strokeCount => offsets.isEmpty ? 0 : offsets.length - 1;
}

abstract final class InkCodec {
  static const schema = 1;
  static const floatsPerSample = 4;

  static double _f32(double v) => (Float32List(1)..[0] = v)[0];

  /// Packs [strokes] (with their hover samples) into typed arrays.
  static PackedInk packStrokes(List<InkStroke> strokes) {
    final all = [for (final s in strokes) ...s.samples];
    final data = Float32List(all.length * floatsPerSample);
    final offsets = Int32List(strokes.length + 1);
    var row = 0;
    for (var i = 0; i < strokes.length; i++) {
      offsets[i] = row;
      for (final p in strokes[i].samples) {
        final o = row * floatsPerSample;
        data[o] = p.x;
        data[o + 1] = p.y;
        data[o + 2] = p.tMicros / 1000.0;
        data[o + 3] = p.pressure ?? double.nan;
        row++;
      }
    }
    offsets[strokes.length] = row;
    final ink = <String, Object?>{
      'schema': schema,
      'strokes': [
        for (final s in strokes)
          {
            'kind': s.kind.name,
            if (s.cancelled) 'cancelled': true,
            if (s.hoverBefore.isNotEmpty)
              'hover': [
                for (final h in s.hoverBefore) ...[_f32(h.x), _f32(h.y), h.tMicros],
              ],
          },
      ],
      if (all.any((s) => s.tilt != null)) 'tilt': [for (final s in all) s.tilt == null ? null : _f32(s.tilt!)],
      if (all.any((s) => s.azimuth != null))
        'azimuth': [for (final s in all) s.azimuth == null ? null : _f32(s.azimuth!)],
      if (all.any((s) => s.buttons != 0)) 'buttons': [for (final s in all) s.buttons],
    };
    return PackedInk(samples: data, offsets: offsets, meta: {'ink': ink});
  }

  /// Inverse of [packStrokes]. A `meta` without `ink` decodes every stroke
  /// as a pen stroke without side data.
  static List<InkStroke> unpackStrokes(PackedInk packed) {
    final ink = (packed.meta['ink'] as Map?)?.cast<String, Object?>() ?? const {};
    final strokeMeta = (ink['strokes'] as List?)?.cast<Map>() ?? const [];
    final tilt = ink['tilt'] as List?;
    final az = ink['azimuth'] as List?;
    final btn = ink['buttons'] as List?;
    double? opt(List? l, int r) => (l == null || l[r] == null) ? null : (l[r] as num).toDouble();
    final d = packed.samples;
    final out = <InkStroke>[];
    for (var i = 0; i < packed.strokeCount; i++) {
      final m = i < strokeMeta.length ? strokeMeta[i] : const {};
      final samples = <InkSample>[];
      for (var r = packed.offsets[i]; r < packed.offsets[i + 1]; r++) {
        final o = r * floatsPerSample;
        final p = d[o + 3];
        samples.add(InkSample(
          x: d[o],
          y: d[o + 1],
          tMicros: (d[o + 2] * 1000).round(),
          pressure: p.isNaN || p < 0 ? null : p,
          tilt: opt(tilt, r),
          azimuth: opt(az, r),
          buttons: btn == null ? 0 : (btn[r] as num).toInt(),
        ));
      }
      final h = (m['hover'] as List?) ?? const [];
      final hover = [
        for (var k = 0; k + 2 < h.length; k += 3)
          InkSample(x: (h[k] as num).toDouble(), y: (h[k + 1] as num).toDouble(), tMicros: (h[k + 2] as num).toInt()),
      ];
      out.add(InkStroke(
        InkPointerKind.values.byName((m['kind'] as String?) ?? 'pen'),
        samples: samples,
        hoverBefore: hover,
        cancelled: m['cancelled'] == true,
      ));
    }
    return out;
  }

  /// Packs a whole attempt: strokes as typed arrays, the rest in `meta`.
  static PackedInk encodeAttempt(Attempt a) {
    final p = packStrokes(a.strokes);
    return PackedInk(samples: p.samples, offsets: p.offsets, meta: {
      ...p.meta,
      'attemptSchema': Attempt.schema,
      ...attemptMetaToJson(a),
    });
  }

  static Attempt decodeAttempt(PackedInk p) => attemptFromMeta(p.meta, unpackStrokes(p));

  /// Attempt fields other than strokes, JSON-safe.
  static Map<String, Object?> attemptMetaToJson(Attempt a) => {
        'id': a.id,
        'itemId': a.itemId,
        'script': a.script,
        'styleId': a.styleId,
        'assistance': a.assistance.name,
        'presentedAt': a.presentedAt.toUtc().toIso8601String(),
        'originAt': a.originAt.toUtc().toIso8601String(),
        'frame': a.frame.toJson(),
        'caps': a.caps.toJson(),
        'undoLog': [for (final u in a.undoLog) u.toJson()],
      };

  static Attempt attemptFromMeta(Map<String, Object?> m, List<InkStroke> strokes) => Attempt(
        id: m['id'] as String,
        itemId: m['itemId'] as String,
        script: m['script'] as String,
        styleId: m['styleId'] as String,
        assistance: Assistance.values.byName(m['assistance'] as String),
        presentedAt: DateTime.parse(m['presentedAt'] as String),
        originAt: DateTime.parse(m['originAt'] as String),
        frame: LessonFrame.fromJson((m['frame'] as Map).cast<String, Object?>()),
        caps: DeviceCaps.fromJson((m['caps'] as Map).cast<String, Object?>()),
        strokes: strokes,
        undoLog: [
          for (final u in (m['undoLog'] as List? ?? const [])) UndoEvent.fromJson((u as Map).cast<String, Object?>())
        ],
      );

  /// Plain-JSON form for export (no typed arrays): meta plus
  /// `samples`/`offsets` as number lists (NaN written as null).
  static Map<String, Object?> attemptToJson(Attempt a) {
    final p = encodeAttempt(a);
    return {
      ...p.meta,
      'offsets': p.offsets.toList(),
      'samples': [for (final v in p.samples) v.isNaN ? null : v],
    };
  }

  static Attempt attemptFromJson(Map<String, Object?> j) {
    final samples = Float32List.fromList([
      for (final v in (j['samples'] as List)) v == null ? double.nan : (v as num).toDouble(),
    ]);
    final offsets = Int32List.fromList([for (final v in (j['offsets'] as List)) (v as num).toInt()]);
    final meta = Map<String, Object?>.of(j)
      ..remove('samples')
      ..remove('offsets');
    return decodeAttempt(PackedInk(samples: samples, offsets: offsets, meta: meta));
  }
}
