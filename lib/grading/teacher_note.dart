/// The one note a teacher writes on a checked attempt (`r2-feedback`): which
/// fault to speak of, and where to mark it. It reads the assessment and never
/// changes the verdict. The words are in `lib/app/note_texts.dart`. Pure Dart.
library;

import 'dart:math' as math;

import 'arabic_dots.dart' show kArabicDots;
import 'assessment.dart';
import 'cause.dart';
import 'config.dart';
import 'detail.dart';
import 'geometry/geometry.dart';
import 'hangul.dart' show hangulLetters;
import 'letter_case.dart';
import 'style_profile.dart' show QualityFeature;

enum NoteId {
  // What went wrong.
  tapOnly,

  /// Ink was left out of the check because it lies outside the box.
  unreadInk,
  scribble,
  readsAs,
  dotMissing,
  dotExtra,
  dotsMisplaced,
  dotsCheck,
  strokeCount,
  oneStrokeTooMany,
  headlineMissing,
  outOfPlace,
  missingPart,
  extraPart,

  /// Proven causes (`cause.dart`); [tooHigh] and [tooLow] can be too.
  marksHigh,
  marksLow,
  narrow,
  wide,
  strokeShort,
  letterUnclear,

  /// The big letter where a card teaches the small one, or a word right but
  /// for a big or a small letter (`r4-capitals`).
  letterCase,

  /// A letter of the word was not written.
  letterMissing,
  stretch,
  strokeDirection,
  strokeOrder,

  /// It sees a difference and cannot name it.
  different,

  // After several refusals (`r4-feedback` D5): help instead of a fault.
  cannotTell,
  traceOnce,
  letGo,
  // What could be better.
  closeTo,
  larger,
  smaller,
  tooHigh,
  tooLow,
  centre,
  wider,
  narrower,
  leansRight,
  leansLeft,
  headlineShort,
  movement,
  // Progress.
  fixed,
}

/// Why a letter is big, or small.
enum CaseReason { sentence, country, name, day, month, language, pronoun, big, small, smallDay, smallMonth, smallLanguage, inside, allBig, onlyFirst }

/// A word as it is spelt, and why its letter [at] has the case it has.
class SpeltWord {
  const SpeltWord(this.word, this.at, this.why, this.lang);
  final String word;
  final int at;
  final CaseReason why;
  final String lang;

  String get letter => word[at];
}

enum NoteTone { red, yellow, green }

/// How a mark is drawn. Red ones are thin pen lines, yellow and green ones a
/// broad highlighter, so that the colour is never the only signal.
enum MarkForm {
  /// Around a piece of ink, or where a dot belongs.
  ring,

  /// Below a letter or a stretch of a word.
  underline,

  /// A part of the model that has no ink.
  ghost,

  /// Over a stroke, or where a fault was.
  swash,

  /// Where a stroke starts.
  dot,

  /// A dashed ring: where something belongs.
  place,

  /// From the first point to the last.
  arrow,
}

class NoteMark {
  const NoteMark(this.form, this.points, {this.radius = 0, this.main = true, this.strokes = const {}});

  final MarkForm form;
  final List<P2> points;

  /// Of a [MarkForm.ring] around a single point.
  final double radius;

  /// The place the sentence is about; the others are drawn fainter.
  final bool main;

  /// The written strokes it lies on, by their place in the ink that was graded
  /// (empty: on none, it shows what is still to come).
  final Set<int> strokes;

  NoteMark aside() => NoteMark(form, points, radius: radius, main: false, strokes: strokes);

  /// With the strokes of [ink] it lies on.
  NoteMark on(List<List<P2>> ink) {
    if (strokes.isNotEmpty || points.isEmpty || form == MarkForm.ghost || form == MarkForm.place) return this;
    bool lies(List<P2> s) {
      if (s.isEmpty) return false;
      final b = Bounds.of(s)!;
      return switch (form) {
        MarkForm.underline => b.centerX >= points.first.x - 1 && b.centerX <= points.last.x + 1,
        MarkForm.ring when points.length < 2 => centroid(s).distanceTo(points.first) <= 1.2 * radius,
        _ => points.any((p) => s.any((q) => q.distanceTo(p) < 0.5)),
      };
    }

    return NoteMark(form, points, radius: radius, main: main, strokes: {for (final (i, s) in ink.indexed) if (lies(s)) i});
  }
}

class TeacherNote {
  const TeacherNote(this.id, this.tone, {this.asked, this.letter, this.other, this.want, this.have, this.above, this.was, this.spelt, this.word = false, this.again = false, this.lead, this.marks = const []});

  final NoteId id;
  final NoteTone tone;

  /// The letter that was asked, and the same when it is one of a word and has
  /// to be named.
  final String? asked, letter;

  /// The letter it is taken for.
  final String? other;

  /// Counts: of strokes, dots or letters.
  final int? want, have;

  /// The dots belong above.
  final bool? above;

  /// [NoteId.fixed]: the fault that is gone (null: whatever it was).
  final NoteId? was;

  /// [NoteId.letterCase]: the word and its rule (null: a letter by itself).
  final SpeltWord? spelt;

  /// The attempt was a word.
  final bool word;

  /// The same fault as last time: it is said another way.
  final bool again;

  /// Before a red sentence: what was wrong last time and is right now.
  final TeacherNote? lead;
  final List<NoteMark> marks;

  /// About the same fault of the same letter.
  bool sameAs(TeacherNote o) => o.id == id && o.tone == tone && o.letter == letter;

  TeacherNote _with({String? letter, bool? word, bool? again, TeacherNote? lead, List<NoteMark>? marks}) => TeacherNote(
    id,
    tone,
    asked: asked,
    letter: letter ?? this.letter,
    other: other,
    want: want,
    have: have,
    above: above,
    was: was,
    spelt: spelt,
    word: word ?? this.word,
    again: again ?? this.again,
    lead: lead ?? this.lead,
    marks: marks ?? this.marks,
  );
}

