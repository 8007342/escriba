/// The teacher's sentence under a checked attempt, on a practice card and on a
/// scribble: two rules, the mark at the left, and one sentence that is never
/// shrunk to fit a line or cut.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/remarks.dart';
import '../../../app/view_models.dart';
import '../../../notebook_ui/notebook_ui.dart';
import 'praise_note.dart';
import 'remark_line.dart';

/// The note that asks for something, if there is one: it needs its room.
FeedbackNote? _sentenceOf(AttemptFeedbackView fb) {
  for (final h in fb.hints) {
    if (h.tone == FeedbackTone.problem || h.tone == FeedbackTone.maybe) return h;
  }
  return null;
}

/// [text] on at most two rules, after [lead] (the praise) when both have room.
/// The words shrink before they are cut.
class SentenceOnRules extends StatelessWidget {
  const SentenceOnRules(this.note, {super.key, this.lead, this.right, this.lines = 2});

  final int lines;

  /// The smallest the words get before [lines] of them are too few.
  static const least = 15.0;

  /// Whether [text] stays easy to read on one rule of [width], as small as
  /// [size].
  static bool fitsOneRule(RuleMetrics m, String text, double width, {double? size}) {
    final p = TextPainter(text: TextSpan(text: text, style: HandStyles.body(m).copyWith(fontSize: size ?? math.max(least, m.smallSize))), textDirection: TextDirection.ltr, maxLines: 1)
      ..layout(maxWidth: math.max(0, width));
    final ok = !p.didExceedMaxLines;
    p.dispose();
    return ok;
  }

  final FeedbackNote note;
  final TextSpan? lead;

  /// In the place of [lead]: what was right, as small as the words of [note].
  final FeedbackNote? right;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final color = FeedbackInk.of(note.tone);
    return LayoutBuilder(
      builder: (context, c) {
        TextSpan span(double size, {required bool withLead}) => TextSpan(
          children: [
            if (withLead) ...[
              if (right case final r?)
                TextSpan(
                  text: r.text,
                  style: HandStyles.body(m, color: FeedbackInk.of(r.tone)).copyWith(fontSize: size, height: m.lineSpacing / size),
                )
              else
                lead!,
              TextSpan(text: '   ', style: HandStyles.body(m)),
            ],
            TextSpan(
              children: spansOf(note.text),
              style: HandStyles.body(m, color: color).copyWith(
                fontSize: size,
                height: m.lineSpacing / size,
                leadingDistribution: TextLeadingDistribution.even,
                // A highlighter under the words, so that the colour of the pen
                // is not the only difference.
                background: switch (FeedbackInk.highlightOf(note.tone)) {
                  final h? => Paint()..color = h.withValues(alpha: 0.4),
                  null => null,
                },
              ),
            ),
          ],
        );
        bool fits(TextSpan s) {
          final p = TextPainter(text: s, textDirection: TextDirection.ltr, maxLines: lines)..layout(maxWidth: c.maxWidth);
          final ok = !p.didExceedMaxLines;
          p.dispose();
          return ok;
        }

        TextSpan? best;
        final sizes = [m.bodySize, (m.bodySize + m.smallSize) / 2, m.smallSize, m.smallSize * 0.88, m.smallSize * 0.78, m.smallSize * 0.7];
        for (final size in sizes) {
          // The praise goes before the size of the words, as long as they stay
          // easy to read.
          if (best == null && (lead ?? right) != null && size >= 14) {
            if (span(size, withLead: true) case final s when fits(s)) best = s;
          }
        }
        for (final size in sizes) {
          if (best == null && fits(span(size, withLead: false))) best = span(size, withLead: false);
        }
        return Text.rich(
          best ?? span(sizes.last, withLead: false),
          key: const Key('feedback-note-0'),
          maxLines: lines,
          textScaler: TextScaler.noScaling,
          strutStyle: StrutStyle(fontSize: m.bodySize, height: m.lineSpacing / m.bodySize, forceStrutHeight: true),
        );
      },
    );
  }
}

/// The praise as the start of a line.
TextSpan _praiseSpan(RuleMetrics m, RewardView r) {
  final t = praiseText(m, r) as Text;
  return TextSpan(text: t.data, style: t.style);
}

/// The sentence of the check before while the learner rewrites, at half
/// strength and where it stood: no verdict beside it.
class KeptNote extends StatelessWidget {
  const KeptNote(this.fb, {super.key, this.mark = true});

  final AttemptFeedbackView fb;

  /// The verdict's mark stood before it.
  final bool mark;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Row(
      key: const Key('feedback-kept'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (mark) SizedBox(width: m.lineSpacing * 1.4),
        Expanded(child: Opacity(opacity: 0.5, child: SentenceOnRules(fb.hints.first))),
      ],
    );
  }
}

