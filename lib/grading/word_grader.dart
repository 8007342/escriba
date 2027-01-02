import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';

import 'arabic_dots.dart';
import 'assessment.dart';
import 'completion.dart';
import 'config.dart';
import 'detail.dart';
import 'geometry/geometry.dart';
import 'hands.dart';
import 'hangul.dart';
import 'hebrew.dart';
import 'highlight.dart';
import 'input.dart';
import 'latin_judge.dart';
import 'latin_word.dart';
import 'latin_word_config.dart';
import 'letter_case.dart';
import 'letter_net.dart';
import 'neural_recognizer.dart';
import 'reference_mask.dart' show ReferenceMask;
import 'pipeline.dart';
import 'ref_strokes.dart';
import 'render/reference_renderer.dart';
import 'stage0.dart';
import 'style_profile.dart';
import 'word_cells.dart';
import 'word_letters.dart';
import 'reading.dart';
import 'word_shape.dart';

part 'word_reading.dart';

/// Finds a character's reference strokes for a track, or a grading script
/// where the track is not known (null: none).
typedef CellReferenceFinder = Future<RefGlyph?> Function(String track, String glyph);

/// Finds the characters easily taken for another one of a grading script.
typedef LookalikeFinder = List<String> Function(String script, String glyph);

/// A word's strokes shared out over its letters, each judged by itself.
typedef _Letters = ({LetterSplit split, List<String> chars, List<GradingStroke> ink, List<Assessment> letters});

/// The letters of a track (its id), as they are written in words.
typedef AlphabetFinder = List<String> Function(String track);

/// Scripts whose characters each fill a square cell (grading keys).
const cellScripts = {'hani', 'hans', 'hant', 'jpan', 'hang'};

/// Grades a written word (design D12).
///
/// * Square-cell scripts (Han, kana, Hangul): one character at a time with
///   the single-character pipeline, stroke order included (`word_cells.dart`).
/// * Scripts whose letters stand apart (Hebrew, printed Cyrillic): the
///   strokes are shared out over the letters and each is judged as on its
///   own card (`word_letters.dart`); the word passes that way or the next.
/// * Every script but the first kind: the whole word at letter scale, aligned elastically
///   along the line, dots counted where they belong (`word_shape.dart`); a
///   confident [neural] reading can also pass it.
/// * Latin words in separate letters: read with real people's letters first
///   (`latin_word.dart`), and only what that does not pass by their outline.
///
/// Failed words always populate [Assessment.highlight], and only where the
/// ink departs from the model, in the learner's writing-slot coordinates.
class WordGrader {
  WordGrader({
    ReferenceMaskRenderer? renderer,
    this.config = const GradingConfig(),
    this.neural,
    this.references,
    this.lookalikes,
    this.alphabet,
    this.readsLatin = WordConfig.enabled,
    AssetBundle? bundle,
  }) : _bundle = bundle ?? rootBundle,
       renderer = renderer ?? ReferenceMaskRenderer();

  final ReferenceMaskRenderer renderer;
  final GradingConfig config;
  final NeuralRecognizer? neural;
  final CellReferenceFinder? references;

  /// The word is also weighed against itself with one letter replaced by a
  /// look-alike: the better fit wins.
  final LookalikeFinder? lookalikes;
  static const _maxLookalikes = 12;

  /// The letters a Latin word may be misspelt with (null: a to z).
  final AlphabetFinder? alphabet;

  /// Latin words in separate letters are read with real people's letters.
  final bool readsLatin;
  final AssetBundle _bundle;
  Future<LatinWordJudge?>? _latin;

  /// The judge of [word] in separate letters, loaded with the first Latin
  /// word (null: a letter it does not know, or its files cannot be read; the
  /// next word tries again).
  Future<LatinWordJudge?> _latinFor(String word) async {
    if (!readsLatin) return null;
    final judge = await (_latin ??= () async {
      try {
        final letters = await _bundle.load(LatinJudgeConfig.asset), more = await _bundle.load(WordConfig.letters), net = await _bundle.load(WordConfig.net);
        return LatinWordJudge(LatinJudge.parse(letters), LatinJudge.parse(more), LetterNet.parse(net));
      } catch (_) {
        return null;
      }
    }());
    if (judge == null) _latin = null;
    return judge != null && judge.knows(word) ? judge : null;
  }

  /// Whether [word] has nearly as many strokes of a letter's size as letters:
  /// print, though the pen may have run on from one letter to the next.
  static bool _mostlyApart(List<GradingStroke> strokes, String word) {
    double height(GradingStroke s) => Bounds.of([for (final p in s.points) P2(p.x, p.y)])?.height ?? 0;
    final heights = [for (final s in strokes) height(s)], tallest = heights.fold(0.0, math.max);
    final letters = LatinWordJudge.lettersIn(word).length;
    return letters > 2 && heights.where((h) => h > 0.25 * tallest).length >= 0.6 * letters;
  }

  /// What [strokes] say when they are read letter by letter (null: they are
  /// joined, or cannot be read that way).
  Future<WordVerdict?> _readLatin(List<GradingStroke> strokes, String word, WordReference model, TextStyle style, String? styleKey, String? track) async {
    if (handGrading[styleKey]?.joined ?? false) return null;
    final judge = await _latinFor(word);
    if (judge == null || !_mostlyApart(strokes, word) && await _isJoined(strokes, word, model, style, styleKey)) return null;
    return judge.judge(
      [for (final s in strokes) [for (final p in s.points) P2(p.x, p.y)]],
      word,
      alphabet: (track == null ? null : alphabet?.call(track)) ?? WordConfig.plain,
    );
  }

