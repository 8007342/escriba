import 'dart:convert';
import 'dart:math' as math;

import '../storage/records.dart';
import 'stamp.dart';

/// One unit that is never mixed with another: the one changed last wins,
/// whole. [value] is null when it was removed.
class Shared {
  const Shared(this.stamp, this.value);

  final Stamp stamp;
  final Map<String, Object?>? value;

  Shared merge(Shared o) {
    final c = stamp.compareTo(o.stamp);
    if (c != 0) return c > 0 ? this : o;
    // The same stamp twice: a device restored from the backup of another.
    return stableText(value).compareTo(stableText(o.value)) >= 0 ? this : o;
  }

  Map<String, Object?> toJson() => {'at': stamp.toJson(), 'value': value};

  factory Shared.fromJson(Map j) =>
      Shared(Stamp.fromJson(j['at']), (j['value'] as Map?)?.cast<String, Object?>());
}

/// A letter's or word's state. Its best beauty only grows, so it is the one
/// field taken from either side.
class SharedItem {
  const SharedItem(this.state, {this.bestBeauty});

  factory SharedItem.of(Stamp stamp, Map<String, Object?> state) =>
      SharedItem(Shared(stamp, state), bestBeauty: (state[_beauty] as num?)?.toDouble());

  static const _beauty = 'bestBeauty';

  final Shared state;
  final double? bestBeauty;

  SharedItem merge(SharedItem o) {
    final a = bestBeauty, b = o.bestBeauty;
    return SharedItem(state.merge(o.state), bestBeauty: a == null ? b : (b == null ? a : math.max(a, b)));
  }

  /// The state to store on the device.
  Map<String, Object?>? get value {
    final v = state.value;
    return v == null || bestBeauty == null ? v : {...v, _beauty: bestBeauty};
  }

  Map<String, Object?> toJson() => {...state.toJson(), _beauty: ?bestBeauty};

  factory SharedItem.fromJson(Map j) =>
      SharedItem(Shared.fromJson(j), bestBeauty: (j[_beauty] as num?)?.toDouble());
}

/// The time of an item's last answer, for a state from before the stamps
/// (D1): being updated last must not make old practice new.
Stamp firstStamp(Map<String, Object?> state, String device) {
  var last = 0;
  void at(Object? v) {
    final t = v is String ? DateTime.tryParse(v)?.millisecondsSinceEpoch : null;
    if (t != null && t > last) last = t;
  }

  for (final r in state['recent'] as List? ?? const []) {
    at((r as Map)['at']);
  }
  if (last == 0) at((state['card'] as Map?)?['lastReview']);
  return Stamp(last, 0, device);
}

/// What is shared of an answer. Only the facts named here leave the device:
/// never strokes, samples or anything drawn.
Map<String, Object?> sharedAnswer(StoredAttempt a) {
  final m = a.meta, read = m['assessment'];
  return {
    'item': a.itemId,
    'at': a.createdAt.toUtc().toIso8601String(),
    'level': ?_as<String>(m['assistance']),
    'legible': ?(read is Map ? _as<bool>(read['legible']) : null),
    'ms': ?_as<num>(m['durationMs']),
    'expectedMs': ?_as<num>(m['expectedMs']),
    if (m['retry'] == true) 'retry': true,
  };
}

T? _as<T>(Object? v) => v is T ? v : null;

/// A newer version of the app wrote this. It is to be left alone: neither
/// read nor written over.
class NewerFormat implements Exception {
  const NewerFormat(this.version);

  final Object? version;

  @override
  String toString() => 'NewerFormat($version)';
}

/// Everything that devices share. [merge] gives the same result in whatever
/// order and however often devices meet.
class SharedProgress {
  const SharedProgress({
    this.generation = Stamp.zero,
    this.items = const {},
    this.proficiency = const {},
    this.languages,
    this.days = const {},
    this.answers = const {},
  });

  /// Progress after "erase everything": all that is older is dropped, on
  /// every device.
  const SharedProgress.erased(Stamp at) : this(generation: at);

  static const version = 1;

  final Stamp generation;
  final Map<String, SharedItem> items;
  final Map<String, Shared> proficiency;
  final Shared? languages;

  /// Practice days, `yyyy-mm-dd`.
  final Set<String> days;

  /// [sharedAnswer]s by an id that is unique among all devices.
  final Map<String, Map<String, Object?>> answers;

  SharedProgress merge(SharedProgress o) {
    final c = generation.compareTo(o.generation);
    if (c != 0) return c > 0 ? this : o;
    final l = languages, m = o.languages;
    return SharedProgress(
      generation: generation,
      items: _unite(items, o.items, (a, b) => a.merge(b)),
      proficiency: _unite(proficiency, o.proficiency, (a, b) => a.merge(b)),
      languages: l == null ? m : (m == null ? l : l.merge(m)),
      days: {...days, ...o.days},
      answers: _unite(answers, o.answers, (a, b) => stableText(a).compareTo(stableText(b)) >= 0 ? a : b),
    );
  }

  Map<String, Object?> toJson() => {
        'v': version,
        'generation': generation.toJson(),
        'items': {for (final e in items.entries) e.key: e.value.toJson()},
        'proficiency': {for (final e in proficiency.entries) e.key: e.value.toJson()},
        'languages': ?languages?.toJson(),
        'days': days.toList()..sort(),
        'answers': answers,
      };

  /// Throws [NewerFormat].
  factory SharedProgress.fromJson(Map j) {
    final v = j['v'];
    if (v is! int || v > version) throw NewerFormat(v);
    return SharedProgress(
        generation: Stamp.fromJson(j['generation']),
        items: {for (final e in (j['items'] as Map).entries) '${e.key}': SharedItem.fromJson(e.value as Map)},
        proficiency: {for (final e in (j['proficiency'] as Map).entries) '${e.key}': Shared.fromJson(e.value as Map)},
        languages: j['languages'] == null ? null : Shared.fromJson(j['languages'] as Map),
        days: {...(j['days'] as List).cast<String>()},
        answers: {for (final e in (j['answers'] as Map).entries) '${e.key}': (e.value as Map).cast<String, Object?>()},
      );
  }
}

Map<String, V> _unite<V>(Map<String, V> a, Map<String, V> b, V Function(V, V) both) {
  final out = Map.of(a);
  for (final e in b.entries) {
    final mine = out[e.key];
    out[e.key] = mine == null ? e.value : both(mine, e.value);
  }
  return out;
}

/// JSON with its keys in order, so that equal content is equal text.
String stableText(Object? v) => jsonEncode(_sorted(v));

Object? _sorted(Object? v) => switch (v) {
      Map() => {for (final k in v.keys.cast<String>().toList()..sort()) k: _sorted(v[k])},
      List() => [for (final e in v) _sorted(e)],
      _ => v,
    };