/// How sure each note must be, beyond what the verdict needs. The research
/// proposed the numbers; those that were changed were measured with
/// `tool/feedback/measure_test.dart`.
abstract final class NoteLimits {
  /// Notes that were not true often enough when they fired: never shown.
  static const silent = <NoteId>{
    NoteId.closeTo, NoteId.dotsCheck, NoteId.strokeShort, NoteId.outOfPlace, NoteId.headlineMissing, //
    // Nothing to measure it with.
    NoteId.movement,
  };

  /// Of a letter by itself; in a word it is true often enough.
  static const silentAlone = <NoteId>{NoteId.extraPart};

  /// A named look-alike: how much better than the letter asked it must fit,
  /// and how well by itself.
  static const lookLead = 0.25, lookMatch = 0.88;

  /// Latin letters: how near the look-alike must be, against the letter asked
  /// and by itself.
  static const lookRatio = 0.4, lookDistance = 0.3;

  /// A missing part, as a share of the model, and stray ink, as a share of
  /// the ink: to be named, and below which there is none to speak of.
  static const run = 0.15, noRun = 0.04;

  /// Where a part is missing, the rest of the ink strays no more than this.
  static const stray = 0.08;

  /// The same for a part that was written elsewhere, for extra ink and for a
  /// scribble (all the ink against the model's length).
  static const moved = 0.18, extra = 0.20, scribble = 2.5;

  /// How well a letter must match before its dots are said to be too many.
  static const dotMatch = 0.7;

  /// More of the ink than this marked says nothing.
  static const mostMarked = 0.5;

  /// The letter that failed in a word must have failed clearly.
  static const letterMatch = 0.70;

  /// Qualities of movement, by their scores: clearly off once, or mildly off
  /// twice in a row, and right again.
  static const clearly = 0.35, mildly = 0.5, right = 0.6;

  /// Size and width (as logarithms of the ratio), place (in letter sizes) and
  /// lean (the shift of the top per height), when they are clearly off...
  static const size = 0.3, small = 0.36, width = 0.34, place = 0.15, lean = 0.35;

  /// Latin letters are written in more ways than one: they must be further
  /// off.
  static const latin = 1.3;

  /// ...and the shares of that at which they are mildly off and right again.
  static const mildShare = 0.8, rightShare = 0.5;
  static const headline = 0.25, headlineShort = 0.75;

  /// Places marked in one word.
  static const places = 3;
}

/// What is known about the attempt beside its assessment.
class NoteContext {
  const NoteContext({
    required this.text,
    required this.script,
    required this.ink,
    this.isWord = false,
    this.met = false,
    this.calligraphy = true,
    this.print = true,
    this.memory,
    this.itemKey = '',
    this.spelling,
    this.unread = false,
    this.counts = true,
  });

  final String text;

  /// Grading key (`arab`, `hani`).
  final String script;

  /// The strokes that were graded, in their order.
  final List<List<P2>> ink;
  final bool isWord;

  /// Written from memory before: only then is the movement spoken of.
  final bool met;

  /// The learner wants notes on slant and movement.
  final bool calligraphy;

  /// Written after the script's print letters, not its joined hand.
  final bool print;
  final NoteMemory? memory;
  final String itemKey;

  /// The word the letter at a place belongs to, and its rule (null: the case
  /// is not spoken of).
  final SpeltWord Function(int at)? spelling;

  /// A good part of the ink lies outside the box and was not read.
  final bool unread;

  /// A refusal of this attempt is one more in the row (false: it only looked
  /// unfinished).
  final bool counts;

  /// Written in square cells, where the strokes are part of the character.
  bool get cells => const {'hani', 'hans', 'hant', 'jpan', 'hang'}.contains(script);
}

class _Last {
  _Last(this.note, this.legible, this.mild, {this.refusals = 0, this.same = 0, this.named = false, this.before});
  final TeacherNote? note;
  final bool legible;
  final Set<NoteId> mild;

  /// Refusals in a row in this visit of the card, how many of the last of them
  /// named the same fault, and whether any named a fault at all.
  final int refusals, same;
  final bool named;

  /// What was known before this attempt.
  final _Last? before;
}

/// The last note of each item, for as long as the app runs: praise for a fault
/// that is gone, patience with one that is only mild, and the refusals in a
/// row, which change what help is offered (`r4-feedback` D5).
class NoteMemory {
  final Map<String, _Last> _last = {};
  (String, NoteId?)? _green;

  static const _most = 200;

  /// Refusals in a row of [key] since its card was opened or it last passed.
  int refusals(String key) => _last[key]?.refusals ?? 0;

  /// Whether any of them named a fault.
  bool named(String key) => _last[key]?.named ?? false;

  /// The card is left: the count is over.
  void leave() {
    for (final k in _last.keys.toList()) {
      final l = _last[k]!;
      if (l.refusals > 0) _last[k] = _Last(l.note, l.legible, l.mild);
    }
  }

  /// The last attempt at [key] is written on within its grace: it was no
  /// refusal yet. What was said stays known.
  void reopened(String key) {
    final l = _last[key], b = l?.before;
    if (l == null || l.legible) return;
    _last[key] = _Last(l.note, l.legible, l.mild, refusals: b?.refusals ?? 0, same: b?.same ?? 0, named: b?.named ?? false);
  }

  void _keep(String key, _Last l) {
    _last
      ..remove(key)
      ..[key] = l;
    if (_last.length > _most) _last.remove(_last.keys.first);
  }
}

/// Whether the note says what unfinished writing still lacks.
bool saysMissing(NoteId? id) =>
    const {NoteId.tapOnly, NoteId.missingPart, NoteId.dotMissing, NoteId.headlineMissing, NoteId.letterMissing}.contains(id);

