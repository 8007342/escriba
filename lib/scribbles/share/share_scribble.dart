/// The share icon beside the lifted corner (`nf-share-scribble` D1). It takes
/// all it needs from outside, so the page only has to place it.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../app/platform/share_image.dart';
import '../../app/rewards.dart' show RewardLevel;
import '../../notebook_ui/notebook_ui.dart';
import '../library.dart';
import 'postcard.dart';
import 'share_lines.dart';
import 'share_sheet.dart';

class ShareScribble extends StatefulWidget {
  const ShareScribble({
    super.key,
    required this.level,
    required this.scribble,
    required this.library,
    required this.languages,
    required this.onHold,
    this.onClosed,
    this.side = tap,
  });

  /// How well it was written.
  final RewardLevel level;
  final WrittenScribble scribble;
  final ScribbleLibrary library;

  /// The languages the learner reads, the best first: the funny line is in the
  /// first that has some, else in English.
  final List<String> languages;

  /// Holds the page. With a time: it does not turn by itself before that has
  /// passed from now. With null (the icon was tapped): not before [onClosed].
  final void Function(Duration? least) onHold;

  /// The sheet is closed again.
  final VoidCallback? onClosed;

  /// Side of the icon's tap area.
  final double side;

  static const double tap = 44;

  /// How long the icon stays before the page may turn.
  static const Duration stays = Duration(seconds: 6);

  /// Whether this device can hand out a picture at all.
  static bool get possible {
    final w = PictureSharing.instance.ways;
    return w.share || w.copy || w.save;
  }

  @override
  State<ShareScribble> createState() => _ShareScribbleState();
}

class _ShareScribbleState extends State<ShareScribble> {
  final OverlayPortalController _sheet = OverlayPortalController();

  /// What the sheet shows, whatever the page does meanwhile.
  late WrittenScribble _shared;
  ShareLines? _lines;
  ScribbleLibrary? _axolotl;
  late Future<void> _files;

  bool get _offered => ShareScribble.possible;

  @override
  void initState() {
    super.initState();
    if (_offered) _offer();
  }

  @override
  void didUpdateWidget(ShareScribble old) {
    super.didUpdateWidget(old);
    final another = old.scribble.seed != widget.scribble.seed || old.scribble.sentence.id != widget.scribble.sentence.id;
    if (_offered && another) _offer();
  }

  void _offer() {
    _files = _load();
    // The page may be building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _offered && !_sheet.isShowing) widget.onHold(ShareScribble.stays);
    });
  }

  /// Small files, fetched while the icon is looked at. Without them there is
  /// one line in English and a foot without a drawing.
  Future<void> _load() async {
    try {
      _lines ??= await ShareLines.load();
    } catch (_) {}
    try {
      _axolotl ??= await loadAxolotl();
    } catch (_) {}
  }

  void _open() {
    if (_sheet.isShowing) return;
    widget.onHold(null);
    _shared = widget.scribble;
    _sheet.show();
  }

  @override
  Widget build(BuildContext context) {
    if (!_offered) return const SizedBox.shrink();
    return OverlayPortal(
      controller: _sheet,
      overlayChildBuilder: (context) {
        final lines = _lines ?? ShareLines(const {'en': ['My keyboard is jealous.']});
        return ShareSheet(
          draw: () async {
            await _files;
            return drawPostcard(_shared, widget.library, axolotl: _axolotl);
          },
          lines: lines,
          language: lines.languageOf(widget.languages),
          onClose: () {
            _sheet.hide();
            widget.onClosed?.call();
          },
        );
      },
      child: Semantics(
        identifier: 'share-scribble',
        button: true,
        label: 'share this scribble',
        excludeSemantics: true,
        onTap: _open,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _open,
          child: SizedBox.square(
            dimension: widget.side,
            child: const RepaintBoundary(child: CustomPaint(painter: ShareIconPainter())),
          ),
        ),
      ),
    );
  }
}

/// An arrow leaving a small box, drawn with a pen.
class ShareIconPainter extends CustomPainter {
  const ShareIconPainter({this.color = NotebookPalette.ink});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.shortestSide / 44;
    canvas
      ..save()
      ..translate(size.width / 2 - 22 * u, size.height / 2 - 22 * u)
      ..scale(u);
    final pen = penPaint(color, width: 2);
    canvas
      ..drawPath(
        Path()
          ..moveTo(16.5, 18.6)
          ..quadraticBezierTo(12.8, 18.2, 11.2, 18.9)
          ..quadraticBezierTo(10.6, 27, 11.3, 35.2)
          ..quadraticBezierTo(22, 36.4, 32.6, 35.4)
          ..quadraticBezierTo(33.3, 27, 32.7, 18.7)
          ..quadraticBezierTo(30, 18.2, 27.4, 18.7),
        pen,
      )
      ..drawPath(
        Path()
          ..moveTo(21.7, 28.4)
          ..quadraticBezierTo(22.6, 18, 22, 7.6)
          ..moveTo(16, 13.8)
          ..quadraticBezierTo(19.6, 10.8, 22, 7.2)
          ..quadraticBezierTo(24.6, 11, 28.2, 13.4),
        pen,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(ShareIconPainter old) => old.color != color;
}
