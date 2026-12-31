import 'dart:typed_data';

import 'speech_native.dart';
import 'speech_service.dart';

/// Plays the riffle through the speech channel of the iOS app; silent elsewhere.
class RifflePlayer {
  final Map<Float32List, Uint8List> _wavs = Map.identity();

  void play(SpeechService speech, Float32List samples, int rate, {required bool ask}) {
    if (speech is NativeSpeechService) speech.playWav(_wavs[samples] ??= wavOf(samples, rate));
  }
}

/// [samples] (-1 to 1, one channel) as a 16-bit WAV file.
Uint8List wavOf(Float32List samples, int rate) {
  final size = samples.length * 2;
  final d = ByteData(44 + size);
  void tag(int at, String s) {
    for (var i = 0; i < 4; i++) {
      d.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  tag(0, 'RIFF');
  d.setUint32(4, 36 + size, Endian.little);
  tag(8, 'WAVE');
  tag(12, 'fmt ');
  d.setUint32(16, 16, Endian.little);
  d.setUint16(20, 1, Endian.little); // PCM
  d.setUint16(22, 1, Endian.little); // one channel
  d.setUint32(24, rate, Endian.little);
  d.setUint32(28, rate * 2, Endian.little);
  d.setUint16(32, 2, Endian.little);
  d.setUint16(34, 16, Endian.little);
  tag(36, 'data');
  d.setUint32(40, size, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    d.setInt16(44 + i * 2, (samples[i].clamp(-1.0, 1.0) * 32767).round(), Endian.little);
  }
  return d.buffer.asUint8List();
}