  /// The look-alikes of [letter] in the hand [styleKey] asks for.
  List<String> _alike(String script, String? styleKey, String letter) =>
      handGrading[styleKey]?.lookalikesOf(letter) ?? lookalikes?.call(script, letter) ?? const [];

  /// How well every stretch of a joined Latin word must fit to be right.
  /// Measured on 396 right and 1980 wrong joined words: 89% and 3% pass
  /// (at 0.68: 97% and 9%), the live print judge passed 12% and 4%
  /// (`nf-pace-and-hands` D7).
  static const _joinedClear = 0.78;

  static bool isCellWord(String? script) => cellScripts.contains(script);

  static List<String> _characters(String word) => [
    for (final r in word.runes)
      if (r != 0x20) String.fromCharCode(r),
  ];

  static bool _isRtl(String word) => word.runes.any((r) => r >= 0x0590 && r <= 0x08FF);

  /// Grades [word].
  ///
  /// [track]: the track practised, where [script] is only the grading key
  /// ('hani' for both Han tracks). It decides whose stroke order counts;
  /// [script] decides the thresholds.
  Future<Assessment> grade({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String word,
    required TextStyle style,
    String? styleKey,
    String? script,
    String? track,
    bool? rtl,
    bool forReading = false,
  }) async {
    var a = isCellWord(script)
        ? await _gradeCells(strokes, frame, word, style, styleKey, script!, track)
        : await _gradeLine(strokes, frame, word, style, styleKey, script, rtl ?? _isRtl(word), track);
    if (a.otherCase.isNotEmpty && !a.highlight.hasErrors) {
      // How it is spelt, to lay over the ink.
      final cmp = WordComparison.of(strokes, frame, await renderer.renderWord(word, style, styleKey: styleKey), config.stage0For(script));
      a = a.copyWith(highlight: InkHighlight(model: cmp?.modelOnInk ?? const []));
    }
    if (!forReading) return a;
    return read(a, strokes: strokes, frame: frame, word: word, style: style, styleKey: styleKey, script: script, track: track);
  }

  /// The second look alone: [first], the plain verdict on the same ink, with
  /// `readable` judged (`r3-reading` D3). [look] bounds it: given up, [first]
  /// stands.
  Future<Assessment> read(
    Assessment first, {
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String word,
    required TextStyle style,
    String? styleKey,
    String? script,
    String? track,
    Look? look,
  }) async {
    if (first.readable || first.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) return first;
    final l = look ?? Look();
    try {
      await l.rest();
      return await _read(l, first, strokes, frame, word, style, styleKey, script, track);
    } on LookOver {
      return first.copyWith(measures: {...first.measures, 'read.over': 1});
    } finally {
      l.done();
    }
  }

  /// Whether letters of the Latin [word] are joined: some stroke is much wider
  /// than the widest letter as the model draws it, or somewhat wider while
  /// there are fewer strokes than letters (`nf-latin-words` D3).
  Future<bool> _isJoined(List<GradingStroke> strokes, String word, WordReference model, TextStyle style, String? styleKey) async {
    final letters = lettersOf(word);
    final all = Bounds.of([for (final s in strokes) for (final p in s.points) P2(p.x, p.y)]);
    if (letters.length < 2 || all == null || all.height <= 0) return false;
    final box = letterFrame(0, 0, 100);
    var widest = 0.0;
    for (final l in letters) {
      final b = (await renderer.render(l, style, box, styleKey: styleKey)).skeletonBounds;
      if (b != null) widest = math.max(widest, b.width / kGridSize * box.box.width);
    }
    final height = (model.bounds?.height ?? 0) / kWordEm * box.unit;
    if (height <= 0) return false;
    final letter = math.max(widest * all.height / height, 1e-6), wide = strokes.length < letters.length ? 1.7 : 2.2;
    return strokes.any((s) {
      final b = Bounds.of([for (final p in s.points) P2(p.x, p.y)]);
      return b != null && b.width > wide * letter;
    });
  }

  /// Completion estimate after a pen-up, from the same evidence as [grade].
  Future<CompletionEstimate> estimate({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required String word,
    required TextStyle style,
    String? styleKey,
    String? script,
    String? track,
  }) async {
    if (strokes.every((s) => s.points.isEmpty)) return CompletionEstimate.empty;
    return isCellWord(script)
        ? _estimateCells(strokes, frame, word, style, styleKey, script!, track)
        : _estimateLine(strokes, frame, word, style, styleKey, script, track);
  }

  // ------------------------------------------------------------ cells

  Future<List<RefGlyph?>> _references(String track, List<String> chars) async =>
      [for (final c in chars) await references?.call(track, c)];

