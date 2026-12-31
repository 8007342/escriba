import 'dart:io';

import 'package:escriba/storage/default_repository_native.dart' as native;
import 'package:escriba/storage/storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idb_sqflite/idb_sqflite.dart' show getIdbFactorySqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' show databaseFactoryFfiNoIsolate;

import 'repository_contract_test.dart' show repositoryContract;

/// The repository of the iOS and Android apps, on a real SQLite file.
void main() {
  late Directory dir;
  setUpAll(() => dir = Directory.systemTemp.createTempSync('escriba-sqlite'));
  tearDownAll(() => dir.deleteSync(recursive: true));

  // A new factory each time, as after the app was closed and started again.
  Repository open(String name, {int? version}) =>
      IdbRepository(getIdbFactorySqflite(databaseFactoryFfiNoIsolate), dbName: '${dir.path}/$name.db', version: version);

  var n = 0;
  repositoryContract('SQLite', () => open('contract${n++}'));

  test('progress is there after the app is started again', () async {
    final a = open('restart');
    await a.open();
    await a.saveProfile(Profile.defaults().copyWith(targetScripts: ['deva']));
    await a.putItemState('deva-hi.ka', {'state': 'acquired'});
    await a.addAttempt(StoredAttempt.fromStrokes(
        itemId: 'deva-hi.ka', createdAt: DateTime.utc(2026), strokes: [[0.25, 0.5, 1, 0.75]]));
    await a.close();
    expect(File('${dir.path}/restart.db').existsSync(), isTrue);

    final b = open('restart');
    await b.open();
    expect((await b.loadProfile()).targetScripts, ['deva']);
    expect(await b.itemState('deva-hi.ka'), {'state': 'acquired'});
    expect((await b.attempts()).single.samples.toList(), [0.25, 0.5, 1, 0.75]);
    await b.close();
  });

  test('progress of an older version is kept', () async {
    final old = open('upgrade', version: 1);
    await old.open();
    await old.putItemState('cyrl-ru.a', {'state': 'acquired'});
    await old.close();
    final now = open('upgrade');
    await now.open();
    expect(now.schemaVersion, storageSchemaVersion);
    expect(await now.itemState('cyrl-ru.a'), {'state': 'acquired'});
    await now.close();
  });

  test('on the Dart VM the default repository opens and keeps nothing', () async {
    final a = native.createDefaultRepository(dbName: 'vm');
    await a.open();
    expect(await a.hasProfile(), isFalse);
    await a.close();
  });
}
