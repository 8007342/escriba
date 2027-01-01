import 'dart:convert';

import 'package:escriba/app/services.dart';
import 'package:escriba/bench/bench_reader.dart';
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/storage/storage.dart';
import 'package:escriba/sync/progress_stamps.dart';
import 'package:escriba/sync/shared_progress.dart';
import 'package:escriba/sync/stamp.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_client_memory.dart';

import '../app/app_helpers.dart';

var now = DateTime.utc(2027, 1, 1, 12);

/// A device: a database that outlives the services, which can start again.
class Device {
  final repo = IdbRepository(newIdbFactoryMemory());
  late AppServices s;

  Future<void> start({bool sharing = true, String? language}) async =>
      s = await testServices(repo: repo, sharing: sharing, clock: () => now, deviceLanguage: language);

  Future<void> practise(String key, {bool legible = true, double? beauty}) async {
    now = now.add(const Duration(minutes: 1));
    final st = (s.states[key] ?? learning.ItemState(key: key)).record(
      learning.AttemptRecord(
        level: learning.Assistance.trace,
        legible: legible,
        shapeScore: .8,
        duration: const Duration(seconds: 2),
        at: now,
        sessionId: 's',
        expected: const Duration(seconds: 2),
      ),
      scheduler: learning.ReviewScheduler(),
    );
    await s.saveState(beauty == null ? st : st.copyWith(bestBeauty: beauty));
  }

  /// As through iCloud: as text, and both ways.
  Future<void> meet(Device o) async {
    final mine = jsonEncode(s.shared!.toJson()), theirs = jsonEncode(o.s.shared!.toJson());
    await s.adopt(SharedProgress.fromJson(jsonDecode(theirs) as Map));
    await o.s.adopt(SharedProgress.fromJson(jsonDecode(mine) as Map));
  }

  /// All progress as it would be after a restart.
  Future<String> stored() async {
    await start();
    final j = s.shared!.toJson();
    Object? sorted(Object? v) => switch (v) {
          Map() => {for (final k in v.keys.cast<String>().toList()..sort()) k: sorted(v[k])},
          List() => [for (final e in v) sorted(e)],
          _ => v,
        };
    return jsonEncode(sorted(j));
  }
}

Future<(Device, Device)> two() async {
  final a = Device(), b = Device();
  await a.start();
  await b.start();
  return (a, b);
}

