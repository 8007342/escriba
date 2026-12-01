import 'dart:convert';
import 'dart:typed_data';

import 'package:escriba/storage/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/idb_client_memory.dart';

/// Contract every [Repository] must satisfy.
void repositoryContract(String name, Repository Function() create) {
  group('$name contract', () {
    late Repository repo;

    setUp(() async {
      repo = create();
      await repo.open();
    });

    tearDown(() => repo.close());

    test('first run: no profile, defaults loaded', () async {
      expect(await repo.hasProfile(), isFalse);
      final p = await repo.loadProfile();
      expect(p, Profile.defaults());
      expect(p.knownLanguages, ['en', 'fr', 'es']);
      expect(p.targetScripts, ['arab', 'hans', 'hant', 'cyrl', 'jpan', 'hebr', 'deva', 'hang']);
      expect(p.ageBand, AgeBand.adult);
      expect(p.baseline, isNull);
      expect(p.schemaVersion, storageSchemaVersion);
    });

    test('profile round trip', () async {
      final p = Profile.defaults().copyWith(
        targetScripts: ['arab', 'jpan'],
        baseline: const Baseline(lettersPerMinute: 62.5, secondsPerStroke: 0.4),
        interests: ['food', 'music'],
        settings: {'touchWriting': true, 'nested': {'a': 1}},
      );
      await repo.saveProfile(p);
      expect(await repo.hasProfile(), isTrue);
      final back = await repo.loadProfile();
      expect(back, p);
      expect(back.baseline!.lettersPerMinute, 62.5);
      expect(back.settings['nested'], {'a': 1});
    });

    test('item states are JSON maps keyed by item id', () async {
      expect(await repo.itemState('arab.beh'), isNull);
      await repo.putItemState('arab.beh', {'state': 'learning', 'fsrs': {'due': '2026-12-01', 'stability': 1.5}});
      await repo.putItemStates({
        'han.u4eba': {'state': 'new'},
        'hans.u5b66': {'state': 'acquired'},
      });
      expect((await repo.itemState('arab.beh'))!['fsrs'], {'due': '2026-12-01', 'stability': 1.5});
      final all = await repo.allItemStates();
      expect(all.keys.toSet(), {'arab.beh', 'han.u4eba', 'hans.u5b66'});
      await repo.putItemState('han.u4eba', {'state': 'learning'});
      expect((await repo.itemState('han.u4eba'))!['state'], 'learning');
      await repo.deleteItemState('han.u4eba');
      expect(await repo.itemState('han.u4eba'), isNull);
    });

    test('returned maps are copies', () async {
      final s = <String, Object?>{'n': 1};
      await repo.putItemState('x', s);
      s['n'] = 2;
      final back = (await repo.itemState('x'))!;
      expect(back['n'], 1);
      back['n'] = 3;
      expect((await repo.itemState('x'))!['n'], 1);
    });

    test('attempts keep packed strokes exactly', () async {
      final a = StoredAttempt.fromStrokes(
        itemId: 'arab.beh',
        createdAt: DateTime.utc(2026, 11, 28, 12),
        meta: {'mode': 'trace', 'legible': true, 'scores': {'shape': 0.8}},
        strokes: [
          [0.1, 0.2, 0, 0.5, 0.15, 0.25, 8.25, 0.6],
          [0.5, 0.5, 120.5, double.nan],
        ],
      );
      expect(a.strokeCount, 2);
      expect(a.sampleCount, 3);
      final id = await repo.addAttempt(a);
      final id2 = await repo.addAttempt(StoredAttempt(itemId: 'cyrl-ru.er', createdAt: DateTime.utc(2026, 11, 28, 13)));
      expect(id2, isNot(id));
      final back = (await repo.attempt(id))!;
      expect(back.id, id);
      expect(back.itemId, 'arab.beh');
      expect(back.createdAt, DateTime.utc(2026, 11, 28, 12));
      expect(back.meta['scores'], {'shape': 0.8});
      expect(back.samples.sublist(0, 11), a.samples.sublist(0, 11));
      expect(back.samples[11].isNaN, isTrue);
      expect(back.strokeOffsets, [0, 2, 3]);
      expect(back.strokeSamples(1).toList().sublist(0, 3), [0.5, 0.5, 120.5]);
      expect(await repo.attemptCount(), 2);
      expect(await repo.attempt(9999), isNull);
    });

    test('attempts filter by item and limit to the most recent', () async {
      for (var i = 0; i < 5; i++) {
        await repo.addAttempt(StoredAttempt(
            itemId: i.isEven ? 'a' : 'b', createdAt: DateTime.utc(2026, 1, 1, i), meta: {'i': i}));
      }
      expect((await repo.attempts()).map((a) => a.meta['i']), [0, 1, 2, 3, 4]);
      expect((await repo.attempts(itemId: 'a')).map((a) => a.meta['i']), [0, 2, 4]);
      expect((await repo.attempts(itemId: 'a', limit: 2)).map((a) => a.meta['i']), [2, 4]);
      expect(await repo.attempts(itemId: 'zzz'), isEmpty);
    });

    test('prefs and style votes', () async {
      expect(await repo.pref('weights'), isNull);
      await repo.putPref('weights', {'shape': 0.5, 'slant': -0.1});
      await repo.putPref('flag', true);
      expect(await repo.pref('weights'), {'shape': 0.5, 'slant': -0.1});
      expect((await repo.allPrefs()).keys, containsAll(<String>['weights', 'flag']));
      await repo.putPref('flag', null);
      expect(await repo.pref('flag'), isNull);

      expect(await repo.styleVotes(), isEmpty);
      expect(await repo.voteStyle('arab.naskh'), 1);
      expect(await repo.voteStyle('arab.naskh'), 2);
      expect(await repo.voteStyle('arab.ruqaa', delta: -1), -1);
      expect(await repo.styleVotes(), {'arab.naskh': 2, 'arab.ruqaa': -1});
    });

    test('export is JSON with every section', () async {
      await repo.saveProfile(Profile.defaults().copyWith(interests: ['food']));
      await repo.putItemState('arab.beh', {'state': 'learning'});
      await repo.addAttempt(StoredAttempt.fromStrokes(
          itemId: 'arab.beh', createdAt: DateTime.utc(2026, 11, 28), strokes: [[1, 2, 3, 4]]));
      await repo.voteStyle('s');
      final doc = jsonDecode(await repo.exportJson(now: DateTime.utc(2026, 11, 28))) as Map<String, dynamic>;
      expect(doc['format'], 'escriba-export');
      expect(doc['schemaVersion'], storageSchemaVersion);
      expect(doc['profile']['interests'], ['food']);
      expect(doc['items'], {'arab.beh': {'state': 'learning'}});
      expect(doc['prefs'][styleVotesPrefKey], {'s': 1});
      final att = StoredAttempt.fromJson((doc['attempts'] as List).single as Map<String, Object?>);
      expect(att.samples.toList(), [1, 2, 3, 4]);
      expect(att.strokeOffsets.toList(), [0, 1]);
    });

    test('erase restores first-run defaults', () async {
      await repo.saveProfile(Profile.defaults().copyWith(targetScripts: ['hebr']));
      await repo.putItemState('hebr.bet', {'state': 'mastered'});
      await repo.addAttempt(StoredAttempt(itemId: 'hebr.bet', createdAt: DateTime.utc(2026)));
      await repo.putPref('weights', [1, 2]);
      await repo.voteStyle('x');
      await repo.eraseAll();
      expect(await repo.hasProfile(), isFalse);
      expect(await repo.loadProfile(), Profile.defaults());
      expect(await repo.allItemStates(), isEmpty);
      expect(await repo.attemptCount(), 0);
      expect(await repo.allPrefs(), isEmpty);
      expect(await repo.styleVotes(), isEmpty);
      final doc = jsonDecode(await repo.exportJson()) as Map<String, dynamic>;
      expect(doc['profile'], isNull);
    });

    test('closed repository throws', () async {
      await repo.close();
      expect(() => repo.loadProfile(), throwsA(isA<RepositoryClosedException>()));
      await repo.open();
    });
  });
}

