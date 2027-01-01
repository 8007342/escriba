/// IndexedDB [Repository] via idb_shim.
///
/// On web pass `idbFactoryBrowser` (from `package:idb_shim/idb_browser.dart`);
/// in tests pass `idbFactoryMemory` (from `package:idb_shim/idb_client_memory.dart`).
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:idb_shim/idb.dart';

import 'records.dart';
import 'repository.dart';

/// One upgrade step, run inside the version-change transaction when the
/// database moves to [IdbUpgradeStep]'s target version.
typedef IdbUpgradeStep = FutureOr<void> Function(VersionChangeEvent event);

class IdbRepository extends Repository {
  /// [version] defaults to [storageSchemaVersion]. [upgrades] adds steps for
  /// versions above 1 (keyed by the version they upgrade to); version 1
  /// (store creation) is built in.
  IdbRepository(this.factory, {this.dbName = 'escriba', int? version, Map<int, IdbUpgradeStep> upgrades = const {}})
      : _version = version ?? storageSchemaVersion,
        _upgrades = {1: _createV1, 2: _upgradeV1ToV2, ...upgrades};

  final IdbFactory factory;
  final String dbName;
  final int _version;
  final Map<int, IdbUpgradeStep> _upgrades;
  Database? _db;

  static const storeProfile = 'profile';
  static const storeItems = 'items';
  static const storeAttempts = 'attempts';
  static const storePrefs = 'prefs';
  static const _profileKey = 'profile';
  static const _allStores = [storeProfile, storeItems, storeAttempts, storePrefs];

  @override
  int get schemaVersion => _version;

  static void _createV1(VersionChangeEvent e) {
    final db = e.database;
    db.createObjectStore(storeProfile);
    db.createObjectStore(storeItems);
    db.createObjectStore(storeAttempts, autoIncrement: true).createIndex('itemId', 'itemId', unique: false);
    db.createObjectStore(storePrefs);
  }

  /// Additive v1 -> v2 migration: preserves every stored profile, item state,
  /// attempt, and pref while enabling multi-facet FSRS cards and per-style
  /// preference maps.
  static void _upgradeV1ToV2(VersionChangeEvent e) {
    // Existing stores already hold JSON documents that decode v1 and v2
    // seamlessly (`Profile.migrateJson`, `ItemState.fromJson`).
  }

  @override
  Future<void> open() async {
    if (_db != null) return;
    _db = await factory.open(dbName, version: _version, onUpgradeNeeded: (e) async {
      for (var v = e.oldVersion + 1; v <= e.newVersion; v++) {
        final step = _upgrades[v];
        if (step == null) throw StateError('no storage upgrade step to version $v');
        await step(e);
      }
    });
  }

  @override
  Future<void> close() async {
    _db?.close();
    _db = null;
  }

  Database get _d => _db ?? (throw RepositoryClosedException());

  Future<T> _run<T>(String store, String mode, Future<T> Function(ObjectStore s) body) async {
    final txn = _d.transaction(store, mode);
    final result = await body(txn.objectStore(store));
    await txn.completed;
    return result;
  }

  // ---- profile
  @override
  Future<bool> hasProfile() =>
      _run(storeProfile, idbModeReadOnly, (s) async => (await s.getObject(_profileKey)) != null);

  @override
  Future<Profile> loadProfile() => _run(storeProfile, idbModeReadOnly, (s) async {
        final v = await s.getObject(_profileKey);
        return v is Map ? Profile.fromJson(jsonCopyMap(v)) : Profile.defaults();
      });

  @override
  Future<void> saveProfile(Profile profile) =>
      _run(storeProfile, idbModeReadWrite, (s) => s.put(jsonCopyMap(profile.toJson()), _profileKey));

  // ---- item states
  @override
  Future<Map<String, Object?>?> itemState(String itemId) => _run(storeItems, idbModeReadOnly, (s) async {
        final v = await s.getObject(itemId);
        return v is Map ? jsonCopyMap(v) : null;
      });

  @override
  Future<Map<String, Map<String, Object?>>> allItemStates() => _run(storeItems, idbModeReadOnly, (s) async {
        final out = <String, Map<String, Object?>>{};
        await for (final c in s.openCursor(autoAdvance: true)) {
          out[c.key as String] = jsonCopyMap(c.value as Map);
        }
        return out;
      });

  @override
  Future<void> putItemState(String itemId, Map<String, Object?> state) =>
      _run(storeItems, idbModeReadWrite, (s) => s.put(jsonCopyMap(state), itemId));

  @override
  Future<void> putItemStates(Map<String, Map<String, Object?>> states) {
    final copies = {for (final e in states.entries) e.key: jsonCopyMap(e.value)};
    return _run(storeItems, idbModeReadWrite, (s) async {
      for (final e in copies.entries) {
        await s.put(e.value, e.key);
      }
    });
  }

