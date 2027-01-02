import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../notebook_ui/drawn_icons.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../common.dart';

/// Whole rules that are at least a fingertip high: the height of a row of the
/// settings pages. What is written stands on the first of them, so that a row
/// follows its heading closely and has air below.
int touchRules(RuleMetrics m) => (44 / m.lineSpacing - 1e-6).ceil();

/// A row of a settings page that knows its height.
abstract interface class SettingRow implements Widget {
  /// Whole rules on a page with [width] beside its margin.
  int rulesOn(RuleMetrics m, double width, {required bool bold});
}

/// The rules a page of [height] has.
int rulesIn(double height, RuleMetrics m) => ((height - 2) / m.lineSpacing).floor();

/// One word to pick, on the first rule of its place, or on the last; the one
/// in force is circled, and the circle keeps to its own words' room.
class Pick extends StatelessWidget {
  const Pick({
    super.key,
    required this.text,
    required this.selected,
    required this.onTap,
    required this.pad,
    required this.rules,
    this.last = false,
    this.style,
    this.semanticLabel,
    this.after,
  });

  final String text;
  final TextStyle? style;
  final bool selected;
  final VoidCallback onTap;

  /// Room on either side of the word, for the circle.
  final double pad;

  /// The height of the place.
  final int rules;

  /// On the last rule, below something else on the first.
  final bool last;
  final String? semanticLabel;

  /// Written after the word ("beta").
  final Widget? after;

