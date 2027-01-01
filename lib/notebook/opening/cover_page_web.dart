import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/painting.dart';

import 'cover_page.dart';

/// Null when the page has no cover (an older page kept by the browser, or a
/// script that failed).
CoverPage? coverPage() {
  try {
    final o = globalContext.getProperty<JSAny?>('__escribaCover'.toJS);
    return o != null && o.isA<JSObject>() ? _Page(o as JSObject) : null;
  } catch (_) {
    return null;
  }
}

class _Page implements CoverPage {
  _Page(this._o);

  final JSObject _o;

  @override
  bool get leftHanded {
    try {
      return _o.getProperty<JSBoolean>('left'.toJS).toDart;
    } catch (_) {
      return false;
    }
  }

  @override
  void up(Rect cover, (double, double) coils, Size size, {required bool leftHanded}) {
    try {
      final r = [cover.left, cover.top, cover.right, cover.bottom, coils.$1, coils.$2];
      _o.callMethodVarArgs<JSAny?>('up'.toJS, [
        [for (final v in r) v.toJS].toJS,
        size.width.toJS,
        size.height.toJS,
        leftHanded.toJS,
      ]);
    } catch (_) {}
  }

  @override
  void hurry() {
    try {
      _o.callMethod<JSAny?>('hurry'.toJS);
    } catch (_) {} // An older page: finish() does it.
  }

  @override
  bool get turns {
    try {
      return _o.has('turn');
    } catch (_) {
      return false;
    }
  }

  @override
  bool turn({CoverBack? back, Rect? at, required void Function() began, required void Function() done}) {
    try {
      return _o.callMethodVarArgs<JSBoolean>('turn'.toJS, [
        back?.pixels.toJS,
        (back?.width ?? 0).toJS,
        (back?.height ?? 0).toJS,
        at == null ? null : [for (final v in [at.left, at.top, at.right, at.bottom]) v.toJS].toJS,
        began.toJS,
        done.toJS,
      ]).toDart;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> finish() {
    final gone = Completer<void>();
    void done() {
      if (!gone.isCompleted) gone.complete();
    }

    try {
      _o.callMethod<JSAny?>('finish'.toJS, done.toJS);
    } catch (_) {
      done();
    }
    return gone.future;
  }
}
