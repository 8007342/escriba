import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/remarks.dart';
import '../../app/view_models.dart';
import '../../ink/model.dart' show LessonFrame;
import '../../notebook_ui/notebook_ui.dart';
import '../tab_notes.dart' show TabNotes;
import '../../scribbles/compose.dart' as compose show ScribblePage;
import '../../scribbles/face.dart';
import '../../scribbles/hint_icons.dart' show kHintTap;
import '../../scribbles/hint_layer.dart';
import '../../scribbles/hint_plan.dart';
import '../../scribbles/hints.dart';
import '../../scribbles/labels.dart';
import '../../scribbles/model.dart';
import '../../scribbles/page_icons.dart';
import '../../scribbles/painter.dart';
import '../../scribbles/reading.dart' show lookingCloser;
import '../../scribbles/scribble_config.dart';
import '../../scribbles/scribble_controller.dart';
import '../../scribbles/share/share_scribble.dart' show ShareScribble;
import '../../scribbles/slips.dart';
import '../../scribbles/spec.dart';
import '../../scribbles/spoken_place.dart';
import '../paper_page.dart' show kTabEdgeZone;
import '../paper_painter.dart';
import 'card/card_layout.dart';
import 'card/card_theme.dart';
import 'card/kind_icons.dart';
import 'card/rail.dart';
import 'card/remark_line.dart';
import 'card/erased_ink.dart';
import 'card/teacher_note.dart';
import 'common.dart';
import 'pages.dart';
import 'practice_page.dart' show PracticeSlotView;
import 'stroke_demo.dart' show reduceMotionOf;

/// Side of the lifted corner's tap area; nothing is written there.
const double kCornerTap = 72;

/// Whether the corner lifts on the left: for a left hand, whose notebook has
/// its free edge there.
bool cornerAtLeft({required bool leftHanded}) => leftHanded;

/// The page of Scribbles ([PracticeLeaf.scribble], `nf-scribbles`): a page of
/// somebody's notebook with something to write in. Over it stands what is
/// asked for, under the sentence the tools to hear and read it (`r4-page`),
/// beside the box its three icons and, once it is right, the lifted corner
/// (`scribbles/sticker.dart`). In landscape most notes come on the left page.
/// Where the hints lie is settled by `scribbles/hint_plan.dart`, when they
/// come by `scribbles/hint_flow.dart`.
class ScribblePage extends StatelessWidget {
  const ScribblePage({super.key, required this.vm, required this.side, this.onLeaf});

  final PracticeViewModel vm;
  final PageSide side;

  /// Turns to another of the run's pages.
  final ValueChanged<PracticeLeaf>? onLeaf;

  @override
  Widget build(BuildContext context) {
    final c = vm.scribbles;
    if (c == null) return const RuledPage(children: []);
    return Listen(
      listenable: c,
      // A touch anywhere: whoever does something needs no help yet.
      builder: (context) => Listener(
        onPointerDown: (_) => c.flow.touched(),
        child: side == PageSide.left ? _HintsPage(c) : _Written(vm: vm, c: c, side: side),
      ),
    );
  }
}

double _noteSize(RuleMetrics m) => m.bodySize * 0.86;
double _labelSize(RuleMetrics m) => math.max(12.5, m.bodySize * 0.6);
double _iconSize(RuleMetrics m) => math.max(kHintTap, m.bodySize * 2.3);

class _HintsPage extends StatefulWidget {
  const _HintsPage(this.c);

  final ScribbleController c;

  @override
  State<_HintsPage> createState() => _HintsPageState();
}

class _HintsPageState extends State<_HintsPage> {
  Object? _of;
  HintPlan _plan = const HintPlan();
  ScribbleSpec? _doodles;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    final c = widget.c, x = c.sentence;
    return LayoutBuilder(
      builder: (context, box) {
        final help = c.help;
        final of = (x?.id, c.seed, c.s.understood.join(), box.biggest, l, help);
        if (_of != of) {
          _of = of;
          final area = Rect.fromLTRB(m.marginX + 6, 0.7 * l, box.maxWidth - 8, box.maxHeight * 0.86);
          final share = x == null ? null : HintShare.split(notesOf(x, c.s.understood, seed: c.seed, help: help), c.seed, single: false).left;
          _plan = share == null ? const HintPlan() : HintPlan.make(share, area: area, size: _noteSize(m) * 1.4, icon: _iconSize(m), seed: c.seed);
          final h = box.maxHeight - 1.6 * l;
          _doodles = c.sprinkledBeside(
            // Free: the corner that lifts for a left hand, and its share icon.
            compose.ScribblePage(Size(box.maxWidth, h), margin: m.marginX, keepOut: [Rect.fromLTRB(0, h - kCornerTap, kCornerTap + ShareScribble.tap, h)]),
            _plan.taken,
          );
        }
        return RuledSheet(
          child: Stack(
            children: [
              if (_doodles case final d?)
                Positioned.fromRect(rect: Offset.zero & d.size, child: RasterizedPaint(painter: ScribblePainter(d, c.library!))),
              Positioned.fill(
                child: HintLayer(
                  plan: _plan,
                  shown: c.flow.notes,
                  onMore: c.moreHints,
                  asked: c.flow.asked,
                  done: c.phase == ScribblePhase.right,
                  reduceMotion: reduceMotionOf(context),
                ),
              ),
              if (help?.note case final n? when x != null && c.answer != null)
                () {
                  final size = slipSize(m) * 1.06, wide = math.min(box.maxWidth - m.marginX - 30, size * 26);
                  final high = math.min(ExplainSlip.heightAt(n, x.lang, size, wide), box.maxHeight * 0.72);
                  return Positioned(
                    left: m.marginX + (box.maxWidth - m.marginX - wide) / 2,
                    top: math.max(l, (box.maxHeight - high) * 0.3),
                    width: wide,
                    height: high,
                    child: _Comes(angle: -0.012, child: ExplainSlip(n, key: const Key('scribble-why'), lang: x.lang, size: size)),
                  );
                }(),
            ],
          ),
        );
      },
    );
  }
}

