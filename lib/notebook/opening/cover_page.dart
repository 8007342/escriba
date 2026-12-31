/// The closed notebook that the web page draws before the app is there
/// (`web/index.html`, `window.__escribaCover`).
library;

import 'package:flutter/painting.dart';

export 'cover_page_stub.dart' if (dart.library.js_interop) 'cover_page_web.dart';

abstract interface class CoverPage {
  /// The hand the app was last used with, known before its data is open.
  bool get leftHanded;

  /// The app draws the closed notebook at [cover] on a screen of [size], its
  /// coils from [coils]`.$1` to `.$2`: the page moves its own there if it is
  /// elsewhere, and remembers the place for the next start.
  void up(Rect cover, (double, double) coils, Size size, {required bool leftHanded});

  /// The app is ready: the page completes the engraving and goes. Completes
  /// when it is gone.
  Future<void> finish();
}
