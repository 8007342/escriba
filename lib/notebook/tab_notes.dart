import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart' as pkg_clock;
import 'package:flutter/widgets.dart';

import '../app/rewards.dart' show RewardKeys;
import '../app/section.dart';
import '../app/services.dart' show SettingKeys;
import '../app/view_models.dart';
import '../learning/hint_timing.dart' show HintPrefs;
import '../notebook_ui/notebook_ui.dart';
import '../scribbles/scribble_controller.dart';

/// Which settings pages the learner knows: nothing is said about them any more.
abstract final class KnownMenus {
  static const key = 'menu.known';

  /// The settings of each page. Whoever changed one has been there.
  static const _of = {
    PracticeLeaf.hand: [
      SettingKeys.touchWriting,
      SettingKeys.writingSize,
      SettingKeys.autoCheck,
      SettingKeys.checkPace,
      SettingKeys.autoAdvance,
      ScribbleKeys.next,
    ],
    PracticeLeaf.voice: [SettingKeys.ttsMuted, SettingKeys.autoSpeakWords, SettingKeys.letterAudioMode, SettingKeys.speechRate],
    PracticeLeaf.eye: [
      HintPrefs.speedKey,
      HintPrefs.progressKey,
      ScribbleKeys.hints,
      SettingKeys.calligraphyFeedback,
      SettingKeys.localAdaptation,
      RewardKeys.shine,
    ],
    PracticeLeaf.ideas: [ScribbleKeys.topic, ScribbleKeys.from],
  };

  static List<String> _list(PracticeViewModel vm) => switch (vm.setting(key)) {
    final List l => l.whereType<String>().toList(),
    _ => const [],
  };

  static bool has(PracticeViewModel vm, PracticeLeaf leaf) =>
      _list(vm).contains(leaf.name) ||
      (_of[leaf] ?? const []).any((k) => vm.setting(k) != null) ||
      leaf == PracticeLeaf.pen && vm.quickSettings.pen.picked ||
      leaf == PracticeLeaf.hand && vm.quickSettings.pen.leftHanded;

  static void add(PracticeViewModel vm, PracticeLeaf leaf) {
    final l = _list(vm);
    if (!l.contains(leaf.name)) vm.setSetting(key, [...l, leaf.name]);
  }
}

/// A strip of paper with one line, from under a settings tab, at the moment
/// that page would help (`r4-journeys` D5): once, never while the pen is down,
/// and gone at the next touch.
class TabNotes extends StatefulWidget {
  const TabNotes({
    super.key,
    required this.practice,
    required this.page,
    required this.open,
    required this.lies,
    required this.tabs,
    required this.onOpen,
  });

  final PracticeViewModel practice;

  /// The page below the settings tabs, and the middle of each of them.
  final Rect page;
  final Map<PracticeLeaf, double> tabs;

  /// The page of Practice that is open (null: another section), and whether
  /// it lies still.
  final PracticeLeaf? open;
  final bool lies;
  final ValueChanged<PracticeLeaf> onOpen;

  /// How long a note stays, how long until it counts as read, and the least
  /// time between two.
  static const stays = Duration(seconds: 9), read = Duration(seconds: 3), between = Duration(minutes: 2);

  @override
  State<TabNotes> createState() => TabNotesState();
}

class TabNotesState extends State<TabNotes> {
  PracticeViewModel get vm => widget.practice;
  ScribbleController? get scribbles => vm.scribbles;

  (PracticeLeaf, String)? _note;
  DateTime? _since, _last;
  Timer? _gone;

  // What the learner does.
  int _down = 0;
  DateTime? _touched, _due;

  // What the exercises did, last seen.
  Object? _card, _sentence;
  bool _verdict = false, _right = false, _strokes = false;
  ScribblePhase? _phase;
  int _turns = 0, _helped = 0, _words = 0, _scribbles = 0;

  final GlobalKey _strip = GlobalKey();