typedef _Planned = ({ScribbleSpec spec, HintPlan plan, ScribbleSpec? picture, List<PlacedLabel> sounds, List<PlacedLabel> right});

/// The page that is written on.
class _Written extends StatefulWidget {
  const _Written({required this.vm, required this.c, required this.side});

  final PracticeViewModel vm;
  final ScribbleController c;
  final PageSide side;

  @override
  State<_Written> createState() => _WrittenState();
}

class _WrittenState extends State<_Written> {
  /// The learner's "compare with the model" for [_modelFor].
  bool? _modelChoice;
  AttemptFeedbackView? _modelFor;

  /// What it all means is unfolded, for this answer.
  ScribbleAnswer? _unfolded;

  ScribbleController get c => widget.c;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    final x = c.sentence;
    if (x == null) {
      return RuledPage(
        children: [
          const BlankLine(),
          if (c.missing) const PencilLine('the scribbles are still arriving', key: Key('scribbles-missing')),
        ],
      );
    }
    final fb = c.feedback;
    if (!identical(fb, _modelFor)) {
      _modelFor = fb;
      _modelChoice = null;
    }
    final single = widget.side == PageSide.single;
    final pen = widget.vm.quickSettings.pen;
    return LayoutBuilder(
      builder: (context, box) {
        final page = box.biggest;
        // The top two rules are the verdict's.
        final top = 2 * l;
        final textLeft = m.marginX + 10;
        final paper = Size(page.width, page.height - top);
        final reads = transliterationOf(x, answered: true);
        final room = LabelRoom(_labelSize(m), sounds: reads.any((w) => !w.inTitle));
        final laid = c.layOut(
          compose.ScribblePage(
            paper,
            margin: m.marginX,
            leastBox: 96,
            lines: ScribbleConfig.mostLines,
            apart: c.apart,
            also: c.also,
            above: room.above,
            aboveTitle: reads.any((w) => w.inTitle) ? room.tier : 0,
            foot: CardLayout.tap,
            // The paper goes on for 1.1 rules under this.
            floor: math.max(0, TabNotes.heightOn(l) + l * TabNotes.lift - l * 1.1 + 4),
            cue: _CaseCue.sizeOf(c.caseCue, m),
            under: _under(x, m, paper, single: single),
            leftHanded: pen.leftHanded,
            rail: const Size(CardLayout.tap, 3 * CardLayout.tap),
            pictures: true,
            // Some paper stays free for the hints, shown or not.
            spare: single ? 0.16 : 0.06,
            keepOut: _keepOut(paper, m),
          ),
        );
        if (laid == null) return const RuledSheet(child: SizedBox.expand());
        final settled = _withHints(x, laid, m, room, single: single);
        final (:spec, :plan, :picture, :sounds, right: asked) = settled;
        final right = c.wroteOther ? _written(c.said!, laid, settled, room, m) : asked;
        final answered = c.answer != null, dark = spec.parts.any((p) => p is SpecSketch && p.kind == 'board');
        final down = Offset(0, top);
        return RuledSheet(
          clearings: [for (final r in spec.readings) RuleClearing(r.flat.shift(down), angle: r.angle)],
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: top,
                width: spec.size.width,
                height: spec.size.height,
                child: IgnorePointer(
                  child: Semantics(
                    label: x.text.replaceFirst('{}', ' … '),
                    textDirection: c.direction,
                    child: RasterizedPaint(key: const Key('scribble-sheet'), painter: ScribblePainter(spec, c.library!)),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: top,
                width: spec.size.width,
                height: spec.size.height,
                child: GestureDetector(
                  key: const Key('scribble-words'),
                  behavior: HitTestBehavior.opaque,
                  excludeFromSemantics: true,
                  onTapUp: c.canSpeak || c.soundsShown ? (d) => _sayAt(d.localPosition, spec, x) : null,
                ),
              ),
              Positioned(
                left: 0,
                top: top,
                width: spec.size.width,
                height: spec.size.height,
                child: SpokenMarker(
                  key: const Key('spoken-marker'),
                  spoken: c.s.speech.spokenRange,
                  spec: spec,
                  sentence: c.said ?? x,
                  from: () => c.saidFrom,
                  underline: underlinesVoice(c.seed),
                  reduceMotion: reduceMotionOf(context),
                ),
              ),
              Positioned(
                left: 0,
                top: top,
                width: spec.size.width,
                height: spec.size.height,
                child: HintLayer(
                  plan: plan,
                  shown: c.flow.notes,
                  onMore: c.moreHints,
                  asked: c.flow.asked,
                  picture: picture == null ? null : (picture, c.library!),
                  done: c.phase == ScribblePhase.right,
                  dark: dark,
                  reduceMotion: reduceMotionOf(context),
                ),
              ),
              if (c.soundsShown && sounds.isNotEmpty || answered && right.isNotEmpty)
                Positioned(
                  left: 0,
                  top: top,
                  width: spec.size.width,
                  height: spec.size.height,
                  child: IgnorePointer(
                    child: Semantics(
                      label: [
                        if (answered) for (final l in right) l.text,
                        if (c.soundsShown) [for (final l in sounds) l.text].join(' '),
                      ].join('. '),
                      child: CustomPaint(
                        key: const Key('scribble-labels'),
                        painter: LabelPainter([
                          if (c.soundsShown)
                            for (final l in sounds)
                              if (l.of == null || c.soundOf(l.of!) > 0) l.fainter(l.of == null ? 1 : c.soundOf(l.of!)),
                          if (answered) ...right,
                        ]),
                      ),
                    ),
                  ),
                ),
              if (fb == null && !c.looksCloser)
                if (c.keptFeedback case final kept?)
                  Positioned(left: textLeft, top: 0, right: 8, height: top, child: KeptNote(kept, mark: false))
                else if (_remarkOn(context, page.width - textLeft - 8) case final r?) ...[
                  Positioned(left: textLeft, top: 0, right: 8, height: l, child: _Asked(x)),
                  Positioned(left: textLeft, top: l, right: 8, height: l, child: RemarkLine(r, lines: 1)),
                ] else
                  Positioned(left: textLeft, top: l * 0.7, right: 8, height: l * 1.15, child: _Asked(x)),
              if (fb != null)
                Positioned(
                  left: textLeft,
                  top: 0,
                  right: 8,
                  height: top,
                  child: ScribbleVerdict(fb: fb, reward: c.reward, onRemark: c.remarkShown),
                )
              else if (c.looksCloser)
                Positioned(
                  key: const Key('scribble-looks-closer'),
                  left: textLeft,
                  top: 0,
                  right: 8,
                  height: top,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Semantics(liveRegion: true, child: Text(lookingCloser, style: HandStyles.small(m))),
                  ),
                ),
              ..._box(context, spec, down, pen),
              if ((spec.cue, c.caseCue) case (final q?, final cue?) when !answered)
                Positioned.fromRect(
                  rect: q.flat.shift(down),
                  child: IgnorePointer(child: Transform.rotate(angle: q.angle, child: _CaseCue(cue, m))),
                ),
              if (spec.foot case final f?) ..._tools(context, f, x, spec, plan, down, m),
              if (single && answered)
                if (c.help?.note case final n?) ?_why(n, x, spec, down, m, [...sounds, ...right]),
            ],
          ),
        );
      },
    );
  }

  /// The remark met for the first time, where one rule of [width] has room for
  /// it; then it counts as seen.
  Remark? _remarkOn(BuildContext context, double width) {
    final r = c.remark;
    if (r == null || !RemarkLine.readable(context, r, width)) return null;
    scheduleMicrotask(() => c.remarkShown(r));
    return r;
  }

  /// The page as it opens, the places of its hints, and the drawing that
  /// comes with them: settled once for each layout.
  _Planned _withHints(ScribbleSentence x, ScribbleSpec laid, RuleMetrics m, LabelRoom room, {required bool single}) {
    final help = c.help;
    final of = (laid, c.s.understood.join(), single, help);
    if (_plannedOf == of) return _planned!;
    _plannedOf = of;
    final w = laid.size.width, h = laid.size.height;
    final over = Labels(laid, x, room, area: Rect.fromLTRB(m.marginX * 0.5, 0, w - 4, h), taken: [for (final k in _keepOut(Size(w, h), m)) Turned.rect(k)]);
    final right = _rightForms(x, laid, over, help);
    final sounds = over.sounds(transliterationOf(x));
    final Meanings meant = help == null ? (low: const [], more: const [], without: const []) : over.meanings(help.before(x));
    final share = HintShare.split(notesOf(x, c.s.understood, seed: laid.seed, help: help), laid.seed, single: single).written;
    final plan = HintPlan.make(
      HintShare(
        low: share.low,
        more: [...share.more, for (final k in meant.without) ScribbleNote(NoteKind.word, k.text, meaning: k.meaning)],
        icons: share.icons,
      ),
      lowOver: meant.low,
      moreOver: meant.more,
      area: Rect.fromLTRB(m.marginX + 4, 0, w - 6, h - 6),
      size: _noteSize(m),
      icon: _iconSize(m),
      seed: laid.seed,
      taken: [
        for (final r in laid.readings) r.grow(5),
        ?laid.buttons,
        ?laid.foot,
        ?laid.cue,
        for (final l in [...right, ...sounds, ...meant.low, ...meant.more]) l.place,
        for (final p in laid.parts)
          if (p is! SpecDrawing || !p.adornment || p.hint) placeOf(p),
        for (final k in _keepOut(Size(w, h), m)) Turned.rect(k),
      ],
      doodles: [for (final d in laid.drawings) if (d.adornment && !d.hint) d],
      lines: laid.texts,
      margin: Rect.fromLTRB(m.marginX - kHintTap, 0, m.marginX + 2, h),
    );
    final hint = laid.drawings.where((d) => d.hint).firstOrNull;
    final spec = c.sprinkled(
      laid.without({...plan.gone, ?hint}),
      compose.ScribblePage(laid.size, margin: m.marginX, keepOut: _keepOut(laid.size, m)),
      [...plan.taken, for (final l in [...right, ...sounds]) l.place, ?hint?.place],
      spread: !single,
    );
    return _planned = (
      spec: spec,
      plan: plan,
      sounds: sounds,
      right: right,
      picture: hint == null ? null : laid.without({for (final p in laid.parts) if (!identical(p, hint)) p}),
    );
  }

  Object? _plannedOf;
  _Planned? _planned;

  /// The corner that lifts, and the share icon beside it.
  List<Rect> _keepOut(Size paper, RuleMetrics m) => [
    if (cornerAtLeft(leftHanded: widget.vm.quickSettings.pen.leftHanded)) ...[
      if (widget.side == PageSide.single)
        Rect.fromLTRB(0, paper.height + m.lineSpacing * 1.1 - kCornerTap, kCornerTap + ShareScribble.tap, paper.height + m.lineSpacing * 1.1),
    ] else
      Rect.fromLTRB(
        paper.width + kTabEdgeZone - kCornerTap - ShareScribble.tap,
        paper.height + m.lineSpacing * 1.1 - kCornerTap,
        paper.width + kTabEdgeZone,
        paper.height + m.lineSpacing * 1.1,
      ),
  ];

  /// The missing words as they are written, each over its box, with their sound
  /// and their meaning.
  List<PlacedLabel> _rightForms(ScribbleSentence x, ScribbleSpec spec, Labels over, ScribbleHelp? help) {
    final gap = x.text.indexOf('{}'), read = transliterationOf(x, answered: true);
    PlacedLabel? of(String text, int start, Turned box) {
      final sound = [for (final w in read) if (!w.inTitle && w.start >= start && w.end <= start + text.length) w.text].join(' ');
      final meaning = help?.keys.where((k) => !k.inTitle && k.start == start && k.text == text).firstOrNull?.meaning;
      final iso = '\u2068$text\u2069';
      return over.answer(box, [
        if (sound.isNotEmpty && meaning != null) '$iso  $sound = $meaning',
        if (meaning != null) '$iso = $meaning',
        if (sound.isNotEmpty) '$iso  $sound',
        iso,
      ]);
    }

    if (spec.stacked || spec.cells.length < 2) return [?of(x.answer, gap, spec.box)];
    var at = gap;
    return [
      for (final c in sharedOut(spec, x.answer))
        ?() {
          final l = of(c.text, at, c.place);
          at += c.text.length + 1;
          return l;
        }(),
    ];
  }

  /// The same for another word that was right too: the word that was written.
  /// What the page knows of the missing one does not belong to it.
  List<PlacedLabel> _written(ScribbleSentence said, ScribbleSpec laid, _Planned settled, LabelRoom room, RuleMetrics m) => _rightForms(
    said,
    laid,
    Labels(
      laid,
      said,
      room,
      area: Rect.fromLTRB(m.marginX * 0.5, 0, laid.size.width - 4, laid.size.height),
      taken: [
        for (final l in settled.sounds) l.place,
        ?laid.foot,
        for (final k in _keepOut(laid.size, m)) Turned.rect(k),
      ],
    ),
    null,
  );

  void _sayAt(Offset p, ScribbleSpec spec, ScribbleSentence x) {
    final gap = x.text.indexOf('{}'), said = c.said ?? x;
    final w = SpokenPlaces.of(spec, said)?.wordAt(p, wordsIn(said, [for (final k in c.help?.keys ?? const <KeyWord>[]) if (!c.wroteOther || k.end <= gap) k]));
    if (w != null) return c.sayWord(w.$1, w.$2);
    if (spec.texts.any((t) => t.title && t.place.grow(6).holds(p))) c.sayTitle();
  }

  /// Paper for what is laid under the icons after the answer.
  double _under(ScribbleSentence x, RuleMetrics m, Size paper, {required bool single}) {
    final h = c.help, size = slipSize(m), wide = paper.width - m.marginX - 14;
    if (h == null) return 0;
    return math.max(
      h.translation == null ? 0 : math.min(MeaningSlip.sizeIn(h.translation!, size, wide).height + 4, paper.height * 0.14),
      !single || h.note == null ? 0 : math.min(ExplainSlip.heightAt(h.note!, x.lang, size, wide) + 8, paper.height * 0.27),
    );
  }

  /// To hear it, to see how it sounds, and at last what it means.
  List<Widget> _tools(BuildContext context, Turned foot, ScribbleSentence x, ScribbleSpec spec, HintPlan plan, Offset down, RuleMetrics m) {
    final answered = c.answer != null, meaning = answered ? c.help?.translation : null;
    final open = meaning != null && identical(_unfolded, c.answer);
    final tools = [
      if (c.canSpeak && c.aloud.isNotEmpty)
        _Tool(
          key: const Key('scribble-read'),
          label: answered ? 'read it aloud' : 'read it aloud, with a pause for the gap',
          painter: const KindIconPainter(CardTheme.sound),
          onTap: () => unawaited(c.readAloud()),
        ),
      if (c.readings.isNotEmpty)
        _Tool(
          key: const Key('scribble-sounds'),
          label: 'how it sounds, in Latin letters',
          painter: SoundsIconPainter(x.lang, ScribbleFace.of(x.lang).body),
          on: c.soundsShown,
          onTap: () {
            c.holdTurn();
            c.soundsShown = !c.soundsShown;
          },
        ),
      if (meaning != null)
        _Tool(
          key: const Key('scribble-meaning'),
          label: open ? 'fold it again' : 'what it all means',
          painter: FoldedSlipPainter(open: open),
          on: open,
          onTap: () {
            c.holdTurn();
            setState(() => _unfolded = open ? null : c.answer);
          },
        ),
    ];
    final place = foot.flat.shift(down);
    final ways = _waysOut(m), refused = c.phase == ScribblePhase.wrong;
    // Side by side where they stay easy to read, else the second one under the
    // icons, where later the meaning unfolds.
    final free = place.width - tools.length * CardLayout.tap;
    Rect? under;
    if (ways.length > 1 && ways.fold(0.0, (w, b) => w + b.$1) * 0.8 > free) {
      final size = Size(math.min(place.width, ways.skip(1).fold(0.0, (w, b) => w + b.$1)), math.max(30, m.lineSpacing));
      final top = place.bottom - 2 + foot.angle.abs() * place.width * 0.5, rtl = c.direction == TextDirection.rtl;
      // Not on the icon of a hint, and not on a hint that is shown.
      final icons = [for (final i in plan.icons) i.place.grow(-8)];
      final notes = [for (final n in switch (c.flow.notes) { ScribbleHints.off => plan.low.take(0), ScribbleHints.low => plan.low, ScribbleHints.full => [...plan.low, ...plan.more] }) n.place];
      // The paper goes on for 1.1 rules under the page that is laid out.
      bool clear(Rect r, List<Turned> of) => r.bottom <= down.dy + spec.size.height + m.lineSpacing * 0.5 && !of.any((t) => t.hits(Turned.rect(r.shift(-down))));
      final spare = place.width - size.width;
      final places = [
        for (var i = 0; i <= 6; i++) Offset(rtl ? place.right - size.width - spare * i / 6 : place.left + spare * i / 6, top) & size,
      ];
      under = places.where((r) => clear(r, [...icons, ...notes])).firstOrNull ?? places.where((r) => clear(r, icons)).firstOrNull;
      // No room there: until the pen writes again, one icon makes way.
      if (under == null && tools.length > 1) tools.removeWhere((t) => t.key == const Key('scribble-sounds'));
    }
    Widget way(List<(double, Widget)> l) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: c.direction == TextDirection.rtl ? Alignment.centerRight : Alignment.centerLeft,
      child: Row(mainAxisSize: MainAxisSize.min, children: [for (final b in l) b.$2]),
    );
    return [
      if (under != null) Positioned.fromRect(rect: under, child: way(ways.sublist(1))),
      if (tools.isNotEmpty || refused)
        Positioned.fromRect(
          rect: place,
          child: Transform.rotate(
            angle: foot.angle,
            child: Row(
              textDirection: c.direction,
              children: [
                ...tools,
                // Free on a refusal, for what the learner may say to it.
                if (refused)
                  Expanded(
                    child: SizedBox.expand(
                      key: const Key('scribble-after-refusal'),
                      child: ways.isEmpty ? null : Padding(padding: EdgeInsets.symmetric(horizontal: m.lineSpacing * 0.3), child: way(under != null ? [ways.first] : ways)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      if (open)
        () {
          final size = slipSize(m), left = m.marginX + 4, most = spec.size.width - left - 10;
          final s = MeaningSlip.sizeIn(meaning, size, most);
          // Under the icons; higher, and over them, where the page ends.
          final bottom = down.dy + spec.size.height - 4, at = place.center.dy + CardLayout.tap * 0.5 + foot.angle.abs() * place.width * 0.5;
          final high = math.min(s.height, bottom - place.top), y = math.min(at, bottom - high);
          final x0 = (c.direction == TextDirection.rtl ? place.right - s.width : place.left).clamp(left, math.max(left, left + most - s.width)).toDouble();
          return Positioned(
            left: x0,
            top: y,
            width: s.width,
            height: high,
            child: _Comes(
              unrolls: true,
              child: MeaningSlip(meaning, key: const Key('scribble-translation'), size: size, onTap: () => setState(() => _unfolded = null)),
            ),
          );
        }(),
    ];
  }

  /// What the learner may say to a refusal, and what is offered after several,
  /// each with its width; the offer first.
  List<(double, Widget)> _waysOut(RuleMetrics m) {
    (double, Widget) button(String id, String label, VoidCallback onPressed, {Color color = NotebookPalette.ink}) => (
      FitLine.widthOf(label, HandStyles.title(m).copyWith(fontSize: m.lineSpacing * 0.58), TextDirection.ltr) + m.lineSpacing * 0.6,
      Padding(
        padding: EdgeInsets.symmetric(horizontal: m.lineSpacing * 0.3),
        child: ScribbleButton(key: Key(id), small: true, arrow: false, label: label, color: color, onPressed: onPressed),
      ),
    );
    const kept = 'kept only on this device';
    return [
      if (c.feedback?.help case final help?)
        switch (help) {
          FeedbackHelp.writeOver => button('scribble-write-over', 'write over the model', c.writeOver),
          FeedbackHelp.letGo => button('scribble-let-go', 'on to the next', c.letGo),
        },
      if (c.disputed)
        (
          FitLine.widthOf(kept, HandStyles.small(m), TextDirection.ltr) + m.lineSpacing * 0.6,
          Padding(
            padding: EdgeInsets.symmetric(horizontal: m.lineSpacing * 0.3),
            child: Text(kept, key: const Key('scribble-disputed'), style: HandStyles.small(m, color: NotebookPalette.pencil)),
          ),
        )
      else if (c.canDispute)
        button('scribble-dispute', 'but I wrote it right!', c.dispute, color: NotebookPalette.pencil),
    ];
  }

  /// Why it is funny, where it covers neither the text nor the box.
  Widget? _why(HelpNote n, ScribbleSentence x, ScribbleSpec spec, Offset down, RuleMetrics m, List<PlacedLabel> labels) {
    final size = slipSize(m);
    final meaning = c.help?.translation;
    final f = spec.foot;
    final area = Rect.fromLTRB(m.marginX + 4, 10, spec.size.width - 10, spec.size.height - 6);
    final need = ExplainSlip.heightAt(n, x.lang, size, area.width);
    Rect? find({required bool clear}) => slipPlace(
      area,
      [
        for (final r in spec.readings) r.grow(3),
        ?spec.buttons,
        ?spec.cue,
        // The icons, and where there is room what unfolds under them.
        if (f != null)
          Turned.rect(
            Rect.fromLTWH(area.left, f.bounds.top, area.width, f.bounds.height + (meaning == null || !clear ? 0 : MeaningSlip.sizeIn(meaning, size, area.width).height + 8)),
          ),
        for (final t in spec.texts) t.place.grow(4, 2),
        for (final l in labels) l.place,
        for (final k in _keepOut(spec.size, m)) Turned.rect(k),
      ],
      heightAt: (w) => ExplainSlip.heightAt(n, x.lang, size, w),
      near: spec.box.center,
    );
    var place = find(clear: true);
    if (meaning != null && (place == null || place.height < need * 0.9)) {
      final more = find(clear: false);
      if (more != null && (place == null || more.height * more.width > place.height * place.width)) place = more;
    }
    if (place == null) return null;
    return Positioned.fromRect(
      rect: place.shift(down),
      child: _Comes(angle: -0.01, child: ExplainSlip(n, key: const Key('scribble-why'), lang: x.lang, size: size)),
    );
  }

  List<Widget> _box(BuildContext context, ScribbleSpec spec, Offset down, PenSettings pen) {
    final w = c.writing, info = c.info, x = c.sentence!, fb = c.feedback;
    final cells = spec.cells.isEmpty ? [(place: spec.box, text: w.text)] : spec.cells;
    final many = cells.length > 1, last = cells.length - 1;
    LessonFrame frameOf(SpecCell cell, double? unit) => boxFrame(
      cell.place.flat.shift(down),
      text: cell.text,
      // One size and one line for all of them.
      reach: many ? w.text : null,
      unit: unit,
      single: c.isSingle || many && cell.text.runes.length == 1,
      square: c.square,
      font: w.style.fontFamily,
      direction: c.direction,
    );
    final unit = many ? cells.map((cell) => frameOf(cell, null).unit).reduce(math.min) : null;
    final band = spec.reading.size.height - spec.box.size.height;
    Turned surfaceOf(int i) {
      final p = cells[i].place;
      if (!spec.stacked) return spec.readings[i];
      // The lines lie side by side: the band is round all of them.
      final above = i == 0 ? band / 2 : 0.0, below = i == last ? band / 2 : 0.0, y = (below - above) / 2;
      return Turned(
        p.center + Offset(-math.sin(p.angle) * y, math.cos(p.angle) * y),
        Size(p.size.width + band, p.size.height + above + below),
        p.angle,
      );
    }

    final highlights = many ? [for (final cell in c.cells) cell.marks] : [fb?.highlight];
    final hasModel = highlights.any((h) => h != null && h.hasModel);
    final showModel = hasModel && (_modelChoice ?? fb?.showsModel ?? false);
    final rail = spec.rail ?? Turned.rect(Rect.fromLTWH(spec.box.bounds.right + 10, spec.box.bounds.top, CardLayout.tap, 3 * CardLayout.tap));
    final margin = RulesScope.of(context).marginX;
    return [
      for (final (i, cell) in cells.indexed)
        () {
          final turned = surfaceOf(i), surface = turned.flat.shift(down), own = c.cells.elementAtOrNull(i);
          if (own == null) return const Positioned(child: SizedBox.shrink());
          // The frame turns about the middle of the surface, not its own.
          final d = cell.place.center - turned.center, cos = math.cos(-turned.angle), sin = math.sin(-turned.angle);
          final shift = Offset(d.dx * cos - d.dy * sin, d.dx * sin + d.dy * cos) - d;
          return Positioned.fromRect(
            rect: surface,
            // The pen's strokes come in the box's own frame, so they are
            // upright there however the box is turned.
            child: Transform.rotate(
              angle: turned.angle,
              child: PracticeSlotView(
                key: Key(i == 0 ? 'slot-scribble' : 'slot-scribble-$i'),
                ink: own.ink,
                place: CardBox(frame: shiftFrame(frameOf(cell, unit), shift), reading: surface, surface: surface),
                direction: c.direction,
                text: cell.text,
                scriptCode: info.iso,
                modelFont: w.style.fontFamily,
                square: c.square,
                guides: info.guide,
                vm: many ? own : c,
                nibWidth: w.style.nibWidth,
                nibAngle: w.style.nibAngle,
                pen: pen,
                mark: !many
                    ? fb ?? c.keptFeedback
                    : fb == null
                    ? own.kept
                    : AttemptFeedbackView(
                        legible: spec.stacked ? fb.legible : own.right ?? fb.legible,
                        verdictTone: spec.stacked || own.right == fb.legible ? fb.verdictTone : null,
                        untidy: fb.untidy,
                        compare: fb.compare,
                        // Letting go is no verdict.
                        help: fb.help,
                        highlight: own.marks,
                      ),
                ticked: i == 0 || !spec.stacked,
                arrow: i == 0,
                showModel: showModel,
                amongText: true,
                dashedBox: x.isLetter,
              ),
            ),
          );
        }(),
      Positioned.fromRect(
        rect: Rect.fromCenter(center: rail.center + down, width: CardLayout.tap, height: 3 * CardLayout.tap),
        child: CardRail(
          goesOn: false,
          checked: fb != null,
          pending: c.autoCheck,
          onCheck: c.check,
          onNext: null,
          onErase: c.canErase ? c.erase : null,
          hint: c.hint,
          strokesBeta: c.demo?.beta ?? false,
          onHint: c.hint.tap,
          modelShown: showModel,
          onModel: hasModel ? () => setState(() => _modelChoice = !showModel) : null,
        ),
      ),
      if (!many)
        BringBack.beside(spec.reading.flat.shift(down), ink: c.ink, marginX: margin)
      else
        ListenableBuilder(
          listenable: Listenable.merge([for (final cell in c.cells) cell.ink]),
          builder: (context, _) {
            final i = c.cells.indexWhere((cell) => cell.ink.canRestore);
            if (i < 0 || i >= cells.length) return const Positioned(child: SizedBox.shrink());
            return BringBack.beside(surfaceOf(i).flat.shift(down), ink: c.cells[i].ink, marginX: margin);
          },
        ),
    ];
  }
}

/// That a capital is wanted, in pencil under the box from the start.
class _CaseCue extends StatelessWidget {
  const _CaseCue(this.cue, this.m);

  final String cue;
  final RuleMetrics m;

  static TextStyle _style(RuleMetrics m) =>
      TextStyle(fontFamily: NotebookFonts.hand, fontFamilyFallback: NotebookFonts.fallback, fontSize: _labelSize(m), height: 1.15, color: NotebookPalette.pencil);

  static Size sizeOf(String? cue, RuleMetrics m) {
    if (cue == null) return Size.zero;
    final p = TextPainter(text: TextSpan(text: cue, style: _style(m)), textDirection: TextDirection.ltr)..layout();
    final size = Size(p.width.ceilToDouble() + 2, p.height.ceilToDouble());
    p.dispose();
    return size;
  }

  @override
  Widget build(BuildContext context) => Text(
    cue,
    key: const Key('scribble-case-cue'),
    maxLines: 1,
    softWrap: false,
    textScaler: TextScaler.noScaling,
    style: _style(m),
  );
}

/// What is to be written, and what kind of text it is: on the top rules until
/// there is a verdict.
class _Asked extends StatelessWidget {
  const _Asked(this.x);

  final ScribbleSentence x;

  /// How much is asked for, and its marker.
  static (String, Color) of(ScribbleSentence x) {
    if (x.isLetter) return ('one letter', const Color(0xFFDDBF98));
    if (x.isWhole) return ('a sentence', const Color(0xFFD9B8FF));
    final n = x.answer.trim().split(RegExp(r'\s+')).length;
    return n < 2 ? ('one word', const Color(0xFFFFBE85)) : ('$n words', const Color(0xFF9FD8F5));
  }

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    final (text, colour) = of(x);
    final kind = kindName(x.kind);
    return Semantics(
      key: const Key('scribble-asked'),
      label: ['write $text', ?kind].join(', '),
      excludeSemantics: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Highlighter(
              color: colour,
              seed: text,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: l * 0.3, vertical: l * 0.05),
                child: Text(text, style: HandStyles.body(m)),
              ),
            ),
            if (kind != null) ...[
              SizedBox(width: l * 0.55),
              SizedBox.square(
                dimension: l * 0.92,
                child: CustomPaint(key: Key('scribble-kind-${x.kind}'), painter: KindDoodlePainter(x.kind, color: NotebookPalette.pencil)),
              ),
              SizedBox(width: l * 0.18),
              Text(kind, style: HandStyles.small(m)),
            ],
          ],
        ),
      ),
    );
  }
}

