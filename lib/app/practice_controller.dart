/// The Practice page's view model over the engines: calibration, session
/// planning, prompt cards, grading, feedback and persistence.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../content/model.dart' as content;
import '../grading/grading_core.dart';
import '../ink/model.dart';
import '../learning/learning.dart' as learning;
import 'adapters.dart';
import 'e2e.dart';
import 'real_view_models.dart' show knownLanguageNames;
import 'script_info.dart';
import 'services.dart';
import 'view_models.dart';

/// Familiar letters timed by the calibration task (copied, one per slot).
const calibrationLetters = ['a', 'n', 'd', 'm', 'e', 's'];

/// Sanity check for a calibration run: one familiar letter slower than the
/// cap is dropped; letters per minute is clamped to the plausible range.
({Duration maxLetterTime, double minLpm, double maxLpm}) calibrationLimits({required bool child}) => child
    ? (maxLetterTime: const Duration(seconds: 15), minLpm: 3, maxLpm: 60)
    : (maxLetterTime: const Duration(seconds: 8), minLpm: 10, maxLpm: 120);

/// Short red-pen notes for grader feedback keys.
String hintFor(String key, {String? confusedWith}) => switch (key) {
  FeedbackKeys.tooLittleInk => 'write a bit more',
  FeedbackKeys.scribble => 'no scribbles: slow down',
  FeedbackKeys.shape => 'look at the model again',
  FeedbackKeys.missingParts => 'a part is missing',
  FeedbackKeys.extraInk => 'extra marks',
  FeedbackKeys.confusable => confusedWith == null ? 'looks like another letter' : 'that looks like $confusedWith',
  FeedbackKeys.confusableDots => 'check the dots',
  FeedbackKeys.writeLarger => 'write it larger',
  FeedbackKeys.writeSmaller => 'write it smaller',
  FeedbackKeys.aspect => 'mind its width',
  FeedbackKeys.baseline => 'sit it on the line',
  FeedbackKeys.moveIntoBox => 'write inside the box',
  FeedbackKeys.strokeCount => 'count the strokes',
  FeedbackKeys.strokeOrder => 'stroke order: watch the demo',
  FeedbackKeys.strokeDirection => 'a stroke runs the wrong way',
  FeedbackKeys.slant => 'keep it upright',
  FeedbackKeys.fluency => 'one smooth movement',
  FeedbackKeys.smoothness => 'steadier lines',
  FeedbackKeys.widthRhythm => 'vary the pressure',
  _ => key,
};

/// Pace note for an attempt time ÷ expected time.
String? paceNoteFor(double ratio) {
  if (ratio > 1.5) return 'speed comes with practice';
  if (ratio < 0.8) return 'nice and quick';
  return null;
}

class PracticeController extends ChangeNotifier implements PracticeViewModel {
  PracticeController(this.s, {this.config = const learning.PacingConfig()}) {
    s.addListener(_servicesChanged);
    _signature = _sig();
    _syncTouch();
    _start();
  }

  final AppServices s;
  final learning.PacingConfig config;

  final InkController _known = InkController();
  final InkController _target = InkController();

  learning.SessionPlanner? _planner;
  learning.Card? _card;
  content.Item? _item;
  WordEntry? _word;
  PromptCardView? _view;
  AttemptFeedbackView? _feedback;
  Assessment? _assessment;
  int? _attemptId;
  bool? _rating;
  StrokeDemoView? _demo;
  bool _busy = false;
  int _done = 0;
  String? _pinned;
  late String _signature;

  // Placement self-report (fresh, wiped or anonymous profile).
  bool _placing = false;
  final Map<String, learning.SelfReport?> _choices = {};

  // Rounds: after [roundCards] cards the page offers "another round".
  RoundEndView? _roundEnd;
  int _roundLearned0 = 0;
  int _roundWords = 0;

  final List<learning.CalibrationSample> _calSamples = [];
  int _calIndex = 0;

  // ------------------------------------------------------------ lifecycle

  String _sig() => [...s.targets, s.profile.knownLanguages.join(','), '${s.baseline != null}'].join('|');

  void _syncTouch() {
    _known.allowTouch = s.touchWriting;
    _target.allowTouch = s.touchWriting;
  }

