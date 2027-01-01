import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

/// Downloads [text] as [name]; an app on the home screen of an iPad has no
/// downloads and hands it to the share sheet. Call it straight from a tap.
Future<bool> saveText(String name, String text) async {
  try {
    final n = web.window.navigator;
    if (((n as JSObject)['standalone'] as JSBoolean?)?.toDart == true) {
      final file = web.File(<web.BlobPart>[text.toJS].toJS, name, web.FilePropertyBag(type: 'application/json'));
      await n.share(web.ShareData(files: [file].toJS)).toDart;
      return true;
    }
    final url = web.URL.createObjectURL(web.Blob(<web.BlobPart>[text.toJS].toJS, web.BlobPropertyBag(type: 'application/json')));
    final a = web.HTMLAnchorElement()
      ..href = url
      ..download = name
      ..style.display = 'none';
    web.document.body!.append(a);
    a
      ..click()
      ..remove();
    Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
    return true;
  } catch (_) {
    return false;
  }
}

Map<String, Object?> describeDevice() {
  final w = web.window, n = w.navigator, s = w.screen;
  return {
    'userAgent': n.userAgent,
    'platform': n.platform,
    'pixelRatio': w.devicePixelRatio,
    'screen': [s.width, s.height],
    'window': [w.innerWidth, w.innerHeight],
    'touchPoints': n.maxTouchPoints,
    'finePointer': w.matchMedia('(pointer: fine)').matches,
    // Without it (an http address that is not localhost) browsers leave out
    // the points between two frames.
    'secure': w.isSecureContext,
  };
}
