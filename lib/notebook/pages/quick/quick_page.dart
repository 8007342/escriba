import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'voice_offer.dart';

import '../../../app/rewards.dart' show RewardKeys;
import '../../../app/section.dart';
import '../../../app/view_models.dart';
import '../../../ink/ink_surface.dart' show GuideKind;
import '../../../ink/writing_canvas.dart';
import '../../../learning/hint_timing.dart';
import '../../../notebook_ui/drawn_icons.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../../../scribbles/scribble_controller.dart';
import '../../paper_painter.dart';
import '../common.dart';
import '../ink_drop.dart';
import 'quick_rows.dart';
import 'scribbles_from.dart';

/// The drawing of a settings page.
DrawnIcon iconOf(PracticeLeaf leaf) => switch (leaf) {
  PracticeLeaf.hand => DrawnIcon.hand,
  PracticeLeaf.voice => DrawnIcon.mouth,
  PracticeLeaf.eye => DrawnIcon.eye,
  PracticeLeaf.ideas => DrawnIcon.bulb,
  _ => DrawnIcon.pen,
};

/// One of the settings pages behind the drawn tabs (`r2-tabs` D6): the pen,
/// the hand, the voice, the eye, and what the scribbles are about. In
/// landscape its second half is on the right page.
class QuickPage extends StatefulWidget {
  const QuickPage({
    super.key,
    required this.viewModels,
    required this.leaf,
    required this.side,
    this.tabs = const [],
    this.onLeaf,
    this.onBack,
  });

  final NotebookViewModels viewModels;
  final PracticeLeaf leaf;
  final PageSide side;

  /// The settings pages to choose from here, where they share one tab.
  final List<PracticeLeaf> tabs;
  final ValueChanged<PracticeLeaf>? onLeaf;
  final VoidCallback? onBack;

  @override
  State<QuickPage> createState() => _QuickPageState();
}

class _QuickPageState extends State<QuickPage> {
  /// What is written on the paper to try the pen on.
  final InkController _ink = InkController();

  PracticeViewModel get vm => widget.viewModels.practice;
  SettingsViewModel get settings => widget.viewModels.settings;

  @override
  void dispose() {
    _ink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([vm, settings, vm.scribbles]),
    builder: (context, _) => LayoutBuilder(
      builder: (context, c) {
        final m = RulesScope.of(context);
        final single = widget.side == PageSide.single;
        final all = rulesIn(c.maxHeight, m);
        final tabbed = single && widget.tabs.isNotEmpty;
        final (first, second) = _halves(m, tabbed: tabbed);
        final head = [
          _Head(leaf: widget.leaf, onBack: widget.onBack, drawing: !tabbed),
          if (tabbed) _Tabs(tabs: widget.tabs, open: widget.leaf, onLeaf: widget.onLeaf),
        ];
        final rows = switch (widget.side) {
          PageSide.left => [...head, ...first],
          PageSide.right => [const BlankLine(lines: 2), ...second],
          PageSide.single => [...head, ...first, ...second],
        };
        final key = widget.side == PageSide.right ? null : Key('quick-${widget.leaf.name}');
        // The rest of the page is paper to try the pen on, or the topics.
        final fills = widget.side != PageSide.left && widget.leaf != PracticeLeaf.voice && widget.leaf != PracticeLeaf.eye;
        if (!fills) return RuledPage(key: key, children: rows);
        final paper = c.maxWidth - m.marginX + 2 - m.lineSpacing * 0.85, bold = MediaQuery.boldTextOf(context);
        final used = !single
            ? 2 + second.length
            : [...first, ...second].fold(2 + (tabbed ? touchRules(m) : 0), (a, row) => a + _rulesOf(row, m, paper, bold));
        if (widget.leaf == PracticeLeaf.ideas) {
          return RuledPage(key: key, children: [...rows, _Topics(vm.scribbles, rules: all - used, noted: tabbed)]);
        }
        final lines = (all - used - 1).clamp(3, 14);
        final box = Rect.fromLTRB(
          m.marginX - 2 + m.lineSpacing * 0.35,
          (used + 0.6) * m.lineSpacing,
          c.maxWidth - m.lineSpacing * 0.5,
          (used + 0.6 + lines) * m.lineSpacing,
        );
        return RuledPage(
          key: key,
          clearings: [RuleClearing(box.inflate(6))],
          children: [...rows, _tryIt(m, lines)],
        );
      },
    ),
  );

