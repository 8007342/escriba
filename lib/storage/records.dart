/// Stored record types (pure Dart).
library;

import 'dart:convert';
import 'dart:typed_data';

import '../content/catalog.dart' show DefaultSelection;

/// Current storage schema version. Bump it together with an upgrade step in
/// `IdbRepository` and, if the profile shape changes, [Profile.migrateJson].
const int storageSchemaVersion = 2;

enum AgeBand { adult, child }

/// Baseline handwriting speed from the calibration task.
class Baseline {
  const Baseline({this.lettersPerMinute, this.secondsPerStroke});
  final double? lettersPerMinute;
  final double? secondsPerStroke;

  Map<String, Object?> toJson() => {'lettersPerMinute': lettersPerMinute, 'secondsPerStroke': secondsPerStroke};

  static Baseline? fromJson(Object? v) {
    if (v is! Map) return null;
    return Baseline(
      lettersPerMinute: (v['lettersPerMinute'] as num?)?.toDouble(),
      secondsPerStroke: (v['secondsPerStroke'] as num?)?.toDouble(),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Baseline && other.lettersPerMinute == lettersPerMinute && other.secondsPerStroke == secondsPerStroke;

  @override
  int get hashCode => Object.hash(lettersPerMinute, secondsPerStroke);
}

/// The learner profile (a single record).
class Profile {
  const Profile({
    this.schemaVersion = storageSchemaVersion,
    required this.knownLanguages,
    required this.targetScripts,
    this.ageBand = AgeBand.adult,
    this.baseline,
    this.interests = const [],
    this.settings = const {},
  });

  /// First-run defaults: en/fr/es known, the eight default targets, adult.
  factory Profile.defaults() => const Profile(
        knownLanguages: DefaultSelection.knownLanguages,
        targetScripts: DefaultSelection.targetScripts,
        interests: ['people_family', 'food', 'home', 'body_health', 'nature', 'animals', 'colors_shapes', 'numbers_math', 'time_calendar', 'travel_places', 'work', 'school_science', 'feelings', 'clothing', 'weather', 'actions', 'gardening', 'crochet_knitting', 'cooking', 'music', 'sports', 'astronomy', 'chemistry', 'physics', 'biology', 'countries', 'business', 'technology', 'money_shopping', 'art_books', 'holidays', 'sea'],
      );

  final int schemaVersion;

  /// BCP 47 tags of the languages the learner understands: any row of the
  /// language table. Tags the catalog does not know are kept and ignored.
  final List<String> knownLanguages;

  /// Track ids being learned (arab, hans, hant, cyrl, jpan, hebr, deva,
  /// hang, latn-en, latn-fr, latn-es). Unknown ids are kept and ignored.
  final List<String> targetScripts;
  final AgeBand ageBand;

  /// Null until calibration has run.
  final Baseline? baseline;

  /// Interest domain ids (from the domains pack).
  final List<String> interests;

  /// Free-form JSON settings (touch writing, calligraphy feedback, ...).
  final Map<String, Object?> settings;

  static const _unset = Object();

  Profile copyWith({
    List<String>? knownLanguages,
    List<String>? targetScripts,
    AgeBand? ageBand,
    Object? baseline = _unset,
    List<String>? interests,
    Map<String, Object?>? settings,
  }) =>
      Profile(
        schemaVersion: schemaVersion,
        knownLanguages: knownLanguages ?? this.knownLanguages,
        targetScripts: targetScripts ?? this.targetScripts,
        ageBand: ageBand ?? this.ageBand,
        baseline: identical(baseline, _unset) ? this.baseline : baseline as Baseline?,
        interests: interests ?? this.interests,
        settings: settings ?? this.settings,
      );

  Map<String, Object?> toJson() => {
        'schemaVersion': schemaVersion,
        'knownLanguages': knownLanguages,
        'targetScripts': targetScripts,
        'ageBand': ageBand.name,
        'baseline': baseline?.toJson(),
        'interests': interests,
        'settings': settings,
      };

  /// Migration hook for older profile records; returns a current-version map.
  static Map<String, Object?> migrateJson(Map<String, Object?> json) {
    final v = (json['schemaVersion'] as int?) ?? 0;
    final out = Map<String, Object?>.of(json);
    // v0 -> v1: no stored v0 exists; fill defaults for missing fields.
    if (v < 1) {
      out['knownLanguages'] ??= DefaultSelection.knownLanguages;
      out['targetScripts'] ??= DefaultSelection.targetScripts;
      out['ageBand'] ??= AgeBand.adult.name;
    }
    out['schemaVersion'] = storageSchemaVersion;
    return out;
  }

  factory Profile.fromJson(Map<String, Object?> raw) {
    final json = migrateJson(raw);
    List<String> strs(Object? v, List<String> d) => v is List ? v.cast<String>().toList() : d;
    return Profile(
      schemaVersion: json['schemaVersion'] as int,
      knownLanguages: strs(json['knownLanguages'], DefaultSelection.knownLanguages),
      targetScripts: strs(json['targetScripts'], DefaultSelection.targetScripts),
      ageBand: AgeBand.values.firstWhere((a) => a.name == json['ageBand'], orElse: () => AgeBand.adult),
      baseline: Baseline.fromJson(json['baseline']),
      interests: strs(json['interests'], const []),
      settings: json['settings'] is Map ? (json['settings'] as Map).cast<String, Object?>() : const {},
    );
  }

  @override
  bool operator ==(Object other) => other is Profile && jsonEncode(toJson()) == jsonEncode(other.toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// One stored attempt: metadata JSON plus packed raw ink.
///
/// [samples] holds 4 floats per sample: x, y, t, p (t in milliseconds since
/// the attempt started, so float32 keeps sub-millisecond precision; p is
/// NaN or negative when pressure is absent: the ink codec decides).
/// [strokeOffsets] has strokeCount + 1 entries: stroke i covers samples
/// `strokeOffsets[i] .. strokeOffsets[i+1]` (sample indices, not floats).
class StoredAttempt {
  StoredAttempt({
    this.id,
    required this.itemId,
    required this.createdAt,
    this.meta = const {},
    Float32List? samples,
    Int32List? strokeOffsets,
  })  : samples = samples ?? Float32List(0),
        strokeOffsets = strokeOffsets ?? Int32List.fromList(const [0]) {
    if (this.samples.length % 4 != 0) {
      throw ArgumentError.value(this.samples.length, 'samples', 'length must be a multiple of 4 (x, y, t, p)');
    }
  }

  /// Assigned by the repository on insert.
  final int? id;

  /// Canonical catalog item id.
  final String itemId;
  final DateTime createdAt;

  /// Free-form JSON (mode, grade, scores, device caps, grader version, ...).
  final Map<String, Object?> meta;
  final Float32List samples;
  final Int32List strokeOffsets;

  static const int floatsPerSample = 4;

  int get sampleCount => samples.length ~/ floatsPerSample;
  int get strokeCount => strokeOffsets.isEmpty ? 0 : strokeOffsets.length - 1;

  /// The floats of stroke [i] (a view, 4 per sample).
  Float32List strokeSamples(int i) => Float32List.sublistView(
      samples, strokeOffsets[i] * floatsPerSample, strokeOffsets[i + 1] * floatsPerSample);

  /// Builds an attempt from per-stroke float lists (each x,y,t,p...).
  factory StoredAttempt.fromStrokes({
    int? id,
    required String itemId,
    required DateTime createdAt,
    Map<String, Object?> meta = const {},
    required List<List<double>> strokes,
  }) {
    final offsets = <int>[0];
    final all = <double>[];
    for (final s in strokes) {
      all.addAll(s);
      offsets.add(all.length ~/ floatsPerSample);
    }
    return StoredAttempt(
      id: id,
      itemId: itemId,
      createdAt: createdAt,
      meta: meta,
      samples: Float32List.fromList(all),
      strokeOffsets: Int32List.fromList(offsets),
    );
  }

  StoredAttempt withId(int newId) => StoredAttempt(
      id: newId, itemId: itemId, createdAt: createdAt, meta: meta, samples: samples, strokeOffsets: strokeOffsets);

  /// Portable JSON (little-endian bytes, base64).
  Map<String, Object?> toJson() => {
        'id': id,
        'itemId': itemId,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'meta': meta,
        'samples': base64Encode(_le32(samples.length, (b, i) => b.setFloat32(i * 4, samples[i], Endian.little))),
        'strokeOffsets': strokeOffsets.toList(),
      };

  factory StoredAttempt.fromJson(Map<String, Object?> json) {
    final bytes = base64Decode(json['samples'] as String? ?? '');
    final bd = ByteData.sublistView(bytes);
    final samples = Float32List(bytes.length ~/ 4);
    for (var i = 0; i < samples.length; i++) {
      samples[i] = bd.getFloat32(i * 4, Endian.little);
    }
    return StoredAttempt(
      id: json['id'] as int?,
      itemId: json['itemId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      meta: (json['meta'] as Map?)?.cast<String, Object?>() ?? const {},
      samples: samples,
      strokeOffsets: Int32List.fromList((json['strokeOffsets'] as List? ?? const [0]).cast<int>()),
    );
  }

  static Uint8List _le32(int n, void Function(ByteData, int) put) {
    final b = ByteData(n * 4);
    for (var i = 0; i < n; i++) {
      put(b, i);
    }
    return b.buffer.asUint8List();
  }
}
