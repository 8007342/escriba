/// Reads what was written on the pen bench exactly as the practice page does
/// (`PracticeController._commitAttempt`): the same services, the same model
/// hand, the cursive when the print does not pass.
library;

import 'package:flutter/painting.dart';

import '../app/adapters.dart';
import '../app/reading_margin.dart';
import '../app/rivals.dart';
import '../app/script_info.dart';
import '../app/services.dart';
import '../content/catalog.dart';
import '../content/model.dart';
import '../grading/grading_core.dart';
import '../ink/model.dart';
import '../notebook/pages/card/card_layout.dart' show slotFrame;
import '../notebook/pages/common.dart' show FitLine;
import '../storage/storage.dart';
import 'bench_file.dart';

const benchTracks = ['latn-es', 'latn-en'];

/// The app's engines for the bench, with nothing of the learner's: nothing it
/// does touches their notebook.
Future<AppServices> benchServices(Catalog catalog) async {
  final repo = MemoryRepository();
  await repo.open();
  await repo.saveProfile(Profile.defaults().copyWith(
    knownLanguages: ['es', 'en'],
    targetScripts: benchTracks,
    settings: {SettingKeys.ttsMuted: true},
  ));
  return AppServices.open(catalog: catalog, repo: repo, persistent: false);
}

/// The box the practice page gives [text] with a pen, [inset] under the top
/// of a surface of [size].
LessonFrame benchFrame(AppServices s, String track, String text, Size size, {required double cell}) {
  final font = s.modelStyle(track).fontFamily;
  final ems = text.runes.length < 2 ? null : FitLine.widthOf(text, TextStyle(fontFamily: font, fontSize: 100, height: 1), TextDirection.ltr) / 100;
  return slotFrame(size, chars: text.runes.length, ems: ems, maxSide: cell);
}

/// [left]: the strokes the app leaves out, as too far outside the box.
typedef BenchReading = ({Assessment a, CompletionEstimate estimate, int millis, int left});

Future<BenchReading> readBench(AppServices s, BenchRecord r, {String? as}) async {
  final text = as ?? r.asked, track = r.track;
  final info = ScriptInfo.of(track), frame = gradingFrame(r.frame);
  final all = [for (final k in r.strokes) if (!k.cancelled) k], read = readInk(all, r.frame);
  final ink = gradingStrokes(read), left = all.length - read.length;
  final clock = Stopwatch()..start();
  TextStyle font(ScriptStyle h) => TextStyle(fontFamily: h.fontFamily, fontSize: r.frame.unit);
  final hand = s.modelStyle(track);
  if (text.runes.length > 1) {
    Future<Assessment> read(ScriptStyle h) => s.gradeWord(
      strokes: ink,
      frame: frame,
      word: text,
      style: font(h),
      styleKey: h.id,
      script: info.gradingKey,
      track: track,
    );
    var a = await read(hand);
    final second = s.secondHandOf(track);
    if (!a.legible && second != null && !a.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) {
      final other = second.styleFor(track), there = await read(other);
      if (there.legible) {
        a = there.copyWith(otherHand: other.id);
      } else if (there.byEye) {
        a = there.copyWith(measures: {...there.measures, ...a.measures});
      }
    }
    final millis = clock.elapsedMilliseconds;
    final e = await s.estimateWord(strokes: ink, frame: frame, word: text, style: font(hand), styleKey: hand.id, script: info.gradingKey, track: track);
    return (a: a, estimate: e, millis: millis, left: left);
  }
  final item = s.catalog.itemsForScript(track).where((i) => i.glyph == text).firstOrNull;
  final alike = item == null ? const <String>[] : confusablesOf(s.catalog, item, null);
  final a = await s.grade(
    strokes: ink,
    frame: frame,
    glyph: text,
    style: font(hand),
    confusables: alike,
    competitors: item == null ? _letters(s.catalog, track) : competitorsOf(s.catalog, track, item),
    styleKey: hand.id,
    profile: StyleProfile.forStyle(hand.id, info.gradingKey),
  );
  final millis = clock.elapsedMilliseconds;
  final e = await s.estimate(strokes: ink, frame: frame, glyph: text, style: font(hand), confusables: alike, styleKey: hand.id, script: info.gradingKey);
  return (a: a, estimate: e, millis: millis, left: left);
}

List<String> _letters(Catalog catalog, String track) => [
  for (final Item i in catalog.itemsForScript(track).take(maxCompetitors))
    if (i.glyph.runes.length == 1) i.glyph,
];

String answerOf(Assessment a) => a.legible ? 'right' : a.byEye ? 'unsure' : 'wrong';

/// What the file keeps of a reading.
Map<String, Object?> benchResult(BenchReading r) {
  final a = r.a;
  Object? short(Object? v) => v is double ? (v.isFinite ? double.parse(v.toStringAsFixed(3)) : null) : v;
  return {
    'grader': a.graderVersion,
    'answer': answerOf(a),
    'complete': r.estimate.completeness.name,
    if (r.left > 0) 'strokesLeftOut': r.left,
    'judge': ?a.judge,
    'hand': ?a.otherHand,
    'confusedWith': ?a.confusedWith,
    'feedback': a.feedbackKeys,
    'scores': {for (final e in a.scores.toJson().entries) e.key: short(e.value)},
    'measures': {for (final e in a.measures.entries) e.key: short(e.value)},
    if (a.reading != null)
      'letters': [
        for (final l in a.reading!) {'letter': l.letter, 'right': l.right, 'looksLike': ?l.looksLike, 'closeness': short(l.closeness)},
      ],
    'millis': r.millis,
  };
}
