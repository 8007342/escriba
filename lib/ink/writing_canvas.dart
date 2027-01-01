import 'package:flutter/widgets.dart';

import 'ink_controller.dart';
import 'ink_surface.dart';
import 'model.dart';
import 'render/brushes.dart';

/// The writing area on the Practice page: an [InkSurface] in a bordered,
/// rounded frame.
///
/// The surface paints with CustomPainters that repaint only when the ink
/// or the guides change (no game loop), so an idle page renders no frames.
///
/// Pass a [controller] to read the strokes or wire Undo/Clear buttons;
/// without one the canvas owns a private controller.
class WritingCanvas extends StatefulWidget {
  const WritingCanvas({
    super.key,
    this.controller,
    this.brush = const PressurePenBrush(),
    this.guide = GuideKind.ruled,
    this.guideHeights,
    this.dashedBox = false,
    this.framed = true,
    this.traceGlyph,
    this.glyphStyle,
    this.glyphDirection,
    this.frame,
    this.semanticsIdentifier,
  });

  final InkController? controller;
  final Brush brush;
  final GuideKind guide;

  /// See [InkSurface.guideHeights].
  final GuideHeights? guideHeights;

  /// See [GuidePainter.dashedBox].
  final bool dashedBox;

  /// With its own border, which also cuts the ink off. False: only the
  /// lesson box shows, and a stroke that leaves the surface is not cut.
  final bool framed;
  final String? traceGlyph;
  final TextStyle? glyphStyle;
  final TextDirection? glyphDirection;

  /// The lesson box (null: a centred square); grading uses the same frame.
  final LessonFrame? frame;

  /// See [InkSurface.semanticsIdentifier].
  final String? semanticsIdentifier;

  @override
  State<WritingCanvas> createState() => _WritingCanvasState();
}

class _WritingCanvasState extends State<WritingCanvas> {
  // Created once per page so rebuilds don't reset the ink.
  InkController? _own;

  InkController get _controller => widget.controller ?? (_own ??= InkController());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surface = InkSurface(
      controller: _controller,
      brush: widget.brush,
      guide: widget.guide,
      guideHeights: widget.guideHeights,
      dashedBox: widget.dashedBox,
      traceGlyph: widget.traceGlyph,
      glyphStyle: widget.glyphStyle,
      glyphDirection: widget.glyphDirection,
      frame: widget.frame,
      semanticsIdentifier: widget.semanticsIdentifier,
    );
    if (!widget.framed) return surface;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0x553E6FB0), width: 1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: surface,
      ),
    );
  }
}
