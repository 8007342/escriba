/// The closed notebook that the web page draws before the app is there
/// (`web/index.html`, `window.__escribaCover`).
library;

import 'dart:typed_data';

import 'package:flutter/painting.dart';

export 'cover_page_stub.dart' if (dart.library.js_interop) 'cover_page_web.dart';

/// A picture for the back of the cover, RGBA.
typedef CoverBack = ({Uint8List pixels, int width, int height});

abstract interface class CoverPage {
  /// The hand the app was last used with, known before its data is open.
  bool get leftHanded;

  /// The app draws the closed notebook at [cover] on a screen of [size], its
  /// coils from [coils]`.$1` to `.$2`: the page moves its own there if it is
  /// elsewhere, and remembers the place for the next start.
  void up(Rect cover, (double, double) coils, Size size, {required bool leftHanded});

  /// The app is ready and makes its last preparations for the turn: the page
  /// completes the engraving meanwhile.
  void hurry();

  /// Whether it knows [turn]; an older page does not.
  bool get turns;

  /// The page turns its cover over by itself: the browser does that more
  /// smoothly than frames of this app. The open notebook is painted under it;
  /// in landscape [back] is a picture of its left page, which lies at [at].
  /// Calls [began] when the cover starts to move, and [done] when it lies and
  /// the page's cover is gone. False if it did not work out: then [finish].
  bool turn({CoverBack? back, Rect? at, required void Function() began, required void Function() done});

  /// The app is ready: the page completes the engraving and goes. Completes
  /// when it is gone.
  Future<void> finish();
}
