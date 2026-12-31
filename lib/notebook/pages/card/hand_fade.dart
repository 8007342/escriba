import 'package:flutter/widgets.dart';

import '../stroke_demo.dart' show reduceMotionOf;

/// Fades a model in when the hand it is drawn in changes: what is on screen
/// is in the new hand at once, and nothing is rebuilt under the pen.
class HandFade extends StatelessWidget {
  const HandFade({super.key, required this.second, required this.builder});

  /// The model is in the script's second hand.
  final bool second;

  /// Given how much of the model to show, 0 to 1.
  final Widget Function(BuildContext context, double shown) builder;

  @override
  Widget build(BuildContext context) {
    final end = second ? 1.0 : 0.0;
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: reduceMotionOf(context) ? 0 : 120),
      tween: Tween(end: end),
      builder: (context, v, _) => builder(context, 1 - (v - end).abs()),
    );
  }
}
