/// Continuous ruled-line fluency strip (`3–5` glyphs or `2–4` words along the
/// script's LTR/RTL axis) with hybrid spatial-boundary instant commit and
/// inline per-cell marks + compact batch summary at line end.
library;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../notebook_ui/notebook_ui.dart';

/// Pure helper computing which horizontal cell index `[0..cellCount-1]` an
/// ink x-coordinate falls in, honoring LTR or RTL writing direction.
int stripCellIndexForX({
  required double x,
  required double stripLeft,
  required double stripWidth,
  required int cellCount,
  required TextDirection direction,
}) {
  if (cellCount <= 1 || stripWidth <= 0) return 0;
  final norm = ((x - stripLeft) / stripWidth).clamp(0.0, 0.9999);
  final raw = (norm * cellCount).floor().clamp(0, cellCount - 1);
  return direction == TextDirection.rtl ? (cellCount - 1 - raw) : raw;
}

/// Renders a continuous ruled-line fluency strip with inline marks per cell
/// and a single compact summary at line end (zero idle frames).
class FluencyStripRow extends StatelessWidget {
  const FluencyStripRow({
    super.key,
    required this.strip,
    required this.scriptCode,
  });

  final FluencyStripView strip;
  final String scriptCode;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final cells = strip.cells;
    final ordered = strip.direction == TextDirection.rtl ? cells.reversed.toList() : cells;
    return PageRow(
      key: const Key('fluency-strip'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnRules(
            child: Text(
              strip.title,
              style: HandStyles.small(m, color: NotebookPalette.pencil),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final cell in ordered)
                Expanded(
                  child: Container(
                    key: Key('strip-cell-${cell.index}'),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    decoration: BoxDecoration(
                      color: cell.index == strip.activeIndex
                          ? NotebookPalette.yellow.withValues(alpha: 0.25)
                          : NotebookPalette.paper.withValues(alpha: 0.4),
                      border: Border(
                        bottom: BorderSide(
                          color: cell.index == strip.activeIndex
                              ? NotebookPalette.ink
                              : NotebookPalette.pencil.withValues(alpha: 0.4),
                          width: cell.index == strip.activeIndex ? 1.8 : 1.0,
                        ),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          cell.target,
                          style: HandStyles.script(
                            scriptCode,
                            m.bodySize * 1.25,
                            color: cell.passed == null ? NotebookPalette.ink : NotebookPalette.pencil,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (cell.passed != null)
                          Text(
                            cell.passed! ? '✓' : '✗',
                            key: Key('strip-mark-${cell.index}'),
                            style: HandStyles.small(
                              m,
                              color: cell.passed! ? FeedbackInk.green : NotebookPalette.redPen,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (strip.batchSummary != null && strip.batchSummary!.isNotEmpty)
            OnRules(
              child: Text(
                strip.batchSummary!,
                key: const Key('strip-batch-summary'),
                style: HandStyles.small(m, color: FeedbackInk.green),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ),
    );
  }
}