/// Whether the remark of [fb] has room under its sentence on a strip of
/// [width]; otherwise it stands lower on the page.
bool remarkUnderNote(BuildContext context, AttemptFeedbackView fb, double width) {
  final r = fb.remark, say = _sentenceOf(fb);
  if (r == null || say == null) return false;
  final m = RulesScope.of(context), room = width - m.lineSpacing * 1.4;
  return SentenceOnRules.fitsOneRule(m, say.text, room) && RemarkLine.shareOn(context, r, room) >= 0.85;
}

/// The teacher's coloured pens: ✓ / ✗ and the verdict, the pace, at most
/// two notes, and the learner's thumbs on how the attempt looks (trains the
/// preference model). Each item is written in the pen of its tone: red
/// mistakes, amber maybes on a highlighter swash, green good, blue
/// excellent. The verdict line has the full width; the thumbs sit at the
/// end of the notes line, and both lines shrink to fit rather than clip.
class TeacherNoteStrip extends StatelessWidget {
  const TeacherNoteStrip({super.key, required this.fb, required this.vm, required this.portrait});

  /// The lines above already say what the word sounds like and means.
  final bool portrait;

  final AttemptFeedbackView fb;
  final PracticeViewModel vm;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final pace = fb.paceRatio == null ? null : '${fb.paceRatio!.toStringAsFixed(1)}× the expected time';
    TextStyle pen(FeedbackTone t) => HandStyles.body(m, color: FeedbackInk.of(t));
    Widget fit(Widget child) => FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: child);
    final reward = vm.reward;
    final praised = [?reward?.gloss, ?reward?.bestYet].join(' · ');
    Widget pencil(String text, String key) => Text(
      text,
      key: Key(key),
      style: HandStyles.small(m, color: NotebookPalette.pencil),
    );
    // One line, shrunk to fit: the feedback box is two lines high, and
    // wrapped notes would be clipped on a phone.
    Widget line(List<Widget> parts) => fit(Row(mainAxisSize: MainAxisSize.min, spacing: m.lineSpacing * 0.6, children: parts));
    // Praise takes the place of the verdict's words and the pace, never of
    // the notes: with notes below, its gloss stands beside it.
    final note = reward?.note == null ? null : praiseText(m, reward!);
    final woah = note != null && reward!.level == RewardLevel.woah;
    final beside = note != null && !woah && fb.hints.isNotEmpty;
    final gloss = praised.isEmpty ? null : pencil(praised, 'praise-gloss');
    Widget under({required bool withGloss}) => line([
      if (withGloss) ?gloss,
      for (final (i, h) in fb.hints.take(2).indexed) PenNote(h.text, key: Key('feedback-note-$i'), tone: h.tone, circled: true),
      if (fb.spokenGloss case final g? when g.isNotEmpty && !portrait) pencil(g, 'feedback-spoken-gloss'),
    ]);
    Widget verdict(String paceText) => Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: fb.verdictWord,
            style: fb.compare ? HandStyles.body(m, color: NotebookPalette.pencil) : pen(fb.verdictTone),
          ),
          if (paceText.isNotEmpty) ...[
            TextSpan(
              text: ' · ',
              style: HandStyles.body(m, color: NotebookPalette.pencil),
            ),
            TextSpan(text: paceText, style: pen(fb.paceTone)),
          ],
        ],
      ),
      key: const Key('feedback-verdict'),
      maxLines: 1,
      softWrap: false,
    );
    final thumbs = [
      SizedBox(width: m.lineSpacing * 0.3),
      ThumbDoodle(
        key: const Key('rate-up'),
        up: true,
        chosen: vm.rating == true,
        size: m.lineSpacing * 0.8,
        onTap: () => vm.rate(vm.rating == true ? null : true),
      ),
      SizedBox(width: m.lineSpacing * 0.2),
      ThumbDoodle(
        key: const Key('rate-down'),
        up: false,
        chosen: vm.rating == false,
        size: m.lineSpacing * 0.8,
        onTap: () => vm.rate(vm.rating == false ? null : false),
      ),
    ];
    PenMark mark(double size) => PenMark(
      key: Key(
        fb.compare
            ? 'verdict-compare'
            : fb.untidy
            ? 'verdict-untidy'
            : fb.legible
            ? 'verdict-correct'
            : 'verdict-wrong',
      ),
      correct: fb.legible,
      untidy: fb.untidy,
      open: fb.compare,
      tone: fb.verdictTone,
      size: m.lineSpacing * size,
    );
    // A sentence that asks for something gets both lines, after the praise if
    // there is room.
    if (_sentenceOf(fb) case final say? when !woah && !fb.compare) {
      final lead = !fb.legible
          ? switch (fb.lead) {
              final l? => TextSpan(text: l.text, style: pen(l.tone)),
              _ => null,
            }
          : reward?.note != null
          ? _praiseSpan(m, reward!)
          : TextSpan(text: fb.verdictWord, style: pen(fb.verdictTone));
      // On a phone the thumbs stand one above the other, so that the words
      // keep the width.
      Widget rate(double width) => width < m.lineSpacing * 9
          ? Column(
              mainAxisSize: MainAxisSize.min,
              spacing: m.lineSpacing * 0.2,
              children: [
                for (final t in thumbs)
                  if (t is ThumbDoodle) t,
              ],
            )
          : Padding(
              padding: EdgeInsets.only(top: m.lineSpacing),
              child: Row(mainAxisSize: MainAxisSize.min, children: thumbs),
            );
      return LayoutBuilder(
        key: const Key('feedback'),
        builder: (context, c) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Letting go is no verdict.
            if (fb.help == FeedbackHelp.letGo) SizedBox(width: m.lineSpacing * 1.1) else mark(1.1),
            SizedBox(width: m.lineSpacing * 0.3),
            Expanded(
              child: !remarkUnderNote(context, fb, c.maxWidth)
                  ? SentenceOnRules(say, lead: lead)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(height: m.lineSpacing, child: SentenceOnRules(say, lines: 1)),
                        SizedBox(height: m.lineSpacing, child: RemarkLine(fb.remark!, lines: 1)),
                      ],
                    ),
            ),
            if (fb.legible) rate(c.maxWidth),
          ],
        ),
      );
    }
    return LayoutBuilder(
      key: const Key('feedback'),
      builder: (context, c) {
        // On a phone the second line has the whole width, so that it can be
        // read: the thumbs go up beside the praise, which is short.
        if (c.maxWidth < m.lineSpacing * 9) {
          // The word for the pace says enough.
          final short = fb.paceNote ?? pace ?? '';
          final first = m.lineSpacing * (woah ? 1.2 : 1);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: first,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    mark(1),
                    SizedBox(width: m.lineSpacing * 0.3),
                    Expanded(
                      child: woah
                          ? FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: WoahNote(note))
                          : OnRules(child: note == null ? fit(verdict(short)) : line([note])),
                    ),
                    if (fb.legible && note != null)
                      OnRules(
                        child: Row(mainAxisSize: MainAxisSize.min, children: thumbs),
                      ),
                  ],
                ),
              ),
              SizedBox(
                height: 2 * m.lineSpacing - first,
                child: Row(
                  children: [
                    Expanded(child: under(withGloss: true)),
                    if (fb.legible && note == null) ...thumbs,
                  ],
                ),
              ),
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            mark(portrait ? 1.1 : 1.6),
            SizedBox(width: m.lineSpacing * 0.3),
            if (woah) ...[
              Expanded(
                child: WoahPraise(note: note, under: under(withGloss: true)),
              ),
              Padding(
                padding: EdgeInsets.only(top: m.lineSpacing),
                child: OnRules(
                  child: Row(mainAxisSize: MainAxisSize.min, children: thumbs),
                ),
              ),
            ] else
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OnRules(child: note == null ? fit(verdict([?pace, ?fb.paceNote].join(' · '))) : line([note, if (beside) ?gloss])),
                    // The thumbs stand clear of the icons, which begin right
                    // under the two rules, whatever the words beside them.
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: OnRules(child: under(withGloss: !beside))),
                        if (fb.legible) ...thumbs,
                      ],
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The verdict or the praise in one line, and what to look at.
class ScribbleVerdict extends StatelessWidget {
  const ScribbleVerdict({super.key, required this.fb, required this.reward, this.onRemark});

