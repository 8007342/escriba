/// The sound of a notebook riffled through, made here: no sound file.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'riffle_player_native.dart' if (dart.library.js_interop) 'riffle_player_web.dart';
import 'speech_service.dart';

/// When each leaf of a riffle turns: slowly at first, a flurry in the middle,
/// slowly at the end. The eye (`page_riffle.dart`) and the ear share it.
class RiffleTiming {
  const RiffleTiming(this.leaves, this.length);

  static const landscape = RiffleTiming(12, Duration(milliseconds: 1100));
  static const single = RiffleTiming(10, Duration(milliseconds: 1000));

  /// On to the next scribble.
  static const next = RiffleTiming(3, Duration(milliseconds: 450));

  final int leaves;
  final Duration length;

  static const leaf = Duration(milliseconds: 260);

  double get _seconds => length.inMicroseconds / 1e6;
  double get leafSeconds => math.min(leaf.inMicroseconds / 1e6, _seconds);

  /// When leaf [i] lifts, in seconds.
  double start(int i) => leaves < 2 ? 0 : _when(i / (leaves - 1)) * (_seconds - leafSeconds);

  /// When a share [x] of the leaves has lifted: easeInOutCubic read backwards.
  static double _when(double x) => x < 0.5
      ? math.pow(x / 4, 1 / 3).toDouble()
      : 1 - math.pow(2 * (1 - x), 1 / 3).toDouble() / 2;
}

/// One brush of paper per leaf: noise through a narrow band that rises, quick
/// to begin, quicker to end. Between -1 and 1, the loudest at -14 dBFS.
Float32List riffleSamples(RiffleTiming t, {int rate = 44100, int seed = 11}) {
  final r = math.Random(seed);
  final out = Float32List(((t.length.inMicroseconds / 1e6 + 0.08) * rate).ceil());
  for (var i = 0; i < t.leaves; i++) {
    final from = (t.start(i) * rate).round() + (r.nextDouble() * 0.004 * rate).round();
    final n = ((0.055 + r.nextDouble() * 0.020) * rate).round();
    final low = 1500 + r.nextDouble() * 900, loud = 0.65 + r.nextDouble() * 0.35;
    // A resonant band-pass (state variable filter) over white noise.
    var band = 0.0, deep = 0.0;
    for (var k = 0; k < n && from + k < out.length; k++) {
      final x = k / n;
      final centre = low + (3800 - low) * x;
      final f = 2 * math.sin(math.pi * centre / rate);
      final high = (r.nextDouble() * 2 - 1) - deep - 0.9 * band;
      band += f * high;
      deep += f * band;
      final attack = math.min(1.0, k / (0.004 * rate));
      final end = math.min(1.0, (n - k) / (0.004 * rate));
      out[from + k] += band * attack * end * math.exp(-4.2 * x) * loud;
    }
  }
  var peak = 0.0;
  for (final v in out) {
    peak = math.max(peak, v.abs());
  }
  final gain = math.pow(10, -14 / 20) / (peak == 0 ? 1 : peak);
  for (var i = 0; i < out.length; i++) {
    out[i] *= gain;
  }
  return out;
}

/// Plays the riffle on the app's one audio context, the speech's. Silent when
/// it is [muted] or the browser does not let it sound now; nothing waits.
class RiffleSound {
  RiffleSound(this.speech);

  final SpeechService speech;
  final RifflePlayer _player = RifflePlayer();
  final Map<RiffleTiming, Float32List> _made = {};

  /// [gesture]: a tap brought it, so the browser may be asked for sound. A
  /// riffle that comes by itself plays only when sound is on already.
  void play(RiffleTiming t, {bool muted = false, bool gesture = true}) {
    if (muted) return;
    _player.play(speech, _made[t] ??= riffleSamples(t), 44100, ask: gesture);
  }
}