/// The note for [a], or null: the verdict says enough. [causes]: those that
/// were proven (`cause.dart`).
TeacherNote? chooseNote(Assessment a, NoteContext c, {List<Cause> causes = const []}) {
  if (a.byEye) return null;
  final before = c.memory?._last[c.itemKey];
  final mild = <NoteId>{};
  TeacherNote? note = _caseNote(a, c);
  if (note != null) {
    // What is spelt another way comes first: the rest was good enough.
  } else if (!a.legible) {
    final last = before == null || before.legible ? null : before.note;
    note = redNote(a, c, causes: causes, last: last);
    final again = last != null && note.sameAs(last);
    if (last != null && !again && _goneYet(last, a, c)) {
      note = note._with(lead: TeacherNote(NoteId.fixed, NoteTone.green, was: last.id, asked: c.text, letter: last.letter, want: last.want, word: c.isWord, marks: _green(last, a, c)));
    }
    if (again) note = note._with(again: true);
  } else {
    note = _progress(a, c, before) ?? yellowNotes(a, c, before: before?.mild ?? const {}, mild: mild).where(_speaks).firstOrNull;
  }
  // What only looks unfinished is told so, and this note is not shown.
  if (a.legible || c.counts || saysMissing(note?.id)) {
    c.memory?._keep(
      c.itemKey,
      a.legible
          ? _Last(note?.tone == NoteTone.green ? null : note, true, mild)
          : _Last(
              note,
              false,
              mild,
              refusals: (before?.refusals ?? 0) + 1,
              same: note!.again ? before!.same + 1 : 1,
              named: (before?.named ?? false) || note.id != NoteId.different,
              before: before == null ? null : _Last(before.note, before.legible, before.mild, refusals: before.refusals, same: before.same, named: before.named),
            ),
    );
  }
  if (note?.tone == NoteTone.green) {
    // The same praise twice running is not heard.
    final said = ('', note!.was);
    if (c.memory?._green == said) return null;
    c.memory?._green = said;
  } else {
    c.memory?._green = null;
  }
  return note == null || c.memory == null ? note : note._with(marks: [for (final m in note.marks) m.on(c.ink)]);
}

/// What to say of letters in the wrong case: one thing, whatever their number.
TeacherNote? _caseNote(Assessment a, NoteContext c) {
  final off = a.otherCase;
  if (off.isEmpty) return null;
  if (!a.legible) {
    final other = turnedCase(c.text);
    return c.isWord || other == null ? null : TeacherNote(NoteId.letterCase, NoteTone.red, asked: c.text, other: other);
  }
  final spelling = c.spelling;
  if (spelling == null) return null;
  final letters = c.text.replaceAll(' ', '').split('');
  final small = [for (final (i, l) in letters.indexed) if (!isBig(l) && twoShapes(l)) i];
  // A big letter that is missing says more than a small one written big.
  final missing = [for (final i in off) if (isBig(letters[i])) i];
  final at = missing.firstOrNull ?? off.first;
  var spelt = spelling(at);
  if (missing.isEmpty && off.length > 1 && off.length * 2 > small.length) {
    spelt = SpeltWord(spelt.word, spelt.at, isBig(spelt.word[0]) ? CaseReason.onlyFirst : CaseReason.allBig, spelt.lang);
  }
  return TeacherNote(NoteId.letterCase, NoteTone.yellow, asked: c.text, letter: letters[at], word: c.isWord, spelt: spelt, marks: [
    if (a.reading case final r? when r.length == letters.length && spelt.why != CaseReason.allBig && spelt.why != CaseReason.onlyFirst)
      for (final (k, i) in [at, ...off.where((i) => i != at)].take(NoteLimits.places).indexed)
        if (Bounds.of([for (final s in r[i].ink) ...s]) case final b?)
          NoteMark(MarkForm.underline, [P2(b.minX, b.maxY), P2(b.maxX, b.maxY)], main: k == 0),
  ]);
}

/// Of people's own Latin letters a part was missing in 34 of 39 cases: too few.
bool _silentAlone(TeacherNote n, NoteContext c) =>
    NoteLimits.silentAlone.contains(n.id) || c.script == 'latn' && n.id == NoteId.missingPart;

bool _speaks(TeacherNote n) => !NoteLimits.silent.contains(n.id);

// ---------------------------------------------------------------- errors

/// How many dots the Arabic letter [text] has (null: none, or another script).
int? dotsOf(String text) => kArabicDots[text]?.$1;

/// Which fault is spoken of first, the lower the earlier (`r4-feedback` D3):
/// nothing to judge, another letter, missing or too many, out of place, the
/// whole shape, the movement, cannot tell.
int rankOf(TeacherNote n) => switch (n.id) {
  NoteId.tapOnly || NoteId.unreadInk || NoteId.scribble => 0,
  NoteId.letterMissing || NoteId.readsAs || NoteId.dotMissing || NoteId.dotExtra || NoteId.dotsMisplaced || NoteId.dotsCheck || NoteId.letterCase => 1,
  NoteId.strokeCount || NoteId.oneStrokeTooMany => (n.have ?? 0) > (n.want ?? 0) ? 1 : 2,
  // Only one that is proven is ever red.
  NoteId.tooHigh || NoteId.tooLow => n.tone == NoteTone.red && n.other != null ? 1 : 4,
  NoteId.missingPart || NoteId.extraPart || NoteId.headlineMissing || NoteId.strokeShort => 2,
  NoteId.marksHigh || NoteId.marksLow || NoteId.outOfPlace => 3,
  NoteId.strokeDirection || NoteId.strokeOrder || NoteId.movement => 5,
  NoteId.different || NoteId.cannotTell || NoteId.traceOnce || NoteId.letGo => 6,
  _ => 4,
};