  void _servicesChanged() {
    _syncTouch();
    final sig = _sig();
    if (sig != _signature || (s.needsCalibration && calibration == null)) {
      _signature = sig;
      _start();
    }
    notifyListeners();
  }

  @override
  void dispose() {
    s.removeListener(_servicesChanged);
    _known.dispose();
    _target.dispose();
    super.dispose();
  }

  /// Practises only [scriptId] (null: interleave every target).
  void pin(String? scriptId) {
    _pinned = scriptId;
    _start();
    notifyListeners();
  }

  String? get pinnedScript => _pinned;

  /// The current planner card (for tests and diagnostics).
  learning.Card? get plannerCard => _card;

  bool get _child => s.profile.ageBand.name == 'child';
  learning.LearnerProfile get _learnerProfile => _child ? learning.LearnerProfile.child : learning.LearnerProfile.adult;

  /// Cards per round (adult 30, child 12).
  int get roundCards => config.roundCards(_learnerProfile);

  void _start() {
    _calSamples.clear();
    _calIndex = 0;
    _done = 0;
    _roundEnd = null;
    _clearCard();
    _planner = null;
    _placing = false;
    if (s.needsCalibration) {
      _target.startAttempt(presentedAt: s.clock());
      E2e.log('calibration shown letters=${calibrationLetters.length}');
      return;
    }
    final unplaced = s.unplacedTargets;
    if (unplaced.isNotEmpty) {
      if (_child) {
        // No self-report for children: practice finds their level.
        unawaited(s.saveProficiency([for (final t in unplaced) learning.ScriptProficiency.fromReport(t, null)]));
      } else {
        _placing = true;
        _choices.removeWhere((k, _) => !unplaced.contains(k));
        E2e.log('placement shown scripts=${unplaced.join(',')}');
        return;
      }
    }
    _newPlanner();
    _advance();
  }

  void _newPlanner() {
    final pinned = _pinned != null && s.catalog.script(_pinned!) != null ? _pinned : null;
    final scripts = pinned != null ? [pinned] : s.targets;
    if (scripts.isEmpty) return;
    final all = {...s.targets, ...scripts};
    _planner = learning.SessionPlanner(
      itemsByScript: {for (final t in all) t: s.itemsFor(t)},
      wordsByScript: {
        for (final t in all) t: [for (final w in s.wordsFor(t)) w.item],
      },
      proficiency: s.proficiency,
      states: s.states,
      targets: s.targets.isEmpty ? scripts : s.targets,
      pinnedScript: pinned,
      baseline: s.baseline ?? fallbackBaseline,
      config: config,
      now: s.clock,
      profile: _learnerProfile,
    );
    _roundLearned0 = _acquiredLetters();
    _roundWords = 0;
    unawaited(_persist(_planner!));
  }

  int _acquiredLetters() => {
    for (final t in s.targets)
      for (final i in s.itemsFor(t))
        if (s.states[i.stateKey]?.state.isAcquiredOrBetter ?? false) i.stateKey,
  }.length;

  /// Stores every state and proficiency record the planner changed.
  Future<void> _persist(learning.SessionPlanner p) async {
    for (final k in p.takeChanged()) {
      final st = p.states[k];
      if (st != null) await s.saveState(st);
    }
    final scripts = p.takeProficiencyChanged();
    if (scripts.isNotEmpty) {
      await s.saveProficiency([
        for (final sc in scripts) ?p.proficiency[sc],
      ]);
    }
  }

  // ------------------------------------------------------------ placement and rounds

  @override
  PlacementView? get placement {
    if (!_placing || s.needsCalibration) return null;
    return PlacementView(
      scripts: [
        for (final t in s.unplacedTargets)
          PlacementScriptView(
            id: t,
            name: _scriptName(t),
            sample: s.itemsFor(t).take(3).map((i) => s.catalog.item(i.id)?.glyph ?? '').join(),
            scriptCode: ScriptInfo.of(t).iso,
            choice: _choices[t],
          ),
      ],
    );
  }

  String _scriptName(String scriptId) {
    final script = s.catalog.script(scriptId);
    if (script == null) return scriptId;
    if (script.packIds.length > 1) return script.nameIn('en');
    return s.catalog.pack(script.packIds.first)?.scriptName['en'] ?? script.nameIn('en');
  }

