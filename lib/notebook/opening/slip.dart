import 'package:flutter/widgets.dart';

import '../../notebook_ui/theme.dart';

/// A torn slip of ruled paper on the closed cover, for a start that is not
/// an ordinary one. `web/index.html` has the same.
class CoverSlip extends StatelessWidget {
  const CoverSlip({super.key, required this.text, this.detail, this.color = const Color(0xFF5E636B), this.onTap});

  final String text;
  final String? detail;
  final Color color;
  final VoidCallback? onTap;

  static const width = 236.0;

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontFamily: NotebookFonts.hand,
      fontFamilyFallback: NotebookFonts.fallback,
      fontSize: 17,
      height: 22 / 17,
      color: color,
      decoration: TextDecoration.none,
    );
    return Semantics(
      liveRegion: true,
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Transform.rotate(
          angle: -0.028,
          child: CustomPaint(
            painter: const _SlipPainter(),
            child: Container(
              width: width,
              constraints: const BoxConstraints(minHeight: 58),
              padding: const EdgeInsets.fromLTRB(16, 7, 16, 7),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(text, textAlign: TextAlign.center, style: style),
                  if (detail != null)
                    Text(
                      detail!,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: style.copyWith(fontSize: 13, height: 22 / 13),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SlipPainter extends CustomPainter {
  const _SlipPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const torn = [(0.0, 4), (6, 0), (13, 5), (22, 1), (31, 6), (42, 2), (53, 5), (64, 0), (74, 5), (85, 1), (93, 5), (100, 2)];
    final path = Path()..moveTo(0, size.height);
    for (final (x, y) in torn) {
      path.lineTo(size.width * x / 100, size.height * y / 100);
    }
    path
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      path.shift(const Offset(1, 3)),
      Paint()
        ..color = const Color(0x73000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );
    canvas.drawPath(path, Paint()..color = NotebookPalette.paper);
    canvas.save();
    canvas.clipPath(path);
    for (var y = 28.5; y < size.height; y += 22) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()..color = const Color(0xFFD5E4F0));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SlipPainter old) => false;
}