/// The first of [found] by rank; the one named [last] before the others of its
/// rank, so that the learner can finish one step.
TeacherNote? _firstOf(Iterable<TeacherNote> found, TeacherNote? last) {
  TeacherNote? best;
  for (final n in found) {
    final by = best == null ? -1 : rankOf(n).compareTo(rankOf(best));
    if (by < 0 || by == 0 && last != null && n.sameAs(last) && !best!.sameAs(last)) best = n;
  }
  return best;
}

/// The one red sentence for an attempt that failed. A proven cause is all that
/// keeps its letter from passing, so what else seems to be off in it is only
/// what the cause makes it look like.
TeacherNote redNote(Assessment a, NoteContext c, {List<Cause> causes = const [], TeacherNote? last}) {
  final d = a.detail;
  if (c.unread) return TeacherNote(NoteId.unreadInk, NoteTone.red, asked: c.text, word: c.isWord);
  if (d.letters.isNotEmpty) return _redWord(a, c, causes, last);
  if (causes.isNotEmpty) return _firstOf([for (final x in causes) _ofCause(x, a, c)], last)!;
  return _firstOf(redNotes(a, c).where((n) => _speaks(n) && (c.isWord || !_silentAlone(n, c))), last) ?? _different(c);
}

/// What to say of a proven cause: what is off, where it belongs, and the way.
TeacherNote _ofCause(Cause x, Assessment a, NoteContext c) {
  final id = switch (x.id) {
    CauseId.marksHigh => NoteId.marksHigh,
    CauseId.marksLow => NoteId.marksLow,
    CauseId.narrow => NoteId.narrow,
    CauseId.wide => NoteId.wide,
    CauseId.tooHigh => NoteId.tooHigh,
    CauseId.tooLow => NoteId.tooLow,
  };
  final at = {for (final (i, s) in c.ink.indexed) if (s.isNotEmpty && x.ink.any((o) => o.length == s.length && o.first == s.first && o.last == s.last)) i};
  final from = Bounds.of(x.ink.expand((s) => s))!, to = Bounds.of(x.goal.expand((s) => s))!;
  final body = Bounds.of([for (final (i, s) in c.ink.indexed) if (!at.contains(i)) ...s]);
  final marks = <NoteMark>[];
  if (id == NoteId.marksHigh || id == NoteId.marksLow) {
    final p = P2(from.centerX, from.centerY), q = P2(to.centerX, to.centerY);
    final r = math.max(diagonal(from) / 2 * 1.3, 0.09 * math.max(a.detail.home?.height ?? 0, diagonal(from)));
    marks.addAll([
      NoteMark(MarkForm.ring, [p], radius: r, strokes: at),
      NoteMark(MarkForm.place, [q], radius: r),
      NoteMark(MarkForm.arrow, [p, q], radius: r, strokes: at),
    ]);
  } else if (id == NoteId.tooHigh || id == NoteId.tooLow) {
    // The foot it has, and the foot it should have.
    marks.addAll([
      NoteMark(MarkForm.underline, [P2(from.minX, to.maxY), P2(from.maxX, to.maxY)]),
      NoteMark(MarkForm.arrow, [P2(from.centerX, from.maxY), P2(to.centerX, to.maxY)], strokes: at),
    ]);
  }
  final line = Bounds.of(c.ink.expand((s) => s))!;
  // A dash may stand for two dots.
  final dots = c.script != 'arab' ? null : kArabicDots[x.letter ?? c.text]?.$1 ?? (x.ink.length == 1 && math.max(from.width, from.height) > 0.1 * line.height ? 2 : x.ink.length);
  return TeacherNote(
    id,
    NoteTone.red,
    asked: x.letter ?? c.text,
    letter: x.letter,
    other: x.rival,
    want: dots,
    // Inside the letter (ج) it has no side.
    above: body == null ? null : to.centerY < body.minY ? true : to.centerY > body.maxY ? false : null,
    word: c.isWord,
    marks: marks,
  );
}

TeacherNote _different(NoteContext c) => TeacherNote(NoteId.different, NoteTone.red, word: c.isWord);

