/// Hands a picture to the system: share, copy, save. On the web by the
/// browser; elsewhere not yet (a native build fills in the stub).
library;

import 'dart:typed_data';

import 'share_image_stub.dart' if (dart.library.js_interop) 'share_image_web.dart';

/// What this device can do with a picture.
typedef PictureWays = ({bool share, bool copy, bool save});

enum PictureOutcome {
  done,

  /// The learner closed the system's sheet. Not an error.
  cancelled,
  failed,
}

/// Every call must come straight from a tap, with the bytes ready: browsers
/// refuse one that comes after an `await`. None of them throws.
abstract class PictureSharing {
  const PictureSharing();

  /// Tests give their own.
  static PictureSharing instance = createPictureSharing();

  /// Asked once; it does not change while the app runs.
  PictureWays get ways;

  Future<PictureOutcome> share(Uint8List png, String text);
  Future<PictureOutcome> copy(Uint8List png);
  Future<PictureOutcome> save(Uint8List png);
}

/// The name the picture is given: always the same, it tells nothing.
const String pictureName = 'escriba-scribble.png';