  @override
  void initState() {
    super.initState();
    _look(tell: false);
    vm.addListener(_look);
    vm.hint.addListener(_hint);
    scribbles?.addListener(_look);
    WidgetsBinding.instance.pointerRouter.addGlobalRoute(_pointer);
    _opened();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.pointerRouter.removeGlobalRoute(_pointer);
    vm.removeListener(_look);
    vm.hint.removeListener(_hint);
    scribbles?.removeListener(_look);
    _gone?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(TabNotes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) _opened();
  }

  /// A page that was opened is known.
  void _opened() {
    final leaf = widget.open;
    if (leaf == null || !leaf.isSettings) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _hide();
      KnownMenus.add(vm, leaf);
    });
  }

  DateTime get _now => pkg_clock.clock.now();

  /// Nobody touched anything just now: what happens, happens by itself.
  bool get _byItself => _down == 0 && (_touched == null || _now.difference(_touched!) > const Duration(milliseconds: 250));

  void _pointer(PointerEvent e) {
    if (e is PointerDownEvent) {
      _down++;
      _touched = _now;
      if (_note == null) return;
      // A tap on the strip opens the page.
      final box = _strip.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize && (box.localToGlobal(Offset.zero) & box.size).contains(e.position)) return;
      _hide();
    } else if (e is PointerUpEvent || e is PointerCancelEvent) {
      _down = math.max(0, _down - 1);
      _touched = _now;
    }
  }

  void _hint() {
    final strokes = vm.hint.strokes;
    if (strokes && !_strokes && _byItself && vm.cardShown && ++_helped >= 2) {
      _tell(PracticeLeaf.eye, 'more help, or less: here');
    }
    _strokes = strokes;
  }

  /// Compares the exercises with what they were.
  void _look({bool tell = true}) {
    final pending = vm.autoCheck ?? scribbles?.autoCheck;
    if (pending != null) _due = pending.since.add(pending.wait);
    final card = vm.card, fb = vm.feedback;
    final verdict = fb != null, changed = !identical(card, _card);
    if (tell && changed && _right && _byItself && ++_turns >= 2) {
      _tell(PracticeLeaf.hand, 'it turns by itself. or not: here');
    }
    if (tell && verdict && !_verdict) _checked(right: fb.legible, word: card?.isWord ?? false);
    _card = card;
    _verdict = verdict;
    _right = fb?.legible ?? false;

    final c = scribbles;
    if (c == null) return;
    final phase = c.phase, sentence = c.sentence;
    if (tell && phase != _phase && phase != ScribblePhase.writing) {
      if (phase == ScribblePhase.right && ++_scribbles >= 3) {
        _tell(PracticeLeaf.ideas, 'other topics are here');
      }
      _checked(right: phase == ScribblePhase.right, word: false);
    }
    if (tell && _phase == ScribblePhase.right && !identical(sentence, _sentence) && _byItself && ++_turns >= 2) {
      _tell(PracticeLeaf.hand, 'it turns by itself. or not: here');
    }
    _phase = phase;
    _sentence = sentence;
  }

  void _checked({required bool right, required bool word}) {
    final due = _due;
    _due = null;
    if (!right && _byItself && due != null && !_now.isBefore(due)) {
      _tell(PracticeLeaf.hand, 'checked too soon? the wait is here');
    }
    final q = vm.quickSettings;
    if (right && word && q.autoSpeakWords && !q.ttsMuted && ++_words >= 2) {
      _tell(PracticeLeaf.voice, 'louder, slower, silent: here');
    }
    if (!q.pen.picked && q.pen.lentBefore) _tell(PracticeLeaf.pen, 'a new ink each time, until I pick one here');
  }

  void _tell(PracticeLeaf leaf, String text) {
    final now = _now;
    if (_note != null || _down > 0 || !mounted || !widget.lies || !widget.tabs.containsKey(leaf) || KnownMenus.has(vm, leaf)) return;
    if (widget.open != PracticeLeaf.now && widget.open != PracticeLeaf.scribble) return;
    if (_last != null && now.difference(_last!) < TabNotes.between) return;
    _last = _since = now;
    _gone = Timer(TabNotes.stays, _hide);
    // The exercise may say so while the page builds.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => mounted && _gone != null ? setState(() => _note = (leaf, text)) : null)
      ..ensureVisualUpdate();
  }

  /// Long enough in sight, it is known.
  void _hide() {
    _gone?.cancel();
    _gone = null;
    final note = _note;
    if (note == null) return;
    setState(() => _note = null);
    if (_now.difference(_since!) >= TabNotes.read) KnownMenus.add(vm, note.$1);
  }

  @override
  Widget build(BuildContext context) {
    final note = _note, at = note == null ? null : widget.tabs[note.$1];
    if (note == null || at == null) return const SizedBox.shrink();
    final page = widget.page, l = RuleMetrics.forPage(page.size).lineSpacing;
    // Between the page's edge and its title.
    final height = l * 0.68;
    final style = TextStyle(
      fontFamily: NotebookFonts.hand,
      fontFamilyFallback: NotebookFonts.fallback,
      fontSize: math.max(14, l * 0.44),
      height: 1,
      color: NotebookPalette.ink,
      decoration: TextDecoration.none,
    );
    final tp = TextPainter(text: TextSpan(text: note.$2, style: style), textDirection: TextDirection.ltr, maxLines: 1)..layout();
    // The arrow stands at one end, under its tab; the line goes where there is
    // more room, and is written smaller where that is too little.
    final arrow = height * 1.1, end = arrow / 2 + 4, want = tp.width + arrow + 18;
    tp.dispose();
    final after = page.right - 8 - (at - end), before = at + end - page.left - 4, toRight = after >= want || after >= before;
    final width = math.min(want, toRight ? after : before);
    final left = toRight ? at - end : at + end - width;
    final box = SizedBox(
      key: _strip,
      width: width,
      height: height,
      child: CustomPaint(
        painter: _StripPainter(at - left, arrow),
        child: Padding(
          padding: EdgeInsets.only(left: toRight ? arrow + 6 : 10, right: toRight ? 10 : arrow + 6),
          child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(note.$2, style: style, maxLines: 1)),
        ),
      ),
    );
    return Stack(
      children: [
        Positioned(
          left: left,
          top: page.top,
          child: Semantics(
            key: const Key('tab-note'),
            liveRegion: true,
            button: true,
            label: '${note.$2}. ${note.$1.spoken}',
            excludeSemantics: true,
            onTap: () => widget.onOpen(note.$1),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => widget.onOpen(note.$1),
              // It slides from under the tab.
              child: ClipRect(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: reduceMotion(context) ? 0 : 1, end: 0),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOut,
                  builder: (context, v, child) => FractionalTranslation(translation: Offset(0, -v), child: child),
                  child: box,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A strip of yellow paper and the arrow up to the tab at [at].
class _StripPainter extends CustomPainter {
  const _StripPainter(this.at, this.arrow);

  final double at, arrow;

  @override
  void paint(Canvas canvas, Size size) {
    final hand = Hand.of('tab note'), h = size.height;
    final paper = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width - 2, h - 2 + hand.j(1))
      ..lineTo(size.width * 0.5, h - 1 + hand.j(1))
      ..lineTo(1.5, h - 2)
      ..close();
    canvas
      ..drawShadow(paper, const Color(0xFF000000), 2, false)
      ..drawPath(paper, Paint()..color = const Color(0xFFFFF6C9));
    final p = Path();
    hand.line(p, Offset(at, h * 0.84), Offset(at, h * 0.16), wobble: 0.6, overshoot: 0);
    hand.line(p, Offset(at, h * 0.14), Offset(at - arrow * 0.2, h * 0.42), wobble: 0.4, overshoot: 0.3);
    hand.line(p, Offset(at, h * 0.14), Offset(at + arrow * 0.2, h * 0.42), wobble: 0.4, overshoot: 0.3);
    canvas.drawPath(p, penPaint(NotebookPalette.ink, width: 1.8));
  }

  @override
  bool shouldRepaint(_StripPainter old) => old.at != at || old.arrow != arrow;
}