/// Every red note that has its evidence, the most important first: what makes
/// it another letter, then what changes how it looks.
List<TeacherNote> redNotes(Assessment a, NoteContext c) {
  final d = a.detail, h = a.highlight;
  final keys = a.feedbackKeys;
  TeacherNote red(NoteId id, {String? other, int? want, int? have, bool? above, List<NoteMark> marks = const []}) =>
      TeacherNote(id, NoteTone.red, asked: c.text, word: c.isWord, other: other, want: want, have: have, above: above, marks: marks);
  if (keys.contains(FeedbackKeys.tooLittleInk)) return [red(NoteId.tapOnly)];
  final out = <TeacherNote>[];

  final inkLength = d.inkLength > 0 ? d.inkLength : totalLength(c.ink);
  final modelLength = d.modelLength > 0 ? d.modelLength : totalLength(h.model);
  double share(List<P2> l, double of) => of <= 0 ? 1 : pathLength(l) / of;
  final missing = [for (final l in h.missing) if (share(l, modelLength) > NoteLimits.noRun) l];
  final extra = [for (final l in h.extra) if (share(l, inkLength) > NoteLimits.noRun) l];
  final missed = missing.fold(0.0, (m, l) => math.max(m, share(l, modelLength)));
  final strayed = extra.fold(0.0, (m, l) => math.max(m, share(l, inkLength)));
  final covered = extra.fold(0.0, (m, l) => m + share(l, inkLength));
  final ghosts = [for (final l in missing) NoteMark(MarkForm.ghost, l)];
  final rings = [for (final l in extra) NoteMark(MarkForm.ring, l)];
  final small = covered <= NoteLimits.mostMarked && ghosts.length + rings.length <= NoteLimits.places + 1;

  // Of one letter, only when the letter itself is there to count them on.
  // A hamza is easily taken for a dot, and the two dots of ة for three.
  final counts = c.isWord
      ? !_hamza.hasMatch(c.text) && (d.dots?.places.isNotEmpty ?? false)
      : a.scores.match >= NoteLimits.dotMatch;
  if (d.dots case final dots? when dots.fault == DotFault.missing || counts) {
    out.add(red(
      switch (dots.fault) {
        DotFault.missing => NoteId.dotMissing,
        DotFault.extra => NoteId.dotExtra,
        DotFault.misplaced => NoteId.dotsMisplaced,
      },
      want: dots.want,
      have: dots.have,
      above: dots.above,
      marks: [for (final p in dots.places.take(NoteLimits.places)) NoteMark(MarkForm.ring, [p], radius: dots.radius)],
    ));
  } else if (keys.contains(FeedbackKeys.confusableDots)) {
    out.add(red(NoteId.dotsCheck));
  }
  // After the dots: ح for خ is one dot too few, and that says what to do.
  final other = a.confusedWith;
  if (other != null && (looksSurely(a) || _readByLetters(a, c))) {
    final it = _letterOff(c.text, other);
    out.add(red(NoteId.readsAs, other: it?.$2 ?? other, marks: small ? [...ghosts, ...rings] : const [])._with(letter: it?.$1));
  }

  final parts = <TeacherNote>[];
  if (!c.isWord && small) {
    if (missing.length == 1 && extra.length == 1 && missed >= NoteLimits.moved && strayed >= NoteLimits.moved && _moved(extra.single, missing.single, h.model)) {
      parts.add(red(NoteId.outOfPlace, marks: [...rings, ...ghosts]));
    } else if (missed >= NoteLimits.run && extra.isEmpty && a.scores.extraInk <= NoteLimits.stray) {
      parts.add(red(NoteId.missingPart, marks: ghosts));
    } else if (strayed >= NoteLimits.extra && missing.isEmpty && a.judge == null) {
      // Not for Latin letters: their judge knows more forms than the model.
      // (A hook on j is no stray line.)
      parts.add(red(NoteId.extraPart, marks: rings));
    }
  }

  final o = a.order;
  if (o != null && c.cells && !o.countOk) {
    // The part that is missing says more than the number.
    if (o.actualCount < o.expectedCount) out.addAll(parts);
    final strict = o.expectedCount <= 3 && o.actualCount == o.expectedCount + 1 && a.scores.match >= const Stage0Thresholds().matchThreshold;
    out.add(red(strict ? NoteId.oneStrokeTooMany : NoteId.strokeCount, want: o.expectedCount, have: o.actualCount));
  }
  // Not in words: signs that stand above it hide where it should be.
  if (d.headline case final line? when !c.isWord && line.coverage < NoteLimits.headline) {
    out.add(red(NoteId.headlineMissing, marks: [NoteMark(MarkForm.ghost, line.line)]));
  }
  // More extra ink than letter: no part of it can be pointed at.
  if (keys.contains(FeedbackKeys.scribble) && parts.isEmpty && (modelLength <= 0 || inkLength >= NoteLimits.scribble * modelLength)) out.add(red(NoteId.scribble));
  if (parts.isNotEmpty && !out.contains(parts.first)) out.addAll(parts);
  // In Hebrew the letters stand apart, and in Devanagari the signs around
  // them blur the place: there the marks were wrong too often.
  if (c.isWord && c.script == 'arab') {
    final off = [...d.stretches]..sort((a, b) => a.match.compareTo(b.match));
    final wide = c.ink.isEmpty ? null : Bounds.of(c.ink.expand((s) => s));
    final width = off.fold(0.0, (s, x) => s + (x.x1 - x.x0));
    if (off.isNotEmpty && off.length <= NoteLimits.places && wide != null && width <= NoteLimits.mostMarked * wide.width) {
      out.add(red(NoteId.stretch, have: off.length, marks: [
        for (final (i, s) in off.indexed)
          if (_under(s.ink) case final m?) i == 0 ? m : m.aside(),
      ]));
    }
  }
  // Strokes are compared one by one only in a letter that looks right.
  if (o != null && a.scores.match >= const Stage0Thresholds().matchThreshold) out.addAll(_strokes(a, c, NoteTone.red));
  return out;
}

final _hamza = RegExp('[أإآؤئءة]');

/// The named look-alike is a surer thing than the verdict.
bool looksSurely(Assessment a) {
  if (a.detail.look case final l?) return l.ratio <= NoteLimits.lookRatio && l.distance <= NoteLimits.lookDistance;
  final m = a.confusableMatches[a.confusedWith];
  return m != null && m >= NoteLimits.lookMatch && m >= a.scores.match + NoteLimits.lookLead;
}

/// A Korean syllable was refused by its letters (`r4-hangul`): that reading is
/// what makes [Assessment.confusedWith] sure, not a likeness of the whole.
bool _readByLetters(Assessment a, NoteContext c) => c.script == 'hang' && !c.isWord && !a.confusableMatches.containsKey(a.confusedWith);

/// The one letter of the Korean syllable [asked] that [other] has another in
/// its place, and that one (null: one is missing or too many, or no such pair).
(String, String)? _letterOff(String asked, String other) {
  final a = hangulLetters(asked), b = hangulLetters(other);
  if (a == null || b == null || a.length != 3 || b.length != 3) return null;
  final off = [for (var i = 0; i < 3; i++) if (a[i] != b[i]) i];
  if (off.length != 1 || a[off.single].isEmpty || b[off.single].isEmpty) return null;
  return (a[off.single], b[off.single]);
}

