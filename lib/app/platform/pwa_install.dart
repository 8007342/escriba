/// Web PWA install bridge (`beforeinstallprompt` / `appinstalled`).
library;

export 'pwa_install_stub.dart' if (dart.library.js_interop) 'pwa_install_web.dart';
