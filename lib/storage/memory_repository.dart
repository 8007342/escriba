/// In-memory [Repository] for tests and as a fallback.
library;

import 'dart:typed_data';

import 'records.dart';
import 'repository.dart';

class MemoryRepository extends Repository {
  bool _open = false;
  Map<String, Object?>? _profile;
  final Map<String, Map<String, Object?>> _items = {};
  final Map<int, StoredAttempt> _attempts = {};
  final Map<String, Object?> _prefs = {};
  int _nextId = 1;

  void _check() {
    if (!_open) throw RepositoryClosedException();
  }

  @override
  Future<void> open() async => _open = true;

  @override
  Future<void> close() async => _open = false;

  @override
  Future<bool> hasProfile() async {
    _check();
    return _profile != null;
  }

  @override
  Future<Profile> loadProfile() async {
    _check();
    final p = _profile;
    return p == null ? Profile.defaults() : Profile.fromJson(jsonCopyMap(p));
  }

  @override
  Future<void> saveProfile(Profile profile) async {
    _check();
    _profile = jsonCopyMap(profile.toJson());
  }

  @override
  Future<Map<String, Object?>?> itemState(String itemId) async {
    _check();
    final s = _items[itemId];
    return s == null ? null : jsonCopyMap(s);
  }

  @override
  Future<Map<String, Map<String, Object?>>> allItemStates() async {
    _check();
    return {for (final e in _items.entries) e.key: jsonCopyMap(e.value)};
  }

  @override
  Future<void> putItemState(String itemId, Map<String, Object?> state) async {
    _check();
    _items[itemId] = jsonCopyMap(state);
  }

  @override
  Future<void> putItemStates(Map<String, Map<String, Object?>> states) async {
    _check();
    final copies = {for (final e in states.entries) e.key: jsonCopyMap(e.value)};
    _items.addAll(copies);
  }

  @override
  Future<void> deleteItemState(String itemId) async {
    _check();
    _items.remove(itemId);
  }

  StoredAttempt _copy(StoredAttempt a, int id) => StoredAttempt(
        id: id,
        itemId: a.itemId,
        createdAt: a.createdAt,
        meta: jsonCopyMap(a.meta),
        samples: Float32List.fromList(a.samples),
        strokeOffsets: Int32List.fromList(a.strokeOffsets),
      );

  @override
  Future<int> addAttempt(StoredAttempt attempt) async {
    _check();
    final id = _nextId++;
    _attempts[id] = _copy(attempt, id);
    return id;
  }

  @override
  Future<StoredAttempt?> attempt(int id) async {
    _check();
    final a = _attempts[id];
    return a == null ? null : _copy(a, id);
  }

  @override
  Future<List<StoredAttempt>> attempts({String? itemId, int? limit}) async {
    _check();
    final keys = _attempts.keys.toList()..sort();
    var list = [
      for (final k in keys)
        if (itemId == null || _attempts[k]!.itemId == itemId) _copy(_attempts[k]!, k),
    ];
    if (limit != null && list.length > limit) list = list.sublist(list.length - limit);
    return list;
  }

  @override
  Future<int> attemptCount() async {
    _check();
    return _attempts.length;
  }

  @override
  Future<Object?> pref(String key) async {
    _check();
    return jsonCopy(_prefs[key]);
  }

  @override
  Future<void> putPref(String key, Object? value) async {
    _check();
    if (value == null) {
      _prefs.remove(key);
    } else {
      _prefs[key] = jsonCopy(value);
    }
  }

  @override
  Future<Map<String, Object?>> allPrefs() async {
    _check();
    return jsonCopyMap(_prefs);
  }

  @override
  Future<Map<String, int>> styleVotes() async {
    _check();
    final v = _prefs[styleVotesPrefKey];
    return v is Map ? v.cast<String, int>().map((k, x) => MapEntry(k, x)) : {};
  }

  @override
  Future<int> voteStyle(String styleId, {int delta = 1}) async {
    final votes = await styleVotes();
    final n = (votes[styleId] ?? 0) + delta;
    votes[styleId] = n;
    _prefs[styleVotesPrefKey] = votes;
    return n;
  }

  @override
  Future<void> eraseAll({Map<String, Object?> keep = const {}}) async {
    _check();
    _profile = null;
    _items.clear();
    _attempts.clear();
    _prefs
      ..clear()
      ..addAll(jsonCopyMap(keep));
    _nextId = 1;
  }
}
