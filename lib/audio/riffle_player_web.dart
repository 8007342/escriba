import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'speech_service.dart';
import 'speech_web.dart';

/// Plays samples on the audio context of the speech service.
class RifflePlayer {
  final Map<Float32List, JSObject> _buffers = Map.identity();
  JSObject? _context;

  void play(SpeechService speech, Float32List samples, int rate, {required bool ask}) {
    if (speech is! WebSpeechService) return;
    try {
      if (ask) speech.unlockFromGesture();
      final ctx = speech.audioContext;
      if (ctx == null) return;
      if (_state(ctx) == 'running') return _start(ctx, samples, rate, 0);
      if (!ask) return;
      // Suspended, or `interrupted` as Safari says after a call. If it is
      // back at once, the sound joins the leaves where they are by then.
      final since = Stopwatch()..start();
      final back = ctx.callMethod<JSAny?>('resume'.toJS);
      if (back == null || !back.isA<JSPromise>()) return;
      (back as JSPromise).toDart.then((_) {
        if (since.elapsedMilliseconds < 250 && _state(ctx) == 'running') {
          _start(ctx, samples, rate, since.elapsedMicroseconds / 1e6);
        }
      }, onError: (_) {});
    } catch (_) {
      // No sound is no harm.
    }
  }

  static String? _state(JSObject ctx) => (ctx.getProperty<JSAny?>('state'.toJS) as JSString?)?.toDart;

  void _start(JSObject ctx, Float32List samples, int rate, double offset) {
    try {
      if (!identical(_context, ctx)) _buffers.clear();
      _context = ctx;
      final buffer = _buffers[samples] ??= () {
        final b = ctx.callMethod<JSObject>('createBuffer'.toJS, 1.toJS, samples.length.toJS, rate.toJS);
        b.callMethod<JSAny?>('copyToChannel'.toJS, samples.toJS, 0.toJS);
        return b;
      }();
      final source = ctx.callMethod<JSObject>('createBufferSource'.toJS);
      source.setProperty('buffer'.toJS, buffer);
      source.callMethod<JSAny?>('connect'.toJS, ctx.getProperty<JSObject>('destination'.toJS));
      source.callMethod<JSAny?>('start'.toJS, 0.toJS, offset.toJS);
    } catch (_) {
      // No sound is no harm.
    }
  }
}
