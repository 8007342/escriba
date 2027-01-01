import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../notebook_ui/notebook_ui.dart';
import '../../scribbles/doodles.dart';
import '../../scribbles/library.dart';
import '../../scribbles/mulberry.dart';
import '../../scribbles/painter.dart';

/// A few rules of free paper with a small scene and two or three drawings on
/// them, as at the foot of a page nobody needs any more. [seed] chooses them.
/// It says nothing, and a page that asks something names what must not be seen
/// in [avoid].
class DoodleRow extends StatefulWidget {
  const DoodleRow(this.seed, {super.key, this.lines = 5, this.avoid = const {}});

  final String seed;
  final int lines;
  final Set<String> avoid;

  @override
  State<DoodleRow> createState() => _DoodleRowState();
}

class _DoodleRowState extends State<DoodleRow> {
  ScribblePainter? _painter;
  Object? _of;

  @override
  void initState() {
    super.initState();
    if (ScribbleLibrary.shared == null) {
      unawaited(
        ScribbleLibrary.share().then((l) {
          if (mounted && l != null) setState(() {});
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: RulesScope.of(context).lineSpacing * widget.lines,
    child: ExcludeSemantics(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, c) {
            final lib = ScribbleLibrary.shared, of = (c.biggest, widget.seed, lib);
            if (lib == null) return const SizedBox.expand();
            if (_of != of) {
              _of = of;
              _painter = ScribblePainter(doodleStrip(c.biggest, hashText(widget.seed), lib, avoid: widget.avoid), lib);
            }
            return RasterizedPaint(key: const Key('doodle-row'), painter: _painter!);
          },
        ),
      ),
    ),
  );
}
