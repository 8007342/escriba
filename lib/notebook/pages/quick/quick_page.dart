import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'voice_offer.dart';

import '../../../app/rewards.dart' show RewardKeys;
import '../../../app/section.dart';
import '../../../app/view_models.dart';
import '../../../axolotl/axolotl_sample.dart';
import '../../../ink/ink_surface.dart' show GuideKind;
import '../../../ink/writing_canvas.dart';
import '../../../learning/hint_timing.dart';
import '../../../notebook_ui/drawn_icons.dart';
import '../../../notebook_ui/notebook_ui.dart';
import '../../../scribbles/scribble_controller.dart';
import '../../paper_painter.dart';
import '../common.dart';
import '../ink_drop.dart';
import 'example.dart';
import 'quick_rows.dart';
import 'scribbles_from.dart';

/// The drawing of a settings page.
DrawnIcon iconOf(PracticeLeaf leaf) => switch (leaf) {
  PracticeLeaf.hand => DrawnIcon.hand,
  PracticeLeaf.pace => DrawnIcon.rabbit,
  PracticeLeaf.voice => DrawnIcon.mouth,
  PracticeLeaf.eye => DrawnIcon.eye,
  PracticeLeaf.ideas => DrawnIcon.book,
  _ => DrawnIcon.pen,
};

