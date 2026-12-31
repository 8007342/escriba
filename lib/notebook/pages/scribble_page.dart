import 'package:flutter/widgets.dart';

import '../../app/section.dart';
import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';
import '../paper_painter.dart';

/// A scribble ([PracticeLeaf.scribble]). Nothing leads here yet.
/// Stub, blank paper: `nf-scribbles` fills this file.
class ScribblePage extends StatelessWidget {
  const ScribblePage({super.key, required this.vm, required this.side, this.onLeaf});

  final PracticeViewModel vm;
  final PageSide side;

  /// Turns to another of the run's pages.
  final ValueChanged<PracticeLeaf>? onLeaf;

  @override
  Widget build(BuildContext context) => const RuledPage(children: []);
}