  /// The widest circle that a place [pad] wider than the word allows.
  static const double roomy = 16;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    final word = Text(text, maxLines: 1, softWrap: false, style: style ?? HandStyles.body(m));
    return Semantics(
      identifier: semanticsIdOf(key),
      button: true,
      selected: selected,
      label: semanticLabel ?? text,
      excludeSemantics: true,
      onTap: onTap,
      child: MarkArea(
        showInk: false,
        // A tap, or a circle drawn round it.
        onMark: (points, size) {
          if (classifyCircleMark(points, Offset.zero & size) != MarkKind.none) onTap();
        },
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1 : 0),
          duration: Duration(milliseconds: reduceMotion(context) || !selected ? 0 : 380),
          builder: (context, t, child) => CustomPaint(
            foregroundPainter: t == 0
                ? null
                : SketchPainter(
                    // About the middle of the letters, a rule high.
                    build: (size) => ring(size, l),
                    color: NotebookPalette.ink,
                    width: 1.8,
                    progress: t,
                    repaintKey: text,
                  ),
            child: child,
          ),
          child: SizedBox(
            height: rules * l,
            child: Padding(
              padding: EdgeInsets.fromLTRB(pad, last ? (rules - 1) * l : 0, pad, 0),
              child: Align(
                alignment: Alignment.topCenter,
                widthFactor: 1,
                child: OnRulesHugging(child: after == null ? word : Row(mainAxisSize: MainAxisSize.min, children: [word, after!])),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The loop by hand about the word, on a place of [size] with rules [l]
  /// apart: within its width, and clear of what is written above and below.
  Path ring(Size size, double l) {
    final c = Offset(size.width / 2, (last ? rules : 1) * l - l * 0.31);
    final rx = size.width / 2 - 1, ry = math.min(l * 0.5, 23.0);
    final to = Rect.fromCenter(center: c, width: 2 * rx, height: 2 * ry);
    // The hand strays by as much as it likes; then the loop is fitted.
    final loop = Hand.of('pick-$text').loop(to.deflate(4)), drawn = loop.getBounds();
    return loop.transform(
      (Matrix4.translationValues(to.left, to.top, 0)
            ..scaleByDouble(to.width / drawn.width, to.height / drawn.height, 1, 1)
            ..translateByDouble(-drawn.left, -drawn.top, 0, 1))
          .storage,
    );
  }
}

/// [OnRules], as wide as its child.
class OnRulesHugging extends StatelessWidget {
  const OnRulesHugging({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => IntrinsicWidth(child: OnRules(child: child));
}

/// A setting with a few choices: its name, then the choices on the same rule;
/// on a narrow page the name stands above them.
class PickRow<T> extends StatelessWidget implements RuledRow, SettingRow {
  const PickRow({
    super.key,
    required this.label,
    required this.values,
    required this.selected,
    required this.textOf,
    required this.keyPrefix,
    required this.onSelected,
    this.idOf,
    this.pale = false,
  });

  /// The end of a choice's key, where it is not what is written.
  final String Function(T)? idOf;

  /// Without effect as things are: in pencil, and still to be chosen.
  final bool pale;

  final String label;
  final List<T> values;
  final T selected;
  final String Function(T) textOf;
  final String keyPrefix;
  final ValueChanged<T> onSelected;

  TextStyle _small(RuleMetrics m) => HandStyles.small(m).copyWith(fontSize: m.bodySize * 0.88);
  static double _width(String text, TextStyle style, bool bold) =>
      FitLine.widthOf(text, FitLine.inked(style, bold: bold), TextDirection.ltr).ceilToDouble();
  double _name(RuleMetrics m, bool bold) => _width(label, _small(m), bold) + m.lineSpacing * 0.3;
  double _words(RuleMetrics m, bool bold) => values.fold(0.0, (a, v) => a + _width(textOf(v), HandStyles.body(m), bold));

  /// Beside its name when every circle keeps some air.
  bool _beside(RuleMetrics m, double width, bool bold) => _name(m, bold) + _words(m, bold) + values.length * 2 * 11 <= width;

  @override
  int rulesOn(RuleMetrics m, double width, {required bool bold}) =>
      math.max(touchRules(m), _beside(m, width, bold) ? 1 : 2);

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    final bold = MediaQuery.boldTextOf(context);
    return PageRow(
      child: LayoutBuilder(
        builder: (context, c) {
          final body = HandStyles.body(m, color: pale ? NotebookPalette.pencil : NotebookPalette.ink), small = _small(m);
          final words = _words(m, bold), name = _name(m, bold);
          final beside = _beside(m, c.maxWidth, bold);
          final rules = rulesOn(m, c.maxWidth, bold: bold);
          final free = (c.maxWidth - (beside ? name : 0) - words) / values.length / 2;
          final pad = math.min(Pick.roomy, free);
          final choices = Row(
            children: [
              for (final v in values)
                Pick(
                  key: Key('$keyPrefix-${(idOf ?? textOf)(v).replaceAll(' ', '-')}'),
                  text: textOf(v),
                  style: pad >= 9 ? body : body.copyWith(fontSize: body.fontSize! * (c.maxWidth - 18 * values.length) / words * 0.98),
                  selected: v == selected,
                  semanticLabel: '$label ${textOf(v)}',
                  pad: math.max(9, pad),
                  rules: touchRules(m),
                  last: !beside,
                  onTap: () => onSelected(v),
                ),
            ],
          );
          final written = Text(label, style: small, maxLines: 1, softWrap: false);
          return SizedBox(
            height: rules * l,
            child: beside
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [SizedBox(width: name, child: OnRules(child: written)), Expanded(child: choices)],
                  )
                : Stack(
                    children: [
                      Positioned(left: 0, right: 0, bottom: 0, child: choices),
                      Positioned(left: 0, top: (rules - 2) * l, child: OnRulesHugging(child: written)),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

/// A setting to tick: its whole row takes the tap.
class TickRow extends StatelessWidget implements SettingRow {
  const TickRow({super.key, required this.id, required this.label, required this.value, required this.onChanged});

  /// The key of the row; the box is `$id-box`.
  final String id;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  int rulesOn(RuleMetrics m, double width, {required bool bold}) => touchRules(m);

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return GestureDetector(
      key: Key(id),
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: () => onChanged(!value),
      child: Padding(
        padding: EdgeInsets.only(bottom: (touchRules(m) - 1) * m.lineSpacing),
        child: CheckLine(boxKey: Key('$id-box'), fit: true, label: label, value: value, onChanged: onChanged),
      ),
    );
  }
}

/// A drawing and what is behind it: turns to another page.
class WayRow extends StatelessWidget implements RuledRow {
  const WayRow({super.key, required this.icon, required this.text, required this.onTap});

  final DrawnIcon icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    return PageRow(
      child: Semantics(
        identifier: semanticsIdOf(key),
        button: true,
        label: text,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            height: touchRules(m) * l,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(padding: EdgeInsets.only(right: l * 0.3), child: DrawnIconView(icon, size: l * 0.95)),
                Expanded(child: FitLine(text, style: HandStyles.body(m))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