/// Whether [ink] is the part [gap] of the model, written elsewhere.
bool _moved(List<P2> ink, List<P2> gap, List<List<P2>> model) {
  final size = diagonal(Bounds.of(model.expand((x) => x))!);
  final a = resample(ink, 24), b = resample(gap, 24);
  final by = centroid(b) - centroid(a);
  if (by.length < 0.1 * size) return false;
  double off(List<P2> x, List<P2> y) =>
      x.fold(0.0, (s, p) => s + y.map((q) => q.distanceTo(p)).reduce(math.min)) / x.length;
  final to = [for (final p in a) p + by];
  return math.max(off(to, b), off(b, to)) < 0.05 * size;
}

/// Direction, order and a stroke that is far too short, for a letter whose
/// strokes are known.
List<TeacherNote> _strokes(Assessment a, NoteContext c, NoteTone tone, {List<List<P2>>? ink}) {
  final o = a.order, written = [for (final s in ink ?? c.ink) if (s.isNotEmpty) s];
  if (o == null || a.otherHand != null) return const [];
  List<P2>? stroke(int i) => i < written.length ? written[i] : null;
  final form = tone == NoteTone.red ? MarkForm.ring : MarkForm.swash;
  TeacherNote note(NoteId id, {int? want, int? have, List<NoteMark> marks = const []}) =>
      TeacherNote(id, tone, asked: c.text, word: c.isWord, want: want, have: have, marks: marks);
  return [
    if (tone == NoteTone.yellow && !o.countOk) note(NoteId.strokeCount, want: o.expectedCount, have: o.actualCount),
    if (o.countOk)
      for (final i in o.directionErrors)
        if (stroke(i) case final s?) note(NoteId.strokeDirection, marks: [NoteMark(form, s), NoteMark(MarkForm.dot, [s.last])]),
    if (o.countOk && o.actualCount == o.expectedCount)
      if (o.late case final l?)
        if (stroke(l.stroke) case final s?) note(NoteId.strokeOrder, want: l.number, marks: [NoteMark(form, s)]),
    if (o.countOk)
      for (final (i, m) in o.strokeMatches.indexed)
        if (m != null && !m.lengthOk && m.avgDistance.isFinite && m.startEndOk)
          if (stroke(i) case final s?) note(NoteId.strokeShort, marks: [NoteMark(form, s)]),
  ];
}

NoteMark? _under(List<List<P2>> ink, [MarkForm form = MarkForm.underline]) {
  final b = Bounds.of(ink.expand((s) => s));
  return b == null ? null : NoteMark(form, [P2(b.minX, b.maxY), P2(b.maxX, b.maxY)]);
}

/// A word judged letter by letter: up to [NoteLimits.places] letters marked,
/// the sentence about the one that matters most.
TeacherNote _redWord(Assessment a, NoteContext c, List<Cause> causes, TeacherNote? last) {
  final letters = a.detail.letters;
  final off = [for (final l in letters) if (!l.assessment.legible) l];
  final proven = {for (final x in causes.reversed) ?x.at: x};
  if (off.isEmpty || off.length > NoteLimits.places || off.length > math.max(1, letters.length / 3)) return _different(c);
  final notes = [
    for (final l in off)
      (
        l,
        proven[letters.indexOf(l)] is Cause ? _ofCause(proven[letters.indexOf(l)]!, l.assessment, c) :
        redNotes(l.assessment, NoteContext(text: l.letter, script: c.script, ink: l.ink))
            .where((n) => _speaks(n) && n.id != NoteId.tapOnly && n.id != NoteId.scribble)
            .firstOrNull,
      ),
  ];
  List<NoteMark> marksOf(LetterDetail l, TeacherNote? n) => [?_under(l.ink), ...?n?.marks];
  bool stays(LetterDetail l, TeacherNote? n) =>
      last != null && last.letter == l.letter && (n?.id ?? NoteId.letterUnclear) == last.id;
  notes.sort((x, y) {
    final byRank = (x.$2 == null ? 4 : rankOf(x.$2!)).compareTo(y.$2 == null ? 4 : rankOf(y.$2!));
    if (byRank != 0) return byRank;
    final staying = (stays(x.$1, x.$2) ? 0 : 1).compareTo(stays(y.$1, y.$2) ? 0 : 1);
    if (staying != 0) return staying;
    final byKind = (x.$2?.id.index ?? 99).compareTo(y.$2?.id.index ?? 99);
    return byKind != 0 ? byKind : x.$1.assessment.scores.match.compareTo(y.$1.assessment.scores.match);
  });
  final (first, note) = notes.first;
  if (off.where((l) => l.ink.isEmpty).firstOrNull case final gone?) {
    return TeacherNote(NoteId.letterMissing, NoteTone.red, asked: gone.letter, letter: gone.letter, word: true);
  }
  // Two letters side by side in a word that was read whole: one may have been
  // left out, and then neither is what is wrong.
  if (c.script == 'latn') {
    final all = a.detail.letters;
    for (var i = 1; i < all.length; i++) {
      if (!all[i - 1].assessment.legible && !all[i].assessment.legible) return _different(c);
    }
  }
  final marks = [
    for (final (i, (l, n)) in notes.indexed)
      for (final m in marksOf(l, n)) i == 0 ? m : m.aside(),
  ];
  if (note != null) return note._with(letter: note.letter ?? first.letter, word: true, marks: marks);
  if (first.assessment.scores.match >= NoteLimits.letterMatch) return _different(c);
  return TeacherNote(NoteId.letterUnclear, NoteTone.red, asked: first.letter, letter: first.letter, word: true, marks: marks);
}

// ---------------------------------------------------------------- to improve

