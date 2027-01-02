/// The teacher's note and marks on a checked attempt, as the pages show them:
/// the same on a practice card and on a scribble. What to say is chosen by
/// `lib/grading/teacher_note.dart`, and said by `note_texts.dart`.
library;

import 'dart:ui' show Offset;

import '../grading/grading_core.dart';
import 'note_texts.dart';
import 'practice_controller.dart' show paceNoteFor;
import 'remarks.dart';
import 'rewards.dart';
import 'view_models.dart';

export 'note_texts.dart' show unfinishedHint;

/// Tone of a note on screen.
FeedbackTone feedbackToneFor(NoteTone tone) => switch (tone) {
  NoteTone.red => FeedbackTone.problem,
  NoteTone.yellow => FeedbackTone.maybe,
  NoteTone.green => FeedbackTone.good,
};

/// The ink of [strokes] as points.
List<List<P2>> pointsOfInk(List<GradingStroke> strokes) => [
  for (final s in strokes) [for (final p in s.points) P2(p.x, p.y)],
];

/// What the teacher says of assessment [a]: one sentence, the marks that
/// belong to it, and the model.
class TeacherVerdict {
  const TeacherVerdict._(
    this.note,
    this.context, {
    this.untidy = false,
    this.woah = false,
    this.unfinished = false,
    this.missing = const {},
    this.help,
    this.remark,
  });

  factory TeacherVerdict.of(
    Assessment a, {
    required NoteContext context,
    AttemptFacts? facts,
    bool untidy = false,
    bool unfinished = false,
    Set<String> missing = const {},
    List<Cause> causes = const [],
    Remark? Function(TeacherNote n)? remarkOn,
  }) {
    final woah = a.legible && !unfinished && facts != null && levelOf(facts) == RewardLevel.woah;
    var note = chooseNote(a, context, causes: causes);
    // A woah needs no notes. One that stopped too early is told what is
    // missing where that is known, else only that.
    if (woah && note?.tone == NoteTone.yellow && note?.id != NoteId.letterCase) note = null;
    if (untidy && note?.id == NoteId.different) note = null;
    FeedbackHelp? help;
    Remark? remark;
    // Unfinished writing is no refusal before the learner asks for the check, or
    // what it lacks is known.
    final known = saysMissing(note?.id);
    if (!a.legible && !untidy && note != null && (!unfinished || context.counts || known)) {
      (note, help, remark) = _ladder(note, context, remarkOn);
    }
    if (unfinished && !known && help == null) note = remark = null;
    return TeacherVerdict._(note, context, untidy: untidy, woah: woah, unfinished: unfinished, missing: missing, help: help, remark: remark);
  }

  /// Refusals in a row at which more help comes (`r4-feedback` D5).
  static const remarkFrom = 3, writeOverAt = 5, letGoAt = 10;

  /// What is said and offered at this refusal, counted in [NoteContext.memory].
  static (TeacherNote, FeedbackHelp?, Remark?) _ladder(TeacherNote n, NoteContext c, Remark? Function(TeacherNote)? remarkOn) {
    final row = c.memory?.refusals(c.itemKey) ?? 0;
    TeacherNote say(NoteId id) => TeacherNote(id, NoteTone.yellow, asked: c.text, word: c.isWord);
    if (row >= letGoAt) return (say(NoteId.letGo), FeedbackHelp.letGo, null);
    // Ink that cannot be judged is not a letter that is hard.
    if (row < remarkFrom || rankOf(n) == 0) return (n, null, null);
    if (row == writeOverAt) return (say(NoteId.traceOnce), FeedbackHelp.writeOver, null);
    if (!c.memory!.named(c.itemKey)) return (say(NoteId.cannotTell), FeedbackHelp.writeOver, null);
    return (n, row > writeOverAt ? FeedbackHelp.writeOver : null, remarkOn?.call(n));
  }

  final TeacherNote? note;
  final NoteContext context;
  final bool untidy, woah, unfinished;

  /// What the unfinished writing still lacks (`MissingKeys`).
  final Set<String> missing;
  final FeedbackHelp? help;
  final Remark? remark;

  /// The green words before the sentence; a remark takes their room.
  FeedbackNote? get lead => switch (note?.lead) {
    final l? when remark == null => FeedbackNote(leadText(l), FeedbackTone.good),
    _ => null,
  };

