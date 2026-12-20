/// Keeps the web viewport fit for writing (see `viewport_meta.dart`) and
/// reports the platform's primary pointer (`pointer: coarse` media query).
library;

export 'viewport_stub.dart' if (dart.library.js_interop) 'viewport_web.dart';