Profile languages(Profile p, List<String> targets) => p.copyWith(targetScripts: targets);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => now = DateTime.utc(2027, 1, 1, 12));

  test('switched off, nothing is stamped or named', () async {
    final d = Device();
    await d.start(sharing: false);
    await d.practise('a');
    await d.s.updateProfile(languages(d.s.profile, ['grek']));
    await d.s.eraseAll();
    await d.practise('a');
    expect(d.s.shared, isNull);
    expect(jsonEncode([await d.repo.allItemStates(), await d.repo.allPrefs(), d.s.profile.toJson()]), isNot(contains('~')));
    expect((await d.repo.allPrefs()).keys.where((k) => k.startsWith('sync')), isEmpty);
  });

  test('two devices have the same progress after they met, and after a restart', () async {
    final (a, b) = await two();
    await a.practise('a', beauty: .9);
    await b.practise('a', legible: false, beauty: .3);
    await b.practise('b');
    await a.s.saveProficiency([learning.ScriptProficiency.fromReport('cyrl', learning.SelfReport.never)]);
    await b.s.updateProfile(languages(b.s.profile, ['grek', 'cyrl']));
    await a.meet(b);
    expect(a.s.states.keys, unorderedEquals(['a', 'b']));
    expect(a.s.states['a']!.recent.single.legible, isFalse, reason: 'the later one, whole');
    expect(a.s.states['a']!.bestBeauty, .9);
    expect(a.s.profile.targetScripts, ['grek', 'cyrl']);
    expect(b.s.proficiency.keys, contains('cyrl'));
    expect(await a.stored(), await b.stored());
  });

  test('the stamp is in the record of its state', () async {
    final (a, _) = await two();
    await a.practise('a');
    final rec = (await a.repo.itemState('a'))!;
    expect(Stamp.fromJson(rec[ProgressStamps.key]), a.s.shared!.items['a']!.state.stamp);
  });

  test('saving the same state again is no change', () async {
    final (a, _) = await two();
    await a.practise('a');
    final before = a.s.shared!.items['a']!.state.stamp;
    now = now.add(const Duration(hours: 1));
    await a.s.saveState(a.s.states['a']!);
    expect(a.s.shared!.items['a']!.state.stamp, before);
  });

  test('a fresh install does not win over chosen languages', () async {
    final (a, b) = (Device(), Device());
    await a.start(language: 'es');
    await a.s.updateProfile(languages(a.s.profile, ['grek']));
    now = now.add(const Duration(days: 1));
    await b.start(language: 'es');
    // The first answer stores the profile, and a setting is no choice of languages.
    await b.s.addAttempt(StoredAttempt(itemId: 'a', createdAt: now));
    await b.s.setSetting('pen.width', 3);
    await b.start(language: 'es');
    await a.meet(b);
    expect(a.s.profile.targetScripts, ['grek']);
    expect(b.s.profile.targetScripts, ['grek']);
    expect(b.s.profile.settings['pen.width'], 3);
    expect(a.s.profile.settings, isNot(contains('pen.width')), reason: 'settings stay on the device');
  });

  test('languages chosen before there were stamps reach a new device', () async {
    final (a, b) = (Device(), Device());
    await a.start(sharing: false);
    await a.s.updateProfile(languages(a.s.profile, ['grek']));
    await a.start();
    await b.start();
    await a.meet(b);
    expect(b.s.profile.targetScripts, ['grek']);
  });

  test('progress from before the stamps is as old as its last answer', () async {
    final (a, b) = (Device(), Device());
    await a.start(sharing: false);
    await b.start(sharing: false);
    await a.practise('a');
    now = now.add(const Duration(days: 3));
    await b.practise('a');
    await b.practise('a');
    await b.start();
    now = now.add(const Duration(days: 3));
    await a.start();
    await a.meet(b);
    expect(a.s.states['a']!.recent, hasLength(2));
  });

  test('erased on one device, erased on both, also after a restart', () async {
    final (a, b) = await two();
    await a.practise('a');
    await a.meet(b);
    await a.s.eraseAll();
    await a.start();
    await b.practise('b');
    await a.meet(b);
    expect([...a.s.states.keys, ...b.s.states.keys], isEmpty);
    expect(await b.repo.allItemStates(), isEmpty);
    await b.practise('c');
    await a.meet(b);
    await a.start();
    expect(a.s.states.keys, ['c']);
  });

  test('a change made while another device is taken over is kept', () async {
    final (a, b) = await two();
    await b.practise('a');
    await b.practise('b');
    final taking = a.s.adopt(b.s.shared!);
    await a.practise('a', legible: false);
    await taking;
    await a.start();
    expect(a.s.states['a']!.recent.last.legible, isFalse);
    expect(a.s.states.keys, unorderedEquals(['a', 'b']));
  });

  test('a newer format is refused', () async {
    final (a, _) = await two();
    final j = {...a.s.shared!.toJson(), 'v': 2};
    expect(() => SharedProgress.fromJson(j), throwsA(isA<NewerFormat>()));
  });

  test('every stored field of a state is known: a new one must be looked at before it is shared', () {
    final t = DateTime.utc(2027), card = learning.ReviewScheduler().newCard('a', t);
    final p = learning.MasteryProgress(
      ladderSession: 's', recentFailures: [t], acquiredAt: t, masteredAt: t, lastRecallRatios: const [1],
      lastRecallSmoothness: const [1], rungFails: 1, fastTrack: true, placed: true,
    );
    final full = learning.ItemState(
      key: 'a', progress: p, card: card, facets: {'form': card}, fullShown: 1, met: true, bestBeauty: 1,
      recent: [
        learning.AttemptRecord(
          level: learning.Assistance.recall, legible: true, shapeScore: 1, orderCorrect: true, duration: Duration.zero, at: t,
          sessionId: 's', gap: 1, expected: Duration.zero, intervalDays: 1, gate: true, initiationLatencyMs: 1,
          rhythmVariance: 1, smoothness: 1, hinted: true,
        ),
      ],
    ).toJson().cast<String, Object?>();
    expect(full.keys.toSet(), sharedStateFields);
    expect(((full['recent'] as List).single as Map).keys.toSet(), sharedRecentFields);
    expect((full['progress'] as Map).keys.toSet(), {
      'state', 'level', 'ladderSession', 'traces', 'copies', 'cwc', 'recalls', 'interleavedRecalls', 'consecutiveRecallFails',
      'recentFailures', 'acquiredAt', 'masteredAt', 'masteryRun', 'lastRecallRatios', 'lastRecallSmoothness', 'attempts',
      'legibleAttempts', 'rungFails', 'fastTrack', 'fallback', 'placed',
    });
    expect(sharedState(full), full);
    final drawn = sharedState({...full, 'ink': [1], 'recent': [{'level': 'recall', 'samples': [1]}]});
    expect(drawn.containsKey('ink'), isFalse);
    expect(drawn['recent'], [{'level': 'recall'}]);
  });

  test('every field of a level and of a card is known', () {
    final level = learning.ScriptProficiency(
      script: 'cyrl', theta: 1, attempts: 1, wordOffset: 1, selfReport: learning.SelfReport.never, silent: true,
      placedAt: DateTime.utc(2027), placedLevel: 1, lapses: const {'1': 1}, dropped: const {1},
    ).toJson().cast<String, Object?>();
    expect(level.keys.toSet(), sharedLevelFields);
    expect(sharedLevel({...level, 'ink': 1}), level);
    final state = learning.ItemState(key: 'a', card: learning.ReviewScheduler().newCard('a', DateTime.utc(2027))).toJson();
    expect((state['card'] as Map).keys.toSet(), {'cardId', 'state', 'step', 'stability', 'difficulty', 'due', 'lastReview'});
  });

  test('the pen bench is not stamped', () async {
    final s = await benchServices(await testCatalog());
    expect((s.sharing, s.shared), (false, null));
  });
}