  Future<Assessment> _gradeCells(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String script,
    String? track,
  ) async {
    final chars = _characters(word);
    final frames = cellFrames(frame, chars.length);
    final refs = await _references(track ?? script, chars);
    final targets = [
      for (final (i, c) in chars.indexed) await renderer.render(c, style, frames[i], styleKey: styleKey),
    ];
    final others = [
      for (final (i, c) in chars.indexed)
        [
          for (final o in _alike(script, styleKey, c))
            await renderer.render(o, style, frames[i], styleKey: styleKey),
        ],
    ];
    final pipeline = GradingPipeline(config: config);
    final profile = StyleProfile.defaultFor(script);
    List<Assessment>? best;
    List<List<int>>? split;
    double score(List<Assessment> l) => l.fold(0.0, (a, x) => a + x.scores.match + (x.legible ? 1 : 0));
    final splits = cellSplits(strokes, frame, chars.length, counts: [for (final r in refs) r?.strokes.length]);
    for (final s in script == 'hang' ? [?_bestHangul(splits, strokes, chars)] : splits) {
      final graded = [
        for (final (i, _) in chars.indexed)
          _strict(pipeline.run(
            strokes: [for (final k in s[i]) strokes[k]],
            frame: frames[i],
            target: targets[i],
            confusables: others[i],
            profile: profile,
            reference: refs[i],
          )),
      ];
      if (best == null || score(graded) > score(best)) {
        best = graded;
        split = s;
      }
      if (graded.every((a) => a.legible)) break;
    }
    if (best == null || split == null) {
      return const Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [FeedbackKeys.tooLittleInk]);
    }
    final legible = best.every((a) => a.legible);
    // The faults of the failing characters, or the notes on all of them.
    final telling = legible ? best : best.where((a) => !a.legible).toList();
    double mean(double Function(Stage0Scores) f) => best!.fold(0.0, (a, x) => a + f(x.scores)) / best.length;
    return Assessment(
      legible: legible,
      scores: Stage0Scores(
        shape: mean((s) => s.shape),
        proportion: mean((s) => s.proportion),
        position: mean((s) => s.position),
        coverage: mean((s) => s.coverage),
        extraInk: mean((s) => s.extraInk),
        iou: mean((s) => s.iou),
        match: mean((s) => s.match),
      ),
      feedbackKeys: {
        for (final a in telling) ...a.feedbackKeys,
      }.where((k) => !_placement.contains(k)).take(config.maxFeedback).toList(),
      beauty: legible ? best.fold(0.0, (a, x) => a + (x.beauty ?? 0)) / best.length : null,
      highlight: InkHighlight(
        extra: [for (final a in telling) if (!legible) ...a.highlight.extra],
        missing: [for (final a in telling) if (!legible) ...a.highlight.missing],
        strokes: [
          for (final (i, a) in best.indexed)
            for (final k in a.highlight.strokes) split[i][k],
        ]..sort(),
        model: [if (!legible) for (final a in best) ...a.highlight.model],
      ),
      detail: AssessmentDetail(
        letters: [
          for (final (i, a) in best.indexed) LetterDetail(chars[i], _lines([for (final k in split[i]) strokes[k]]), a),
        ],
      ),
      letters: [for (final a in best) a.legible],
    );
  }

  /// How the strokes are best shared out over the syllables [chars].
  static List<List<int>>? _bestHangul(List<List<List<int>>> splits, List<GradingStroke> strokes, List<String> chars) {
    if (splits.length < 2) return splits.firstOrNull;
    final left = [
      for (final s in splits) chars.indexed.fold(0.0, (a, c) => a + HangulReader.costOf(_lines([for (final k in s[c.$1]) strokes[k]]), c.$2)),
    ];
    return splits[left.indexOf(left.reduce(math.min))];
  }

  /// 三 is not a careless 二: in a character of up to three strokes, one
  /// stroke more makes another character, however well the rest fits.
  static Assessment _strict(Assessment a) {
    final o = a.order;
    if (!a.legible || o == null || o.expectedCount > 3 || o.actualCount <= o.expectedCount) return a;
    return Assessment(
      legible: false,
      scores: a.scores,
      feedbackKeys: const [FeedbackKeys.strokeCount, FeedbackKeys.extraInk],
      order: o,
      highlight: a.highlight,
      detail: a.detail,
    );
  }

  /// Where a character sits in its cell depends on the learner's spacing,
  /// which nobody asked them to match.
  static const _placement = {FeedbackKeys.moveIntoBox, FeedbackKeys.baseline};

  Future<CompletionEstimate> _estimateCells(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String script,
    String? track,
  ) async {
    final chars = _characters(word);
    final frames = cellFrames(frame, chars.length);
    final refs = await _references(track ?? script, chars);
    final estimator = CompletionEstimator(config: config);
    const incomplete = CompletionEstimate(Completeness.incomplete, missing: {MissingKeys.strokes});
    CompletionEstimate best = incomplete;
    for (final s in cellSplits(strokes, frame, chars.length, counts: [for (final r in refs) r?.strokes.length])) {
      if (s.any((c) => c.isEmpty)) continue;
      final parts = [
        for (final (i, c) in chars.indexed)
          estimator.glyph(
            strokes: [for (final k in s[i]) strokes[k]],
            frame: frames[i],
            target: refs[i] == null ? await renderer.render(c, style, frames[i], styleKey: styleKey) : null,
            reference: refs[i],
            script: script,
          ),
      ];
      if (parts.every((p) => p.completeness == Completeness.complete)) {
        return const CompletionEstimate(Completeness.complete);
      }
      if (parts.any((p) => p.completeness == Completeness.incomplete)) continue;
      best = CompletionEstimate(
        parts.any((p) => p.completeness == Completeness.overfull) ? Completeness.overfull : Completeness.plausible,
      );
    }
    return best;
  }

  // ------------------------------------------------------------ letters

  /// Judges each letter of [word] by itself; null when the strokes cannot be
  /// shared out over its letters (joined or missing ones).
  Future<_Letters?> _judgeLetters(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    bool rtl,
  ) async {
    if (!apartScripts.contains(script)) return null;
    final chars = lettersOf(word);
    if (chars.length < 2 || strokes.length < chars.length) return null;
    final ink = Bounds.of([for (final s in strokes) for (final p in s.points) P2(p.x, p.y)]);
    final model = (await renderer.renderWord(word, style, styleKey: styleKey));
    final mb = model.bounds;
    if (ink == null || mb == null || ink.height <= 0 || mb.height <= 0) return null;
    // A first guess of the size and the line, from the height of the word.
    final unit = (ink.height / mb.height * kWordEm).clamp(frame.unit * 0.4, frame.unit * 2.5);
    final baseline = ink.maxY - (mb.maxY - model.baselineY) / kWordEm * unit;
    final box = letterFrame(0, 0, unit);
    final t = config.stage0For(script);
    final targets = [for (final c in chars) await renderer.render(c, style, box, styleKey: styleKey)];
    final split = splitLetters(strokes, targets, unit: unit, baselineY: baseline, rtl: rtl, thresholds: t);
    if (split == null) return null;
    final pipeline = GradingPipeline(config: config.forLettersOf(script!));
    final profile = StyleProfile.defaultFor(script);
    return (
      split: split,
      chars: chars,
      ink: strokes,
      letters: [
        for (final (i, c) in chars.indexed)
          _thin(targets[i], pipeline.run(
            strokes: [for (final k in split.groups[i]) strokes[k]],
            frame: split.frames[i],
            target: await renderer.render(c, style, split.frames[i], styleKey: styleKey),
            confusables: [
              for (final o in lookalikes?.call(script, c) ?? const <String>[])
                if (script != 'hebr' || _canStand(o, i == chars.length - 1))
                  await renderer.render(o, style, split.frames[i], styleKey: styleKey),
            ],
            profile: profile,
          )),
      ],
    );
  }

  /// A letter that is hardly more than a stem (i í l) loses much of its match
  /// to the smallest slant: written right it reaches 0.58 to 0.70, where the
  /// others reach 0.9. Only its shape may be off for it to count: not its
  /// parts, nor a letter it resembles more.
  static const _thinMatch = 0.56, _thinAspect = 0.32;

  static Assessment _thin(ReferenceMask model, Assessment a) {
    final b = model.skeletonBounds;
    if (a.legible || b == null || b.width > _thinAspect * b.height) return a;
    if (a.confusedWith != null || a.scores.match < _thinMatch || a.feedbackKeys.any((k) => k != FeedbackKeys.shape)) return a;
    return Assessment(legible: true, scores: a.scores, feedbackKeys: const [], beauty: a.beauty);
  }

  /// Match from which a letter found in a word surely is that letter's
  /// attempt. Measured on simulated hands, even and uneven: 99% of right
  /// words pass, and fewer wrong ones than when judged as one shape only.
  static const _clearlyRead = 0.7;

  /// Hebrew's five final letters stand at the end of a word only, and their
  /// everyday forms nowhere else: ר inside a word is never taken for ך.
  static bool _canStand(String letter, bool last) =>
      last ? !'כמנפצ'.contains(letter) : !'ךםןףץ'.contains(letter);

  /// The better of [word] as spelled and without its vowel points, which
  /// grown-ups leave out.
  Future<_Letters?> _bestLetters(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    bool rtl,
  ) async {
    _Letters? best;
    double score(List<Assessment> l) => l.fold(0.0, (a, x) => a + x.scores.match + (x.legible ? 1 : 0)) / l.length;
    Future<void> judge(List<GradingStroke> ink, String w) async {
      final r = await _judgeLetters(ink, frame, w, style, styleKey, script, rtl);
      if (r != null && (best == null || score(r.letters) > score(best!.letters))) best = r;
    }

    await judge(strokes, word);
    final plain = withoutMarks(word);
    if (script == 'hebr' && plain != word) {
      await judge(strokes, plain);
      // Points written, but not quite like the font's: the letters decide.
      await judge([for (final s in strokes) if (!_isPoint(s, frame)) s], plain);
    }
    return best;
  }

  /// What the ink says of a Hebrew [word], letter by letter (`r4-hebrew` D1);
  /// null when it cannot be shared out.
  static HebrewReading? _hebrew(List<GradingStroke> strokes, GradingFrame frame, String word) {
    final plain = lettersOf(withoutMarks(word)).join();
    if (plain.length < 2) return null;
    final all = HebrewReader.read(_lines(strokes), plain), drawn = [for (final s in strokes) if (!_isPoint(s, frame)) s];
    if (plain.length == word.length || drawn.length == strokes.length) return all;
    // With vowel points: they are left aside.
    final without = HebrewReader.read(_lines(drawn), plain);
    return all == null || without != null && without.sum < all.sum ? without : all;
  }

  /// The verdict where its letters are clear: each as asked, or one another.
  Assessment? _asHebrew(HebrewReading r, _Letters? apart) {
    final taken = r.taken;
    final a = apart == null || apart.letters.length != r.letters.length ? null : _fromLetters((
      split: apart.split,
      chars: apart.chars,
      ink: apart.ink,
      letters: [
        for (final (i, l) in apart.letters.indexed)
          i == taken
              ? Assessment(
                  legible: false,
                  scores: l.scores,
                  feedbackKeys: const [FeedbackKeys.confusable],
                  confusedWith: r.letters[i].rival,
                  highlight: InkHighlight(extra: r.letters[i].ink, model: l.highlight.model),
                )
              : l.legible ? l : Assessment(legible: true, scores: l.scores, feedbackKeys: const [], beauty: l.beauty ?? l.scores.match),
      ],
    ));
    if (taken == null) return a;
    return a ??
        Assessment(
          legible: false,
          scores: Stage0Scores.zero,
          feedbackKeys: const [FeedbackKeys.confusable],
          confusedWith: r.letters[taken].rival,
          highlight: InkHighlight(extra: r.letters[taken].ink),
          letters: [for (var i = 0; i < r.letters.length; i++) i != taken],
        );
  }

  /// Small enough for a vowel point (a י is larger).
  static bool _isPoint(GradingStroke s, GradingFrame frame) {
    final b = Bounds.of([for (final p in s.points) P2(p.x, p.y)]);
    return b != null && math.max(b.width, b.height) < 0.2 * frame.unit;
  }

  static double _mean(List<Assessment> l, double Function(Stage0Scores) f) =>
      l.fold(0.0, (a, x) => a + f(x.scores)) / l.length;

  /// The word's verdict from its [letters]; the marks are on the ones that
  /// fail only.
  Assessment _fromLetters(_Letters apart) {
    final letters = apart.letters;
    final legible = letters.every((a) => a.legible);
    final off = letters.where((a) => !a.legible).toList();
    return Assessment(
      legible: legible,
      scores: Stage0Scores(
        shape: _mean(letters, (s) => s.shape),
        proportion: _mean(letters, (s) => s.proportion),
        position: _mean(letters, (s) => s.position),
        coverage: _mean(letters, (s) => s.coverage),
        extraInk: _mean(letters, (s) => s.extraInk),
        iou: _mean(letters, (s) => s.iou),
        match: _mean(letters, (s) => s.match),
      ),
      feedbackKeys: {
        for (final a in off) ...a.feedbackKeys,
      }.where((k) => !_placement.contains(k)).take(config.maxFeedback).toList(),
      confusedWith: off.length == 1 ? off.single.confusedWith : null,
      beauty: legible ? letters.fold(0.0, (a, x) => a + (x.beauty ?? 0)) / letters.length : null,
      highlight: InkHighlight(
        extra: [for (final a in off) ...a.highlight.extra],
        missing: [for (final a in off) ...a.highlight.missing],
        model: [if (!legible) for (final a in letters) ...a.highlight.model],
      ),
      detail: AssessmentDetail(
        letters: [
          for (final (i, a) in letters.indexed)
            LetterDetail(apart.chars[i], _lines([for (final k in apart.split.groups[i]) apart.ink[k]]), a),
        ],
      ),
      letters: [for (final a in letters) a.legible],
    );
  }

  // ------------------------------------------------------------ line

  Future<Assessment> _gradeLine(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    bool rtl,
    String? track,
  ) async {
    final v = script == 'latn' ? await _readLatin(strokes, word, await renderer.renderWord(word, style, styleKey: styleKey), style, styleKey, track) : null;
    final hebrew = script == 'hebr' ? _hebrew(strokes, frame, word) : null, known = HebrewReader.knows(script, styleKey);
    final a = v?.answer == WordAnswer.right ? null : await _gradeOutline(strokes, frame, word, style, styleKey, script, rtl, known ? hebrew : null);
    if (hebrew != null && !a!.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) {
      // A wrong word in block letters is no word of the other hand.
      if (!known) return a.legible && hebrew.plainlyTaken ? _asHebrew(hebrew, null)! : a;
      final b = a.legible || !hebrew.good
          ? a
          : Assessment(legible: true, scores: a.scores, feedbackKeys: const [], highlight: InkHighlight(model: a.highlight.model), detail: a.detail);
      return b.copyWith(measures: {...b.measures, ...hebrew.measures});
    }
    if (v == null) return a!.legible || a.feedbackKeys.contains(FeedbackKeys.tooLittleInk) ? a : await _inOtherCase(a, strokes, frame, word, style, styleKey, script, rtl);
    if (a != null && a.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) return a;
    // A copy of the model is right in every letter: somebody drew the model.
    // A looser fit is right only as long as its letters say nothing else.
    if (a != null && a.legible && (v.answer == WordAnswer.unsure || await _copies(a, strokes, frame, word, style, styleKey))) return a.copyWith(otherCase: v.otherCase);
    return _asRead(v, a, strokes, frame, word, style, styleKey);
  }

  static const _caseGain = 0.035;

  /// [refused], or what passes when the word is compared with itself small,
  /// with a big first letter, and all big (`r4-capitals` D4). It must fit
  /// clearly better so: a wrong letter often fits a little better by chance.
  Future<Assessment> _inOtherCase(
    Assessment refused,
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    bool rtl,
  ) async {
    Assessment? best;
    for (final w in inOtherCases(word)) {
      final a = await _gradeOutline(strokes, frame, w, style, styleKey, script, rtl);
      if (a.byEye && best == null && !refused.byEye) best = a;
      if (a.legible && a.scores.match > refused.scores.match + _caseGain && (best == null || !best.legible || a.scores.match > best.scores.match)) best = a.copyWith(otherCase: otherCases(word, w));
    }
    return best ?? refused;
  }

  /// Whether the word [a] passed follows the model closely everywhere: one
  /// wrong letter hides in the average.
  Future<bool> _copies(Assessment a, List<GradingStroke> strokes, GradingFrame frame, String word, TextStyle style, String? styleKey) async {
    if (a.scores.match < LatinJudgeConfig.copied) return false;
    if (a.letters != null) return true;
    final cmp = WordComparison.of(strokes, frame, await renderer.renderWord(word, style, styleKey: styleKey), config.stage0For('latn'));
    return cmp != null && cmp.worst >= LatinJudgeConfig.copied;
  }

  /// The assessment of a Latin word read letter by letter; [outline] is what
  /// its outline says (null when it was not asked).
  Future<Assessment> _asRead(
    WordVerdict v,
    Assessment? outline,
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
  ) async {
    final cmp = WordComparison.of(strokes, frame, await renderer.renderWord(word, style, styleKey: styleKey), config.stage0For('latn'));
    final right = v.answer == WordAnswer.right, unsure = v.answer == WordAnswer.unsure;
    final off = [for (final l in v.letters) if (!l.right) l];
    final scores = Stage0Scores(
      // How near its letters are to other people's: the outline of one font
      // says little about them.
      shape: right ? 0.7 + 0.3 * v.letters.fold(0.0, (a, l) => a + l.closeness) / v.letters.length : outline?.scores.shape ?? 0,
      proportion: cmp == null ? 0 : gaussLog(cmp.sizeRatio, 0.3) * gaussLog(cmp.aspectRatio, 0.45),
      position: cmp == null ? 0 : math.exp(-math.pow(cmp.offset.x / 0.6, 2)) * math.exp(-math.pow(cmp.offset.y / 0.3, 2)),
      coverage: cmp?.coverage ?? 0,
      extraInk: cmp?.extraInk ?? 0,
      match: right ? 0 : outline?.scores.match ?? 0,
    );
    final looks = off.length == 1 && (off.single.looksLike ?? '').isNotEmpty ? off.single.looksLike : null;
    // Which letters are off, when most are not; else what the outline finds.
    final marks = [if (off.length * 2 <= v.letters.length) for (final l in off) ...l.ink];
    final keys = <String>[
      if (looks != null) FeedbackKeys.confusable,
      if (off.any((l) => l.looksLike == LetterReading.notThere && l.ink.isNotEmpty)) FeedbackKeys.extraInk,
      if (off.any((l) => l.ink.isEmpty)) FeedbackKeys.missingParts,
      if (looks == null) ...?outline?.feedbackKeys,
    ];
    return Assessment(
      legible: right,
      scores: scores,
      feedbackKeys: right
          ? [
              if ((cmp?.sizeRatio ?? 1) < 0.7) FeedbackKeys.writeLarger,
              if ((cmp?.sizeRatio ?? 1) > 1.4) FeedbackKeys.writeSmaller,
            ]
          : unsure
          ? const []
          : keys.isEmpty
          ? const [FeedbackKeys.shape]
          : keys.toSet().take(config.maxFeedback).toList(),
      confusedWith: right || unsure ? null : looks,
      highlight: right
          ? InkHighlight.none
          : unsure
          ? InkHighlight(model: cmp?.modelOnInk ?? const [])
          : marks.isNotEmpty
          ? InkHighlight(extra: marks, model: cmp?.modelOnInk ?? const [])
          : outline?.highlight ?? InkHighlight.none,
      detail: right || unsure ? AssessmentDetail.none : AssessmentDetail(letters: [for (final l in v.letters) _asDetail(l)]),
      letters: [for (final l in v.letters) l.right],
      reading: v.letters,
      otherCase: v.otherCase,
      judge: unsure ? Assessment.eye : 'elastic',
      ownShape: right,
      measures: {..._measures(cmp), 'cost': v.cost, 'worst': v.worst, 'margin': v.margin, 'nearest': ?v.nearest, 'case': ?v.read},
    );
  }

  /// A letter of a word that was read whole, for the teacher's note.
  static LetterDetail _asDetail(LetterReading l) {
    final looks = (l.looksLike ?? '').isEmpty ? null : l.looksLike;
    return LetterDetail(
      l.letter,
      l.ink,
      Assessment(
        legible: l.right,
        scores: Stage0Scores(shape: 0, proportion: 0, position: 0, coverage: 0, extraInk: 0, match: l.right ? l.closeness : 0),
        feedbackKeys: [if (!l.right) FeedbackKeys.shape],
        confusedWith: looks,
        judge: 'elastic',
        // The word reads better with the other letter than with its own. The
        // letter is named right in 96 of 100 words only where its own is far
        // off (tool/feedback); else the note says that it is not clear.
        detail: AssessmentDetail(look: looks == null || l.closeness > 0.03 ? null : (ratio: 0, distance: 0)),
      ),
    );
  }

  /// [strokes] against [word] as the font sets it, or with its Arabic letters
  /// side by side where that is how it was written (`r4-marks` D6).
  Future<WordComparison?> _compareLine(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    Stage0Thresholds t,
  ) async {
    final c = WordComparison.of(strokes, frame, await renderer.renderWord(word, style, styleKey: styleKey), t);
    if (script != 'arab' || c == null || c.passes(t)) return c;
    final form = flatForm(word);
    if (form == word) return c;
    final flat = WordComparison.of(strokes, frame, await renderer.renderWord(form, style, styleKey: styleKey), t);
    // (The second chance must be a clear one.)
    return flat != null && flat.match > c.match + 0.05 && (!flat.passes(t) || flat.worst >= 0.75) ? flat : c;
  }

  static Map<String, Object> _measures(WordComparison? c) => c == null
      ? const {}
      : {'size': c.sizeRatio, 'drop': c.offset.y, 'outline': c.match, 'outlineWorst': c.worst};

  Future<Assessment> _gradeOutline(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    bool rtl, [
    HebrewReading? hebrew,
  ]) async {
    final apart = await _bestLetters(strokes, frame, word, style, styleKey, script, rtl);
    if (hebrew != null && (hebrew.taken != null || hebrew.good)) {
      final a = _asHebrew(hebrew, apart);
      if (a != null) return a;
    }
    if (apart != null) {
      final a = _fromLetters(apart);
      if (a.legible) return a;
    }
    final t = config.stage0For(script);
    final ref = await renderer.renderWord(word, style, styleKey: styleKey);
    final length = strokes.fold(0.0, (a, s) => a + pathLength([for (final p in s.points) P2(p.x, p.y)]));
    final cmp = length * kGridSize / math.max(1e-6, frame.box.height) < t.minInkLength
        ? null
        : await _compareLine(strokes, frame, word, style, styleKey, script, t);
    if (cmp == null) {
      return const Assessment(legible: false, scores: Stage0Scores.zero, feedbackKeys: [FeedbackKeys.tooLittleInk]);
    }
    // Seen as one shape a word can hide a wrong letter: it does not pass
    // when one letter clearly is not what was asked while the others are,
    // and that stretch of the word looks doubtful too. (Several bad ones, or
    // a good fit everywhere, rather say the strokes were shared out wrongly.)
    final off = apart?.letters.where((a) => !a.legible).toList() ?? const <Assessment>[];
    final misread = off.length == 1 && off.single.scores.match < _clearlyRead && cmp.worst < _clearlyRead;
    var passes = cmp.passes(t) && !misread && cmp.worst >= (handGrading[styleKey]?.joinedStretch ?? 0);
    String? confusedWith;
    if (passes && script != null) {
      for (final other in _lookalikeWords(script, styleKey, word)) {
        final c = await _compareLine(strokes, frame, other, style, styleKey, script, t);
        if (c != null && c.passes(t) && c.match > cmp.match + 0.02) {
          passes = false;
          confusedWith = other;
          break;
        }
      }
    }
    final proportion = gaussLog(cmp.sizeRatio, 0.3) * gaussLog(cmp.aspectRatio, 0.45);
    final position = math.exp(-math.pow(cmp.offset.x / 0.6, 2)) * math.exp(-math.pow(cmp.offset.y / 0.3, 2));
    Stage0Scores scores(double match) => Stage0Scores(
      shape: match,
      proportion: proportion,
      position: position,
      coverage: cmp.coverage,
      extraInk: cmp.extraInk,
      iou: 0,
      match: match,
    );
    // Joined up, one wrong Latin letter hides well: a word with a doubtful
    // stretch is neither right nor wrong, the learner compares it.
    if (passes && script == 'latn' && cmp.worst < _joinedClear &&
        (handGrading[styleKey]?.joined ?? false || await _isJoined(strokes, word, ref, style, styleKey))) {
      return Assessment(
        legible: false,
        scores: scores(cmp.match),
        feedbackKeys: const [],
        highlight: InkHighlight(model: cmp.modelOnInk),
        judge: Assessment.eye,
        measures: _measures(cmp),
      );
    }
    if (passes) {
      return Assessment(
        legible: true,
        scores: scores(cmp.match),
        feedbackKeys: [
          if (cmp.sizeRatio < 0.7) FeedbackKeys.writeLarger,
          if (cmp.sizeRatio > 1.4) FeedbackKeys.writeSmaller,
        ],
        detail: AssessmentDetail(marks: cmp.markPlaces),
        measures: _measures(cmp),
      );
    }

    // A confident reading of the whole word passes it, but never over dots
    // that are missing: they are what tells the letters apart.
    RecognitionResult? ctc;
    if (neural != null && script != null && neural!.canRead(script) && confusedWith == null && !misread) {
      ctc = await neural!.recognizeWord(script: script, strokes: strokes, frame: frame, expectedWord: word, rtl: rtl);
    }
    if (ctc != null && ctc.spans.isNotEmpty && ctc.spans.every((s) => s.matched) && ctc.confidence >= 0.75 &&
        cmp.dots == DotVerdict.ok) {
      return Assessment(legible: true, scores: scores(math.max(cmp.match, ctc.confidence)), feedbackKeys: const []);
    }

    // Most letters read well: say which ones do not.
    if (apart != null && apart.letters.where((a) => a.legible).length * 2 >= apart.letters.length) {
      final a = _fromLetters(apart);
      if (a.highlight.hasErrors && a.feedbackKeys.isNotEmpty) return a;
    }

    final keys = <String>[
      if (confusedWith != null) FeedbackKeys.confusable,
      if (cmp.dots != DotVerdict.ok) FeedbackKeys.confusableDots,
      if (cmp.coverage < t.minCoverage || cmp.worstCoverage < t.wordWindowCoverage) FeedbackKeys.missingParts,
      if (cmp.extraInk > t.scribbleExtraInk && cmp.coverage >= t.minCoverage)
        FeedbackKeys.scribble
      else if (cmp.extraInk > t.maxExtraInk)
        FeedbackKeys.extraInk,
      if (cmp.match < t.matchThreshold || cmp.worst < t.wordWindowMatch) FeedbackKeys.shape,
    ];
    final departures = cmp.departures(t);
    var highlight = InkHighlight(extra: departures.extra, missing: departures.missing, model: cmp.modelOnInk);
    final bad = ctc?.spans.where((s) => !s.matched).toList() ?? const <CharAlignmentSpan>[];
    if (!highlight.hasErrors || ctc != null && bad.isNotEmpty && bad.length < ctc.spans.length) {
      final spans = _inSpans(strokes, bad);
      if (spans.isNotEmpty) highlight = InkHighlight(extra: spans, model: cmp.modelOnInk);
    }
    return Assessment(
      legible: false,
      scores: scores(cmp.match),
      feedbackKeys: keys.take(config.maxFeedback).toList(),
      confusedWith: confusedWith,
      highlight: highlight,
      detail: AssessmentDetail(
        stretches: cmp.stretches(t),
        stretchCount: cmp.windows.length,
        dots: cmp.dotDetail(),
        marks: cmp.markPlaces,
        headline: script != 'deva'
            ? null
            : GradingPipeline.headlineOf(strokes, frame, await renderer.render(word, style, frame, styleKey: styleKey)),
        inkLength: totalLength(_lines(strokes)),
        modelLength: totalLength(cmp.modelOnInk),
      ),
      measures: {..._measures(cmp), 'nearest': ?confusedWith},
    );
  }

  static List<List<P2>> _lines(List<GradingStroke> strokes) => [
    for (final s in strokes) [for (final p in s.points) P2(p.x, p.y)],
  ];

  /// [word] with one letter replaced by a look-alike, at most
  /// [_maxLookalikes] of them.
  List<String> _lookalikeWords(String script, String? styleKey, String word) {
    final chars = [for (final r in word.runes) String.fromCharCode(r)];
    final out = <String>{};
    for (var i = 0; i < chars.length; i++) {
      for (final o in _alike(script, styleKey, chars[i])) {
        // Hindi writes ङ in words only joined to the next letter (गङ्गा): on its
        // own it is no rival of ड (झंडा).
        if (o == 'ङ' && chars.elementAtOrNull(i + 1) != '्') continue;
        // Their dots are counted, and nothing else tells them apart.
        if (script == 'arab' && sameBody(chars[i], o, last: i == chars.length - 1)) continue;
        if (o != chars[i]) out.add([...chars.take(i), o, ...chars.skip(i + 1)].join());
      }
    }
    return out.take(_maxLookalikes).toList();
  }

  Future<CompletionEstimate> _estimateLine(
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    String? track,
  ) async {
    final apart = await _bestLetters(strokes, frame, word, style, styleKey, script, _isRtl(word));
    if (apart != null && apart.letters.every((a) => a.legible)) {
      return const CompletionEstimate(Completeness.complete);
    }
    final t = config.stage0For(script);
    final ref = await renderer.renderWord(word, style, styleKey: styleKey);
    final cmp = await _compareLine(strokes, frame, word, style, styleKey, script, t);
    if (cmp == null) return CompletionEstimate.empty;
    // A finished word in the learner's own letters: the outline of a font
    // finds parts missing, other people's letters do not.
    if (script == 'latn' && (await _readLatin(strokes, word, ref, style, styleKey, track))?.answer == WordAnswer.right) {
      return const CompletionEstimate(Completeness.complete);
    }
    // Devanagari: the headline is a stroke of its own, often the last.
    var headline = 1.0;
    if (script == 'deva') {
      final target = await renderer.render(word, style, frame, styleKey: styleKey);
      final h = CompletionEstimator.headlineOf(target);
      if (h != null) {
        headline = CompletionEstimator.headlineCoverageOf(
          GridMapping(frame).strokes(strokes),
          h,
          referenceWidth: target.skeletonBounds!.width,
          depth: CompletionEstimator.depthOf(h, target.skeletonBounds!),
        );
      }
    }
    final missing = <String>{
      if (cmp.extent < CompletionEstimator.wordIncomplete) MissingKeys.extent,
      if (cmp.dots == DotVerdict.missing) MissingKeys.dots,
      if (headline < CompletionEstimator.headlineMin) MissingKeys.headline,
    };
    if (missing.isNotEmpty) return CompletionEstimate(Completeness.incomplete, missing: missing);
    if (cmp.passes(t) && cmp.extent >= CompletionEstimator.wordComplete) {
      return const CompletionEstimate(Completeness.complete);
    }
    if (cmp.dots == DotVerdict.extra) return const CompletionEstimate(Completeness.overfull);
    return const CompletionEstimate(Completeness.plausible);
  }

  /// The learner's ink inside the character spans the recogniser misread.
  static List<List<P2>> _inSpans(List<GradingStroke> strokes, List<CharAlignmentSpan> spans) => [
    for (final sp in spans)
      for (final s in strokes)
        for (final run in _clip(s, sp.xStart, sp.xEnd))
          if (run.length >= 2) run,
  ];

  /// The parts of [s] with x in [x0, x1].
  static List<List<P2>> _clip(GradingStroke s, double x0, double x1) {
    final out = <List<P2>>[];
    var run = <P2>[];
    for (final p in s.points) {
      if (p.x >= x0 && p.x <= x1) {
        run.add(P2(p.x, p.y));
      } else if (run.isNotEmpty) {
        out.add(run);
        run = [];
      }
    }
    if (run.isNotEmpty) out.add(run);
    return out;
  }
}