  @override
  void choosePlacement(String scriptId, learning.SelfReport? choice) {
    _choices[scriptId] = choice;
    notifyListeners();
  }

  @override
  void startPractice() {
    if (!_placing) return;
    final records = [for (final t in s.unplacedTargets) learning.ScriptProficiency.fromReport(t, _choices[t])];
    E2e.log('placement chosen ${[for (final r in records) '${r.script}=${r.selfReport?.jsonName ?? 'none'}'].join(' ')}');
    _placing = false;
    s.saveProficiency(records).then((_) {
      _start();
      notifyListeners();
    });
  }

  @override
  RoundEndView? get roundEnd => calibration == null && placement == null ? _roundEnd : null;

  void _endRound() {
    _clearCard();
    _roundEnd = RoundEndView(
      cards: _done,
      learned: math.max(0, _acquiredLetters() - _roundLearned0),
      words: _roundWords,
    );
    E2e.log('round finished done=$_done');
  }

  @override
  void anotherRound() {
    if (_roundEnd == null) return;
    _roundEnd = null;
    _done = 0;
    _roundLearned0 = _acquiredLetters();
    _roundWords = 0;
    if (_planner == null || _planner!.isFinished) _newPlanner();
    _advance();
    notifyListeners();
  }

  /// Tests: records [c] as written (legible or not) at a quick pace and
  /// moves on, as a checked attempt followed by "next" would.
  @visibleForTesting
  void recordForTest(learning.Card c, {required bool legible}) {
    final planner = _planner!;
    planner.recordOutcome(learning.AttemptOutcome(
      itemId: c.itemId,
      script: c.script,
      level: c.assistance,
      legible: legible,
      shapeScore: 0.9,
      duration: const Duration(milliseconds: 800),
      at: s.clock(),
    ));
    unawaited(_persist(planner));
    _done++;
    if (c.isWord) _roundWords++;
    _advance();
    notifyListeners();
  }

  @override
  void dontKnow() {
    final c = _card, planner = _planner;
    if (c == null || planner == null || _busy || _feedback != null) return;
    final now = s.clock();
    planner.recordOutcome(learning.AttemptOutcome(
      itemId: c.itemId,
      script: c.script,
      level: c.assistance,
      legible: false,
      shapeScore: 0,
      duration: const Duration(seconds: 1),
      at: now,
    ));
    E2e.log('dont know ${c.script}:${c.itemId}');
    unawaited(_persist(planner));
    _done++;
    _advance();
    notifyListeners();
  }

  void _clearCard() {
    _card = null;
    _item = null;
    _word = null;
    _view = null;
    _feedback = null;
    _assessment = null;
    _attemptId = null;
    _rating = null;
    _demo = null;
  }

  void _advance() {
    final p = _planner;
    if (p == null) return _show(null);
    if (_done >= roundCards) return _endRound();
    final c = p.next();
    if (c == null) return _endRound();
    _show(c);
  }

  /// Shows [c] as the current card (tests: present any catalog item).
  @visibleForTesting
  void present(learning.Card c) {
    _show(c);
    notifyListeners();
  }

  void _show(learning.Card? c) {
    _clearCard();
    if (c != null) {
      _card = c;
      _word = c.isWord ? s.wordEntry(c.itemId) : null;
      _item = _word == null ? s.catalog.item(c.itemId) : null;
      _view = _word != null
          ? buildWordCard(c, _word!)
          : _item == null
          ? null
          : buildCard(c, _item!);
      _loadDemo(c, _item);
      E2e.log('card shown ${c.script}:${c.itemId} level=${c.assistance.name} planned=$planned');
    } else if (_planner != null) {
      E2e.log('session finished done=$_done');
    }
    final now = s.clock();
    _known.startAttempt(presentedAt: now);
    _target.startAttempt(presentedAt: now);
  }

