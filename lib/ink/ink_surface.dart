// The writing surface: a Flutter Listener (input) around two CustomPaint
// layers (guides; dry + wet ink), per design decisions D2 and D3. Each layer
// sits in its own RepaintBoundary and repaints only on change, so an idle
// surface costs no frames.

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'ink_controller.dart';
import 'input/listener_ink_source.dart';
import 'model.dart';
import 'render/brushes.dart';
import 'render/ink_painters.dart';

export 'render/ink_painters.dart' show GuideHeights, GuideKind;

class InkSurface extends StatefulWidget {
  const InkSurface({
    super.key,
    required this.controller,
    this.brush = const PressurePenBrush(),
    this.guide = GuideKind.box,
    this.guideColor = const Color(0x553E6FB0),
    this.guideHeights,
    this.dashedBox = false,
    this.frame,
    this.traceGlyph,
    this.glyphStyle,
    this.glyphDirection,
    this.palmRadius = 24,
    this.enabled = true,
    this.semanticsLabel = 'Writing area. Write with a pen, a finger or a mouse.',
    this.semanticsIdentifier,
  });

  final InkController controller;
  final Brush brush;
  final GuideKind guide;
  final Color guideColor;

  /// The script's heights, for the guides that show them.
  final GuideHeights? guideHeights;

  /// See [GuidePainter.dashedBox].
  final bool dashedBox;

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

  /// Stable id for browser end-to-end scripts (on the web it becomes the
  /// `flt-semantics-identifier` attribute of this surface's node, whose
  /// rect is exactly the writing surface).
  final String? semanticsIdentifier;

  @override
  State<InkSurface> createState() => InkSurfaceState();
}

class InkSurfaceState extends State<InkSurface> {
  late ListenerInkSource _source;
  final DryInkCache _dry = DryInkCache();

  /// The dry ink layer (diagnostics and tests).
  @visibleForTesting
  DryInkCache get dryInk => _dry;

  @override
  void initState() {
    super.initState();
    _source = ListenerInkSource(widget.controller, palmRadius: widget.palmRadius, enabled: widget.enabled);
  }

  @override
  void didUpdateWidget(InkSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller || oldWidget.palmRadius != widget.palmRadius) {
      _source = ListenerInkSource(widget.controller, palmRadius: widget.palmRadius);
    }
    _source.enabled = widget.enabled;
  }

  @override
  void dispose() {
    _dry.dispose();
    super.dispose();
  }

  /// Publishes the surface size and the frame in effect to the controller
  /// (grading and the capability probe read them).
  void _publish(Size size) {
    widget.controller
      ..surfaceWidth = size.width
      ..surfaceHeight = size.height
      ..frame = widget.frame ?? LessonFrame.fitted(size.width, size.height);
  }

  @override
  Widget build(BuildContext context) {
    final direction = widget.glyphDirection ?? Directionality.maybeOf(context) ?? TextDirection.ltr;
    return Semantics(
      label: widget.semanticsLabel,
      identifier: widget.semanticsIdentifier,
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
          child: LayoutBuilder(builder: (context, constraints) {
            _publish(constraints.biggest);
            return Stack(fit: StackFit.expand, children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: GuidePainter(
                    guide: widget.guide,
                    guideColor: widget.guideColor,
                    heights: widget.guideHeights,
                    dashedBox: widget.dashedBox,
                    frame: widget.frame,
                    traceGlyph: widget.traceGlyph,
                    glyphStyle: widget.glyphStyle,
                    glyphDirection: direction,
                    // Fonts loaded later (a platform fallback font, or a
                    // script font registered after the first frame).
                    repaint: PaintingBinding.instance.systemFonts,
                  ),
                ),
              ),
              RepaintBoundary(
                child: CustomPaint(
                  painter: InkPainter(controller: widget.controller, brush: widget.brush, cache: _dry),
                ),
              ),
            ]);
          }),
        ),
      ),
    );
  }
}