/// One of the settings pages behind the drawn tabs (`r2-tabs` D6, grouped as
/// in `r4-journeys` D3): ink, hand, pace, voice, help, and what is practised. In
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
    listenable: Listenable.merge([vm, settings, vm.scribbles, vm.scribbles?.s.speech.voiceOffer]),
    builder: (context, _) => LayoutBuilder(
      builder: (context, c) {
        final m = RulesScope.of(context);
        final single = widget.side == PageSide.single;
        final all = rulesIn(c.maxHeight, m);
        final tabbed = widget.tabs.isNotEmpty && widget.side != PageSide.right;
        // A phone, or large text in a small window: few words.
        final narrow = single && (c.maxWidth < 420 || tabbed && all < 16);
        final (first, second) = _halves(m, tabbed: narrow);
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
        final paper = c.maxWidth - m.marginX + 2 - m.lineSpacing * 0.85, bold = MediaQuery.boldTextOf(context);
        int count() => rows.fold<int>(0, (a, row) => a + _rulesOf(row, m, paper, bold));
        // What a drawing shows needs no words where there is little room.
        if (single && all - count() < 4) rows.removeWhere((r) => r is _Aside);
        // Where both do not fit, the topics matter more than the way across.
        if (single && widget.leaf == PracticeLeaf.ideas && (vm.scribbles?.offered ?? false)) {
          if (all - count() < _Topics.leastRules(vm.scribbles!, m, paper, bold, Directionality.of(context))) rows.removeWhere((r) => r is _Action);
        }
        final used = count(), free = all - used;
        final last = widget.side != PageSide.left;
        if (widget.leaf == PracticeLeaf.ideas) {
          return RuledPage(key: key, children: [...rows, if (last && (vm.scribbles?.offered ?? false)) _Topics(vm.scribbles, rules: free, noted: narrow)]);
        }
        if (widget.leaf == PracticeLeaf.pen) return last && free >= 3 ? _paper(c, m, rows, used, free, key) : RuledPage(key: key, children: rows);
        // The example where there is room beside what it shows.
        final here = single || widget.side == (widget.leaf == PracticeLeaf.eye ? PageSide.left : PageSide.right);
        if (!here || free < 3) return RuledPage(key: key, children: rows);
        final int lines = math.min(free, math.max(4, (210 / m.lineSpacing).round())), more = free - lines;
        final example = _example(m, lines);
        if (widget.leaf == PracticeLeaf.hand && more >= 5) {
          return _paper(c, m, [...rows, example], used + lines, more, key);
        }
        return RuledPage(key: key, children: [...rows, example]);
      },
    ),
  );

  Widget _example(RuleMetrics m, int lines) => PageRow(
    child: Padding(
      padding: EdgeInsets.fromLTRB(4, m.lineSpacing * 0.35, 4, m.lineSpacing * 0.35),
      child: SizedBox(
        height: (lines - 0.7) * m.lineSpacing,
        child: MenuExample(ExampleSpec.of(vm, widget.leaf)),
      ),
    ),
  );

  /// [rows], and below them paper to try the pen on.
  Widget _paper(BoxConstraints c, RuleMetrics m, List<Widget> rows, int used, int free, Key? key) {
    final lines = (free - 1).clamp(2, 14);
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
  }

  static int _rulesOf(Widget row, RuleMetrics m, double paper, bool bold) => switch (row) {
    final SettingRow r => r.rulesOn(m, paper, bold: bold),
    final BlankLine b => b.lines,
    _Head() => 2,
    _Tabs() || Row() => touchRules(m),
    InkLines() => InkLines.rulesFor(m, paper),
    InkDrops() => InkDrops.rulesFor(m),
    final VoiceOffers v => v.rules,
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
            _ticks([
              ('quick-left-handed', 'left handed', pen.leftHanded, (v) => vm.setPen(pen.copyWith(leftHanded: v))),
              ('quick-touch', tabbed ? 'finger' : 'finger writes', q.touchWriting, vm.setTouchWriting),
            ]),
            PickRow<WritingSize>(
              label: 'box on cards:',
              values: WritingSize.values,
              selected: q.writingSize,
              textOf: (v) => v.name,
              keyPrefix: 'quick-writing-size',
              onSelected: vm.setWritingSize,
            ),
          ],
          const [],
        );
      case PracticeLeaf.pace:
        final c = vm.scribbles;
        return (
          [
            const Heading('When I stop writing', highlight: NotebookPalette.mint),
            TickRow(id: 'quick-auto-check', label: 'check it by itself', value: q.autoCheck, onChanged: vm.setAutoCheck),
            PickRow<CheckPaceOption>(
              label: 'after a wait:',
              values: CheckPaceOption.values,
              selected: q.checkPace,
              textOf: (v) => v.name,
              keyPrefix: 'quick-pace',
              pale: !q.autoCheck,
              onSelected: vm.setCheckPace,
            ),
          ],
          [
            const Heading('When it is right', highlight: NotebookPalette.lime),
            PickRow<bool>(
              label: 'next card:',
              values: const [false, true],
              selected: q.autoAdvance,
              textOf: (v) => v ? 'by itself' : 'I turn',
              idOf: (v) => v ? 'on' : 'off',
              keyPrefix: 'quick-auto-advance',
              onSelected: vm.setAutoAdvance,
            ),
            if (c != null)
              PickRow<NextScribble>(
                label: 'next Scribble:',
                values: NextScribble.values,
                selected: c.nextScribble,
                textOf: (v) => switch (v) {
                  NextScribble.off => 'I turn',
                  NextScribble.slow => 'slowly',
                  NextScribble.fast => 'quickly',
                },
                idOf: (v) => v.name,
                keyPrefix: 'quick-next-scribble',
                onSelected: (v) => c.nextScribble = v,
              ),
          ],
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
          const [],
        );
      case PracticeLeaf.eye:
        final hints = HintPrefs.of(vm.setting), c = vm.scribbles;
        return (
          [
            PickRow<HintSpeed>(
              label: 'hints come:',
              values: HintSpeed.values,
              selected: hints.speed,
              textOf: (v) => v.name,
              keyPrefix: 'quick-hint-speed',
              pale: hints.progress == HintProgress.tap,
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
            if (!tabbed) const _Aside('a tap on the eye always shows more'),
            if (c != null)
              PickRow<ScribbleHints>(
                label: 'Scribbles open with:',
                values: ScribbleHints.values,
                selected: c.hints,
                textOf: (v) => switch (v) {
                  ScribbleHints.off => 'no',
                  ScribbleHints.low => 'few',
                  ScribbleHints.full => 'many notes',
                },
                idOf: (v) => v.name,
                keyPrefix: 'quick-scribble-hints',
                onSelected: (v) => c.hints = v,
              ),
          ],
          [
            if (!tabbed) const Heading('Notes on my writing', highlight: NotebookPalette.blue),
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
            if (!tabbed) const _Aside('none of these changes what counts as right'),
          ],
        );
      case PracticeLeaf.ideas:
        final c = vm.scribbles;
        return (
          [
            if (!tabbed) const Heading('Languages', highlight: NotebookPalette.pink),
            _Languages(vm, tight: tabbed),
            if (vm.focus.languages.length < 2) const _Aside('add more on the Languages page'),
            if (vm.canGoAcross)
              _Action(
                key: const Key('quick-across'),
                label: tabbed ? 'in another language' : 'this word in another language',
                tight: tabbed,
                onTap: () {
                  vm.goAcross();
                  widget.onLeaf?.call(PracticeLeaf.now);
                },
              ),
            if (c != null && c.offered) ScribblesFromRow(c, compact: widget.side == PageSide.single),
          ],
          [if (!tabbed && c != null && c.offered) const Heading('Scribbles about', highlight: NotebookPalette.lime)],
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
              label: 'width:',
              values: TipSize.values,
              selected: pen.size,
              textOf: (v) => v.label,
              keyPrefix: 'pen-size',
              onSelected: (v) => vm.setPen(pen.copyWith(size: v)),
            ),
            _ticks([
              ('pen-pressure', tabbed ? 'pressure' : 'feels pressure', pen.pressure, (v) => vm.setPen(pen.copyWith(pressure: v))),
              ('pen-tilt', tabbed ? 'tilt' : 'feels tilt', pen.tilt, (v) => vm.setPen(pen.copyWith(tilt: v))),
            ]),
            InkLines(pen: pen, onSelected: (v) => vm.setPen(pen.copyWith(color: v))),
            InkDrops(ink: pen.color, selected: pen.shimmer, lent: !pen.picked, onSelected: (v) => vm.setPen(pen.copyWith(shimmer: v))),
            if (!pen.picked && !tabbed) const _Aside('another ink at each start, until I circle one'),
          ],
          const [],
        );
    }
  }

  /// Two short ticks beside each other.
  static Row _ticks(List<(String, String, bool, ValueChanged<bool>)> ticks) => Row(
    children: [
      for (final (id, label, on, change) in ticks)
        Expanded(
          flex: label.length + 5,
          child: TickRow(id: id, label: label, value: on, onChanged: change),
        ),
    ],
  );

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
              // What this pen does, until the learner writes here.
              if (widget.leaf == PracticeLeaf.pen)
                Positioned(
                  left: pen.leftHanded ? 4 : null,
                  right: pen.leftHanded ? null : 4,
                  top: lines * m.lineSpacing * 0.08,
                  // With room for the tick beside its box.
                  width: math.min(lines * m.lineSpacing * 0.84, 210) + 68,
                  height: math.min(lines * m.lineSpacing * 0.84, 210),
                  child: ListenableBuilder(
                    listenable: _ink,
                    builder: (context, child) => _ink.activeStroke == null && _ink.strokes.isEmpty ? child! : const SizedBox.shrink(),
                    child: IgnorePointer(
                      child: AxolotlSample(key: const Key('pen-sample'), autoplay: false, settings: AxolotlSettings(pen: pen)),
                    ),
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
                                build: (s) => Hand.of(t.name).loop(Rect.fromCenter(center: s.center(Offset.zero), width: 33, height: 50)),
                                color: NotebookPalette.ink,
                                width: 1.8,
                                repaintKey: t,
                              ),
                        child: SizedBox(
                          width: 42,
                          height: 54,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              DrawnIconView(iconOf(t), size: 27),
                              FittedBox(child: Text(t.short, maxLines: 1, softWrap: false, style: HandStyles.title(m).copyWith(fontSize: 15, height: 1))),
                            ],
                          ),
                        ),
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
class _Languages extends StatelessWidget implements SettingRow {
  const _Languages(this.vm, {this.tight = false});

