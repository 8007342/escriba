import 'dart:convert';
import 'dart:math';

import '../storage/records.dart';
import '../storage/repository.dart';
import 'cloud_docs.dart';
import 'shared_progress.dart';
import 'stamp.dart';

/// The stamps of the progress on this device (openspec/changes/progress-sync).
///
/// A stamp is stored inside the record it belongs to, under [key], so that
/// both are written at once: there is never a new state with an old stamp.
/// Readers of those records do not know the key and pass over it.
class ProgressStamps {
  ProgressStamps._(this.clock, this.generation);

  static const key = '~at';

  /// Where the languages' stamp is, in the settings of the profile.
  static const languagesKey = '~languagesAt';
  static const devicePref = 'sync.device';
  static const generationPref = 'sync.generation';

  final StampClock clock;
  Stamp generation;
  final Map<String, Stamp> items = {}, proficiency = {};
  Stamp? languages;

  /// Whether the learner shares progress. Off, this device keeps to itself.
  bool shares = true;
  static const offPref = 'sync.off';

  /// The documents (lib/sync/cloud_docs.dart) that changed here.
  final Set<String> changed = {};

  String get device => clock.device;

  /// Reads the stamps of everything stored in [repo]; names the device on
  /// the first use. [firstKnown]: the languages a fresh install starts with.
  static Future<ProgressStamps> load(Repository repo, {DateTime Function()? now, List<String>? firstKnown}) async {
    var device = await repo.pref(devicePref);
    if (device is! String) await repo.putPref(devicePref, device = _newDevice());
    final g = await repo.pref(generationPref);
    final s = ProgressStamps._(StampClock(device, now: now), g == null ? Stamp.zero : Stamp.fromJson(g));
    s.shares = await repo.pref(offPref) != true;
    for (final e in (await repo.allItemStates()).entries) {
      s.items[e.key] = _read(e.value[key]) ?? firstStamp(e.value, device);
    }
    final prof = await repo.pref('proficiency');
    for (final e in (prof is Map ? prof : const {}).entries) {
      if (e.value is Map) s.proficiency['${e.key}'] = _read((e.value as Map)[key]) ?? Stamp(0, 0, device);
    }
    final p = await repo.loadProfile(), first = Profile.defaults();
    s.languages = _read(p.settings[languagesKey]);
    // Chosen before there were stamps: older than any choice that has one,
    // but more than the languages a fresh install comes with.
    if (s.languages == null &&
        (_list(p.targetScripts) != _list(first.targetScripts) ||
            _list(p.knownLanguages) != _list(first.knownLanguages) &&
                (firstKnown == null || _list(p.knownLanguages) != _list(firstKnown)))) {
      s.languages = Stamp(1, 0, device);
    }
    [s.generation, ...s.items.values, ...s.proficiency.values, ?s.languages].forEach(s.clock.see);
    return s;
  }

  static String _newDevice() {
    final r = Random.secure();
    return [for (var i = 0; i < 16; i++) r.nextInt(16).toRadixString(16)].join();
  }

  static Stamp? _read(Object? j) => j == null ? null : Stamp.fromJson(j);

  /// [json] with the stamp of a change made now; with the one it had when it
  /// is the same as [before], for saving again is no change.
  Map<String, Object?> change(Map<String, Stamp> of, String id, Map<String, Object?> json, Map<String, Object?>? before) {
    final old = of[id];
    if (old == null || before == null || jsonEncode(before) != jsonEncode(json)) {
      of[id] = clock.next(replaces: old ?? Stamp.zero);
      changed.add(identical(of, items) ? itemDoc(id) : levelDoc(id));
    }
    return {...json, key: of[id]!.toJson()};
  }

  /// [next] with a new stamp if the learner chose other languages than in
  /// [before]. Nothing else about a profile is shared, and a profile that is
  /// only stored, like the first one, chooses nothing.
  Profile chosen(Profile before, Profile next) {
    final same = _list(before.knownLanguages) == _list(next.knownLanguages) &&
        _list(before.targetScripts) == _list(next.targetScripts);
    if (!same) {
      languages = clock.next(replaces: languages ?? Stamp.zero);
      changed.add(languagesDoc);
    }
    final at = languages;
    return at == null ? next : next.copyWith(settings: {...next.settings, languagesKey: at.toJson()});
  }

  static String _list(List<String> l) => jsonEncode(l);

  /// What has to outlive "erase everything", which starts generation [g].
  Map<String, Object?> erased(Stamp g) {
    generation = g;
    clock.see(g);
    items.clear();
    proficiency.clear();
    languages = null;
    return {devicePref: device, generationPref: g.toJson(), if (!shares) offPref: true};
  }
}

/// The fields of an item's state that are shared. A new one is not, until it
/// is named here: nothing drawn may ever leave the device.
const sharedStateFields = {'v', 'key', 'progress', 'card', 'facets', 'recent', 'fullShown', 'met', 'bestBeauty'};
const sharedRecentFields = {
  'level', 'legible', 'shape', 'order', 'ms', 'at', 'session', 'gap', 'expectedMs', 'intervalDays', 'gate', //
  'latencyMs', 'rhythmVar', 'smoothness', 'hinted',
};

Map<String, Object?> sharedState(Map<String, Object?> state) => {
      for (final e in state.entries)
        if (sharedStateFields.contains(e.key))
          e.key: e.key != 'recent'
              ? e.value
              : [
                  for (final r in e.value as List)
                    {
                      for (final f in (r as Map).entries)
                        if (sharedRecentFields.contains(f.key)) '${f.key}': f.value,
                    },
                ],
    };

const sharedLevelFields = {
  'v', 'script', 'theta', 'n', 'wordOffset', 'selfReport', 'silent', 'placedAt', 'placedLevel', 'lapses', 'dropped', //
};

Map<String, Object?> sharedLevel(Map<String, Object?> level) => {
      for (final e in level.entries)
        if (sharedLevelFields.contains(e.key)) e.key: e.value,
    };

/// The languages as they are shared.
Shared sharedLanguages(Stamp at, Profile p) =>
    Shared(at, {'known': p.knownLanguages, 'targets': p.targetScripts});
