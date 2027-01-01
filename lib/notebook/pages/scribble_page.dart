import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../ink/model.dart' show LessonFrame;
import '../../notebook_ui/notebook_ui.dart';
import '../../scribbles/compose.dart' as compose show ScribblePage;
import '../../scribbles/hint_icons.dart' show kHintTap;
import '../../scribbles/hint_layer.dart';
import '../../scribbles/hint_plan.dart';
import '../../scribbles/hints.dart';
import '../../scribbles/model.dart' show ScribbleSentence;
import '../../scribbles/painter.dart';
import '../../scribbles/scribble_controller.dart';
import '../../scribbles/share/share_scribble.dart' show ShareScribble;
import '../../scribbles/spec.dart';
import '../../scribbles/spoken_place.dart';
import '../paper_page.dart' show kTabEdgeZone;
import '../paper_painter.dart';
import 'card/card_layout.dart';
import 'card/praise_note.dart';
import 'card/rail.dart';
import 'card/erased_ink.dart';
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
/// somebody's notebook with one gap to write in. Nothing else is on it but
/// the three icons beside the box and, once it is right, the lifted corner
/// (`scribbles/sticker.dart`). In landscape most hints come on the left page.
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
        final of = (x?.id, c.seed, c.s.understood.join(), box.biggest, l);
        if (_of != of) {
          _of = of;
          final area = Rect.fromLTRB(m.marginX + 6, 0.7 * l, box.maxWidth - 8, box.maxHeight * 0.86);
          final share = x == null ? null : HintShare.split(notesOf(x, c.s.understood, seed: c.seed), c.seed, single: false).left;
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
                  reduceMotion: reduceMotionOf(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

typedef _Planned = ({ScribbleSpec spec, HintPlan plan, ScribbleSpec? picture});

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
        final laid = c.layOut(
          compose.ScribblePage(
            paper,
            margin: m.marginX,
            leastBox: 96,
            leftHanded: pen.leftHanded,
            rail: const Size(CardLayout.tap, 3 * CardLayout.tap),
            pictures: true,
            // Some paper stays free for the hints, shown or not.
            spare: single ? 0.2 : 0.1,
            keepOut: _keepOut(paper, m),
          ),
        );
        if (laid == null) return const RuledSheet(child: SizedBox.expand());
        final (:spec, :plan, :picture) = _withHints(x, laid, m, single: single);
        final down = Offset(0, top);
        final reading = spec.reading;
        return RuledSheet(
          clearings: [RuleClearing(reading.flat.shift(down), angle: reading.angle)],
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
                child: SpokenMarker(
                  key: const Key('spoken-marker'),
                  spoken: c.s.speech.spokenRange,
                  spec: spec,
                  sentence: x,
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
                  picture: picture == null ? null : (picture, c.library!),
                  reduceMotion: reduceMotionOf(context),
                ),
              ),
              if (fb != null)
                Positioned(
                  left: textLeft,
                  top: 0,
                  right: 8,
                  height: top,
                  child: _Verdict(fb: fb, reward: c.reward),
                ),
              ..._box(context, spec, down, pen),
            ],
          ),
        );
      },
    );
  }

  /// The page as it opens, the places of its hints, and the drawing that
  /// comes with them: settled once for each layout.
  _Planned _withHints(ScribbleSentence x, ScribbleSpec laid, RuleMetrics m, {required bool single}) {
    final of = (laid, c.s.understood.join(), single);
    if (_plannedOf == of) return _planned!;
    _plannedOf = of;
    final w = laid.size.width, h = laid.size.height;
    final plan = HintPlan.make(
      HintShare.split(notesOf(x, c.s.understood, seed: laid.seed), laid.seed, single: single).written,
      area: Rect.fromLTRB(m.marginX + 4, 0, w - 6, h - 6),
      size: _noteSize(m),
      icon: _iconSize(m),
      seed: laid.seed,
      taken: [
        laid.reading.grow(5),
        ?laid.rail?.grow(2),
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
      [...plan.taken, ?hint?.place],
      spread: !single,
    );
    return _planned = (
      spec: spec,
      plan: plan,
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

  List<Widget> _box(BuildContext context, ScribbleSpec spec, Offset down, PenSettings pen) {
    final reading = spec.reading;
    final surface = reading.flat.shift(down);
    final w = c.writing;
    final info = c.info, x = c.sentence!;
    final place = CardBox(
      frame: boxFrame(spec.box.flat.shift(down), text: w.text, single: c.isSingle, square: c.square, font: w.style.fontFamily, direction: c.direction),
      reading: surface,
      surface: surface,
    );
    final fb = c.feedback;
    final highlight = fb?.highlight;
    final hasModel = highlight != null && highlight.hasModel;
    final showModel = hasModel && (_modelChoice ?? !fb!.legible);
    final rail = spec.rail ?? Turned.rect(Rect.fromLTWH(spec.box.bounds.right + 10, spec.box.bounds.top, CardLayout.tap, 3 * CardLayout.tap));
    return [
      Positioned.fromRect(
        rect: surface,
        // The pen's strokes come in the box's own frame, so they are upright
        // there however the box is turned.
        child: Transform.rotate(
          angle: reading.angle,
          child: PracticeSlotView(
            key: const Key('slot-scribble'),
            ink: c.ink,
            place: place,
            direction: c.direction,
            text: w.text,
            scriptCode: info.iso,
            modelFont: w.style.fontFamily,
            square: c.square,
            guides: info.guide,
            vm: c,
            nibWidth: w.style.nibWidth,
            nibAngle: w.style.nibAngle,
            pen: pen,
            mark: fb,
            showModel: showModel,
            amongText: true,
            dashedBox: x.isLetter,
          ),
        ),
      ),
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
      BringBack.beside(surface, ink: c.ink, marginX: RulesScope.of(context).marginX),
    ];
  }
}

/// The lesson frame inside a scribble's [box], which already has the width of
/// what is written: letters as large as on a card, smaller when the word
/// would touch the sides.
LessonFrame boxFrame(
  Rect box, {
  required String text,
  required bool single,
  required bool square,
  required String? font,
  required TextDirection direction,
}) {
  final h = box.height;
  final (unit: share, :line) = lineFor(arabicReach(text.replaceAll('\u200D', '')));
  var unit = h * share;
  if (!square || !single) {
    final ems = FitLine.widthOf(
      text,
      TextStyle(fontFamily: font, fontFamilyFallback: NotebookFonts.fallback, height: 1, fontSize: 100),
      direction,
    ) / 100;
    unit = math.min(unit, box.width / (ems + (single ? 0.16 : square ? 0.2 : 0.5)));
  }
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

/// The verdict or the praise in one line, and what to look at.
class _Verdict extends StatelessWidget {
  const _Verdict({required this.fb, required this.reward});

  final AttemptFeedbackView fb;
  final RewardView? reward;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final r = reward;
    final note = r?.note == null ? null : praiseText(m, r!);
    final gloss = [?r?.gloss, ?r?.bestYet].join(' · ');
    return Align(
      key: const Key('scribble-verdict'),
      alignment: Alignment.centerLeft,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: m.lineSpacing * 0.5,
          children: [
            if (note == null)
              Text(fb.verdictWord, style: HandStyles.body(m, color: fb.compare ? NotebookPalette.pencil : FeedbackInk.of(fb.verdictTone)))
            else if (r!.level == RewardLevel.woah)
              WoahNote(note)
            else
              note,
            if (gloss.isNotEmpty) Text(gloss, style: HandStyles.small(m)),
            for (final h in fb.hints.take(2)) PenNote(h.text, tone: h.tone, circled: true),
          ],
        ),
      ),
    );
  }
}
