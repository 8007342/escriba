import 'package:flutter/widgets.dart';

import 'gestures.dart';
import 'ruled.dart';
import 'sketch.dart';
import 'theme.dart';

/// A hand-drawn `[ ]` box. Ticking draws a handwritten ✓.
///
/// Toggle it by tapping, or by drawing in it with a pen or finger: any
/// stroke mostly inside the box ticks it; scribbling over a ticked box (or
/// tapping it) unticks it.
class InkCheckbox extends StatefulWidget {
  const InkCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    this.size,
    this.seed = 'box',
    this.semanticLabel,
    this.tickColor = NotebookPalette.ink,
    this.enabled = true,
    this.target,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;

  /// The touch area around the centred box (null: just the box). A finger
  /// dragged up or down from it still scrolls the page.
  final Size? target;

  /// Box side; defaults to 62% of the line spacing.
  final double? size;

  /// Makes this box's wobble differ from its neighbours (use the label).
  final String seed;
  final String? semanticLabel;
  final Color tickColor;
  final bool enabled;

  @override
  State<InkCheckbox> createState() => _InkCheckboxState();
}

class _InkCheckboxState extends State<InkCheckbox> with SingleTickerProviderStateMixin {
  late final AnimationController _tick = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: widget.value ? 1 : 0,
  );

  /// Toggles made by scribbling show a scribble instead of fading the tick.
  @override
  void didUpdateWidget(InkCheckbox old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      if (reduceMotion(context)) {
        _tick.value = widget.value ? 1 : 0;
      } else if (widget.value) {
        _tick.forward(from: 0);
      } else {
        _tick.reverse();
      }
    }
  }

  @override
  void dispose() {
    _tick.dispose();
    super.dispose();
  }

  void _onMark(List<Offset> points, Size size) {
    if (!widget.enabled || widget.onChanged == null) return;
    final kind = classifyBoxMark(points, Offset.zero & size);
    switch (kind) {
      case MarkKind.tap:
        widget.onChanged!(!widget.value);
      case MarkKind.tick:
      case MarkKind.strike:
      case MarkKind.circle:
        if (!widget.value) widget.onChanged!(true);
      case MarkKind.scribble:
        widget.onChanged!(!widget.value);
      case MarkKind.none:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final side = widget.size ?? (m.lineSpacing * 0.62).roundToDouble();
    final seed = stableSeed(widget.seed);
    final boxColor = widget.enabled ? NotebookPalette.ink.withValues(alpha: 0.85) : NotebookPalette.pencil;
    final box = SizedBox.square(
      dimension: side,
      child: AnimatedBuilder(
        animation: _tick,
        builder: (context, _) => CustomPaint(
          painter: _BoxPainter(seed: seed, color: boxColor, tick: _tick.value, tickColor: widget.tickColor),
        ),
      ),
    );
    final target = widget.target;
    return Semantics(
      identifier: semanticsIdOf(widget.key),
      checked: widget.value,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      onTap: widget.enabled && widget.onChanged != null ? () => widget.onChanged!(!widget.value) : null,
      child: MarkArea(
        onMark: _onMark,
        eager: target == null,
        child: target == null ? box : SizedBox.fromSize(size: target, child: Center(child: box)),
      ),
    );
  }
}

class _BoxPainter extends CustomPainter {
  _BoxPainter({required this.seed, required this.color, required this.tick, required this.tickColor});

  final int seed;
  final Color color;
  final double tick;
  final Color tickColor;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(1.5);
    final hand = Hand(seed);
    canvas.drawPath(hand.box(r, wobble: 0.8), penPaint(color, width: 1.5));
    if (tick > 0) {
      final t = Hand(seed + 1).tick(r.deflate(1));
      canvas.drawPath(partialPath(t, tick), penPaint(tickColor, width: 2.4));
    }
  }

  @override
  bool shouldRepaint(_BoxPainter old) =>
      old.tick != tick || old.seed != seed || old.color != color || old.tickColor != tickColor;
}

/// One line of a checklist: `[✓] label`, sitting on a rule.
class CheckLine extends StatelessWidget {
  const CheckLine({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.scriptCode,
    this.detail,
    this.enabled = true,
    this.boxKey,
    this.textDirection,
    this.fit = false,
  });

  /// A label too long for its line is written smaller, not on two.
  final bool fit;
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// Script of [label] (to pick a native font), ISO 15924.
  final String? scriptCode;

  /// Small pencil note after the label.
  final String? detail;
  final bool enabled;
  final Key? boxKey;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final color = enabled ? NotebookPalette.ink : NotebookPalette.pencil;
    var labelStyle = HandStyles.body(m, color: color);
    if (scriptCode != null) {
      labelStyle = labelStyle.merge(HandStyles.script(scriptCode!, m.bodySize * 1.05, color: color));
    }
    if (!fit) return _line(m, labelStyle);
    return LayoutBuilder(
      builder: (context, c) {
        final bold = MediaQuery.boldTextOf(context);
        final written = TextPainter(
          text: TextSpan(text: label, style: bold ? labelStyle.copyWith(fontWeight: FontWeight.bold) : labelStyle),
          textDirection: TextDirection.ltr,
        )..layout();
        final room = c.maxWidth - m.lineSpacing * 1.15, k = room / written.width;
        written.dispose();
        return _line(m, k < 1 ? labelStyle.copyWith(fontSize: labelStyle.fontSize! * k * 0.98) : labelStyle);
      },
    );
  }

  Widget _line(RuleMetrics m, TextStyle labelStyle) {
    return OnRules(
      child: Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.aboveBaseline,
              baseline: TextBaseline.alphabetic,
              child: Padding(
                padding: EdgeInsets.only(right: m.lineSpacing * 0.3),
                child: InkCheckbox(
                  key: boxKey,
                  value: value,
                  onChanged: onChanged,
                  enabled: enabled,
                  seed: label,
                  semanticLabel: label,
                ),
              ),
            ),
            TextSpan(text: label, style: labelStyle),
            if (detail != null) TextSpan(text: '  $detail', style: HandStyles.small(m)),
          ],
        ),
        // Long labels wrap onto the next rules (narrow portrait pages)
        // instead of running under the section tabs.
        strutStyle: StrutStyle(
          fontFamily: labelStyle.fontFamily,
          fontSize: labelStyle.fontSize,
          height: m.lineSpacing / labelStyle.fontSize!,
          leading: 0,
          forceStrutHeight: true,
        ),
        textDirection: textDirection,
      ),
    );
  }
}