  final AttemptFeedbackView fb;

  /// Told of a remark that had room.
  final ValueChanged<Remark>? onRemark;
  final RewardView? reward;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    final r = reward;
    final note = r?.note == null ? null : praiseText(m, r!);
    final gloss = [?r?.gloss, ?r?.bestYet].join(' · ');
    if (_sentenceOf(fb) case final say? when !fb.compare && r?.level != RewardLevel.woah) {
      // What was right besides says more than praise (`r4-open-answers`).
      final right = fb.hints.where((h) => h.tone == FeedbackTone.good).firstOrNull ?? (fb.legible ? null : fb.lead);
      final only = fb.hints.length == 1 ? fb.remark : null;
      if (only != null) {
        return LayoutBuilder(
          key: const Key('scribble-verdict'),
          builder: (context, c) {
            if (!SentenceOnRules.fitsOneRule(m, say.text, c.maxWidth, size: math.max(SentenceOnRules.least, m.smallSize * 0.7)) || !RemarkLine.readable(context, only, c.maxWidth)) return SentenceOnRules(say, right: right);
            if (onRemark case final f?) scheduleMicrotask(() => f(only));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: m.lineSpacing, child: SentenceOnRules(say, lines: 1)),
                SizedBox(height: m.lineSpacing, child: RemarkLine(only, lines: 1)),
              ],
            );
          },
        );
      }
      return SentenceOnRules(
        say,
        key: const Key('scribble-verdict'),
        right: right,
        lead: !fb.legible
            ? null
            : r?.note != null
            ? _praiseSpan(m, r!)
            : TextSpan(
                text: fb.verdictWord,
                style: HandStyles.body(m, color: FeedbackInk.of(fb.verdictTone)),
              ),
      );
    }
    return Align(
      key: const Key('scribble-verdict'),
      alignment: Alignment.topLeft,
      child: SizedBox(
        height: m.lineSpacing,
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
      ),
    );
  }
}
