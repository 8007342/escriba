// The writing surface: a Flutter Listener (input) around a Flame GameWidget
// (guides + dry/wet ink), per design decisions D2 and D3.

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'ink_controller.dart';
import 'input/listener_ink_source.dart';
import 'model.dart';
import 'render/brushes.dart';
import 'render/ink_game.dart';

export 'render/ink_game.dart' show GuideKind;

class InkSurface extends StatefulWidget {
  const InkSurface({
    super.key,
    required this.controller,
    this.brush = const PressurePenBrush(),
    this.guide = GuideKind.box,
    this.guideColor = const Color(0x553E6FB0),
    this.frame,
    this.traceGlyph,
    this.glyphStyle,
    this.glyphDirection,
    this.palmRadius = 24,
    this.enabled = true,
    this.semanticsLabel = 'Writing area. Write with a pen, a finger or a mouse.',
  });

  final InkController controller;
  final Brush brush;
  final GuideKind guide;
  final Color guideColor;

  /// Where the lesson box sits; null = a centred square fitted to the size.
  final LessonFrame? frame;

  /// A faint model glyph to trace over (trace mode), drawn in the box.
  final String? traceGlyph;

  /// Merged over the default faint style; set the font family per style.
  final TextStyle? glyphStyle;

  /// Defaults to the ambient Directionality.
  final TextDirection? glyphDirection;

  /// Touches with a larger contact radius (logical px) are palms.
  final double palmRadius;

  /// When false, input is ignored (e.g. during a demonstration).
  final bool enabled;
  final String semanticsLabel;

  @override
  State<InkSurface> createState() => _InkSurfaceState();
}

class _InkSurfaceState extends State<InkSurface> {
  late ListenerInkSource _source;
  late InkGame _game;

  @override
  void initState() {
    super.initState();
    _source = ListenerInkSource(widget.controller, palmRadius: widget.palmRadius, enabled: widget.enabled);
    _game = InkGame(controller: widget.controller, brush: widget.brush);
    _sync();
  }

  @override
  void didUpdateWidget(InkSurface old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller || old.palmRadius != widget.palmRadius) {
      _source = ListenerInkSource(widget.controller, palmRadius: widget.palmRadius);
      if (old.controller != widget.controller) {
        _game = InkGame(controller: widget.controller, brush: widget.brush);
      }
    }
    _sync();
  }

  void _sync() {
    _source.enabled = widget.enabled;
    _game
      ..brush = widget.brush
      ..guide = widget.guide
      ..guideColor = widget.guideColor
      ..frame = widget.frame
      ..traceGlyph = widget.traceGlyph
      ..glyphStyle = widget.glyphStyle;
    if (widget.frame != null) widget.controller.frame = widget.frame;
  }

  @override
  Widget build(BuildContext context) {
    _game.glyphDirection = widget.glyphDirection ?? Directionality.maybeOf(context) ?? TextDirection.ltr;
    return Semantics(
      label: widget.semanticsLabel,
      container: true,
      child: _source.wrap(
        // An eager recognizer wins the gesture arena on pointer-down, so an
        // ancestor scrollable never steals a stroke (a pan recognizer alone
        // loses to a vertical scroll, whose slop is smaller).
        RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            EagerGestureRecognizer: GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
              EagerGestureRecognizer.new,
              (_) {},
            ),
          },
          child: RepaintBoundary(child: GameWidget<InkGame>(game: _game)),
        ),
      ),
    );
  }
}
