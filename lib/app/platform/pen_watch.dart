/// What the browser itself says of the pen, beside what reaches the app:
/// needed to tell two computers with the same tablet apart.
library;

export 'pen_watch_stub.dart' if (dart.library.js_interop) 'pen_watch_web.dart';
