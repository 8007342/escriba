import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../ink/model.dart' show LessonFrame;
import '../../notebook_ui/notebook_ui.dart';
import '../../scribbles/compose.dart' as compose show ScribblePage;
import '../../scribbles/hints.dart';
import '../../scribbles/notes_layout.dart';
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
/// (`scribbles/sticker.dart`). In landscape the left page has the hints.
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
      builder: (context) => side == PageSide.left ? _HintsPage(c) : _Written(vm: vm, c: c, side: side),
    );
  }
}

/// Notes over a whole page, as one still picture.
Widget _notesOn(List<PlacedNote> notes) => Positioned.fill(
  child: IgnorePointer(
    child: Semantics(
      label: [for (final n in notes) n.note.spoken].join('. '),
      child: RasterizedPaint(key: const Key('scribble-notes'), painter: NotesPainter(notes)),
    ),
  ),
);

/// Those of [notes] that stand beside the scribble when the left page has the
/// others: the mistake, and with lots of them a word.
Set<ScribbleNote> _beside(List<ScribbleNote> notes) => {
  ?notes.where((n) => n.kind == NoteKind.mistake).firstOrNull,
  if (notes.length > 3) ?notes.where((n) => n.kind == NoteKind.word).firstOrNull,
};

double _noteSize(RuleMetrics m) => m.bodySize * 0.86;

class _HintsPage extends StatefulWidget {
  const _HintsPage(this.c);

  final ScribbleController c;

  @override
  State<_HintsPage> createState() => _HintsPageState();
}

class _HintsPageState extends State<_HintsPage> {
  Object? _of;
  List<PlacedNote> _notes = const [];

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    final c = widget.c, x = c.sentence;
    return LayoutBuilder(
      builder: (context, box) {
        final of = (x?.id, c.seed, c.hints, c.s.understood.join(), box.biggest, l);
        if (_of != of) {
          _of = of;
          final notes = x == null ? const <ScribbleNote>[] : notesFor(x, c.hints, c.s.understood, seed: c.seed);
          final there = _beside(notes);
          final area = Rect.fromLTRB(m.marginX + 6, 0.7 * l, box.maxWidth - 8, box.maxHeight * 0.86);
          _notes = area.width < 80 || area.height < l
              ? const []
              : placeNotes(
                  [for (final n in notes) if (!there.contains(n)) n],
                  area: area,
                  size: _noteSize(m) * 1.2,
                  seed: c.seed,
                ).notes;
        }
        return RuledSheet(child: Stack(children: [if (_notes.isNotEmpty) _notesOn(_notes)]));
      },
    );
  }
}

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

  /// The hints of this showing: while it holds ink they stay as they are, so
  /// that the box does.
  ScribbleHints? _hints;
  (String, int)? _hintsOf;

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
    final showing = (x.id, c.seed);
    if (_hintsOf != showing || c.ink.strokes.isEmpty) {
      _hintsOf = showing;
      _hints = c.hints;
    }
    return LayoutBuilder(
      builder: (context, box) {
        final page = box.biggest;
        // The top two rules are the verdict's.
        final top = 2 * l;
        final textLeft = m.marginX + 10;
        final notes = notesFor(x, _hints!, c.s.understood, seed: c.seed);
        final here = single ? notes : [..._beside(notes)];
        final paper = Size(page.width, page.height - top);
        final laid = c.layOut(
          compose.ScribblePage(
            paper,
            margin: m.marginX,
            leastBox: 96,
            leftHanded: pen.leftHanded,
            rail: const Size(CardLayout.tap, 3 * CardLayout.tap),
            pictures: _hints != ScribbleHints.off,
            // Some paper stays free for them.
            spare: here.isEmpty ? 0 : !single ? 0.09 : _hints == ScribbleHints.few ? 0.12 : 0.3,
            keepOut: _keepOut(paper, m),
          ),
        );
        if (laid == null) return const RuledSheet(child: SizedBox.expand());
        final (:spec, notes: written) = _withNotes(laid, here, m, top);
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
                  reduceMotion: reduceMotionOf(context),
                ),
              ),
              if (written.isNotEmpty) _notesOn(written),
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

  /// The scribble with its notes, which are placed once.
  ({ScribbleSpec spec, List<PlacedNote> notes}) _withNotes(ScribbleSpec laid, List<ScribbleNote> notes, RuleMetrics m, double top) {
    final of = (laid, _hints, c.s.understood.join());
    if (_placedOf == of) return _placed!;
    _placedOf = of;
    final down = Offset(0, top);
    Turned shift(Turned t, [double by = 0]) => Turned(t.center + down, t.size, t.angle).grow(by);
    final doodles = {for (final d in laid.drawings) if (d.adornment && !d.hint) d.id: d};
    final w = laid.size.width;
    final got = placeNotes(
      notes,
      area: Rect.fromLTRB(m.marginX + 4, top, w - 6, top + laid.size.height - 6),
      size: _noteSize(m),
      seed: laid.seed,
      taken: [
        shift(laid.reading, 5),
        if (laid.rail case final r?) shift(r, 2),
        for (final p in laid.parts)
          if (p is! SpecDrawing || !p.adornment || p.hint) shift(p.place),
        for (final k in _keepOut(Size(w, laid.size.height), m)) Turned.rect(k.shift(down)),
      ],
      doodles: [for (final d in doodles.values) SpecDrawing(shift(d.place), d.id, ink: d.ink, adornment: true)],
    );
    return _placed = (spec: got.gone.isEmpty ? laid : laid.without({for (final d in got.gone.cast<SpecDrawing>()) doodles[d.id]!}), notes: got.notes);
  }

  Object? _placedOf;
  ({ScribbleSpec spec, List<PlacedNote> notes})? _placed;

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