  /// The sentence (null: nothing to say).
  FeedbackNote? get hint {
    final n = note;
    if (n != null) {
      return FeedbackNote(
        noteText(n, print: context.print, cells: context.cells),
        untidy ? FeedbackTone.maybe : feedbackToneFor(n.tone),
      );
    }
    if (untidy) return const FeedbackNote(untidyHint, FeedbackTone.maybe);
    if (!unfinished) return null;
    return FeedbackNote(unfinishedText(missing, dots: context.isWord ? null : dotsOf(context.text), arabic: context.script == 'arab'), FeedbackTone.maybe);
  }

  /// The marks on the ink and the model of [glyph] placed on it (null: nothing
  /// to show).
  InkHighlightView? highlight(Assessment a, String glyph) {
    final h = a.highlight, t = h.fontTransform;
    final view = InkHighlightView(
      marks: [
        for (final n in [if (lead != null) note!.lead!, ?note])
          for (final m in n.marks)
            InkMark(
              m.form,
              [for (final p in m.points) Offset(p.x, p.y)],
              tone: untidy ? FeedbackTone.maybe : feedbackToneFor(n.tone),
              radius: m.radius,
              main: m.main,
              strokes: m.strokes,
            ),
      ],
      model: t == null ? [for (final l in h.model) [for (final p in l) Offset(p.x, p.y)]] : const [],
      modelGlyph: t == null ? null : glyph,
      modelTransform: t == null ? null : (t.sx, t.kx, t.sy, t.dx, t.dy),
      ownShape: a.ownShape,
      spelling: a.legible && note?.id == NoteId.letterCase,
    );
    return view.hasMarks || view.hasModel ? view : null;
  }
}

/// The toned feedback for an attempt: the verdict, one sentence of [teacher]
/// and the pace. The level of [facts] sets the tone: a woah is written in blue
/// and needs no notes, a good attempt has the praise of `Rewards`, and one
/// that passes with nothing to improve gets a green "easy to read". [untidy]
/// is neither right nor wrong.
AttemptFeedbackView toneFeedback({
  required bool legible,
  TeacherVerdict? teacher,
  double? paceRatio,
  bool hard = false,
  bool untidy = false,
  AttemptFacts? facts,
}) {
  final hint = teacher?.hint;
  if (untidy) {
    return AttemptFeedbackView(
      legible: false,
      untidy: true,
      verdictTone: FeedbackTone.maybe,
      hints: [hint ?? const FeedbackNote(untidyHint, FeedbackTone.maybe)],
    );
  }
  final level = facts == null ? RewardLevel.pass : levelOf(facts);
  final woah = legible && level == RewardLevel.woah && !(teacher?.unfinished ?? false);
  // Quick is only praised for a letter that is also well formed.
  final a = facts?.assessment;
  final formed = a == null || (a.ownShape ? level != RewardLevel.pass : a.scores.match >= 0.85);
  // That it was slow is said only when there is nothing else to say.
  final slow = legible && hint == null && paceRatio != null && paceRatio > 1.5 && level != RewardLevel.pass;
  return AttemptFeedbackView(
    legible: legible,
    verdictTone: !legible
        ? FeedbackTone.problem
        : woah
        ? FeedbackTone.excellent
        : FeedbackTone.good,
    hints: [
      ?hint,
      if (legible && hint == null)
        if (hard)
          const FeedbackNote('that was a hard one', FeedbackTone.excellent)
        else if (slow)
          FeedbackNote(paceNoteFor(paceRatio)!, FeedbackTone.maybe)
        else if (level == RewardLevel.pass)
          const FeedbackNote('easy to read', FeedbackTone.good),
    ],
    lead: teacher?.lead,
    help: teacher?.help,
    remark: teacher?.remark,
    paceRatio: paceRatio,
    paceNote: paceRatio == null || slow || paceRatio < 0.8 && !(legible && formed) ? null : paceNoteFor(paceRatio),
    paceTone: paceRatio == null || legible && paceRatio < 0.8 && !formed ? FeedbackTone.good : paceToneFor(paceRatio, legible: legible),
  );
}

/// Tone of the pace: quick is excellent, slow a maybe ("speed comes with
/// practice"), the rest good. Speed is not praised on an illegible attempt:
/// its pace is written in the verdict's red.
FeedbackTone paceToneFor(double ratio, {bool legible = true}) {
  if (ratio > 1.5) return FeedbackTone.maybe;
  if (!legible) return FeedbackTone.problem;
  if (ratio < 0.8) return FeedbackTone.excellent;
  return FeedbackTone.good;
}