/// What could be better in an attempt that passed, the most important first.
/// [before]: the qualities that were mildly off last time; those of this time
/// are added to [mild].
List<TeacherNote> yellowNotes(Assessment a, NoteContext c, {Set<NoteId> before = const {}, Set<NoteId>? mild}) {
  final d = a.detail, q = a.quality;
  final out = <TeacherNote>[];
  TeacherNote yellow(NoteId id, {String? other, List<NoteMark> marks = const []}) =>
      TeacherNote(id, NoteTone.yellow, asked: c.text, word: c.isWord, other: other, marks: marks);

  if (d.letters.isNotEmpty && c.cells) {
    for (final l in d.letters) {
      out.addAll([
        for (final n in _strokes(l.assessment, NoteContext(text: l.letter, script: c.script, ink: l.ink), NoteTone.yellow))
          n._with(letter: l.letter, word: true),
      ]);
    }
  } else {
    out.addAll(_strokes(a, c, NoteTone.yellow));
  }
  final near = a.confusedWith;
  if (near != null && a.judge == 'elastic') out.add(yellow(NoteId.closeTo, other: near));

  /// Whether something that is off by [by] times its limit is worth a word.
  bool off(NoteId id, double by) {
    if (by < NoteLimits.mildShare) return false;
    mild?.add(id);
    return by >= 1 || before.contains(id);
  }

  final form = Form.of(a, c);
  // Print letters of Latin words come in sizes of their own.
  if (form == null && d.home == null && !(c.isWord && c.script == 'latn')) {
    if (a.feedbackKeys.contains(FeedbackKeys.writeLarger)) out.add(yellow(NoteId.larger));
    if (a.feedbackKeys.contains(FeedbackKeys.writeSmaller)) out.add(yellow(NoteId.smaller));
  } else if (form != null) {
    final size = form.size < 0 ? NoteId.larger : NoteId.smaller;
    if (off(size, form.sizeOff)) out.add(yellow(size));
    if (c.cells) {
      if (off(NoteId.centre, form.boxOff)) out.add(yellow(NoteId.centre));
    } else {
      final id = form.down < 0 ? NoteId.tooHigh : NoteId.tooLow;
      if (off(id, form.lineOff)) {
        out.add(yellow(id, marks: [
          NoteMark(MarkForm.swash, [P2(form.ink.minX, d.footY!), P2(form.ink.maxX, d.footY!)]),
        ]));
      }
    }
    if (!a.ownShape) {
      var leans = false;
      // Hands lean Latin letters as they like.
      if (d.lean case final lean? when c.calligraphy && c.script != 'latn') {
        final id = lean > 0 ? NoteId.leansRight : NoteId.leansLeft;
        if (off(id, lean.abs() / NoteLimits.lean)) {
          leans = true;
          final x = form.ink.centerX, dx = lean * form.ink.height / 2;
          out.add(yellow(id, marks: [NoteMark(MarkForm.swash, [P2(x + dx, form.ink.minY), P2(x - dx, form.ink.maxY)])]));
        }
      }
      // A letter that leans is wider for that alone.
      final wide = form.width < 0 ? NoteId.wider : NoteId.narrower;
      // Hands write Latin letters in widths of their own.
      if (!leans && c.script != 'latn' && off(wide, form.widthOff)) out.add(yellow(wide));
    }
  }
  if (d.headline case final line? when !c.isWord && line.coverage < NoteLimits.headlineShort) {
    out.add(yellow(NoteId.headlineShort, marks: [NoteMark(MarkForm.swash, line.line)]));
  }
  if (c.calligraphy && c.met && !c.isWord && q != null) {
    final flow = _flow(q);
    if (flow < NoteLimits.mildly) mild?.add(NoteId.movement);
    if (flow < NoteLimits.clearly || flow < NoteLimits.mildly && before.contains(NoteId.movement)) out.add(yellow(NoteId.movement));
  }
  return out;
}

double _flow(QualityResult q) =>
    [q.scores[QualityFeature.fluency], q.scores[QualityFeature.smoothness]].nonNulls.fold(1.0, math.min);

/// How the ink stands to the model in the lesson frame. A letter is larger or
/// lower only when both of its sides say so: a hand that writes f with a long
/// tail has not written it too low.
class Form {
  Form._(this.ink, this.slack, this.size, this.width, this.down, this.across);

  static Form? of(Assessment a, NoteContext c) {
    final home = a.detail.home, ink = Bounds.of(c.ink.expand((s) => s));
    if (home == null || ink == null || a.detail.footY == null) return null;
    // Many hands give f a long tail, which the model lacks.
    if (c.script == 'latn' && c.text == 'f') return null;
    final big = math.max(home.width, home.height);
    if (big <= 0) return null;
    double both(double x, double y) => x * y <= 0 ? 0 : (x.abs() < y.abs() ? x : y);
    double moved(double x, double y) {
      final least = both(x, y);
      return least.abs() < 0.6 * math.max(x.abs(), y.abs()) ? 0 : least;
    }

    final pen = 0.08 * big;
    final w = math.log((ink.width + pen) / (home.width + pen)), h = math.log((ink.height + pen) / (home.height + pen));
    // Of a letter like l or 一 only the long side has a size.
    final thinW = home.width < 0.3 * home.height, thinH = home.height < 0.3 * home.width;
    return Form._(
      ink,
      c.script == 'latn' ? NoteLimits.latin : 1,
      thinW ? h : (thinH ? w : both(w, h)),
      thinW || thinH || w.abs() < 2.5 * h.abs() ? 0 : w,
      moved(ink.minY - home.minY, ink.maxY - home.maxY) / big,
      moved(ink.minX - home.minX, ink.maxX - home.maxX) / big,
    );
  }

  final Bounds ink;

  /// How much more is allowed than [NoteLimits] says.
  final double slack;

  /// Logarithms of the ratios, and shifts per letter size (down and right).
  final double size, width, down, across;

  double get sizeOff => size.abs() / (slack * (size < 0 ? NoteLimits.small : NoteLimits.size));
  double get widthOff => width.abs() / NoteLimits.width;
  double get lineOff => down.abs() / (slack * NoteLimits.place);
  double get boxOff => math.sqrt(down * down + across * across) / (1.4 * NoteLimits.place);
}

// ---------------------------------------------------------------- progress

