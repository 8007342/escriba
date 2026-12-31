/// The app's repository: IndexedDB in the browser, SQLite in the iOS and
/// Android apps.
library;

export 'default_repository_native.dart' if (dart.library.js_interop) 'default_repository_web.dart';
