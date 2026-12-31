import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/view_models.dart';
import '../../ink/model.dart' show LessonFrame;
import '../../notebook_ui/notebook_ui.dart';
import '../../scribbles/compose.dart' as compose show ScribblePage;
import '../../scribbles/hints.dart';
import '../../scribbles/painter.dart';
import '../../scribbles/scribble_controller.dart';
import '../../scribbles/share/share_scribble.dart' show ShareScribble;
import '../../scribbles/spec.dart';
import '../paper_page.dart' show kTabEdgeZone;
import '../paper_painter.dart';
import 'card/card_layout.dart';
import 'card/praise_note.dart';
import 'card/rail.dart';
import 'card/erased_ink.dart';
import 'common.dart';
import 'pages.dart';
import 'practice_page.dart' show PracticeSlotView;

/// Side of the lifted corner's tap area; nothing is written there.
const double kCornerTap = 72;

/// Whether the corner lifts on the left page: for a left hand on a spread,
/// away from the hand.
bool cornerAtLeft({required bool landscape, required bool leftHanded}) => landscape && leftHanded;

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

/// [notes] at [at], as one still picture.
Widget _notes(NotesSheet sheet, Rect at) => Positioned.fromRect(
  rect: at.inflate(NotesPainter.around),
  child: IgnorePointer(
    child: Semantics(
      label: sheet.spoken,
      child: RasterizedPaint(key: const Key('scribble-notes'), painter: NotesPainter(sheet)),
    ),
  ),
);

class _HintsPage extends StatelessWidget {
  const _HintsPage(this.c);

  final ScribbleController c;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context), l = m.lineSpacing;
    final x = c.sentence;
    return LayoutBuilder(
      builder: (context, box) {
        final left = m.marginX + 10, width = box.maxWidth - left - 6;
        final most = (box.maxHeight * 0.55 / l).floor() - 2;
        final sheet = x == null || most < 1
            ? null
            : NotesSheet(notesFor(x, c.hints, c.s.understood), width: width, m: m, most: most, each: true);
        return RuledSheet(
          child: Stack(
            children: [
              if (sheet != null && sheet.rules > 0) _notes(sheet, Rect.fromLTWH(left, 2 * l, width, sheet.rules * l)),
            ],
          ),
        );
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
        final phone = page.width < 11.5 * l;
        // One rule for the verdict, then the hints, then the scribble.
        var top = l;
        final textLeft = m.marginX + 10;
        NotesSheet? sheet;
        if (single) {
          final most = switch (_hints!) {
            ScribbleHints.off => 0,
            ScribbleHints.few => 2,
            ScribbleHints.lots => phone ? 6 : 5,
          };
          if (most > 0) {
            sheet = NotesSheet(notesFor(x, _hints!, c.s.understood), width: page.width - textLeft - 6, m: m, most: most);
          }
        }
        final band = Rect.fromLTWH(textLeft, top, page.width - textLeft - 6, (sheet?.rules ?? 0) * l);
        top = band.bottom;
        final paper = Size(page.width, page.height - top);
        final spec = c.layOut(
          compose.ScribblePage(
            paper,
            margin: m.marginX,
            leastBox: 96,
            leftHanded: pen.leftHanded,
            rail: const Size(CardLayout.tap, 3 * CardLayout.tap),
            keepOut: [
              if (!cornerAtLeft(landscape: !single, leftHanded: pen.leftHanded))
                // The corner, and the share icon beside it.
                Rect.fromLTRB(
                  page.width + kTabEdgeZone - kCornerTap - ShareScribble.tap,
                  paper.height + l * 1.1 - kCornerTap,
                  page.width + kTabEdgeZone,
                  paper.height + l * 1.1,
                ),
            ],
          ),
        );
        if (spec == null) return const RuledSheet(child: SizedBox.expand());
        final down = Offset(0, top);
        final reading = spec.reading;
        return RuledSheet(
          clearings: [RuleClearing(reading.flat.shift(down), angle: reading.angle)],
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (sheet != null && sheet.rules > 0) _notes(sheet, band),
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
              if (fb != null)
                Positioned(
                  // Beside the sticker, which lies over this page's corner.
                  left: single ? math.max(textLeft, phone ? 112 : 146) : textLeft,
                  top: 0,
                  right: 8,
                  height: l,
                  child: _Verdict(fb: fb, reward: c.reward),
                ),
              ..._box(context, spec, down, pen),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _box(BuildContext context, ScribbleSpec spec, Offset down, PenSettings pen) {
    final reading = spec.reading;
    final surface = reading.flat.shift(down);
    final w = c.writing;
    final info = c.info;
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
  if (!single) {
    final ems = FitLine.widthOf(
      text,
      TextStyle(fontFamily: font, fontFamilyFallback: NotebookFonts.fallback, height: 1, fontSize: 100),
      direction,
    ) / 100;
    unit = math.min(unit, box.width / (ems + 0.5));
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
