import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'viewport_meta.dart';

@JS('window')
external JSObject get _window;

@JS('document')
external JSObject get _document;

bool _installed = false;

/// Rewrites the engine's viewport meta tag (and any later one) so it keeps
/// `viewport-fit=cover`, no zoom; resets any window scroll / zoom that would
/// displace touches from what is drawn.
void installWritingViewport() {
  if (_installed) return;
  _installed = true;
  try {
    _fixMeta();
    final head = _document.getProperty<JSObject>('head'.toJS);
    final ctor = _window.getProperty<JSFunction?>('MutationObserver'.toJS);
    if (ctor != null) {
      final observer = ctor.callAsConstructor<JSObject>(((JSAny _, JSAny _) => _fixMeta()).toJS);
      final opts = JSObject()
        ..setProperty('childList'.toJS, true.toJS)
        ..setProperty('subtree'.toJS, true.toJS)
        ..setProperty('attributes'.toJS, true.toJS);
      observer.callMethod<JSAny?>('observe'.toJS, head, opts);
    }
    final listener = ((JSAny _) => _undoDisplacement()).toJS;
    _window.callMethod<JSAny?>('addEventListener'.toJS, 'scroll'.toJS, listener);
    _window.callMethod<JSAny?>('addEventListener'.toJS, 'orientationchange'.toJS, listener);
    final vv = _window.getProperty<JSObject?>('visualViewport'.toJS);
    vv?.callMethod<JSAny?>('addEventListener'.toJS, 'scroll'.toJS, listener);
    vv?.callMethod<JSAny?>('addEventListener'.toJS, 'resize'.toJS, listener);
    _undoDisplacement();
  } catch (_) {}
}

void _fixMeta() {
  try {
    final metas = _document.callMethod<JSObject>('querySelectorAll'.toJS, 'meta[name="viewport"]'.toJS);
    final n = (metas.getProperty<JSNumber>('length'.toJS)).toDartInt;
    for (var i = 0; i < n; i++) {
      final m = metas.callMethod<JSObject>('item'.toJS, i.toJS);
      final content = m.callMethod<JSString?>('getAttribute'.toJS, 'content'.toJS)?.toDart;
      if (!isWritingViewport(content)) {
        m.callMethod<JSAny?>('setAttribute'.toJS, 'content'.toJS, writingViewportContent(content).toJS);
      }
    }
  } catch (_) {}
}

double _num(JSObject? o, String k, [double fallback = 0]) {
  final v = o?.getProperty<JSAny?>(k.toJS);
  return v != null && v.isA<JSNumber>() ? (v as JSNumber).toDartDouble : fallback;
}

void _undoDisplacement() {
  try {
    final vv = _window.getProperty<JSObject?>('visualViewport'.toJS);
    final d = viewportDisplacement(
      scrollX: _num(_window, 'scrollX'),
      scrollY: _num(_window, 'scrollY'),
      visualOffsetTop: _num(vv, 'offsetTop'),
      visualOffsetLeft: _num(vv, 'offsetLeft'),
      scale: _num(vv, 'scale', 1),
    );
    if (d == null) return;
    _window.callMethod<JSAny?>('scrollTo'.toJS, 0.toJS, 0.toJS);
    _fixMeta();
  } catch (_) {}
}

bool? platformPrefersCoarsePointer() {
  try {
    final mq = _window.callMethod<JSObject>('matchMedia'.toJS, '(pointer: coarse)'.toJS);
    return mq.getProperty<JSBoolean>('matches'.toJS).toDart;
  } catch (_) {
    return null;
  }
}
