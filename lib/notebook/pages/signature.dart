import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/platform/open_link.dart';
import '../../notebook_ui/notebook_ui.dart';

/// Where the signature's link goes.
final Uri signatureUrl = Uri.parse('https://tlatoani.net');

/// Where the round icon beside the version goes.
final Uri repositoryUrl = Uri.parse('https://github.com/8007342/escriba');

/// The release this is, given by the build (scripts/cf-build.sh).
String versionLine({
  String version = const String.fromEnvironment('APP_VERSION', defaultValue: 'dev'),
  String date = const String.fromEnvironment('BUILD_DATE'),
}) => ['version $version', if (date.isNotEmpty) date].join(' · ');

/// "Made with love / by Tlatoāni", in the finest pen of the notebook, over
/// a flourish, a small link, and the version beside the way to the source
/// code. Each line keeps to whole rules.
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
          _links(m),
        ],
      ),
    );
  }

  /// The flourish, the link and the version, each on its own rule. The two
  /// tap areas are a finger high and meet between the link and the version:
  /// the link's reaches up over the flourish, the icon's down.
  Widget _links(RuleMetrics m) {
    const tap = 44.0;
    final rule = m.lineSpacing;
    // A fourth rule only where three are too low for the icon's tap area.
    final height = rule * 3 - tap >= rule * 1.6 ? rule * 3 : rule * 4;
    final split = math.min(rule * 2, height - tap);
    final linkHeight = math.min(split, math.max(tap, rule));
    // As high as a line of small text, with room left before it.
    final icon = math.min(rule * 0.62, 28.0);
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: rule,
            child: const RepaintBoundary(child: CustomPaint(painter: _FlourishPainter(_inks))),
          ),
          Positioned(
            top: split - linkHeight,
            height: linkHeight,
            width: rule * 6,
            child: _NewTabLink(
              key: const Key('signature-link'),
              url: signatureUrl,
              label: 'tlatoani.net, opens in a new tab',
              child: Padding(
                padding: EdgeInsets.only(top: rule - (split - linkHeight)),
                child: Text(
                  'tlatoani.net',
                  textAlign: TextAlign.center,
                  style: HandStyles.small(
                    m,
                    color: FeedbackInk.blue,
                  ).copyWith(decoration: TextDecoration.underline, decorationColor: FeedbackInk.blue),
                ),
              ),
            ),
          ),
          Positioned(
            top: split,
            height: tap,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // As much as the icon's tap area adds on the other side, so
                // that the words and the picture are centred as one.
                SizedBox(width: math.max(0, (tap - icon) / 2)),
                Flexible(
                  // Kalam sits high in its line.
                  child: Padding(
                    padding: EdgeInsets.only(top: rule * 0.08),
                    child: Text(
                      versionLine(),
                      key: const Key('app-version'),
                      maxLines: 1,
                      softWrap: false,
                      style: HandStyles.small(m).copyWith(fontSize: rule * 0.4),
                    ),
                  ),
                ),
                SizedBox(
                  width: tap,
                  height: tap,
                  child: _NewTabLink(
                    key: const Key('github-link'),
                    url: repositoryUrl,
                    label: 'Escriba on GitHub, opens in a new tab',
                    child: Center(
                      child: Image.asset(
                        'assets/icons/github.webp',
                        width: icon,
                        height: icon,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Its whole box opens [url] in a new tab.
class _NewTabLink extends StatelessWidget {
  const _NewTabLink({super.key, required this.url, required this.label, required this.child});

  final Uri url;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    linkUrl: url,
    label: label,
    excludeSemantics: true,
    onTap: () => openInNewTab(url),
    child: MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => openInNewTab(url), child: child),
    ),
  );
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
