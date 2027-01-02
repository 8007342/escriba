import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../bench/bench_file.dart' show BenchRecord;
import '../../notebook_ui/notebook_ui.dart';
import 'common.dart';

/// Writing the learner said was right all the same: what it looked like, a way
/// to delete each, and a way to have it as a file.
class MyDisputes extends StatefulWidget implements RuledRow {
  const MyDisputes(this.vm, {super.key});

  final SettingsViewModel vm;

  @override
  State<MyDisputes> createState() => _MyDisputesState();
}

class _MyDisputesState extends State<MyDisputes> {
  /// Shown at once; the older ones come up as these are deleted.
  static const _shown = 5;

  bool? _saved;

  Future<void> _save() async {
    final ok = await widget.vm.saveDisputes();
    if (mounted) setState(() => _saved = ok);
  }

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final all = widget.vm.disputes;
    if (all.isEmpty) return const SizedBox.shrink();
    String two(int n) => '$n'.padLeft(2, '0');
    return Column(
      key: const Key('my-disputes'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PencilLine('I said these were right. They are only on this device'),
        for (final (i, r) in all.take(_shown).indexed)
          PageRow(
            child: SizedBox(
              height: 2 * m.lineSpacing,
              child: LayoutBuilder(
                builder: (context, c) => Row(
                  children: [
                    SizedBox(
                      width: math.min(4.5 * m.lineSpacing, c.maxWidth * 0.35),
                      height: 1.8 * m.lineSpacing,
                      child: CustomPaint(key: Key('dispute-ink-$i'), painter: _InkPainter(r)),
                    ),
                    SizedBox(width: m.lineSpacing * 0.4),
                    Expanded(
                      child: FitLine(
                        // On a phone the day has no room.
                        [
                          r.asked,
                          if (c.maxWidth > 11 * m.lineSpacing) '${r.at.toLocal().year}-${two(r.at.toLocal().month)}-${two(r.at.toLocal().day)}',
                        ].join('  '),
                        direction: TextDirection.ltr,
                        style: HandStyles.body(m),
                      ),
                    ),
                    ScribbleButton(
                      key: Key('dispute-delete-$i'),
                      small: true,
                      arrow: false,
                      label: 'delete',
                      color: NotebookPalette.redPen,
                      onPressed: () => widget.vm.removeDispute(r),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (all.length > _shown) PencilLine('and ${all.length - _shown} older'),
        PageRow(
          child: SizedBox(
            height: m.lineSpacing,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ScribbleButton(key: const Key('dispute-save'), small: true, arrow: false, label: 'save them as a file', onPressed: _save),
            ),
          ),
        ),
        PencilLine(switch (_saved) {
          null => 'the app sends nothing. The file is yours to share or not',
          true => 'saved. It is yours to share or not',
          false => 'this device cannot save a file here yet',
        }, key: const Key('dispute-saved')),
      ],
    );
  }
}

/// The ink, as large as it fits.
class _InkPainter extends CustomPainter {
  const _InkPainter(this.record);

  final BenchRecord record;

  @override
  void paint(Canvas canvas, Size size) {
    Rect? all;
    for (final s in record.strokes) {
      for (final p in s.samples) {
        final at = Rect.fromLTWH(p.x, p.y, 0, 0);
        all = all?.expandToInclude(at) ?? at;
      }
    }
    if (all == null) return;
    final k = [size.width / (all.width + 1), size.height / (all.height + 1), size.height / (record.frame.unit * 0.6)].reduce((a, b) => a < b ? a : b) * 0.9;
    final pen = penPaint(NotebookPalette.ink, width: 1.8);
    Offset at(double x, double y) => size.center(Offset.zero) + (Offset(x, y) - all!.center) * k;
    for (final s in record.strokes) {
      if (s.samples.isEmpty) continue;
      final path = Path()..moveTo(at(s.samples.first.x, s.samples.first.y).dx, at(s.samples.first.x, s.samples.first.y).dy);
      for (final p in s.samples) {
        path.lineTo(at(p.x, p.y).dx, at(p.x, p.y).dy);
      }
      if (s.samples.length < 2) path.relativeLineTo(0.5, 0);
      canvas.drawPath(path, pen);
    }
  }

  @override
  bool shouldRepaint(_InkPainter old) => !identical(old.record, record);
}
