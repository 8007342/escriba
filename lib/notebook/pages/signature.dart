import 'package:flutter/widgets.dart';

import '../../app/platform/open_link.dart';
import '../../notebook_ui/notebook_ui.dart';

/// Where the signature's link goes.
final Uri signatureUrl = Uri.parse('https://tlatoani.net');

/// The release this is, given by the build (scripts/cf-build.sh).
String versionLine({
  String version = const String.fromEnvironment('APP_VERSION', defaultValue: 'dev'),
  String date = const String.fromEnvironment('BUILD_DATE'),
}) => ['version $version', if (date.isNotEmpty) date].join(' · ');

/// "Made with love / by Tlatoāni", in the finest pen of the notebook, over
/// a flourish, a small link and the version. Each line keeps to whole rules.
class Signature extends StatelessWidget implements RuledRow {
  const Signature({super.key});

  static const _inks = [Color(0xFF5B2A86), Color(0xFFB03A78), Color(0xFFC98A2B), Color(0xFFB03A78), Color(0xFF5B2A86)];

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final style = TextStyle(
      fontFamily: NotebookFonts.signature,
      fontFamilyFallback: NotebookFonts.fallback,
      fontSize: m.lineSpacing * 1.7,
      height: 1,
      color: const Color(0xFFFFFFFF),
    );
    // Room at the sides: the capitals swing out of their boxes.
    Widget line(String text) => SizedBox(
      height: m.lineSpacing * 2,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (r) => const LinearGradient(colors: _inks).createShader(r),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: m.lineSpacing * 0.5, vertical: m.lineSpacing * 0.15),
              child: Text(text, style: style, maxLines: 1, softWrap: false),
            ),
          ),
        ),
      ),
    );
    return PageRow(
      child: Column(
        key: const Key('signature'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          line('Made with love'),
          line('by Tlatoāni'),
          SizedBox(
            height: m.lineSpacing,
            child: const RepaintBoundary(child: CustomPaint(painter: _FlourishPainter(_inks))),
          ),
          Stack(
            alignment: Alignment.topCenter,
            children: [
              Semantics(
                link: true,
                linkUrl: signatureUrl,
                label: 'tlatoani.net, opens in a new tab',
                excludeSemantics: true,
                onTap: () => openInNewTab(signatureUrl),
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: GestureDetector(
                    key: const Key('signature-link'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => openInNewTab(signatureUrl),
                    // Tiny to read, but a whole finger wide and two rules high.
                    child: SizedBox(
                      height: m.lineSpacing * 2,
                      width: m.lineSpacing * 6,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Text(
                          'tlatoani.net',
                          style: HandStyles.small(
                            m,
                            color: FeedbackInk.blue,
                          ).copyWith(decoration: TextDecoration.underline, decorationColor: FeedbackInk.blue),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // On the rule under the link, inside its tall tap area.
              Positioned(
                top: m.lineSpacing,
                child: IgnorePointer(
                  child: Text(
                    versionLine(),
                    key: const Key('app-version'),
                    style: HandStyles.small(m).copyWith(fontSize: m.lineSpacing * 0.4),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A pen stroke to each side that thins to nothing, and a small heart
/// between them.
class _FlourishPainter extends CustomPainter {
  const _FlourishPainter(this.inks);

  final List<Color> inks;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width < h * 9 ? size.width : h * 9;
    final c = Offset(size.width / 2, h * 0.45);
    final pen = Paint()..shader = LinearGradient(colors: inks).createShader(Rect.fromCenter(center: c, width: w, height: h));
    for (final side in [-1.0, 1.0]) {
      Offset at(double x, double y) => c + Offset(side * x * w, y * h);
      final path = Path()..moveTo(at(0.06, 0.02).dx, at(0.06, 0.02).dy);
      void curve(Offset a, Offset b, Offset to) => path.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
      curve(at(0.16, -0.5), at(0.26, 0.55), at(0.5, -0.12));
      curve(at(0.27, 0.72), at(0.15, -0.36), at(0.06, 0.02));
      canvas.drawPath(path..close(), pen);
    }
    final r = h * 0.2;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy + r)
        ..cubicTo(c.dx - r * 1.9, c.dy - r * 0.3, c.dx - r * 0.8, c.dy - r * 1.5, c.dx, c.dy - r * 0.45)
        ..cubicTo(c.dx + r * 0.8, c.dy - r * 1.5, c.dx + r * 1.9, c.dy - r * 0.3, c.dx, c.dy + r)
        ..close(),
      Paint()..color = NotebookPalette.redPen,
    );
  }

  @override
  bool shouldRepaint(_FlourishPainter old) => old.inks != inks;
}