/// A ballpoint icon under the sentence.
class _Tool extends StatefulWidget {
  const _Tool({super.key, required this.label, required this.painter, required this.onTap, this.on = false});

  final String label;
  final CustomPainter painter;
  final VoidCallback onTap;

  /// What it brings is there.
  final bool on;

  @override
  State<_Tool> createState() => _ToolState();
}

class _ToolState extends State<_Tool> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final picture = Center(child: SizedBox.square(dimension: 37, child: RepaintBoundary(child: CustomPaint(painter: widget.painter))));
    return Semantics(
      button: true,
      toggled: widget.on ? true : null,
      label: widget.label,
      onTap: widget.onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: widget.onTap,
        onTapDown: (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        child: SizedBox.square(
          dimension: CardLayout.tap,
          child: Transform.scale(
            scale: _down ? 0.85 : 1,
            child: widget.on
                ? Stack(
                    children: [
                      const Positioned(left: 5, right: 5, top: 10, bottom: 8, child: Highlighter(seed: 'tool', child: SizedBox.expand())),
                      picture,
                    ],
                  )
                : picture,
          ),
        ),
      ),
    );
  }
}

/// Paper that is laid on the page, or unrolls on it.
class _Comes extends StatelessWidget {
  const _Comes({required this.child, this.angle = 0, this.unrolls = false});

