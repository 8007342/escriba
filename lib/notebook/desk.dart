import 'package:flutter/widgets.dart';

import '../app/view_models.dart';
import '../notebook_ui/raster_paint.dart';
import 'notebook.dart';
import 'wood_painter.dart';

/// The whole screen: a warm wooden desk with the open notebook on it.
class Desk extends StatelessWidget {
  const Desk({super.key, required this.viewModels, this.initial, this.reveal, this.notebookKey});

  final NotebookViewModels viewModels;
  /// See [Notebook].
  final NotebookPlace? initial;
  final Animation<double>? reveal;
  final GlobalKey<NotebookState>? notebookKey;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(
          child: RasterizedPaint(painter: WoodPainter()),
        ),
        SafeArea(
          child: Notebook(key: notebookKey, viewModels: viewModels, initial: initial, reveal: reveal),
        ),
      ],
    );
  }
}
