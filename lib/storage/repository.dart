/// Local-only persistence interface (pure Dart).
library;

import 'dart:convert';

import 'records.dart';

/// Thrown when the repository is used before [Repository.open] or after
/// [Repository.close].
class RepositoryClosedException implements Exception {
  @override
  String toString() => 'RepositoryClosedException: call open() first';
}

/// Everything about the learner, stored on the device.
///
/// JSON values passed in (item state, attempt meta, prefs, settings) must be
/// JSON-encodable (null, bool, num, String, List, `Map<String, ...>`). Values
/// read back are fresh copies.
abstract class Repository {
  /// Schema version this implementation writes.
  int get schemaVersion => storageSchemaVersion;

  /// Opens the store and runs any pending migrations.
  Future<void> open();
  Future<void> close();

  // ---- profile
  /// Whether a profile has been saved (false on first run and after erase).
  Future<bool> hasProfile();

  /// The stored profile, or [Profile.defaults] when none is stored.
  Future<Profile> loadProfile();
  Future<void> saveProfile(Profile profile);

  // ---- item states (fields owned by the learning engine), keyed by canonical item id
  Future<Map<String, Object?>?> itemState(String itemId);
  Future<Map<String, Map<String, Object?>>> allItemStates();
  Future<void> putItemState(String itemId, Map<String, Object?> state);
  Future<void> putItemStates(Map<String, Map<String, Object?>> states);
  Future<void> deleteItemState(String itemId);

  // ---- attempts
  /// Stores [attempt] and returns its new id (ignores any id it carries).
  Future<int> addAttempt(StoredAttempt attempt);
  Future<StoredAttempt?> attempt(int id);

  /// Attempts in insertion order, optionally for one item; [limit] keeps
  /// the most recent ones.
  Future<List<StoredAttempt>> attempts({String? itemId, int? limit});
  Future<int> attemptCount();

  // ---- prefs (preference weights etc.) and style votes
  Future<Object?> pref(String key);
  Future<void> putPref(String key, Object? value);
  Future<Map<String, Object?>> allPrefs();

  /// Thumbs-up counters per style id.
  Future<Map<String, int>> styleVotes();

  /// Adds [delta] to a style's counter and returns the new count.
  Future<int> voteStyle(String styleId, {int delta = 1});

  // ---- export / erase
  /// Removes every stored record; the app returns to first-run defaults.
  Future<void> eraseAll();

  /// All data as one JSON document (format `escriba-export`).
  Future<String> exportJson({DateTime? now}) async {
    final prefs = await allPrefs();
    return const JsonEncoder.withIndent(' ').convert({
      'format': 'escriba-export',
      'schemaVersion': schemaVersion,
      'exportedAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'profile': (await hasProfile()) ? (await loadProfile()).toJson() : null,
      'items': await allItemStates(),
      'attempts': [for (final a in await attempts()) a.toJson()],
      'prefs': prefs,
    });
  }
}

/// Key under which style votes live in the prefs store.
const String styleVotesPrefKey = 'styleVotes';

/// Deep copy through JSON; also rejects non-JSON values early.
T jsonCopy<T>(T value) => jsonDecode(jsonEncode(value)) as T;

Map<String, Object?> jsonCopyMap(Map value) => (jsonDecode(jsonEncode(value)) as Map).cast<String, Object?>();
