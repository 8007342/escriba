// Packed codec for ink: what storage persists and export emits.
//
// Layout (schema 1):
// - `samples`: Float32List, row-major, `stride` floats per sample row. The
//   channels are listed in `meta['channels']`; the first four are always
//   x, y, t, p. Optional channels follow: tilt, azimuth, buttons — present
//   only when some sample in the attempt carries them. Absent values are NaN.
// - `offsets`: Int32List of length strokes + 1. Stroke i owns sample rows
//   offsets[i] .. offsets[i+1]-1: first its hover rows, then its contact rows.
// - `meta`: JSON-safe map. `meta['strokes'][i]` holds the stroke's kind,
//   cancelled flag, hover row count and `t0`, the stroke's base time in µs.
//   The t channel stores `tMicros - t0` so float32 stays exact (to 1 µs) for
//   strokes up to ~16.7 s. Attempt metadata sits beside it.
//
// x, y, p, tilt and azimuth are float32: decoding returns them rounded to
// float32 precision. Times round-trip exactly.

import 'dart:typed_data';

import 'model.dart';

class PackedInk {
  const PackedInk({required this.samples, required this.offsets, required this.meta});

  final Float32List samples;
  final Int32List offsets;
  final Map<String, Object?> meta;

  int get strokeCount => offsets.isEmpty ? 0 : offsets.length - 1;
}

abstract final class InkCodec {
  static const schema = 1;
  static const _base = ['x', 'y', 't', 'p'];

  /// Packs [strokes] (with their hover samples) into typed arrays.
  static PackedInk packStrokes(List<InkStroke> strokes) {
    bool any(bool Function(InkSample) f) =>
        strokes.any((s) => s.hoverBefore.any(f) || s.samples.any(f));
    final channels = [
      ..._base,
      if (any((s) => s.tilt != null)) 'tilt',
      if (any((s) => s.azimuth != null)) 'azimuth',
      if (any((s) => s.buttons != 0)) 'buttons',
    ];
    final stride = channels.length;
    final iTilt = channels.indexOf('tilt');
    final iAz = channels.indexOf('azimuth');
    final iBtn = channels.indexOf('buttons');

    final rows = strokes.fold<int>(0, (a, s) => a + s.hoverBefore.length + s.samples.length);
    final data = Float32List(rows * stride);
    final offsets = Int32List(strokes.length + 1);
    final strokeMeta = <Map<String, Object?>>[];
    var row = 0;
    for (var i = 0; i < strokes.length; i++) {
      final s = strokes[i];
      offsets[i] = row;
      final all = [...s.hoverBefore, ...s.samples];
      final t0 = all.isEmpty ? 0 : all.first.tMicros;
      strokeMeta.add({
        'kind': s.kind.name,
        'cancelled': s.cancelled,
        'hover': s.hoverBefore.length,
        't0': t0,
      });
      for (final p in all) {
        final o = row * stride;
        data[o] = p.x;
        data[o + 1] = p.y;
        data[o + 2] = (p.tMicros - t0).toDouble();
        data[o + 3] = p.pressure ?? double.nan;
        if (iTilt >= 0) data[o + iTilt] = p.tilt ?? double.nan;
        if (iAz >= 0) data[o + iAz] = p.azimuth ?? double.nan;
        if (iBtn >= 0) data[o + iBtn] = p.buttons.toDouble();
        row++;
      }
    }
    offsets[strokes.length] = row;
    return PackedInk(samples: data, offsets: offsets, meta: {
      'schema': schema,
      'channels': channels,
      'stride': stride,
      'strokes': strokeMeta,
    });
  }

  /// Inverse of [packStrokes].
  static List<InkStroke> unpackStrokes(PackedInk packed) {
    final meta = packed.meta;
    final channels = (meta['channels'] as List).cast<String>();
    final stride = (meta['stride'] as num?)?.toInt() ?? channels.length;
    final iTilt = channels.indexOf('tilt');
    final iAz = channels.indexOf('azimuth');
    final iBtn = channels.indexOf('buttons');
    final strokeMeta = (meta['strokes'] as List).cast<Map>();
    final d = packed.samples;
    double? opt(int o, int i) {
      if (i < 0) return null;
      final v = d[o + i];
      return v.isNaN ? null : v;
    }

    final out = <InkStroke>[];
    for (var i = 0; i < packed.strokeCount; i++) {
      final m = strokeMeta[i];
      final t0 = (m['t0'] as num?)?.toInt() ?? 0;
      final hover = (m['hover'] as num?)?.toInt() ?? 0;
      final rows = <InkSample>[];
      for (var r = packed.offsets[i]; r < packed.offsets[i + 1]; r++) {
        final o = r * stride;
        rows.add(InkSample(
          x: d[o],
          y: d[o + 1],
          tMicros: t0 + d[o + 2].round(),
          pressure: opt(o, 3),
          tilt: opt(o, iTilt),
          azimuth: opt(o, iAz),
          buttons: iBtn < 0 ? 0 : d[o + iBtn].round(),
        ));
      }
      out.add(InkStroke(
        InkPointerKind.values.byName(m['kind'] as String),
        hoverBefore: rows.sublist(0, hover),
        samples: rows.sublist(hover),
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
