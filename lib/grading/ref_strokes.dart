import 'geometry/point.dart';
import 'geometry/polyline.dart';

/// One reference stroke: its median (centreline) in a 0..1 box, y down,
/// drawn from the first point to the last.
class RefStroke {
  const RefStroke(this.median, {this.mayMerge = false});

  final List<P2> median;

  /// The learner may join this stroke with the next one (Arabic joins,
  /// cursive connections) without a stroke-count error.
  final bool mayMerge;

  double get length => pathLength(median);
  P2 get start => median.first;
  P2 get end => median.last;
}

/// Reference strokes for one glyph (`assets/refs/<set>/<codepoint>.json`).
class RefGlyph {
  const RefGlyph({
    required this.glyph,
    required this.strokes,
    this.source = '',
    this.license = '',
    this.acceptedOrders = const [],
    this.space,
    this.thinEvidence = false,
    this.parts = const [0],
  });

  /// In a word: the index of the first stroke of each letter, or group of
  /// strokes written together.
  final List<int> parts;

  /// No source shows how this letter is written: its order follows the
  /// general rule.
  final bool thinEvidence;

  /// Parses the `escriba-ref` JSON shape written by `tool/refs/refs.lua`:
  /// `{glyph, source, license, space?, strokes:[{median:[[x,y],…], mayMerge?}], acceptedOrders:[[i,…],…]}`.
  factory RefGlyph.fromJson(Map<String, dynamic> j) => RefGlyph(
    glyph: j['glyph'] as String,
    source: (j['source'] as String?) ?? '',
    license: (j['license'] as String?) ?? '',
    space: j['space'] as String?,
    thinEvidence: j['evidence'] == 'general rule',
    parts: (j['parts'] as List?)?.cast<int>() ?? const [0],
    strokes: [
      for (final s in (j['strokes'] as List).cast<Map<String, dynamic>>())
        RefStroke(
          [
            for (final p in (s['median'] as List).cast<List>())
              P2((p[0] as num).toDouble(), (p[1] as num).toDouble()),
          ],
          mayMerge: (s['mayMerge'] as bool?) ?? false,
        ),
    ],
    acceptedOrders: [
      for (final o in ((j['acceptedOrders'] as List?) ?? const []).cast<List>()) o.cast<int>().toList(),
    ],
  );

  final String glyph;
  final List<RefStroke> strokes;
  final String source;
  final String license;

  /// Coordinate space of [strokes]: `'cell'` (0..1 of the full lesson box,
  /// e.g. Hangul fitted to Gowun Dodum) or `'em'` / null (0..1 of `frame.unit`).
  final String? space;

  /// True when medians live in 0..1 of the full lesson box rather than the em square.
  bool get isCellSpace => space == 'cell' || source.contains('hangul.lua');

  /// Alternative valid orders (permutations of stroke indices) besides the canonical 0..n-1.
  final List<List<int>> acceptedOrders;

  /// The canonical order first, then the accepted alternatives.
  List<List<int>> get allOrders => [
    List<int>.generate(strokes.length, (i) => i),
    ...acceptedOrders.where((o) => o.length == strokes.length),
  ];

  Map<String, Object> toJson() => {
    'glyph': glyph,
    'source': source,
    'license': license,
    'strokes': [
      for (final s in strokes)
        {
          'median': [
            for (final p in s.median) [p.x, p.y],
          ],
          if (s.mayMerge) 'mayMerge': true,
        },
    ],
    'acceptedOrders': acceptedOrders,
    if (parts.length > 1) 'parts': parts,
  };
}