void main() {
  repositoryContract('MemoryRepository', MemoryRepository.new);

  var n = 0;
  repositoryContract('IdbRepository', () => IdbRepository(newIdbFactoryMemory(), dbName: 'contract${n++}'));

  group('IdbRepository persistence and migration', () {
    test('data survives close and reopen', () async {
      final factory = newIdbFactoryMemory();
      final a = IdbRepository(factory, dbName: 'p');
      await a.open();
      await a.saveProfile(Profile.defaults().copyWith(targetScripts: ['deva']));
      await a.putItemState('deva-hi.ka', {'state': 'acquired'});
      await a.addAttempt(StoredAttempt.fromStrokes(
          itemId: 'deva-hi.ka', createdAt: DateTime.utc(2026), strokes: [[0.25, 0.5, 1, 0.75]]));
      await a.close();

      final b = IdbRepository(factory, dbName: 'p');
      await b.open();
      expect((await b.loadProfile()).targetScripts, ['deva']);
      expect(await b.itemState('deva-hi.ka'), {'state': 'acquired'});
      expect((await b.attempts()).single.samples.toList(), [0.25, 0.5, 1, 0.75]);
      await b.close();
    });

    test('upgrade hook migrates forward without data loss', () async {
      final factory = newIdbFactoryMemory();
      final v1 = IdbRepository(factory, dbName: 'm', version: 1);
      await v1.open();
      await v1.saveProfile(Profile.defaults().copyWith(interests: ['music']));
      await v1.putItemState('arab.beh', {'state': 'learning'});
      await v1.close();

      final seen = <int>[];
      final v2 = IdbRepository(factory, dbName: 'm', version: 2, upgrades: {
        2: (e) async {
          seen.add(e.oldVersion);
          final items = e.transaction.objectStore(IdbRepository.storeItems);
          final old = await items.getObject('arab.beh') as Map;
          await items.put({...old, 'migrated': true}, 'arab.beh');
        },
      });
      await v2.open();
      expect(seen, [1]);
      expect(v2.schemaVersion, 2);
      expect((await v2.loadProfile()).interests, ['music']);
      expect(await v2.itemState('arab.beh'), {'state': 'learning', 'migrated': true});
      await v2.close();
    });

    test('built-in v1 -> v2 upgrade preserves all existing progress', () async {
      final factory = newIdbFactoryMemory();
      final v1 = IdbRepository(factory, dbName: 'mig_v1_v2', version: 1);
      await v1.open();
      await v1.saveProfile(Profile.defaults().copyWith(interests: ['food']));
      await v1.putItemState('cyrl-ru.a', {'v': 1, 'key': 'cyrl-ru.a', 'state': 'acquired'});
      await v1.close();

      final v2 = IdbRepository(factory, dbName: 'mig_v1_v2');
      await v2.open();
      expect(v2.schemaVersion, 2);
      expect((await v2.loadProfile()).interests, ['food']);
      expect((await v2.itemState('cyrl-ru.a'))?['key'], 'cyrl-ru.a');
      await v2.close();
    });

    test('missing upgrade step fails loudly', () async {
      final repo = IdbRepository(newIdbFactoryMemory(), dbName: 'x', version: 3);
      await expectLater(repo.open(), throwsA(anything));
    });
  });

  test('older profile JSON is migrated by Profile.fromJson', () {
    final p = Profile.fromJson({'interests': ['food']});
    expect(p.schemaVersion, storageSchemaVersion);
    expect(p.knownLanguages, ['en', 'fr', 'es']);
    expect(p.ageBand, AgeBand.adult);
    expect(p.interests, ['food']);
  });

  test('StoredAttempt rejects a sample buffer that is not x,y,t,p', () {
    expect(() => StoredAttempt(itemId: 'a', createdAt: DateTime.utc(2026), samples: Float32List(3)),
        throwsArgumentError);
  });
}