  final Widget child;
  final double angle;
  final bool unrolls;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Duration(milliseconds: reduceMotionOf(context) ? 0 : 320),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, v, child) => unrolls
        ? ClipRect(
            clipper: _Unrolled(v),
            child: child,
          )
        : Opacity(
            opacity: v,
            child: Transform.rotate(angle: angle + (1 - v) * 0.03, child: child),
          ),
  );
}

class _Unrolled extends CustomClipper<Rect> {
  const _Unrolled(this.v);

  final double v;

  // The shadow lies outside.
  @override
  Rect getClip(Size size) => Rect.fromLTRB(-8, -8, size.width + 8, (size.height + 8) * v);
  @override
  bool shouldReclip(_Unrolled old) => old.v != v;
}

/// The lesson frame inside a scribble's [box], which already has the width of
/// what is written: letters as large as on a card, smaller when the word
/// would touch the sides. With others beside it: as large as they are ([unit]),
/// and on the line that suits all of the answer ([reach]).
LessonFrame boxFrame(
  Rect box, {
  required String text,
  required bool single,
  required bool square,
  required String? font,
  required TextDirection direction,
  String? reach,
  double? unit,
}) {
  final h = box.height, most = unit;
  final (unit: share, :line) = lineFor(arabicReach((reach ?? text).replaceAll('\u200D', '')));
  unit = h * share;
  if (!square || !single) {
    final ems = FitLine.widthOf(
      text,
      TextStyle(fontFamily: font, fontFamilyFallback: NotebookFonts.fallback, height: 1, fontSize: 100),
      direction,
    ) / 100;
    unit = math.min(unit, box.width / (ems + (single ? 0.16 : square ? 0.2 : 0.5)));
  }
  unit = math.min(unit, most ?? unit);
  return LessonFrame(
    left: box.left,
    top: box.top,
    width: box.width,
    height: h,
    baselineY: square
        ? single
              ? box.top + h * 0.1 + unit * 0.88
              : box.top + (h - unit) / 2 + unit * 0.88
        : box.top + h * line,
    unit: unit,
  );
}
