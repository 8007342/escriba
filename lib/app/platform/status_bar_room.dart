import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Keeps the notebook clear of the clock on an iPad. In landscape iPadOS gives
/// a top safe area of about 10 points, less than its status text needs, so the
/// clock lay on the Scribbles tab. Only in the native app, and only where there
/// is a status bar at all.
class StatusBarRoom extends StatelessWidget {
  const StatusBarRoom({super.key, required this.child});

  final Widget child;

  static const double needed = 24;

  static EdgeInsets _roomy(EdgeInsets p) => p.top > 0 && p.top < needed ? p.copyWith(top: needed) : p;

  @override
  Widget build(BuildContext context) {
    final q = MediaQuery.of(context);
    final native = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    return MediaQuery(
      data: native ? q.copyWith(padding: _roomy(q.padding), viewPadding: _roomy(q.viewPadding)) : q,
      child: child,
    );
  }
}