  static int _rulesOf(Widget row, RuleMetrics m, double paper, bool bold) => switch (row) {
    final SettingRow r => r.rulesOn(m, paper, bold: bold),
    InkLines() => InkLines.rulesFor(m, paper),
    InkDrops() => InkDrops.rulesFor(m),
    Row() => touchRules(m),
    _ => 1,
  };

  /// What the left and the right page hold. [tabbed]: on a phone, where a
  /// heading gives its rule to what it is about.
  (List<Widget>, List<Widget>) _halves(RuleMetrics m, {required bool tabbed}) {
    final q = vm.quickSettings, pen = q.pen;
    switch (widget.leaf) {
      case PracticeLeaf.hand:
        return (
          [
            TickRow(
              id: 'quick-left-handed',
              label: 'left handed',
              value: pen.leftHanded,
              onChanged: (v) => vm.setPen(pen.copyWith(leftHanded: v)),
            ),
            TickRow(id: 'quick-touch', label: 'write with my finger', value: q.touchWriting, onChanged: vm.setTouchWriting),
            const Heading('When I stop writing', highlight: NotebookPalette.purple),
            TickRow(id: 'quick-auto-check', label: 'check it by itself', value: q.autoCheck, onChanged: vm.setAutoCheck),
            PickRow<CheckPaceOption>(
              label: 'after a wait:',
              values: CheckPaceOption.values,
              selected: q.checkPace,
              textOf: (v) => v.name,
              keyPrefix: 'quick-pace',
              onSelected: vm.setCheckPace,
            ),
            TickRow(id: 'quick-auto-advance', label: 'go on when it is right', value: q.autoAdvance, onChanged: vm.setAutoAdvance),
          ],
          const [],
        );
      case PracticeLeaf.voice:
        return (
          [
            TickRow(id: 'quick-tts-muted', label: 'mute the voice', value: q.ttsMuted, onChanged: vm.setTtsMuted),
            TickRow(id: 'quick-auto-speak-words', label: 'read words aloud', value: q.autoSpeakWords, onChanged: vm.setAutoSpeakWords),
            PickRow<LetterAudioMode>(
              label: 'for a letter:',
              values: LetterAudioMode.values,
              selected: q.letterAudioMode,
              textOf: (v) => switch (v) {
                LetterAudioMode.words => 'a word',
                LetterAudioMode.sound => 'its sound',
                LetterAudioMode.off => 'nothing',
              },
              keyPrefix: 'quick-letter-audio',
              onSelected: vm.setLetterAudioMode,
            ),
            PickRow<SpeechRateOption>(
              label: 'it speaks:',
              values: SpeechRateOption.values,
              selected: q.speechRate,
              textOf: (v) => v.name,
              keyPrefix: 'quick-speech-rate',
              onSelected: vm.setSpeechRate,
            ),
            if (vm.scribbles case final c?) VoiceOffers(c.s),
          ],
          [
            const Heading('I practise now', highlight: NotebookPalette.pink),
            _Languages(vm),
            if (vm.canGoAcross)
              _Action(
                key: const Key('quick-across'),
                label: 'this word in another language',
                onTap: () {
                  vm.goAcross();
                  widget.onLeaf?.call(PracticeLeaf.now);
                },
              ),
          ],
        );
      case PracticeLeaf.eye:
        final hints = HintPrefs.of(vm.setting);
        return (
          [
            PickRow<WritingSize>(
              label: 'size:',
              values: WritingSize.values,
              selected: q.writingSize,
              textOf: (v) => v.name,
              keyPrefix: 'quick-writing-size',
              onSelected: vm.setWritingSize,
            ),
            PickRow<HintSpeed>(
              label: 'hints come:',
              values: HintSpeed.values,
              selected: hints.speed,
              textOf: (v) => v.name,
              keyPrefix: 'quick-hint-speed',
              onSelected: (v) => vm.setSetting(HintPrefs.speedKey, v.name),
            ),
            PickRow<HintProgress>(
              label: 'and show:',
              values: HintProgress.values,
              selected: hints.progress,
              textOf: (v) => switch (v) {
                HintProgress.tap => 'nothing',
                HintProgress.glimpse => 'glimpse',
                HintProgress.letter => 'shape',
                HintProgress.strokes => 'strokes',
              },
              keyPrefix: 'quick-hint-progress',
              onSelected: (v) => vm.setSetting(HintPrefs.progressKey, v.name),
            ),
            const _Aside('a tap on the eye always shows more'),
          ],
          [
            const Heading('Corrections', highlight: NotebookPalette.blue),
            TickRow(id: 'quick-calligraphy', label: 'notes on calligraphy', value: q.calligraphyFeedback, onChanged: vm.setCalligraphyFeedback),
            TickRow(
              id: 'setting-local-adapt',
              label: 'adapt to my own style',
              value: settings.localAdaptation,
              onChanged: (v) => settings.localAdaptation = v,
            ),
            TickRow(
              id: 'setting-shine',
              label: 'shine on fine writing',
              value: vm.setting(RewardKeys.shine) != false,
              onChanged: (v) => vm.setSetting(RewardKeys.shine, v),
            ),
            const _Aside('none of these changes what counts as right'),
          ],
        );
      case PracticeLeaf.ideas:
        final c = vm.scribbles;
        if (c == null) return (const [], const []);
        return (
          [
            PickRow<NextScribble>(
              label: 'turn by itself:',
              values: NextScribble.values,
              selected: c.nextScribble,
              textOf: (v) => v.name,
              keyPrefix: 'quick-next-scribble',
              onSelected: (v) => c.nextScribble = v,
            ),
            PickRow<ScribbleHints>(
              label: 'hints start:',
              values: ScribbleHints.values,
              selected: c.hints,
              textOf: (v) => v.name,
              keyPrefix: 'quick-scribble-hints',
              onSelected: (v) => c.hints = v,
            ),
            ScribblesFromRow(c, compact: widget.side == PageSide.single),
          ],
          [if (!tabbed) const Heading('Scribbles about', highlight: NotebookPalette.lime)],
        );
      default:
        return (
          [
            PickRow<PenTip>(
              label: 'tip:',
              values: PenTip.values,
              selected: pen.tip,
              textOf: (v) => v.label,
              keyPrefix: 'pen-tip',
              onSelected: (v) => vm.setPen(pen.copyWith(tip: v)),
            ),
            PickRow<TipSize>(
              label: 'size:',
              values: TipSize.values,
              selected: pen.size,
              textOf: (v) => v.label,
              keyPrefix: 'pen-size',
              onSelected: (v) => vm.setPen(pen.copyWith(size: v)),
            ),
            Row(
              children: [
                for (final (id, label, on, change) in [
                  ('pen-pressure', m.lineSpacing < 40 && tabbed ? 'pressure' : 'feels pressure', pen.pressure, (bool v) => pen.copyWith(pressure: v)),
                  ('pen-tilt', m.lineSpacing < 40 && tabbed ? 'tilt' : 'feels tilt', pen.tilt, (bool v) => pen.copyWith(tilt: v)),
                ])
                  Expanded(
                    flex: label.length + 5,
                    child: TickRow(id: id, label: label, value: on, onChanged: (v) => vm.setPen(change(v))),
                  ),
              ],
            ),
            InkLines(pen: pen, onSelected: (v) => vm.setPen(pen.copyWith(color: v))),
            InkDrops(ink: pen.color, selected: pen.shimmer, onSelected: (v) => vm.setPen(pen.copyWith(shimmer: v))),
          ],
          const [],
        );
    }
  }

