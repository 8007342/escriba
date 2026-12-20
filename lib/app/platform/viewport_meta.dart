/// Pure viewport-meta math for the stylus/finger writing surface.
///
/// Flutter's full-page embedding removes the page's `<meta name="viewport">`
/// at engine start and writes its own
/// (`width=device-width, initial-scale=1.0, maximum-scale=5.0`), dropping the
/// `viewport-fit=cover` and `user-scalable=no` that `web/index.html`
/// declares. On iOS that leaves an installed (home-screen) app whose status
/// bar is translucent drawing under the status bar while touches are
/// reported relative to the area below it, so finger ink lands about one
/// status-bar height (≈ 1 cm) below the finger; and in Safari it re-enables
/// pinch/double-tap zoom, whose visual-viewport offset displaces touches the
/// same way. [writingViewportContent] restores what the page needs.
library;

/// Descriptors the writing surface needs, whatever the engine wrote.
const Map<String, String> kWritingViewport = {
  'width': 'device-width',
  'initial-scale': '1',
  'maximum-scale': '1',
  'user-scalable': 'no',
  'viewport-fit': 'cover',
};

/// Parses a viewport `content` string (`a=b, c=d`) into ordered pairs.
Map<String, String> parseViewport(String? content) {
  final out = <String, String>{};
  if (content == null) return out;
  for (final part in content.split(RegExp(r'[,;]'))) {
    final kv = part.split('=');
    final k = kv.first.trim().toLowerCase();
    if (k.isEmpty) continue;
    out[k] = kv.length > 1 ? kv.sublist(1).join('=').trim() : '';
  }
  return out;
}

/// [content] with every [kWritingViewport] descriptor forced (others kept).
String writingViewportContent(String? content) {
  final m = {...parseViewport(content), ...kWritingViewport};
  return [for (final e in m.entries) e.value.isEmpty ? e.key : '${e.key}=${e.value}'].join(', ');
}

/// Whether [content] already says everything [kWritingViewport] needs.
bool isWritingViewport(String? content) {
  final m = parseViewport(content);
  return kWritingViewport.entries.every((e) => m[e.key] == e.value);
}

/// The document scroll that must be undone so that the Flutter view (fixed
/// at the layout viewport's origin) and the touch coordinates agree again:
/// iOS can scroll the window behind a `position: fixed` body (toolbar
/// collapse, rotation, a stray zoom), which moves what the learner sees
/// relative to where touches are reported. Null when nothing is displaced.
({double x, double y})? viewportDisplacement({
  required double scrollX,
  required double scrollY,
  double visualOffsetTop = 0,
  double visualOffsetLeft = 0,
  double scale = 1,
}) {
  const eps = 0.5;
  final displaced =
      scrollX.abs() > eps ||
      scrollY.abs() > eps ||
      visualOffsetTop.abs() > eps ||
      visualOffsetLeft.abs() > eps ||
      (scale - 1).abs() > 0.01;
  return displaced ? (x: scrollX + visualOffsetLeft, y: scrollY + visualOffsetTop) : null;
}