  Future<void> _loadDemo(learning.Card c, content.Item? item) async {
    if (item == null) return;
    final sets = ScriptInfo.of(c.script).refSets;
    if (sets.isEmpty) return;
    final ref = await s.refs(item.glyph, sets);
    if (ref == null || !identical(_card, c)) return;
    _demo = StrokeDemoView(
      glyph: item.glyph,
      strokes: [
        for (final st in ref.strokes) [for (final p in st.median) Offset(p.x, p.y)],
      ],
    );
    _refStrokes = ref;
    notifyListeners();
  }

  RefGlyph? _refStrokes;

  // ------------------------------------------------------------ cards

  /// Builds the card of a word: the learner writes its sound in Latin
  /// letters, then the word in the target script (from its sound and
  /// meaning at recall; with the model at copy).
  PromptCardView buildWordCard(learning.Card c, WordEntry w) {
    final langs = s.profile.knownLanguages.isEmpty ? const ['en'] : s.profile.knownLanguages;
    String meaning = '';
    for (final l in [...langs, 'en']) {
      final m = w.meanings[l];
      if (m != null && m.isNotEmpty) {
        meaning = m;
        break;
      }
    }
    final script = s.catalog.script(c.script)!;
    final info = ScriptInfo.of(c.script);
    final style = s.modelStyle(c.script);
    final sound = w.translit.isEmpty ? meaning : w.translit;
    return PromptCardView(
      known: KnownGlyphView(glyph: sound, scriptCode: 'Latn', names: [if (meaning.isNotEmpty) meaning], exampleWord: ''),
      target: TargetGlyphView(
        glyph: w.text,
        scriptCode: info.iso,
        scriptName: _scriptName(c.script),
        name: meaning,
        transliteration: w.translit,
        exampleWord: '',
        exampleTransliteration: '',
        exampleMeaning: meaning,
        direction: script.direction == content.ScriptDirection.rtl ? TextDirection.rtl : TextDirection.ltr,
        modelFontFamily: style.fontFamily,
        squareCell: info.cjk,
      ),
      level: c.assistance,
      isWord: true,
      isProbe: c.isProbe,
    );
  }

  /// Builds the prompt card for a planner card.
  PromptCardView buildCard(learning.Card c, content.Item item) {
    final cat = s.catalog;
    final langs = s.profile.knownLanguages.isEmpty ? const ['en'] : s.profile.knownLanguages;
    final lang = langs.first;
    final iso = s.isoFor(c.itemId, c.script);
    final script = cat.script(c.script)!;
    final info = ScriptInfo.of(c.script);

    // The Latin letter the learner already knows that this one sounds like.
    content.Item? known = cat.soundAnchorOf(item) ?? cat.shapeAnchorOf(item);
    if (known == null || !known.scriptIds.contains('latn')) {
      final t = (item.translit ?? '').toLowerCase();
      final first = t.isEmpty ? 'a' : t.characters1;
      known = cat.itemsForScript('latn').where((i) => i.glyph == first).firstOrNull ?? cat.itemsForScript('latn').first;
    }
    final knownExample = known.examples.where((e) => e.lang == lang).firstOrNull ?? known.examples.firstOrNull;

    String? pick(Map<String, String> m, List<String> keys) {
      for (final k in keys) {
        if (m[k] != null && m[k]!.isNotEmpty) return m[k];
      }
      return null;
    }

    final pack = cat.pack(item.packIds.firstWhere(script.packIds.contains, orElse: () => item.packIds.first))!;
    final native = pick(item.names, [pack.lang, 'kana', if (c.script == 'hant') 'zh-Hant' else 'zh-Hans', 'he', 'ar']);
    final roman = pick(item.names, ['romanized', 'romaji', 'pinyin', 'iast', 'en']);
    final name = native == null
        ? (roman ?? item.glyph)
        : (roman == null || roman == native ? native : '$native ($roman)');
    final ex = item.examplesFor(iso).firstOrNull ?? item.examples.firstOrNull;
    final meaning = ex == null
        ? (pick(item.meanings, [...langs, 'en']) ?? pick(item.names, ['en']) ?? '')
        : (pick(ex.meanings, [...langs, 'en']) ?? '');
    final style = s.modelStyle(c.script);

    return PromptCardView(
      known: KnownGlyphView(
        glyph: known.glyph,
        scriptCode: 'Latn',
        names: [for (final l in langs) known.names[l] ?? known.glyph],
        exampleWord: knownExample?.text ?? '',
      ),
      knownScriptName: 'Latin',
      target: TargetGlyphView(
        glyph: item.glyph,
        scriptCode: iso,
        scriptName: script.packIds.length > 1 ? (pack.name['en'] ?? c.script) : (pack.scriptName['en'] ?? c.script),
        name: name,
        transliteration: item.translit ?? roman ?? '',
        exampleWord: ex?.text ?? '',
        exampleTransliteration: ex?.translit ?? ex?.reading ?? '',
        exampleMeaning: meaning,
        direction: script.direction == content.ScriptDirection.rtl ? TextDirection.rtl : TextDirection.ltr,
        modelFontFamily: style.fontFamily,
        squareCell: info.cjk,
      ),
      level: c.assistance,
      isProbe: c.isProbe,
    );
  }