TeacherNote? _progress(Assessment a, NoteContext c, _Last? before) {
  if (before == null) return null;
  final last = before.note;
  if (last != null && _gone(last, a, c)) {
    return TeacherNote(
      NoteId.fixed,
      NoteTone.green,
      was: last.id,
      asked: c.text,
      letter: last.letter,
      want: last.want,
      other: last.other,
      word: c.isWord,
      marks: _green(last, a, c),
    );
  }
  return before.legible ? null : TeacherNote(NoteId.fixed, NoteTone.green, word: c.isWord);
}

/// The fault of [last] is not only under its limit but clearly gone.
bool _gone(TeacherNote last, Assessment a, NoteContext c) {
  final form = Form.of(a, c);
  bool right(double by) => by <= NoteLimits.rightShare;
  final o = a.order;
  final letter = last.letter == null ? null : a.detail.letters.where((l) => l.letter == last.letter).firstOrNull;
  final coverage = letter?.assessment.scores.coverage ?? a.scores.coverage;
  final extra = letter?.assessment.scores.extraInk ?? a.scores.extraInk;
  return switch (last.id) {
    NoteId.different || NoteId.tapOnly || NoteId.closeTo || NoteId.fixed => false,
    NoteId.missingPart || NoteId.strokeShort => coverage >= 0.8,
    NoteId.extraPart || NoteId.scribble => extra <= 0.2,
    NoteId.outOfPlace => coverage >= 0.8 && extra <= 0.2,
    NoteId.strokeCount || NoteId.oneStrokeTooMany => letter != null || (o?.countOk ?? false),
    NoteId.strokeOrder => letter != null ? letter.assessment.order?.orderErrors.isEmpty ?? false : o != null && o.countOk && o.orderErrors.isEmpty,
    NoteId.strokeDirection => letter != null ? letter.assessment.order?.directionErrors.isEmpty ?? false : o != null && o.countOk && o.directionErrors.isEmpty,
    NoteId.headlineMissing || NoteId.headlineShort => (a.detail.headline?.coverage ?? (c.isWord ? 1 : 0)) >= 0.85,
    NoteId.larger || NoteId.smaller => form == null
        ? !a.feedbackKeys.contains(FeedbackKeys.writeLarger) && !a.feedbackKeys.contains(FeedbackKeys.writeSmaller)
        : right(form.sizeOff),
    NoteId.tooHigh || NoteId.tooLow => form != null && right(form.lineOff),
    NoteId.centre => form != null && right(form.boxOff),
    NoteId.wider || NoteId.narrower => form != null && right(form.widthOff),
    NoteId.leansRight || NoteId.leansLeft => a.quality != null && right((a.detail.lean ?? 0).abs() / NoteLimits.lean),
    NoteId.movement => a.quality != null && _flow(a.quality!) >= NoteLimits.right,
    // A letter, its dots or a stretch: they are what passed now.
    _ => true,
  };
}

/// Whether the fault of [last] is surely gone from an attempt that is still
/// refused: only what was seen to be right, never what merely was not found.
bool _goneYet(TeacherNote last, Assessment a, NoteContext c) {
  final d = a.detail, form = Form.of(a, c);
  final dotsRight = d.dots == null && !a.feedbackKeys.contains(FeedbackKeys.confusableDots) && d.marks.isNotEmpty;
  if (last.letter != null) {
    final own = [for (final l in d.letters) if (l.letter == last.letter) l];
    return own.isNotEmpty && own.every((l) => l.assessment.legible);
  }
  double most(List<List<P2>> l, double of) => l.fold(0.0, (m, s) => math.max(m, of <= 0 ? 1 : pathLength(s) / of));
  return switch (last.id) {
    NoteId.dotMissing || NoteId.dotExtra || NoteId.dotsMisplaced => dotsRight,
    NoteId.marksHigh || NoteId.marksLow => dotsRight && d.marks.every((m) => m.off.y.abs() < CauseLimits.marks),
    NoteId.missingPart => d.letters.isEmpty && a.scores.coverage >= 0.85 && most(a.highlight.missing, d.modelLength) <= NoteLimits.noRun,
    NoteId.extraPart || NoteId.scribble => d.letters.isEmpty && a.scores.extraInk <= 0.1 && most(a.highlight.extra, d.inkLength) <= NoteLimits.noRun,
    NoteId.strokeCount || NoteId.oneStrokeTooMany => a.order?.countOk ?? false,
    NoteId.tooHigh || NoteId.tooLow => form != null && form.lineOff <= NoteLimits.rightShare,
    _ => false,
  };
}

/// The places of the last note, in green, moved onto the ink of now.
List<NoteMark> _green(TeacherNote last, Assessment a, NoteContext c) {
  if (last.letter != null) {
    final l = a.detail.letters.where((l) => l.letter == last.letter).firstOrNull;
    final m = l == null ? null : _under(l.ink, MarkForm.swash);
    return [?m];
  }
  final box = Bounds.of(c.ink.expand((s) => s));
  if (box == null) return const [];
  final reach = 0.12 * diagonal(box);
  final out = <NoteMark>[];
  for (final m in last.marks.where((m) => m.main && m.form != MarkForm.dot)) {
    if (m.form == MarkForm.underline || last.id == NoteId.tooHigh || last.id == NoteId.tooLow) {
      out.add(NoteMark(MarkForm.swash, m.points));
      continue;
    }
    // The learner's strokes that run where the mark was.
    for (final s in c.ink) {
      var run = <P2>[];
      for (final p in [...s, null]) {
        if (p != null && m.points.any((q) => q.distanceTo(p) <= math.max(reach, m.radius))) {
          run.add(p);
        } else if (run.isNotEmpty) {
          out.add(NoteMark(MarkForm.swash, run));
          run = [];
        }
      }
    }
  }
  return out.length > 6 ? const [] : out;
}
