import 'dart:typed_data';

import 'speech_service.dart';

/// Outside a browser the riffle makes no sound.
class RifflePlayer {
  void play(SpeechService speech, Float32List samples, int rate, {required bool ask}) {}
}