  // ------------------------------------------------------------ interface

  @override
  CalibrationView? get calibration => s.needsCalibration
      ? CalibrationView(
          letter: calibrationLetters[_calIndex.clamp(0, calibrationLetters.length - 1)],
          index: _calIndex,
          total: calibrationLetters.length,
        )
      : null;

  @override
  void calibrationNext() {
    if (!s.needsCalibration) return;
    final ink = _target.inkStrokes;
    if (ink.isEmpty) return; // write the letter first
    _calSamples.add(learning.CalibrationSample(strokes: ink.length, duration: writingTime(ink)));
    _calIndex++;
    E2e.log('calibration letter done $_calIndex/${calibrationLetters.length}');
    _target.startAttempt(presentedAt: s.clock());
    if (_calIndex >= calibrationLetters.length) {
      final lim = calibrationLimits(child: s.profile.ageBand.name == 'child');
      final r = learning.Baseline.calibrate(
        samples: _calSamples,
        measuredAt: s.clock(),
        maxLetterTime: lim.maxLetterTime,
        minLpm: lim.minLpm,
        maxLpm: lim.maxLpm,
      );
      final b = r.baseline;
      _calIndex = 0;
      _calSamples.clear();
      // Notifies: the session starts.
      s
          .saveBaseline(b, unusual: r.unusual)
          .then(
            (_) => E2e.log(
              'calibration stored lpm=${b.lettersPerMinute.toStringAsFixed(1)} sps=${b.secondsPerStroke.toStringAsFixed(2)}'
              '${r.unusual ? ' unusual raw=${r.raw.lettersPerMinute.toStringAsFixed(1)} dropped=${r.discarded}' : ''}',
            ),
          );
      return;
    }
    notifyListeners();
  }

  @override
  InkController inkFor(PracticeSlot slot) => slot == PracticeSlot.known ? _known : _target;

  @override
  PromptCardView? get card => calibration == null && placement == null && _roundEnd == null ? _view : null;

  @override
  AttemptFeedbackView? get feedback => _feedback;

  @override
  StrokeDemoView? get demo => _demo;

  @override
  bool get busy => _busy;

  @override
  bool? get rating => _rating;

  @override
  int get done => _done;

  /// The round's length: the queue never runs dry, so a round is a fixed
  /// number of cards, then "another round".
  @override
  int get planned => _planner == null ? 0 : roundCards;

  @override
  void submit() {
    unawaited(submitAttempt());
  }

