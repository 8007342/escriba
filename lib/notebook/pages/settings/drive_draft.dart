import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';

/// The Google Drive draft, at the end of "My data": a pencilled plan, not a
/// button. A tap does nothing, and there is no sign-in behind it.
List<Widget> rows(BuildContext context, SettingsViewModel vm) => [
  if (!vm.childProfile) ...const [BlankLine(), _DriveDraft(), PencilLine('today everything stays on this device')],
];

class _DriveDraft extends StatelessWidget {
  const _DriveDraft() : super(key: const Key('settings-drive-draft'));

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final size = (m.lineSpacing * 0.47).clamp(14.0, 22.0);
    return Semantics(
      container: true,
      enabled: false,
      label: 'Keep my progress in Google Drive, coming soon',
      excludeSemantics: true,
      // Each run is one rule high, so the page stays on its rules when
      // "coming soon" wraps under the box.
      child: Wrap(
        spacing: 10,
        children: [
          SizedBox(
            height: m.lineSpacing,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: CustomPaint(
                painter: SketchPainter(
                  build: (s) => Hand.of('drive-draft').box(Rect.fromLTRB(2, s.height * 0.1, s.width - 2, s.height * 0.9)),
                  color: NotebookPalette.pencil,
                  width: 1.4,
                ),
                child: Container(
                  height: m.lineSpacing,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomPaint(
                        size: Size(size * 1.5, size),
                        painter: SketchPainter(build: _cloud, color: NotebookPalette.pencil, width: 1.4),
                      ),
                      SizedBox(width: size * 0.45),
                      // Kalam sits high in its line.
                      Padding(
                        padding: EdgeInsets.only(top: size * 0.22),
                        child: Text(
                          'Keep my progress in Google Drive',
                          maxLines: 1,
                          style: HandStyles.body(m, color: NotebookPalette.pencil).copyWith(fontSize: size),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: m.lineSpacing,
            child: Align(
              widthFactor: 1,
              child: Transform.rotate(
                angle: -3 * math.pi / 180,
                child: Text(
                  'coming soon',
                  maxLines: 1,
                  style: HandStyles.title(m, color: NotebookPalette.pencil).copyWith(fontSize: size * 1.2),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three bumps on a flat foot, in one stroke that overshoots its start.
Path _cloud(Size s) {
  Offset at(double x, double y) => Offset(x * s.width, y * s.height);
  final path = Path()..moveTo(at(0.2, 0.9).dx, at(0.2, 0.9).dy);
  void curve(Offset a, Offset b, Offset to) => path.cubicTo(a.dx, a.dy, b.dx, b.dy, to.dx, to.dy);
  curve(at(-0.04, 0.9), at(-0.04, 0.48), at(0.2, 0.48));
  curve(at(0.2, 0.04), at(0.58, -0.04), at(0.66, 0.34));
  curve(at(0.86, 0.22), at(0.98, 0.42), at(0.9, 0.56));
  curve(at(1.06, 0.66), at(1, 0.92), at(0.82, 0.9));
  curve(at(0.6, 0.93), at(0.4, 0.88), at(0.16, 0.92));
  return path;
}
