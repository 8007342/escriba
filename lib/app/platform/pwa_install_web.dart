import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';

@JS('window')
external JSObject get _window;

/// Web bridge to `window.__escribaPwa` initialized in `web/index.html`.
class PwaInstallBridge {
  PwaInstallBridge() {
    _sync();
    _attachListener();
  }

  final ValueNotifier<bool> _canInstall = ValueNotifier<bool>(false);

  ValueListenable<bool> get canInstall => _canInstall;

  JSObject? get _api {
    try {
      final v = _window.getProperty<JSAny?>('__escribaPwa'.toJS);
      return v != null && v.isA<JSObject>() ? v as JSObject : null;
    } catch (_) {
      return null;
    }
  }

  void _sync() {
    try {
      final api = _api;
      if (api == null) return;
      final ready = (api.getProperty<JSAny?>('canInstall'.toJS) as JSBoolean?)?.toDart ?? false;
      _canInstall.value = ready;
    } catch (_) {}
  }

  void _attachListener() {
    try {
      final api = _api;
      if (api == null) return;
      api.setProperty(
        'onChange'.toJS,
        ((JSBoolean ready) {
          _canInstall.value = ready.toDart;
        }).toJS,
      );
    } catch (_) {}
  }

  Future<bool> promptInstall() async {
    try {
      final api = _api;
      if (api == null) return false;
      final promise = api.callMethod<JSAny?>('install'.toJS);
      if (promise != null && promise.isA<JSPromise>()) {
        final res = await (promise as JSPromise).toDart;
        _sync();
        return res != null && res.isA<JSBoolean>() && (res as JSBoolean).toDart;
      }
      _sync();
      return false;
    } catch (_) {
      return false;
    }
  }

  void dispose() => _canInstall.dispose();
}

PwaInstallBridge createPwaInstallBridge() => PwaInstallBridge();
