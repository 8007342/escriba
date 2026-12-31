import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'share_image.dart';

const _png = 'image/png';

web.File _file(Uint8List bytes) =>
    web.File(<web.BlobPart>[bytes.toJS].toJS, pictureName, web.FilePropertyBag(type: _png));

web.ShareData _data(Uint8List bytes, String text) => web.ShareData(files: [_file(bytes)].toJS, text: text);

/// The browser's own ways. Nothing here is awaited before the browser is
/// called, so the call still belongs to the tap.
class _WebSharing extends PictureSharing {
  @override
  late final PictureWays ways = _ways();

  static PictureWays _ways() {
    final n = web.window.navigator;
    final own = n as JSObject;
    bool ask(bool Function() f) {
      try {
        return f();
      } catch (_) {
        return false;
      }
    }

    return (
      share: ask(() => own.has('share') && own.has('canShare') && n.canShare(_data(Uint8List(8), 'x'))),
      copy: ask(
        () =>
            globalContext.has('ClipboardItem') &&
            own.has('clipboard') &&
            (own['clipboard'] as JSObject?)?.has('write') == true,
      ),
      // The installed app on an iPad or iPhone (only there `standalone`
      // exists) opens a download over itself; its share sheet saves instead.
      save: ask(() => (own['standalone'] as JSBoolean?)?.toDart != true && web.HTMLAnchorElement().download == ''),
    );
  }

  @override
  Future<PictureOutcome> share(Uint8List png, String text) =>
      _outcome(() => web.window.navigator.share(_data(png, text)));

  @override
  Future<PictureOutcome> copy(Uint8List png) => _outcome(() {
    final item = JSObject()..[_png] = web.Blob(<web.BlobPart>[png.toJS].toJS, web.BlobPropertyBag(type: _png));
    return web.window.navigator.clipboard.write([web.ClipboardItem(item)].toJS);
  });

  @override
  Future<PictureOutcome> save(Uint8List png) async {
    try {
      final url = web.URL.createObjectURL(_file(png));
      final a = web.HTMLAnchorElement()
        ..href = url
        ..download = pictureName
        ..style.display = 'none';
      web.document.body!.append(a);
      a
        ..click()
        ..remove();
      // Safari reads it a little after the click.
      Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
      return PictureOutcome.done;
    } catch (_) {
      return PictureOutcome.failed;
    }
  }

  /// Runs [call] at once and says how it ended.
  static Future<PictureOutcome> _outcome(JSPromise<JSAny?> Function() call) async {
    try {
      await call().toDart;
      return PictureOutcome.done;
    } catch (e) {
      // InvalidState: the system's sheet is still open from the last tap.
      final why = '$e';
      return why.contains('AbortError') || why.contains('InvalidStateError') ? PictureOutcome.cancelled : PictureOutcome.failed;
    }
  }
}

PictureSharing createPictureSharing() => _WebSharing();
