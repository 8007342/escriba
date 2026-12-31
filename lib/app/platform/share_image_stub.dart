import 'dart:typed_data';

import 'share_image.dart';

/// Non-web stub: no way out, so nothing offers to share.
class _NoSharing extends PictureSharing {
  const _NoSharing();

  @override
  PictureWays get ways => (share: false, copy: false, save: false);

  @override
  Future<PictureOutcome> share(Uint8List png, String text) async => PictureOutcome.failed;

  @override
  Future<PictureOutcome> copy(Uint8List png) async => PictureOutcome.failed;

  @override
  Future<PictureOutcome> save(Uint8List png) async => PictureOutcome.failed;
}

PictureSharing createPictureSharing() => const _NoSharing();
