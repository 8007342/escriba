import 'package:web/web.dart' as web;

/// Call it from a tap: browsers block new tabs that no tap asked for. The
/// new page gets no handle on this one.
void openInNewTab(Uri url) => web.window.open(url.toString(), '_blank', 'noopener,noreferrer');