  final PracticeViewModel vm;

  /// On a phone, where the topics need the room.
  final bool tight;

  int _rules(RuleMetrics m) => vm.focus.languages.length > (tight ? 4 : 8) ? 1 : touchRules(m);

  /// The picks line by line, as they fit.
  List<List<FocusLanguageView?>> _lines(RuleMetrics m, double width, bool bold) {
    final body = FitLine.inked(HandStyles.body(m), bold: bold), out = <List<FocusLanguageView?>>[];
    var room = 0.0;
    for (final l in [null, ...vm.focus.languages]) {
      final w = FitLine.widthOf(l?.name ?? 'all', body, TextDirection.ltr) + 2 * Pick.roomy + (l?.beta ?? false ? m.lineSpacing : 0) + 1;
      if (out.isEmpty || w > room) {
        out.add([]);
        room = width;
      }
      out.last.add(l);
      room -= w;
    }
    return out;
  }

  @override
  int rulesOn(RuleMetrics m, double width, {required bool bold}) => _lines(m, width, bold).length * _rules(m);

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final focus = vm.focus, rules = _rules(m), bold = MediaQuery.boldTextOf(context);
    return LayoutBuilder(
      builder: (context, c) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in _lines(m, c.maxWidth, bold))
            Row(
              children: [
                for (final l in line)
                  Flexible(
                    child: Pick(
                      key: Key('quick-scope-${l?.id ?? 'all'}'),
                      text: l?.name ?? 'all',
                      semanticLabel: l == null ? 'all languages' : null,
                      selected: l == null ? focus.allLanguages : l.on && !focus.allLanguages,
                      pad: Pick.roomy,
                      rules: rules,
                      after: l?.beta ?? false ? const BetaMark() : null,
                      onTap: l == null ? vm.allLanguages : () => vm.toggleLanguage(l.id),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Something to do, written on the last rule of its row.
class _Action extends StatelessWidget implements SettingRow {
  const _Action({super.key, required this.label, required this.onTap, this.tight = false});

  final bool tight;

  @override
  int rulesOn(RuleMetrics m, double width, {required bool bold}) => tight ? 1 : touchRules(m);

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
          padding: EdgeInsets.only(bottom: (tight ? 0 : touchRules(m) - 1) * m.lineSpacing),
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

  static List<(String?, String)> _all(ScribbleController c) => [(null, 'my topics'), for (final (id, name) in c.topics) (id, name)];

  /// The rules they need, written as small as they may be.
  static int leastRules(ScribbleController c, RuleMetrics m, double width, bool bold, TextDirection direction) {
    final body = FitLine.inked(HandStyles.body(m), bold: bold), room = <double>[];
    final wide = [for (final t in _all(c)) FitLine.widthOf(t.$2, body.copyWith(fontSize: body.fontSize! * 0.58), direction) + 10]..sort((a, b) => b.compareTo(a));
    for (final w in wide) {
      final i = room.indexWhere((r) => r + w <= width);
      i < 0 ? room.add(w) : room[i] += w;
    }
    return room.length;
  }

  @override
  Widget build(BuildContext context) {
    final c = this.c;
    if (c == null) return const SizedBox.shrink();
    final m = RulesScope.of(context), direction = Directionality.of(context);
    final picked = c.topic;
    final topics = _all(c);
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
