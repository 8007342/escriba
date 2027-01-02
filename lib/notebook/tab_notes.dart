import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart' as pkg_clock;
import 'package:flutter/widgets.dart';

import '../app/rewards.dart' show RewardKeys;
import '../app/section.dart';
import '../app/services.dart' show SettingKeys;
import '../app/view_models.dart';
import '../learning/hint_timing.dart' show HintPrefs;
import '../notebook_ui/drawn_icons.dart';
import '../notebook_ui/notebook_ui.dart';
import '../scribbles/scribble_controller.dart';
import 'pages/quick/quick_page.dart' show iconOf;

/// Which settings pages the learner knows: nothing is said about them any more.
abstract final class KnownMenus {
  static const key = 'menu.known';

  /// The settings of each page. Whoever changed one has been there.
  static const _of = {
    PracticeLeaf.hand: [SettingKeys.touchWriting, SettingKeys.writingSize],
    PracticeLeaf.pace: [SettingKeys.autoCheck, SettingKeys.checkPace, SettingKeys.autoAdvance, ScribbleKeys.next],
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

/// The notes, and the page each leads to.
enum TabNote {
  tooSoon(PracticeLeaf.pace, 'checked too soon? the wait is here'),
  turns(PracticeLeaf.pace, 'it turns by itself. or not: here'),
  help(PracticeLeaf.eye, 'more help, or less: here'),
  voice(PracticeLeaf.voice, 'louder, slower, silent: here'),
  ink(PracticeLeaf.pen, 'a new ink each time, until I pick one here'),
  topics(PracticeLeaf.ideas, 'other topics are here');

  const TabNote(this.leaf, this.text);

  final PracticeLeaf leaf;
  final String text;
}

/// A strip of paper at the foot of the page, with one line and a small copy of
/// a settings tab, at the moment that page would help (`r4-journeys` D5):
/// once, never while the pen is down, and gone at the next touch.
class TabNotes extends StatefulWidget {
  const TabNotes({
    super.key,
    required this.practice,
    required this.page,
    required this.open,
    required this.lies,
    required this.room,
    required this.depth,
    required this.atRight,
    required this.onOpen,
  });

  final PracticeViewModel practice;

  /// The page at whose foot they lie, in a notebook [room] wide and [depth]
  /// high, and the corner: the one away from the hand that writes.
  final Rect page;
  final double room, depth;
  final bool atRight;

  /// The page of Practice that is open (null: another section), and whether
  /// it lies still.
  final PracticeLeaf? open;
  final bool lies;
  final ValueChanged<PracticeLeaf> onOpen;

  /// How long a note stays, how long until it counts as read, and the least
  /// time between two.
  /// How high a note is on paper with rules [l] apart, and how far over the
  /// foot of the page it lies, in rules.
  static double heightOn(double l) => math.min(math.max(44.0, l * 0.9), l * 1.5);
  static const lift = 0.05;

  static const stays = Duration(seconds: 9), read = Duration(seconds: 3), between = Duration(minutes: 2);

  @override
  State<TabNotes> createState() => TabNotesState();
}

class TabNotesState extends State<TabNotes> {
  PracticeViewModel get vm => widget.practice;
  ScribbleController? get scribbles => vm.scribbles;

  TabNote? _note;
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
      _tell(TabNote.help);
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
      _tell(TabNote.turns);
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
        _tell(TabNote.topics);
      }
      _checked(right: phase == ScribblePhase.right, word: false);
    }
    if (tell && _phase == ScribblePhase.right && !identical(sentence, _sentence) && _byItself && ++_turns >= 2) {
      _tell(TabNote.turns);
    }
    _phase = phase;
    _sentence = sentence;
  }

  void _checked({required bool right, required bool word}) {
    final due = _due;
    _due = null;
    if (!right && _byItself && due != null && !_now.isBefore(due)) {
      _tell(TabNote.tooSoon);
    }
    final q = vm.quickSettings;
    if (right && word && q.autoSpeakWords && !q.ttsMuted && ++_words >= 2) {
      _tell(TabNote.voice);
    }
    if (!q.pen.picked && q.pen.lentBefore) _tell(TabNote.ink);
  }

  /// Shows [note] as it lies, whatever is known.
  @visibleForTesting
  void show(TabNote? note) => setState(() {
    _since = _now;
    _note = note;
  });

  void _tell(TabNote note) {
    final now = _now;
    if (_note != null || _down > 0 || !mounted || !widget.lies || KnownMenus.has(vm, note.leaf)) return;
    if (widget.open != PracticeLeaf.now && widget.open != PracticeLeaf.scribble) return;
    if (_last != null && now.difference(_last!) < TabNotes.between) return;
    _last = _since = now;
    _gone = Timer(TabNotes.stays, _hide);
    // The exercise may say so while the page builds.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => mounted && _gone != null ? setState(() => _note = note) : null)
      ..ensureVisualUpdate();
  }

  /// Long enough in sight, it is known.
  void _hide() {
    _gone?.cancel();
    _gone = null;
    final note = _note;
    if (note == null) return;
    setState(() => _note = null);
    if (_now.difference(_since!) >= TabNotes.read) KnownMenus.add(vm, note.leaf);
  }

  @override
  Widget build(BuildContext context) {
    final note = _note;
    if (note == null) return const SizedBox.shrink();
    final page = widget.page, l = RuleMetrics.forPage(page.size).lineSpacing;
    // The foot of a page keeps 1.6 rules for its number: no exercise, no title
    // and no button is ever there (`PaperPage`).
    final height = TabNotes.heightOn(l);
    final style = TextStyle(
      fontFamily: NotebookFonts.hand,
      fontFamilyFallback: NotebookFonts.fallback,
      fontSize: math.max(15, l * 0.44),
      height: 1.1,
      color: NotebookPalette.ink,
      decoration: TextDecoration.none,
    );
    final tab = Container(
      width: height * 0.96,
      height: height - 8,
      alignment: Alignment.center,
      color: note.leaf.color,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DrawnIconView(iconOf(note.leaf), size: height * 0.44),
          Text(
            note.leaf.short,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: NotebookFonts.title,
              fontWeight: FontWeight.w700,
              fontSize: height * 0.3,
              height: 0.9,
              color: NotebookPalette.ink,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
    // Clear of the coils, and of the hand that writes.
    const side = 28.0;
    return Stack(
      children: [
        Positioned(
          left: page.left + side,
          right: widget.room - page.right + side,
          bottom: widget.depth - page.bottom + l * TabNotes.lift,
          child: Align(
            alignment: widget.atRight ? Alignment.centerRight : Alignment.centerLeft,
            heightFactor: 1,
            child: Semantics(
              key: const Key('tab-note'),
              liveRegion: true,
              button: true,
              label: '${note.text}. ${note.leaf.spoken}',
              excludeSemantics: true,
              onTap: () => widget.onOpen(note.leaf),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => widget.onOpen(note.leaf),
                // It slides up from the foot of the page.
                child: ClipRect(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: reduceMotion(context) ? 0 : 1, end: 0),
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOut,
                    builder: (context, v, child) => FractionalTranslation(translation: Offset(0, v), child: child),
                    child: CustomPaint(
                      key: _strip,
                      painter: const _StripPainter(),
                      child: SizedBox(
                        height: height,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(note.text, style: style, maxLines: 1, softWrap: false, textScaler: TextScaler.noScaling),
                                ),
                              ),
                              const SizedBox(width: 10),
                              MediaQuery.withNoTextScaling(child: tab),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A strip of yellow paper.
class _StripPainter extends CustomPainter {
  const _StripPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final hand = Hand.of('tab note'), w = size.width, h = size.height;
    final paper = Path()
      ..moveTo(2, 2)
      ..lineTo(w * 0.5, 1 + hand.j(0.8))
      ..lineTo(w - 1.5, 2)
      ..lineTo(w - 2, h - 2)
      ..lineTo(1.5, h - 2)
      ..close();
    canvas
      ..drawShadow(paper, const Color(0xFF000000), 2, false)
      ..drawPath(paper, Paint()..color = const Color(0xFFFFF6C9));
  }

  @override
  bool shouldRepaint(_StripPainter old) => false;
}
