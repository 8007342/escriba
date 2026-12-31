/// The apps' repository: the same [IdbRepository] on a SQLite file.
///
/// The file lies in sqflite's own folder (Documents on iOS, databases on
/// Android). Both belong to the app alone and are part of the device backup.
/// Elsewhere (the Dart VM, in tests) nothing is kept.
library;

import 'dart:io' show Platform;

import 'package:idb_shim/idb.dart' show IdbFactory;
import 'package:idb_shim/idb_client_memory.dart' show idbFactoryMemory;
import 'package:idb_sqflite/idb_sqflite.dart' show getIdbFactorySqflite;
import 'package:sqflite/sqflite.dart' as sqflite;

import 'idb_repository.dart';
import 'repository.dart';

Repository createDefaultRepository({String dbName = 'escriba'}) =>
    IdbRepository(_isApp ? _sqlite : idbFactoryMemory, dbName: _isApp ? '$dbName.db' : dbName);

/// Made once: each factory keeps its own list of open databases.
final IdbFactory _sqlite = getIdbFactorySqflite(sqflite.databaseFactory);

/// Not `defaultTargetPlatform`: tests change that one.
final bool _isApp = Platform.isIOS || Platform.isAndroid;