  @override
  Future<void> deleteItemState(String itemId) => _run(storeItems, idbModeReadWrite, (s) => s.delete(itemId));

  // ---- attempts
  static Map<String, Object?> _encodeAttempt(StoredAttempt a) => {
        'itemId': a.itemId,
        'createdAt': a.createdAt.toUtc().millisecondsSinceEpoch,
        'meta': jsonCopyMap(a.meta),
        // host-endian bytes; export re-encodes little-endian
        'samples': Uint8List.fromList(Uint8List.sublistView(a.samples)),
        'strokeOffsets': Uint8List.fromList(Uint8List.sublistView(a.strokeOffsets)),
      };

  static StoredAttempt _decodeAttempt(int id, Map v) {
    Uint8List bytes(Object? x) => x is Uint8List ? Uint8List.fromList(x) : Uint8List(0);
    final sb = bytes(v['samples']);
    final ob = bytes(v['strokeOffsets']);
    return StoredAttempt(
      id: id,
      itemId: v['itemId'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(v['createdAt'] as int, isUtc: true),
      meta: jsonCopyMap(v['meta'] as Map? ?? const {}),
      samples: Float32List.view(sb.buffer, 0, sb.lengthInBytes ~/ 4),
      strokeOffsets: Int32List.view(ob.buffer, 0, ob.lengthInBytes ~/ 4),
    );
  }

  @override
  Future<int> addAttempt(StoredAttempt attempt) {
    final rec = _encodeAttempt(attempt);
    return _run(storeAttempts, idbModeReadWrite, (s) async => (await s.add(rec)) as int);
  }

  @override
  Future<StoredAttempt?> attempt(int id) => _run(storeAttempts, idbModeReadOnly, (s) async {
        final v = await s.getObject(id);
        return v is Map ? _decodeAttempt(id, v) : null;
      });

  @override
  Future<List<StoredAttempt>> attempts({String? itemId, int? limit}) =>
      _run(storeAttempts, idbModeReadOnly, (s) async {
        final out = <StoredAttempt>[];
        final cursor = itemId == null
            ? s.openCursor(autoAdvance: true)
            : s.index('itemId').openCursor(key: itemId, autoAdvance: true);
        await for (final c in cursor) {
          out.add(_decodeAttempt(c.primaryKey as int, c.value as Map));
        }
        out.sort((a, b) => a.id!.compareTo(b.id!));
        if (limit != null && out.length > limit) return out.sublist(out.length - limit);
        return out;
      });

  @override
  Future<int> attemptCount() => _run(storeAttempts, idbModeReadOnly, (s) => s.count());

  // ---- prefs
  @override
  Future<Object?> pref(String key) => _run(storePrefs, idbModeReadOnly, (s) async {
        final v = await s.getObject(key);
        return v == null ? null : jsonCopy<Object?>(v);
      });

  @override
  Future<void> putPref(String key, Object? value) => _run(storePrefs, idbModeReadWrite, (s) async {
        if (value == null) {
          await s.delete(key);
        } else {
          await s.put(jsonCopy<Object?>(value)!, key);
        }
      });

  @override
  Future<Map<String, Object?>> allPrefs() => _run(storePrefs, idbModeReadOnly, (s) async {
        final out = <String, Object?>{};
        await for (final c in s.openCursor(autoAdvance: true)) {
          out[c.key as String] = jsonCopy<Object?>(c.value);
        }
        return out;
      });

  @override
  Future<Map<String, int>> styleVotes() async {
    final v = await pref(styleVotesPrefKey);
    return v is Map ? {for (final e in v.entries) e.key as String: (e.value as num).toInt()} : {};
  }

  @override
  Future<int> voteStyle(String styleId, {int delta = 1}) => _run(storePrefs, idbModeReadWrite, (s) async {
        final v = await s.getObject(styleVotesPrefKey);
        final votes = v is Map ? {for (final e in v.entries) e.key as String: (e.value as num).toInt()} : <String, int>{};
        final n = (votes[styleId] ?? 0) + delta;
        votes[styleId] = n;
        await s.put(votes, styleVotesPrefKey);
        return n;
      });

  // ---- erase
  @override
  Future<void> eraseAll({Map<String, Object?> keep = const {}}) async {
    final txn = _d.transactionList(_allStores, idbModeReadWrite);
    for (final name in _allStores) {
      await txn.objectStore(name).clear();
    }
    for (final e in keep.entries) {
      await txn.objectStore(storePrefs).put(jsonCopy<Object?>(e.value)!, e.key);
    }
    await txn.completed;
  }
}