  /// Paper to try the pen on, held as for the card that is open and as wide
  /// as there.
  Widget _tryIt(RuleMetrics m, int lines) {
    final q = vm.quickSettings, pen = q.pen, target = vm.card?.target;
    if (_ink.allowTouch != q.touchWriting) _ink.allowTouch = q.touchWriting;
    return PageRow(
      margin: Padding(
        padding: EdgeInsets.only(top: m.lineSpacing * 0.6),
        child: const MarginNote('try it', color: NotebookPalette.pencil),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: m.lineSpacing * 0.6),
        child: SizedBox(
          key: const Key('pen-try'),
          height: lines * m.lineSpacing,
          child: Stack(
            children: [
              Positioned.fill(
                child: WritingCanvas(
                  controller: _ink,
                  brush: pen.brushOn(
                    unit: vm.inkFor(PracticeSlot.target).frame?.unit ?? 96,
                    nibWidth: target?.nibWidth ?? 0.075,
                    nibAngle: target?.nibAngle ?? -0.61,
                  ),
                  guide: GuideKind.none,
                  semanticsIdentifier: 'pen-try',
                ),
              ),
              // Away from the hand that writes.
              Positioned(
                left: pen.leftHanded ? null : 8,
                right: pen.leftHanded ? 8 : null,
                top: 0,
                height: 44,
                child: Center(
                  child: ScribbleButton(
                    key: const Key('pen-try-clear'),
                    small: true,
                    label: 'clean paper',
                    arrow: false,
                    color: NotebookPalette.pencil,
                    onPressed: _ink.clear,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The title with its drawing in the margin, and the way back: two rules.
class _Head extends StatelessWidget implements RuledRow {
  const _Head({required this.leaf, required this.onBack, required this.drawing});

  /// Its drawing in the margin; a phone has a row of them below.
  final bool drawing;

  final PracticeLeaf leaf;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    return SizedBox(
      height: 2 * l,
      child: PageRow(
        margin: !drawing ? null : Padding(
          padding: EdgeInsets.only(right: l * 0.2, top: l * 0.08),
          child: Align(alignment: Alignment.topRight, child: DrawnIconView(iconOf(leaf), size: l * 1.15)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: OnRules(
                child: Align(
                  alignment: Alignment.centerLeft,
                  widthFactor: 1,
                  child: SharpieTitle(leaf.label, color: leaf.color),
                ),
              ),
            ),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: onBack,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: 64, minHeight: math.min(2 * l, 48)),
                child: Align(
                  alignment: Alignment.topRight,
                  child: OnRulesHugging(
                    child: ScribbleButton(key: const Key('quick-settings-close'), label: 'back', size: l * 0.8, onPressed: onBack),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The settings pages as a row of drawings; the open one is circled.
class _Tabs extends StatelessWidget implements RuledRow {
  const _Tabs({required this.tabs, required this.open, required this.onLeaf});

  final List<PracticeLeaf> tabs;
  final PracticeLeaf open;
  final ValueChanged<PracticeLeaf>? onLeaf;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final height = touchRules(m) * m.lineSpacing;
    return PageRow(
      child: Row(
        children: [
          for (final t in tabs)
            Expanded(
              child: Semantics(
                key: Key('quick-tab-${t.name}'),
                identifier: 'quick-tab-${t.name}',
                button: true,
                selected: t == open,
                label: t.spoken,
                onTap: () => onLeaf?.call(t),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTap: t == open ? null : () => onLeaf?.call(t),
                  child: SizedBox(
                    height: height,
                    child: Center(
                      child: CustomPaint(
                        foregroundPainter: t != open
                            ? null
                            : SketchPainter(
                                build: (s) => Hand.of(t.name).loop(Rect.fromCenter(center: s.center(Offset.zero), width: 40, height: 34)),
                                color: NotebookPalette.ink,
                                width: 1.8,
                                repaintKey: t,
                              ),
                        child: SizedBox(width: 44, height: 44, child: Center(child: DrawnIconView(iconOf(t), size: 32))),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A pencil line that keeps to one rule.
class _Aside extends StatelessWidget {
  const _Aside(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      FitLine(text, style: HandStyles.small(RulesScope.of(context)).copyWith(color: NotebookPalette.pencil));
}

/// The languages in turn: all of them, or some.
class _Languages extends StatelessWidget {
  const _Languages(this.vm);

  final PracticeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final focus = vm.focus;
    // With many of them the lines close up.
    final rules = focus.languages.length > 8 ? 1 : touchRules(m);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          children: [
            Pick(
              key: const Key('quick-scope-all'),
              text: 'all',
              semanticLabel: 'all languages',
              selected: focus.allLanguages,
              pad: Pick.roomy,
              rules: rules,
              onTap: vm.allLanguages,
            ),
            for (final l in focus.languages)
              Pick(
                key: Key('quick-scope-${l.id}'),
                text: l.name,
                selected: l.on && !focus.allLanguages,
                pad: Pick.roomy,
                rules: rules,
                after: l.beta ? const BetaMark() : null,
                onTap: () => vm.toggleLanguage(l.id),
              ),
          ],
        ),
        if (focus.languages.length < 2) HandText('add more on the Languages page', maxLines: 1, style: HandStyles.small(m)),
      ],
    );
  }
}

/// Something to do, written on the last rule of its row.
class _Action extends StatelessWidget {
  const _Action({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Semantics(
      identifier: semanticsIdOf(key),
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.only(bottom: (touchRules(m) - 1) * m.lineSpacing),
          child: OnRules(
            child: Align(
              alignment: Alignment.centerLeft,
              child: HandUnderline(seed: label, arrow: true, child: Text(label, maxLines: 1, style: HandStyles.body(m))),
            ),
          ),
        ),
      ),
    );
  }
}

/// What the scribbles are about: the learner's own topics, or one. Written as
/// large as [rules] rules allow.
class _Topics extends StatelessWidget implements RuledRow {
  const _Topics(this.c, {required this.rules, required this.noted});

  /// "about" in the margin, for want of a heading.
  final bool noted;

  final ScribbleController? c;
  final int rules;

  @override
  Widget build(BuildContext context) {
    final c = this.c;
    if (c == null) return const SizedBox.shrink();
    final m = RulesScope.of(context), direction = Directionality.of(context);
    final picked = c.topic;
    final topics = [(null, 'my topics'), for (final (id, name) in c.topics) (id, name)];
    return PageRow(
      margin: noted ? const MarginNote('about', color: NotebookPalette.pencil) : null,
      child: LayoutBuilder(
      builder: (context, box) {
        // One circle's room between two of them.
        double size = 1, pad = 13;
        final body = FitLine.inked(HandStyles.body(m), bold: MediaQuery.boldTextOf(context));
        // Each goes to the first line with room for it.
        List<List<(String?, String)>> lines() {
          final out = <(List<(String?, String)>, double)>[];
          for (final t in topics) {
            final w = FitLine.widthOf(t.$2, body.copyWith(fontSize: body.fontSize! * size), direction) + 2 * pad;
            final i = out.indexWhere((l) => l.$2 + w <= box.maxWidth);
            if (i < 0) {
              out.add(([t], w));
            } else {
              out[i] = (out[i].$1..add(t), out[i].$2 + w);
            }
          }
          return [for (final l in out) l.$1];
        }

        var written = lines();
        while (written.length > rules && size > 0.57) {
          size -= 0.03;
          pad = math.max(5, pad - 0.6);
          written = lines();
        }
        if (written.length > rules) {
          // The long ones first: the short ones fill what they leave.
          double wide((String?, String) t) => FitLine.widthOf(t.$2, body, direction);
          topics.setRange(1, topics.length, topics.sublist(1)..sort((a, b) => wide(b).compareTo(wide(a))));
          written = lines();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in written) Row(mainAxisSize: MainAxisSize.min, children: [
            for (final (id, name) in line)
              Pick(
                key: Key(id == null ? 'quick-about-mine' : 'quick-topic-$id'),
                text: name,
                semanticLabel: 'about $name',
                style: body.copyWith(
                  fontSize: body.fontSize! * size,
                  color: id == picked || id == null ? NotebookPalette.ink : NotebookPalette.pencil,
                ),
                selected: id == picked,
                pad: pad,
                rules: 1,
                onTap: () => c.topic = id,
              ),
            ]),
          ],
        );
      },
      ),
    );
  }
}