  /// Grades the target slot, records the outcome and the attempt.
  Future<void> submitAttempt() async {
    final c = _card, item = _item, word = _word, planner = _planner;
    if (c == null || (item == null && word == null) || planner == null || _busy || _feedback != null && _assessment != null) return;
    final ink = _target.inkStrokes;
    if (ink.isEmpty) {
      _feedback = const AttemptFeedbackView(legible: false, hints: ['write it in box 2 first']);
      _assessment = null;
      notifyListeners();
      return;
    }
    _busy = true;
    notifyListeners();
    try {
      final info = ScriptInfo.of(c.script);
      final style = s.modelStyle(c.script);
      final frame = _target.frame ?? LessonFrame.fitted(_target.surfaceWidth, _target.surfaceHeight);
      // A word is graded as one shape against the font rendering of the
      // whole word (design D12): no confusables, no stroke order.
      final glyph = item?.glyph ?? word!.text;
      final confusables = item == null
          ? const <String>[]
          : <String>[
              for (final x in s.catalog.confusablesOf(item)) x.glyph,
              ?s.catalog.falseFriendOf(item)?.glyph,
            ];
      final ref = item != null && _refStrokes?.glyph == item.glyph ? _refStrokes : null;
      final a = word != null
          ? await s.gradeWord(
              strokes: gradingStrokes(ink),
              frame: gradingFrame(frame),
              word: glyph,
              style: TextStyle(fontFamily: style.fontFamily, fontSize: frame.unit),
              styleKey: style.id,
              script: StyleProfile.defaultFor(info.gradingKey).script,
            )
          : await s.grade(
              strokes: gradingStrokes(ink),
              frame: gradingFrame(frame),
              glyph: glyph,
              style: TextStyle(fontFamily: style.fontFamily, fontSize: frame.unit),
              confusables: confusables,
              styleKey: style.id,
              profile: StyleProfile.defaultFor(info.gradingKey),
              reference: ref,
            );
      if (!identical(c, _card)) return;
      final now = s.clock();
      final duration = writingTime(ink);
      final outcome = attemptOutcome(
        a,
        itemId: c.itemId,
        script: c.script,
        level: c.assistance,
        duration: duration,
        at: now,
      );
      final updated = planner.recordOutcome(outcome);
      final expected = updated.recent.isEmpty ? null : updated.recent.last.expected;
      final ratio = expected == null || expected.inMicroseconds <= 0
          ? null
          : duration.inMicroseconds / expected.inMicroseconds;
      final keys = [
        for (final k in a.feedbackKeys)
          if (s.calligraphyFeedback || !k.startsWith('grading.quality.')) k,
      ];
      _assessment = a;
      _feedback = AttemptFeedbackView(
        legible: a.legible,
        hints: [for (final k in keys.take(2)) hintFor(k, confusedWith: a.confusedWith)],
        paceRatio: ratio,
        paceNote: ratio == null ? null : paceNoteFor(ratio),
      );
      _done++;
      if (c.isWord) _roundWords++;
      E2e.log('attempt graded legible=${a.legible} ${c.script}:${c.itemId}');
      notifyListeners();
      await _persist(planner);
      final attempt = _target.toAttempt(
        id: '${planner.sessionId}-$_done',
        itemId: c.itemId,
        script: c.script,
        styleId: style.id,
        assistance: c.assistance,
        frame: frame,
      );
      _attemptId = await s.addAttempt(
        storedAttempt(
          attempt,
          itemId: updated.key,
          extraMeta: {
            'session': planner.sessionId,
            'durationMs': duration.inMilliseconds,
            if (expected != null) 'expectedMs': expected.inMilliseconds,
            'assessment': a.toJson(),
          },
        ),
      );
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void next() {
    _done = _feedback == null || _assessment == null ? _done + 1 : _done;
    _advance();
    notifyListeners();
  }

  @override
  void rate(bool? up) {
    _rating = up;
    final a = _assessment;
    if (a != null) s.rateAttempt(_attemptId, a, up);
    notifyListeners();
  }

  @override
  List<StyleSampleView> get styles {
    final c = _card;
    if (c == null || _view == null) return const [];
    // Recall: the samples would show the answer before it is written.
    if (_view!.hidesModel && _feedback == null) return const [];
    final t = _view!.target;
    return [
      for (final st in ScriptInfo.of(c.script).styles)
        StyleSampleView(
          id: st.id,
          name: st.name,
          sample: t.glyph,
          scriptCode: t.scriptCode,
          fontFamily: st.fontFamily,
          vote: s.styleVoteState[st.id],
        ),
    ];
  }

  @override
  void vote(String styleId, bool? up) async {
    await s.voteStyle(styleId, up);
    final c = _card, item = _item;
    if (c != null && item != null) _view = buildCard(c, item);
    notifyListeners();
  }
}

extension on String {
  /// First user-perceived letter (good enough for Latin transliterations).
  String get characters1 => String.fromCharCode(runes.first);
}

/// Known-language display name (for the card's names line).
String knownLanguageName(String code) => knownLanguageNames[code]?.$1 ?? code;
