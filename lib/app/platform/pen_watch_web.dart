import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:web/web.dart' as web;

/// Counts the pointer events of the page while something is pressed. It only
/// listens: nothing is kept but the sums of [take].
class PenWatch {
  PenWatch() {
    for (final t in const ['pointerdown', 'pointermove', 'pointerup']) {
      web.window.addEventListener(t, _on, _options);
    }
  }

  /// Whether a press that begins at this place of the page is writing (null: all
  /// are). A tap on a button with the mouse says nothing about the pen.
  bool Function(double x, double y)? writing;
  bool _counts = false;

  static final _options = web.AddEventListenerOptions(capture: true, passive: true);
  late final JSFunction _on = _see.toJS;

  Set<String> _types = {};
  int _events = 0, _points = 0;
  double _down = 0, _since = 0;
  (double, double)? _pressure, _tiltX, _tiltY, _altitude;

  static (double, double) _wide((double, double)? r, double v) => r == null ? (v, v) : (math.min(r.$1, v), math.max(r.$2, v));

  void _see(web.PointerEvent e) {
    if (e.type == 'pointerdown') {
      _counts = writing?.call(e.clientX.toDouble(), e.clientY.toDouble()) ?? true;
      _since = e.timeStamp;
    }
    if (!_counts) return;
    if (e.buttons == 0) {
      if (e.type == 'pointerup' && _since > 0) _down += e.timeStamp - _since;
      _since = 0;
      return;
    }
    _types.add(e.pointerType);
    _events++;
    final own = e as JSObject;
    final more = own.has('getCoalescedEvents') ? e.getCoalescedEvents().length : 1;
    _points += math.max(1, more);
    _pressure = _wide(_pressure, e.pressure.toDouble());
    _tiltX = _wide(_tiltX, e.tiltX.toDouble());
    _tiltY = _wide(_tiltY, e.tiltY.toDouble());
    if (own['altitudeAngle'] case final JSNumber a?) _altitude = _wide(_altitude, a.toDartDouble);
  }

  Map<String, Object?> take() {
    List<double>? both((double, double)? r) => r == null ? null : [for (final v in [r.$1, r.$2]) double.parse(v.toStringAsFixed(3))];
    final out = <String, Object?>{
      'pointerTypes': [..._types],
      'events': _events,
      // With those the browser had put together into one event.
      'samples': _points,
      'pressedMs': _down.round(),
      if (_down > 0) 'pointsPerSecond': (_points * 1000 / _down).round(),
      'pressure': both(_pressure),
      'tiltX': both(_tiltX),
      'tiltY': both(_tiltY),
      'altitude': ?both(_altitude),
      'pixelRatio': web.window.devicePixelRatio,
    };
    _types = {};
    _events = _points = 0;
    _down = 0;
    _pressure = _tiltX = _tiltY = _altitude = null;
    return out;
  }

  void dispose() {
    for (final t in const ['pointerdown', 'pointermove', 'pointerup']) {
      web.window.removeEventListener(t, _on, _options);
    }
  }
}
