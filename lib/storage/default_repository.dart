/// The app's repository: IndexedDB in the browser (idb_shim falls back to
/// memory where IndexedDB is missing, e.g. on the Dart VM).
library;

import 'package:idb_shim/idb_browser.dart' show idbFactoryBrowser;

import 'idb_repository.dart';
import 'repository.dart';

Repository createDefaultRepository({String dbName = 'escriba'}) => IdbRepository(idbFactoryBrowser, dbName: dbName);
