/// The Practice page's view model over the engines: session
/// planning, prompt cards, grading, feedback and persistence.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart' as pkg_clock;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../audio/audio.dart';
import '../bench/bench_file.dart' show BenchRecord, Said;
import '../content/enrichment.dart' as enrich;
import '../content/explain.dart';
import '../content/language.dart';
import '../content/model.dart' as content;
import '../grading/grading_core.dart';
import '../ink/model.dart';
import '../learning/learning.dart' as learning;
import '../scribbles/scribble_controller.dart';
import 'adapters.dart';
import 'arabic_joining.dart';
import 'ask_name.dart';
import 'case_reason.dart';
import 'demo_loader.dart';
import 'e2e.dart';
import 'help_credit.dart';
import 'hint_sequence.dart';
import 'nearness.dart';
import 'practice_variety.dart';
import 'reading_margin.dart';
import 'remarks.dart';
import 'rewards.dart';
import 'rivals.dart';
import 'script_info.dart';
import 'section.dart' show PracticeLeaf;
import 'services.dart';
import 'teacher_feedback.dart';
import 'view_models.dart';

export 'teacher_feedback.dart';

/// Longest pause between strokes of [strokes] (null: fewer than two).
Duration? longestPause(List<InkStroke> strokes) {
  final s = [...strokes]..sort((a, b) => a.downT.compareTo(b.downT));
  Duration? best;
  for (var i = 1; i < s.length; i++) {
    final g = Duration(microseconds: s[i].downT - s[i - 1].upT);
    if (best == null || g > best) best = g;
  }
  return best;
}

/// Adaptive post-verdict settle pause before auto-advancing on a legible
/// attempt (fluid-practice-flow spec, "Fluency-scaled auto-advance").
Duration autoAdvanceDelay({
  required learning.MasteryState state,
  required double? paceRatio,
}) {
  if (state == learning.MasteryState.fluent && (paceRatio == null || paceRatio <= 1.0)) {
    return const Duration(milliseconds: 220);
  }
  if (state == learning.MasteryState.mastered && (paceRatio == null || paceRatio <= 1.2)) {
    return const Duration(milliseconds: 360);
  }
  if (paceRatio != null && paceRatio > 1.5) return const Duration(milliseconds: 900);
  if (!state.isAcquiredOrBetter) return const Duration(milliseconds: 750);
  if (paceRatio != null && paceRatio <= 1.0) return const Duration(milliseconds: 550);
  return const Duration(milliseconds: 700);
}

/// Pace note for an attempt time ÷ expected time.
String? paceNoteFor(double ratio) {
  if (ratio > 1.5) return 'speed comes with practice';
  if (ratio < 0.8) return 'nice and quick';
  return null;
}

class PracticeController extends ChangeNotifier implements PracticeViewModel {
  PracticeController(this.s, {this.config = const learning.PacingConfig(), DateTime Function()? checkClock})
    : _checkClock = checkClock ?? pkg_clock.clock.now {
    s.addListener(_servicesChanged);
    _signature = _sig();
    _syncTouch();
    _known.onFirstPen = _lockToPen;
    _target.onFirstPen = _lockToPen;
    _target.onEvent = _targetEvent;
    _known.onEvent = _knownEvent;
    hint
      ..prefs = (() => s.hintPrefs)
      ..onHelp = () {
        _detector.helpShown();
        _reschedule();
        notifyListeners();
      };
    _start();
  }

  final AppServices s;
  final learning.PacingConfig config;

  /// Times automatic checks (package:clock, so widget tests' fake time
  /// drives both the timers and the detector).
  final DateTime Function() _checkClock;
  late final CompletionDetector _detector = CompletionDetector(clock: _checkClock);
  Timer? _timer;
  Timer? _autoAdvanceTimer;
  int _estimateSeq = 0;
  double _velocityFactor = 1.0;

  /// True while TTS is speaking a completion word/sample (Group 4 sets this).
  bool _audioSpeaking = false;
  bool _advanceAfterAudio = false;

  /// The card whose completion audio is playing: it is heard to its end even
  /// when the next card is already there.
  learning.Card? _audioCard;
  DateTime? _autoAdvanceEarliest;
  bool _hintRevealed = false;

  @override
  final HintSequence hint = HintSequence(
    // Time to look at the whole model before its strokes come (`r4-ink` D3).
    config: const learning.HintTimingConfig(fullBase: 2.5, fullBaseNew: 2, fullMax: 8),
  );

  late final Rewards _rewards = Rewards(s);
  RewardView? _reward;

  @override
  RewardView? get reward => _feedback == null ? null : _reward;

  @override
  bool get fire => _rewards.fire;

  @override
  late final ScribbleController scribbles = ScribbleController(
    s,
    planner: () => _planner,
    card: _target,
    confusables: (item, hand) => confusablesOf(s.catalog, item, hand),
    competitors: (track, item) => competitorsOf(s.catalog, track, item),
  );

  @override
  PracticeLeaf get openLeaf => s.openLeaf;

  @override
  void noteLeaf(PracticeLeaf leaf) => unawaited(s.saveOpenLeaf(leaf));

  @override
  Object? setting(String key) => s.profile.settings[key];

  @override
  void setSetting(String key, Object? value) => unawaited(s.setSetting(key, value));

  /// A card has just opened: its help and its rewards start.
  void _opened(learning.Card c) {
    hint
      ..start(_hintInputs(c))
      ..setShown(_cardShown);
    _rewards.cardShown();
    _remarkFor(c);
  }

  HintInputs _hintInputs(learning.Card c) {
    final li = _learningItem(c);
    final text = _item?.glyph ?? _word?.text ?? '';
    final info = ScriptInfo.of(c.script);
    // How often each character was legible without help, of its last five.
    double known(String key) {
      final tries = [
        for (final r in (_planner?.stateOf(key) ?? s.states[key])?.recent ?? const <learning.AttemptRecord>[])
          if (r.level == learning.Assistance.recall) r.legible,
      ];
      final last = tries.skip(math.max(0, tries.length - 5)).toList();
      return last.isEmpty ? 0.5 : last.where((l) => l).length / last.length;
    }

    final keys = c.isWord && li != null ? li.components : [_keyOf(c)];
    return HintInputs(
      state: _stateOf(c),
      strokes: li?.strokeCount ?? 2,
      characters: text.runes.length,
      known: keys.isEmpty ? 0.5 : keys.map(known).reduce((a, b) => a + b) / keys.length,
      fullShown: _itemState(c)?.fullShown ?? 0,
      patience: s.handReader.patience,
      rtl: _view?.target.direction == TextDirection.rtl,
      square: info.cjk,
      byItself: c.purpose != learning.CardPurpose.claim && c.reads == null,
    );
  }

  @override
  bool get canSkip {
    final c = _card;
    return c != null &&
        _feedback == null &&
        !_busy &&
        _activeMorphLine == null &&
        _activeClozeScene == null &&
        _stripTargets == null &&
        (_planner?.canSkip(c) ?? false);
  }

  @override
  void claimKnown() {
    if (!canSkip || _card!.purpose == learning.CardPurpose.claim) return;
    E2e.log('card claimed ${_card!.itemId}');
    _show(_planner!.claimKnown());
    notifyListeners();
  }

  @override
  void notNow() {
    if (!canSkip) return;
    E2e.log('card put off ${_card!.itemId}');
    _planner!.notNow();
    _advance();
    notifyListeners();
  }

  // ------------------------------------------------------------ two hands

  ScriptStyle _styleOf(learning.Card c) => s.modelStyle(c.script, hand: c.hand);

  /// Whether the card before this one asked for another hand.
  bool _handChanged = false;

  @override
  bool get canSwitchHand {
    final c = _card;
    if (c == null || _feedback != null || _busy || c.reads != null) return false;
    if (_activeMorphLine != null || _activeClozeScene != null || _stripTargets != null) return false;
    return _planner?.canSwitchHand(c) ?? false;
  }

  @override
  void switchHand() {
    if (!canSwitchHand) return;
    final before = _card!;
    final second = before.hand == null;
    final c = _planner!.switchHand(second ? ScriptInfo.of(before.script).secondHand!.id : null);
    // The cards after it too, until the learner taps again.
    final choice = second ? learning.HandChoice.second : learning.HandChoice.first;
    _planner!.chooseHand(before.script, choice);
    unawaited(s.setHandChoice(before.script, choice));
    E2e.log('card hand ${c.hand ?? 'first'} ${c.script}:${c.itemId} level=${c.assistance.name}');
    // The ink stays; only what it is compared with changes.
    _estimateSeq++;
    _strokeHint = null;
    _demo = null;
    _refStrokes = null;
    _firstExpected = null;
    _handChanged = true;
    _card = c;
    _view = _word != null ? buildWordCard(c, _word!) : buildCard(c, _item!);
    _loadDemo(c);
    _configureDetector(c);
    hint.start(_hintInputs(c));
    notifyListeners();
  }

  @override
  void cannotRead() {
    final c = _card, planner = _planner;
    if (c == null || planner == null || c.reads == null || _feedback != null || _busy) return;
    planner.couldNotRead(learning.AttemptOutcome(
      itemId: c.itemId,
      script: c.script,
      level: c.assistance,
      legible: false,
      shapeScore: 0,
      duration: const Duration(seconds: 1),
      at: s.clock(),
    ));
    _timer?.cancel();
    _estimateSeq++;
    _firstRecorded = true;
    _feedback = const AttemptFeedbackView(
      legible: false,
      verdictTone: FeedbackTone.maybe,
      hints: [FeedbackNote('now you have seen it: it comes back soon', FeedbackTone.maybe)],
    );
    _done++;
    _log(c);
    unawaited(_persist(planner));
    notifyListeners();
  }

  HandTagView? _handTag(learning.Card c, String text) {
    final hand = s.secondHandOf(c.script);
    if (hand == null || !(_planner?.hasTwoHands(c) ?? false)) return null;
    final second = c.hand != null;
    final st = _stateOf(c);
    final fresh = second && !c.isWord && c.assistance != learning.Assistance.recall &&
        st != learning.MasteryState.mastered && hand.shapeOf(text) != learning.HandShape.same &&
        s.states.containsKey(_learningItem(c)?.stateKey);
    // Letters to recognise the hand by, never the one asked for.
    final sample = {for (final l in '${hand.sample}${hand.fresh}'.split('')) if (!text.contains(l)) l}.take(2).join();
    return HandTagView(
      name: second ? hand.name : hand.firstName,
      otherName: second ? hand.firstName : hand.name,
      sample: sample,
      fontFamily: _styleOf(c).fontFamily,
      twinFont: fresh || c.reads != null ? s.modelStyle(c.script).fontFamily : null,
      twinGlyph: text,
      twinName: hand.firstName,
      changed: _handChanged,
      second: second,
    );
  }

  ReadingGlossView? _activeMarginGloss;
  enrich.MorphLine? _activeMorphLine;
  int _morphStepIndex = 0;
  enrich.ClozeScene? _activeClozeScene;
  int _clozeBlankIndex = 0;
  List<String>? _stripTargets;
  List<bool?> _stripResults = [];
  int _stripActiveIndex = 0;
  String _stripTitle = '';

  /// The verdict is shown; recording waits for the grace window.
  Future<void> Function()? _pendingRecord;

  /// The verdict in [_pendingRecord] was asked by the clock, over writing that
  /// was not finished.
  bool _pendingUnfinished = false;

  /// The record a pen-down in the grace dropped. If that stroke rubs ink out,
  /// the learner answers the verdict, so it counts (`r2-card` D7).
  Future<void> Function()? _answered;

  /// The card was about to turn when the pen came down.
  bool _turnWaits = false;
  double? _turnPace;

  /// Expected time of the card's first attempt (retries reuse it).
  Duration? _firstExpected;
  bool _firstRecorded = false;

  /// The ink of this card was joined writing that only the eye can compare.
  bool _byEye = false;
  StrokeHintView? _strokeHint;

  final InkController _known = InkController();
  final InkController _target = InkController();

  learning.SessionPlanner? _planner;
  learning.Card? _card;
  content.Item? _item;
  WordEntry? _word;
  PromptCardView? _view;
  AttemptFeedbackView? _feedback;

  /// What the teacher said last of each item.
  final _notes = NoteMemory();

  /// The item whose refusal was counted and may still be reopened.
  String? _counted;

  /// The check that is being rewritten, its ink, and what is shown of it.
  (AttemptFeedbackView, List<InkStroke>)? _keptFrom;
  Set<int> _keptGone = const {};
  bool _keptEmpty = false;
  AttemptFeedbackView? _kept;

  @override
  AttemptFeedbackView? get keptFeedback => _feedback == null ? _kept : null;

  /// The ink of the verdict on the page.
  List<InkStroke> _checkedInk = const [];

  /// The attempt is open again: the verdict goes, its sentence stays until the
  /// next check.
  void _openAgain() {
    final fb = _feedback;
    if (fb != null && _assessment != null) {
      _keptFrom = (fb, _checkedInk);
      _keptGone = const {};
      _keptEmpty = false;
      _kept = fb.whileRewriting();
    }
    _feedback = null;
    _assessment = null;
    _rating = null;
    _unmarkRubbedOut();
  }

  /// Marks go with the strokes they lie on. The view stays the same object as
  /// long as nothing of it changes, so that nothing is drawn again.
  void _unmarkRubbedOut() {
    final from = _keptFrom;
    if (from == null || _kept == null) return;
    final now = _target.inkStrokes.toSet();
    final gone = {for (final (i, s) in from.$2.indexed) if (!now.contains(s)) i};
    final empty = now.isEmpty;
    // What was rubbed out does not come back with new ink.
    if (_keptGone.containsAll(gone) && (!empty || _keptEmpty)) return;
    _keptGone = _keptGone.union(gone);
    _keptEmpty = _keptEmpty || empty;
    _kept = from.$1.whileRewriting(gone: _keptGone, empty: _keptEmpty);
  }

  void _forgetKept() {
    _keptFrom = null;
    _kept = null;
  }

  // ------------------------------------------------ remarks, and the learner's word

  Remark? _remark;
  int _cardsSinceRemark = 1;
  String? _lastRemark;

  @override
  Remark? get remark => _remark;

  Set<String> get _seenRemarks => {
    if (s.profile.settings['remarks'] case final List l) ...l.cast<String>(),
  };

  void _saw(Remark r) {
    _lastRemark = r.id;
    _cardsSinceRemark = 0;
    if (_seenRemarks.contains(r.id)) return;
    unawaited(s.setSetting('remarks', [..._seenRemarks, r.id]));
  }

  /// The remark for the card that opens, met for the first time: where the
  /// model is there to look at, and not on every card.
  void _remarkFor(learning.Card c) {
    _remark = null;
    final text = _item?.glyph ?? _word?.text;
    final rested = ++_cardsSinceRemark > 2;
    if (text == null || !rested || c.reads != null || c.isProbe || _view!.hidesModel || c.purpose == learning.CardPurpose.claim) return;
    final r = firstRemark(script: ScriptInfo.of(c.script).gradingKey, track: c.script, text: text, hand: c.hand, seen: _seenRemarks);
    if (r == null) return;
    _remark = r;
    _saw(r);
  }

  @override
  void writeOver() {
    if (_card == null || _busy) return;
    startOverShape();
    if (hint.canTap) hint.tap();
  }

  BenchRecord? _refused;
  bool _disputed = false;

  @override
  bool get canDispute => _refused != null && _feedback != null && !_disputed;

  @override
  bool get disputed => _disputed && _feedback != null;

  @override
  void dispute() {
    final r = _refused;
    if (r == null || !canDispute) return;
    _disputed = true;
    _cancelAutoAdvance();
    unawaited(s.disputes.add(r));
    notifyListeners();
  }
  Assessment? _assessment;
  int? _attemptId;
  bool? _rating;
  StrokeDemoView? _demo;
  bool _cwcCovered = false;
  bool _busy = false;

  /// Checks begun: only the newest may answer.
  int _checks = 0;
  int _done = 0;
  late String _signature;

  // Rounds: after [roundCards] cards the page offers "another round".
  RoundEndView? _roundEnd;
  Set<String> _roundKnown = {};
  int _roundWords = 0;

  // The run (the practice's first page and its overview): rounds so far
  // and a tally of every card written since the run started.
  int _round = 1;
  final List<_RunEntry> _runLog = [];

  /// False while the learner looks at another page: automatic checks wait.
  bool _cardShown = true;

  // ------------------------------------------------------------ lifecycle

  String _sig() => ['${s.erasures}', ...s.targets, s.profile.knownLanguages.join(',')].join('|');

  // A service notification (including noteInput on the first stroke) must
  // never undo automatic palm rejection. Only an explicit toggle may do so.
  bool? _touchPreference;

  void _lockToPen() {
    _known.onFirstPen = _target.onFirstPen = null;
    _known.notePen();
    _target.notePen();
    for (final ink in [_known, _target]) {
      if (ink.activeStroke?.kind == InkPointerKind.touch) ink.cancelStroke();
    }
    notifyListeners();
  }

  void _syncTouch() {
    if (_touchPreference == s.touchWriting) return;
    _touchPreference = s.touchWriting;
    _known.allowTouch = s.touchWriting;
    _target.allowTouch = s.touchWriting;
  }

  void _servicesChanged() {
    _syncTouch();
    _detector
      ..auto = s.autoCheck
      ..pace = s.checkPace;
    final sig = _sig();
    if (sig != _signature) {
      _signature = sig;
      _start();
    } else if (_planner case final p?) {
      // The hand to show changes from the next card on.
      for (final t in s.targets) {
        if (s.secondHandOf(t) == null) continue;
        if (!p.hasSecondHand(t)) p.addHand(t, s.handSpec(t)!);
        p.chooseHand(t, s.handChoice(t));
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
    s.speechScheduler.cancel();
    _target.onEvent = null;
    _known.onEvent = null;
    s.removeListener(_servicesChanged);
    scribbles.dispose();
    hint.dispose();
    _known.dispose();
    _target.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------ focus

  /// A quick review is running: one round, then the stored mode again.
  bool _reviewing = false;

  learning.PracticeFocus get _focus =>
      _reviewing ? s.practiceFocus.withMode(learning.PracticeMode.review) : s.practiceFocus;

  bool get _choosesModes => _learnerProfile != learning.LearnerProfile.child;

  @override
  FocusView get focus {
    final f = _planner?.focus ?? _focus;
    final p = _planner;
    return FocusView(
      mode: f.mode,
      languages: [
        for (final t in s.targets) FocusLanguageView(id: t, name: _scriptName(t), on: f.scripts.contains(t), beta: s.isBeta(t)),
      ],
      closed: {
        if (p == null || !p.offers(learning.PracticeMode.words)) learning.PracticeMode.words: 'after three letters',
        if (p == null || !p.offers(learning.PracticeMode.review)) learning.PracticeMode.review: 'nothing learned yet',
      },
      offersModes: _choosesModes,
    );
  }

  @override
  void setMode(learning.PracticeMode mode) {
    if (!_choosesModes || mode == _focus.mode && _roundEnd == null || focus.closed.containsKey(mode)) return;
    final review = mode == learning.PracticeMode.review;
    if (review && !_reviewing && _done > 0 && _roundEnd == null) {
      // The round so far stays in the run's tally.
      _done = 0;
      _round++;
      _newRound();
    }
    if (review != _reviewing) {
      _reviewing = review;
      _planner?.startRound(math.max(1, roundCards - _done));
    }
    if (!review) unawaited(s.savePracticeFocus(s.practiceFocus.withMode(mode)));
    _focusChanged();
  }

  @override
  void toggleLanguage(String scriptId) {
    final now = s.practiceFocus.scripts.intersection(s.targets.toSet());
    final f = learning.PracticeFocus(mode: s.practiceFocus.mode, scripts: now).withScript(scriptId, !now.contains(scriptId));
    _setLanguages(f.scripts.length >= s.targets.length ? f.allScripts() : f);
  }

  @override
  void allLanguages() => _setLanguages(s.practiceFocus.allScripts());

  void _setLanguages(learning.PracticeFocus f) {
    unawaited(s.savePracticeFocus(f));
    _focusChanged();
  }

  /// The planner goes on with the new focus: its limits, what was set aside
  /// and the tally stay. A card already written on stays too; an untouched
  /// one that does not fit goes back ungraded.
  void _focusChanged() {
    final p = _planner;
    E2e.log('focus $_focus');
    if (p == null) return notifyListeners();
    p.focus = _focus;
    if (_roundEnd != null) return anotherRound();
    final c = _card;
    if (c != null && _untouched && !p.admits(c)) {
      p.release();
      _advance();
    }
    notifyListeners();
  }

  /// Nothing was written on the open card, and it is the planner's.
  bool get _untouched =>
      _feedback == null &&
      !_busy &&
      !_firstRecorded &&
      _target.inkStrokes.isEmpty &&
      _target.activeStroke == null &&
      _activeMorphLine == null &&
      _activeClozeScene == null &&
      _stripTargets == null &&
      identical(_planner?.issued.lastOrNull, _card);

  /// The current planner card (for tests and diagnostics).
  learning.Card? get plannerCard => _card;

  learning.LearnerProfile get _learnerProfile => s.learnerProfile;

  /// Cards per round (adult 30, child 12).
  int get roundCards => _reviewing ? config.reviewRoundCards : config.roundCards(_learnerProfile);
  final _mixSeen = <String>{};
  learning.Card? _requestedCard;

  learning.Card? _related() {
    final current = _card;
    if (current == null || card == null || _busy || _activeMorphLine != null ||
        _activeClozeScene != null || _stripTargets != null) {
      return null;
    }
    return pickRelated(s, _runScripts, current, _word, _mixSeen);
  }

  @override
  bool get canGoAcross => _related() != null;

  @override
  void goAcross() {
    final choice = _related();
    if (choice == null) return;
    _requestedCard = choice;
    // Even a blank card must be attempted before the requested one.
    if (_assessment != null) next();
  }

  void _start() {
    _mixSeen.clear();
    _requestedCard = null;
    _done = 0;
    _round = 1;
    _runLog.clear();
    _roundEnd = null;
    _reviewing = false;
    _clearCard();
    _planner = null;
    // Someone who understands a language in these letters can write them: no
    // question, words from the first card, or outside Latin a short probe
    // that begins with words. Children start guided everywhere.
    final guided = config.startsGuided(_learnerProfile);
    final writes = guided ? const <String>[] : s.unplacedTargets.where((t) => s.nearnessOf(t).sameScript).toList();
    if (writes.isNotEmpty) {
      unawaited(s.saveProficiency([
        for (final t in writes) learning.ScriptProficiency.fromReport(t, learning.SelfReport.fluent),
      ]));
    }
    final unplaced = s.unplacedTargets;
    if (unplaced.isNotEmpty) {
      // Guided writing first; how the letters are written tells the rest.
      unawaited(s.saveProficiency([
        for (final t in unplaced) learning.ScriptProficiency.fromReport(t, learning.SelfReport.never),
      ]));
    }
    _newPlanner();
    _advance();
  }

  void _newPlanner({bool midRound = false}) {
    final all = s.targets;
    if (all.isEmpty) return;
    final confusables = <String, List<String>>{};
    for (final t in all) {
      for (final it in s.catalog.itemsForScript(t)) {
        final peers = <String>[...it.confusables, if (it.falseFriendOf != null) it.falseFriendOf!];
        if (peers.isNotEmpty) confusables[it.id] = peers;
      }
    }
    _planner = learning.SessionPlanner(
      itemsByScript: {for (final t in all) t: s.itemsFor(t)},
      wordsByScript: {
        for (final t in all) t: [for (final w in s.wordsFor(t)) w.item],
      },
      proficiency: s.proficiency,
      states: s.states,
      targets: all,
      baseline: _reads ? s.plainBaseline : s.baseline,
      reader: _reads ? s.handReader : null,
      nearness: {for (final t in all) t: s.nearnessOf(t)},
      config: config,
      now: s.clock,
      profile: _learnerProfile,
      focus: _focus,
      director: _director,
      audioEnabled: !s.ttsMuted,
      silentScripts: {for (final t in all) if (!s.hasVoice(t)) t},
      confusablesByItem: confusables,
      hands: {for (final t in all) t: ?s.handSpec(t)},
      squareScripts: {for (final t in all) if (ScriptInfo.of(t).cjk) t},
      heat: midRound ? _planner?.heat : null,
    );
    midRound ? _planner!.startRound(math.max(1, roundCards - _done), goesOn: true) : _newRound();
    unawaited(_persist(_planner!));
    unawaited(_moreWords(all));
  }

  /// The words of the Scribbles sentences join once they are read.
  Future<void> _moreWords(List<String> tracks) async {
    for (final t in tracks) {
      if (await s.loadSentenceWords(t)) _planner?.addWords(t, [for (final w in s.wordsFor(t)) w.item]);
    }
  }

  /// The app reads the learner's hand to choose letters and their pace. For
  /// a child it only learns the pace.
  bool get _reads => _learnerProfile != learning.LearnerProfile.child;

  /// Paces the cards inside a round (none for a child).
  late final learning.Director? _director = _learnerProfile == learning.LearnerProfile.child ? null : learning.Director();

  void _newRound() {
    _planner?.startRound(roundCards);
    _rewards.roundStarted();
    _roundKnown = _acquiredLetters();
    _roundWords = 0;
  }

  Set<String> _acquiredLetters([Map<String, learning.ItemState>? states]) => {
    for (final t in s.targets)
      for (final i in s.itemsFor(t))
        if ((states ??= s.knownStates)[i.stateKey]?.state.isAcquiredOrBetter ?? false) i.stateKey,
  };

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
    await s.saveHandReader();
  }

  // ------------------------------------------------------------ rounds

  String _scriptName(String scriptId) {
    final script = s.catalog.trackOrScript(scriptId);
    if (script == null) return scriptId;
    if (script.packIds.length > 1 || _latinTrack(scriptId)) return s.nameOf(script.name, scriptId);
    return s.nameOf(s.catalog.pack(script.packIds.first)?.scriptName ?? script.name, scriptId);
  }

  /// The track writes in Latin letters: the learner sees no transliteration
  /// and no "you know" letter beside it.
  bool _latinTrack(String scriptId) => s.catalog.track(scriptId)?.isLatin ?? false;

  /// The meaning to show on [script]'s cards (null: none, as between a
  /// language and itself).
  Explained? _meaning(Map<String, String> meanings, String script) => s.explained(meanings, track: script);

  /// Texts that exist in English only and are not needed to go on are shown
  /// to learners who understand English.
  bool get _english => s.understood.contains('en');

  @override
  RoundEndView? get roundEnd => _roundEnd;

  void _endRound() {
    _clearCard();
    _roundEnd = RoundEndView(
      cards: _done,
      learned: _acquiredLetters().difference(_roundKnown).length,
      words: _roundWords,
      learnedGlyphs: _learnedGlyphs(),
      waiting: _waiting(),
    );
    // A quick review is one round.
    _reviewing = false;
    _planner?.focus = _focus;
    E2e.log('round finished done=$_done');
  }

  /// The letters learned this round, with their script codes.
  List<(String, String)> _learnedGlyphs() {
    final seen = {..._roundKnown};
    final known = s.knownStates;
    return [
      for (final t in s.targets)
        for (final i in s.itemsFor(t))
          if ((known[i.stateKey]?.state.isAcquiredOrBetter ?? false) && seen.add(i.stateKey))
            (s.catalog.item(i.id)!.glyph, s.isoFor(i.id, t)),
    ];
  }

  /// The reviews this focus left out, as plain facts.
  List<String> _waiting() {
    final p = _planner;
    if (p == null) return const [];
    final f = p.focus;
    final inFocus = f.among(s.targets);
    String reviews(int n) => '$n review${n == 1 ? '' : 's'}';
    var others = 0, kind = 0;
    final names = <String>[];
    for (final t in s.targets) {
      final due = p.dueIn(t);
      if (!inFocus.contains(t)) {
        if (due.letters + due.words > 0) names.add(_scriptName(t));
        others += due.letters + due.words;
      } else if (f.mode == learning.PracticeMode.letters) {
        kind += due.words;
      } else if (f.mode == learning.PracticeMode.words) {
        kind += due.letters;
      }
    }
    return [
      if (others > 0) '${reviews(others)} in ${names.join(', ')}',
      if (kind > 0) '$kind ${f.mode == learning.PracticeMode.words ? 'letter' : 'word'} ${kind == 1 ? 'review' : 'reviews'}',
    ];
  }

  @override
  void anotherRound() {
    if (_roundEnd == null) return;
    _roundEnd = null;
    _done = 0;
    _round++;
    _newRound();
    if (_planner == null || _planner!.isFinished) _newPlanner();
    _advance();
    notifyListeners();
  }

  /// Tests: records [c] as written (legible or not) at a quick pace and
  /// moves on, as a checked attempt followed by "next" would. [waited]: the
  /// hidden model had faded in before the pen came down.
  @visibleForTesting
  void recordForTest(learning.Card c, {required bool legible, bool waited = false}) {
    final planner = _planner!;
    planner.recordOutcome(learning.AttemptOutcome(
      itemId: c.itemId,
      script: c.script,
      level: waited ? learning.Assistance.trace : c.assistance,
      legible: legible,
      shapeScore: 0.9,
      duration: const Duration(milliseconds: 800),
      at: s.clock(),
      initiationLatencyMs: waited ? 3500 : 500,
    ));
    unawaited(_persist(planner));
    _log(c, legible: legible, ratio: 0.8);
    _done++;
    if (c.isWord) _roundWords++;
    _advance();
    notifyListeners();
  }

  @override
  void startOverShape() => resetInk(shape: true);

  @override
  void resetInk({bool shape = false}) {
    final c = _card;
    if (c == null || _busy) return;
    _cancelAutoAdvance();
    _timer?.cancel();
    _timer = null;
    _estimateSeq++;
    _pendingRecord = _answered = null;
    _turnWaits = false;
    _detector.reset();
    _configureDetector(c);
    _strokeHint = null;
    _openAgain();
    _attemptId = null;
    hint.restart(shape: shape);
    _target.startAttempt(presentedAt: s.clock());
    _unmarkRubbedOut();
    notifyListeners();
  }

  void _clearCard() {
    _timer?.cancel();
    _timer = null;
    _cancelAutoAdvance();
    // The word just written is heard to its end; anything else stops.
    if (_audioCard == null) s.speechScheduler.cancel();
    _audioSpeaking = false;
    hint.stop();
    _estimateSeq++;
    _pendingRecord = _answered = null;
    _turnWaits = false;
    _firstExpected = null;
    _firstRecorded = false;
    _byEye = false;
    _strokeHint = null;
    _detector.reset();
    _card = null;
    _item = null;
    _word = null;
    _view = null;
    _feedback = null;
    _forgetKept();
    _notes.leave();
    _counted = null;
    _remark = null;
    _refused = null;
    _disputed = false;
    _assessment = null;
    _attemptId = null;
    _rating = null;
    _demo = null;
    _cwcCovered = false;
    _hintRevealed = false;
    _activeMarginGloss = null;
  }

  /// Presents a continuous ruled-line fluency strip (3–5 glyphs or 2–4 words)
  /// along the script's LTR/RTL axis with hybrid spatial-boundary instant commit.
  void presentFluencyStrip(String scriptId, List<String> targets, {String title = 'write smoothly across the line'}) {
    if (targets.isEmpty) return;
    _activeMorphLine = null;
    _activeClozeScene = null;
    _stripTargets = List.of(targets);
    _stripResults = List<bool?>.filled(targets.length, null);
    _stripActiveIndex = 0;
    _stripTitle = title;
    _presentStripCell(scriptId, 0);
  }

  void _presentStripCell(String scriptId, int idx) {
    final targets = _stripTargets;
    if (targets == null || idx < 0 || idx >= targets.length) return;
    _stripActiveIndex = idx;
    final text = targets[idx];
    final word = WordEntry(
      item: learning.LearningItem(
        id: 'strip.$scriptId.$idx.$text',
        script: scriptId,
        strokeCount: math.max(2, text.runes.length * 2),
        order: idx,
        components: const ['strip'],
        text: text,
      ),
      text: text,
      translit: '',
      meanings: const {},
    );
    final card = learning.Card(
      itemId: word.item.id,
      script: scriptId,
      assistance: learning.Assistance.recall,
      isNew: false,
      isReview: false,
      isWord: text.runes.length > 1,
      purpose: learning.CardPurpose.burst,
      stripCount: targets.length,
    );
    _clearCard();
    _card = card;
    _word = word;
    final base = buildWordCard(card, word);
    _view = PromptCardView(
      known: base.known,
      target: base.target,
      level: base.level,
      knownScriptName: base.knownScriptName,
      isWord: card.isWord,
      showKnownSlot: false,
      knownReference: KnownReferenceMode.hidden,
      fluencyStrip: _buildStripView(base.target.direction),
    );
    _detector
      ..auto = s.autoCheck
      ..pace = s.checkPace
      ..tier = CompletionTier.strip
      ..velocityFactor = _velocityFactor
      ..gap = s.gapEstimator(scriptId, GapGroup.memory).estimate;
    _opened(card);
    final now = s.clock();
    _known.startAttempt(presentedAt: now);
    _target.startAttempt(presentedAt: now);
    notifyListeners();
  }

  FluencyStripView? _buildStripView(TextDirection dir) {
    final targets = _stripTargets;
    if (targets == null) return null;
    final doneCount = _stripResults.where((r) => r != null).length;
    final passedCount = _stripResults.where((r) => r == true).length;
    final summary = doneCount == targets.length
        ? '$passedCount / ${targets.length} smooth!'
        : null;
    return FluencyStripView(
      title: _stripTitle,
      activeIndex: _stripActiveIndex,
      direction: dir,
      batchSummary: summary,
      cells: [
        for (var i = 0; i < targets.length; i++)
          FluencyStripCellView(index: i, target: targets[i], passed: _stripResults[i]),
      ],
    );
  }

  /// Commits the current strip cell immediately (called on spatial boundary
  /// crossing into the next cell or on final-cell submit) and advances inline
  /// without breaking flow.
  void commitStripCell({required bool passed}) {
    final targets = _stripTargets;
    final c = _card;
    if (targets == null || c == null) return;
    _stripResults[_stripActiveIndex] = passed;
    if (_stripActiveIndex + 1 < targets.length) {
      _presentStripCell(c.script, _stripActiveIndex + 1);
    } else {
      final v = _view;
      if (v != null) {
        _view = PromptCardView(
          known: v.known,
          target: v.target,
          level: v.level,
          knownScriptName: v.knownScriptName,
          isWord: v.isWord,
          showKnownSlot: v.showKnownSlot,
          knownReference: v.knownReference,
          fluencyStrip: _buildStripView(v.target.direction),
        );
      }
      notifyListeners();
    }
  }

  void _cancelAutoAdvance() {
    _autoAdvanceTimer?.cancel();
    _autoAdvanceTimer = null;
    _advanceAfterAudio = false;
    _autoAdvanceEarliest = null;
  }

  /// Called by audio playback (Group 4) when auto-spoken completion audio starts/ends.
  void setAudioSpeaking(bool speaking) {
    _audioSpeaking = speaking;
    if (!speaking) _audioCard = null;
    if (!speaking && _advanceAfterAudio && _cardShown && _feedback != null && _feedback!.legible) {
      _advanceAfterAudio = false;
      final now = _checkClock();
      var wait = const Duration(milliseconds: 180);
      if (_autoAdvanceEarliest != null) {
        final rem = _autoAdvanceEarliest!.difference(now);
        if (rem > wait) wait = rem;
      }
      _autoAdvanceTimer?.cancel();
      _autoAdvanceTimer = Timer(wait, () {
        _autoAdvanceTimer = null;
        if (_cardShown && _feedback != null && _feedback!.legible) next();
      });
    }
  }

  void _scheduleAutoAdvance(learning.Card c, double? paceRatio) {
    _cancelAutoAdvance();
    _turnPace = paceRatio;
    if (_target.activeStroke != null) {
      _turnWaits = true;
      return;
    }
    if (!s.autoAdvance || !_cardShown || _feedback == null || !_feedback!.legible) return;
    // A word learned at first sight was seen once: it gets the pause of a new one.
    final once = c.isWord && (_itemState(c)?.recent.length ?? 0) < 2;
    final state = once ? learning.MasteryState.learning : _stateOf(c);
    final usual = autoAdvanceDelay(state: state, paceRatio: paceRatio);
    var delay = _planner?.heat.pause(usual) ?? usual;
    final hold = reward?.hold ?? Duration.zero;
    if (hold > delay) delay = hold;
    _autoAdvanceEarliest = _checkClock().add(delay);
    if (_audioSpeaking) {
      _advanceAfterAudio = true;
      return;
    }
    _autoAdvanceTimer = Timer(delay, () {
      _autoAdvanceTimer = null;
      if (!identical(_card, c) || !_cardShown || _feedback == null || !_feedback!.legible) return;
      if (_audioSpeaking) {
        _advanceAfterAudio = true;
        return;
      }
      next();
    });
  }

  /// The state of what [c] asks: a letter with two hands counts by the better.
  learning.ItemState? _itemState(learning.Card c) {
    final key = _learningItem(c)?.stateKey ?? c.itemId;
    return _planner?.stateOf(key) ?? s.states[key];
  }

  learning.MasteryState _stateOf(learning.Card c) {
    return _itemState(c)?.state ?? learning.MasteryState.newItem;
  }

  KnownReferenceMode _knownReferenceFor(learning.Card c) {
    if (_latinTrack(c.script)) return KnownReferenceMode.none;
    if (c.isDictation || c.facet == learning.CardFacet.meaningToWrite) return KnownReferenceMode.hidden;
    final st = _stateOf(c);
    return switch (st) {
      learning.MasteryState.newItem || learning.MasteryState.learning => KnownReferenceMode.full,
      learning.MasteryState.acquired => KnownReferenceMode.subtle,
      learning.MasteryState.mastered || learning.MasteryState.fluent => KnownReferenceMode.hidden,
    };
  }

  /// Builds mastery-gated organic card enrichment (minimal on new/learning;
  /// IPA + filtered Polyglot Echoes at acquired; etymology/morphology at
  /// mastered; usage examples & idioms at fluent).
  CardEnrichmentView? _buildEnrichment(learning.Card c, {WordEntry? word, content.Item? item}) {
    final st = _stateOf(c);
    if (!st.isAcquiredOrBetter) return null;

    final activeScripts = <String>{'latn', ...s.targets};
    final echoes = <PolyglotEchoView>[];
    String? ipa;
    String? etymology;
    String? morphology;
    var examples = const <String>[];
    var idioms = const <String>[];

    if (word != null) {
      ipa = word.ipa;
      final group = word.cognateGroup != null
          ? s.catalog.enrichment.cognateGroups[word.cognateGroup!]
          : s.catalog.enrichment.cognateGroupFor(c.script, word.text);
      if (group != null) {
        for (final e in group.echoesFor(currentScriptId: c.script, activeScripts: activeScripts)) {
          echoes.add(PolyglotEchoView(
            scriptCode: ScriptInfo.of(e.scriptId).iso,
            text: e.text,
            translit: e.translit,
            label: e.meaning ?? e.langLabel,
          ));
        }
      }
      // These texts are written in English only.
      if (st.index >= learning.MasteryState.mastered.index && _english) {
        etymology = word.etymology ?? group?.origin;
        morphology = word.morphology;
      }
      if (st == learning.MasteryState.fluent && _english) {
        examples = [for (final ex in word.examples) '${ex.text} (${ex.translit}) — ${ex.meaning}'];
        idioms = [for (final id in word.idioms) '${id.text} — ${id.meaning}'];
      }
    } else if (item != null) {
      ipa = item.tts.ipa ?? item.sound;
      if (st.index >= learning.MasteryState.mastered.index && item.notes.isNotEmpty && _english) {
        etymology = item.notes.first;
      }
    }

    final view = CardEnrichmentView(
      ipa: ipa,
      etymology: etymology,
      morphology: morphology,
      echoes: echoes,
      examples: examples,
      idioms: idioms,
    );
    return view.isEmpty ? null : view;
  }

  /// Presents a 3-word morphological word-builder mini-line at [stepIndex].
  void presentMorphLine(enrich.MorphLine line, {int stepIndex = 0}) {
    if (line.words.isEmpty) return;
    _activeClozeScene = null;
    _activeMorphLine = line;
    _morphStepIndex = stepIndex.clamp(0, line.words.length - 1);
    final step = line.words[_morphStepIndex];
    final word = WordEntry(
      item: learning.LearningItem(
        id: 'morph.${line.id}.$_morphStepIndex',
        script: line.scriptId,
        strokeCount: math.max(4, step.text.runes.length * 2),
        order: _morphStepIndex,
        components: const ['morph'],
        text: step.text,
      ),
      text: step.text,
      translit: step.translit,
      meanings: {'en': step.meaning},
      ttsText: step.ttsText,
    );
    final card = learning.Card(
      itemId: word.item.id,
      script: line.scriptId,
      assistance: learning.Assistance.copy,
      isNew: false,
      isReview: false,
      isWord: true,
    );
    _clearCard();
    _card = card;
    _word = word;
    final base = buildWordCard(card, word);
    _view = PromptCardView(
      known: base.known,
      target: base.target,
      level: base.level,
      knownScriptName: base.knownScriptName,
      isWord: true,
      showKnownSlot: false,
      knownReference: KnownReferenceMode.hidden,
      enrichment: base.enrichment,
      morphLine: MorphMiniLineView(
        id: line.id,
        title: _english ? line.explanation : '',
        root: line.pattern,
        activeIndex: _morphStepIndex,
        steps: [
          for (final w in line.words)
            MorphStepView(text: w.text, translit: w.translit, meaning: _meaning({'en': w.meaning}, line.scriptId)?.label ?? ''),
        ],
      ),
    );
    _configureDetector(card);
    _opened(card);
    _prepareCardAudio(card);
    final now = s.clock();
    _known.startAttempt(presentedAt: now);
    _target.startAttempt(presentedAt: now);
    notifyListeners();
  }

  /// Presents a curated illustrated Tlatoani & Macron cloze scene at [blankIndex].
  void presentClozeScene(enrich.ClozeScene scene, {int blankIndex = 0}) {
    if (scene.blanks.isEmpty) return;
    _activeMorphLine = null;
    _activeClozeScene = scene;
    _clozeBlankIndex = blankIndex.clamp(0, scene.blanks.length - 1);
    final blank = scene.blanks[_clozeBlankIndex];
    final word = WordEntry(
      item: learning.LearningItem(
        id: 'cloze.${scene.id}.$_clozeBlankIndex',
        script: scene.scriptId,
        strokeCount: math.max(4, blank.answer.runes.length * 2),
        order: _clozeBlankIndex,
        components: const ['cloze'],
        text: blank.answer,
      ),
      text: blank.answer,
      translit: blank.translit,
      meanings: {'en': blank.hint},
      ttsText: blank.ttsText,
    );
    final card = learning.Card(
      itemId: word.item.id,
      script: scene.scriptId,
      assistance: learning.Assistance.recall,
      isNew: false,
      isReview: false,
      isWord: true,
      facet: learning.CardFacet.meaningToWrite,
    );
    _clearCard();
    _card = card;
    _word = word;
    final base = buildWordCard(card, word);
    final sceneKey = scene.sceneId.contains('library')
        ? 'library'
        : (scene.sceneId.contains('garden') ? 'garden' : 'cafe');
    final tokens = scene.template
        .split(RegExp(r'[\s،。؟?!.,]+'))
        .where((tok) => tok.isNotEmpty && !tok.contains('_'))
        .toSet();
    String needed(String english) => _meaning({'en': english}, scene.scriptId)?.label ?? '';
    final readingWords = <ReadingGlossView>[];
    for (final tok in tokens) {
      final found = s.wordsFor(scene.scriptId).where((w) => w.text == tok).firstOrNull;
      readingWords.add(ReadingGlossView(
        word: tok,
        speakText: found?.speakText ?? tok,
        translit: found?.translit ?? '',
        meaning: (found == null ? null : _meaning(found.meanings, scene.scriptId)?.label) ?? needed(scene.translation),
      ));
    }
    _view = PromptCardView(
      known: base.known,
      target: base.target,
      level: base.level,
      knownScriptName: base.knownScriptName,
      isWord: true,
      hidesTransliteration: true,
      showKnownSlot: false,
      knownReference: KnownReferenceMode.hidden,
      clozeScene: ClozeSceneView(
        id: scene.id,
        sceneKey: sceneKey,
        title: _english ? scene.title : '',
        sentence: scene.template,
        blanks: [for (final b in scene.blanks) needed(b.hint)],
        activeBlankIndex: _clozeBlankIndex,
        complexity: scene.complexity,
        meaning: needed(scene.translation),
        readingWords: readingWords,
      ),
    );
    _configureDetector(card);
    _opened(card);
    _prepareCardAudio(card);
    final now = s.clock();
    _known.startAttempt(presentedAt: now);
    _target.startAttempt(presentedAt: now);
    notifyListeners();
  }

  void _advance() {
    if (_done >= roundCards) return _endRound();
    final requested = _requestedCard;
    if (requested != null) {
      _requestedCard = null;
      _mixSeen.add(requested.itemId);
      return _show(_planner!.nextRequested(requested));
    }
    final p = _planner;
    if (p == null) return _show(null);
    var c = p.next();
    if (c == null && p.endedAtLimit) {
      // A long session: a new one goes on where this one stopped.
      unawaited(_persist(p));
      _newPlanner(midRound: true);
      c = _planner!.next();
    } else if (c == null && !p.isFinished) {
      // This mode has nothing left: everything again.
      E2e.log('mode ${p.focus.mode.name} ran dry');
      _reviewing = false;
      unawaited(s.savePracticeFocus(s.practiceFocus.withMode(learning.PracticeMode.mix)));
      p.focus = _focus;
      if (_done == 0) c = p.next();
    }
    if (c == null) return _endRound();
    _show(c);
  }

  /// Jumps directly to practicing [itemId] in [scriptId] (used by Alphabets "practice this").
  void practiceItem(String scriptId, String itemId) {
    _show(learning.Card(
      itemId: itemId,
      script: scriptId,
      assistance: learning.Assistance.copy,
      isNew: false,
      isReview: false,
    ));
    notifyListeners();
  }

  /// Shows [c] as the current card (tests: present any catalog item).
  @visibleForTesting
  void present(learning.Card c) {
    _show(c);
    notifyListeners();
  }

  void _show(learning.Card? c) {
    _handChanged = _card != null && c != null && _card!.script == c.script && _card!.hand != c.hand;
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
      _loadDemo(c);
      _opened(c);
      E2e.log('card shown ${c.script}:${c.itemId} level=${c.assistance.name} planned=$planned');
      _configureDetector(c);
      _prepareCardAudio(c);
    } else if (_planner != null) {
      E2e.log('session finished done=$_done');
    }
    final now = s.clock();
    _known.startAttempt(presentedAt: now);
    _target.startAttempt(presentedAt: now);
  }

  void _loadDemo(learning.Card c) => unawaited(
    loadDemo(
      s,
      c,
      item: _item,
      word: _word,
      isCurrent: () => identical(_card, c),
      show: (demo, {judged}) {
        _demo = demo;
        if (judged != null) _refStrokes = judged;
        // Data of another hand than the one shown is not played.
        if (this.demo != null) hint.strokesReady();
        notifyListeners();
      },
    ),
  );

  RefGlyph? _refStrokes;

  // ------------------------------------------------------------ cards

  /// Builds the card of a word: the learner writes its sound in Latin
  /// letters, then the word in the target script (from its sound and
  /// meaning at recall; with the model at copy). When the language is the
  /// only one the learner understands, a recalled word is written from its
  /// sound: there is no translation to show.
  PromptCardView buildWordCard(learning.Card c, WordEntry w) {
    final meaning = _meaning(w.meanings, c.script)?.label ?? '';
    final dictation = c.isDictation || _bySound(c);
    final script = s.catalog.trackOrScript(c.script)!;
    final info = ScriptInfo.of(c.script);
    final baseStyle = _styleOf(c);
    // Passive font invariance on mastered/fluent prompts (Group 8.2).
    final stState = _stateOf(c);
    final style = (stState == learning.MasteryState.mastered || stState == learning.MasteryState.fluent) &&
            c.hand == null &&
            c.reads == null &&
            info.styles.length > 1
        ? info.styles[_done % info.styles.length]
        : baseStyle;
    final knownStyle = s.modelStyle('latn');
    final reads = c.reads;
    final sound = w.translit.isEmpty ? meaning : w.translit;
    return PromptCardView(
      known: KnownGlyphView(
        glyph: sound,
        scriptCode: 'Latn',
        names: [if (meaning.isNotEmpty) meaning],
        exampleWord: '',
        nibWidth: knownStyle.nibWidth,
        nibAngle: knownStyle.nibAngle,
      ),
      target: TargetGlyphView(
        glyph: w.text,
        scriptCode: info.iso,
        scriptName: _scriptName(c.script),
        name: meaning,
        transliteration: w.translit,
        exampleWord: '',
        exampleTransliteration: '',
        exampleMeaning: meaning,
        meaningKey: w.meanings['en'] ?? '',
        askName: askNameOf(script),
        direction: script.direction == content.ScriptDirection.rtl ? TextDirection.rtl : TextDirection.ltr,
        modelFontFamily: style.fontFamily,
        promptFont: reads != null
            ? s.modelStyle(c.script, hand: reads).fontFamily
            : c.hand != null
            ? style.fontFamily
            : null,
        squareCell: info.cjk,
        guide: info.guide,
        nibWidth: style.nibWidth,
        beta: s.isBeta(c.script),
        nibAngle: style.nibAngle,
      ),
      hand: _handTag(c, w.text),
      isReading: reads != null,
      level: c.assistance,
      isWord: true,
      isProbe: c.isProbe,
      isClaim: c.purpose == learning.CardPurpose.claim,
      isDictation: dictation,
      hidesTransliteration: dictation || c.facet == learning.CardFacet.meaningToWrite || _latinTrack(c.script) && _atRecall(c),
      showKnownSlot: s.showKnownSlot && !_latinTrack(c.script),
      knownReference: reads != null ? KnownReferenceMode.none : _knownReferenceFor(c),
      movementHint: _movementHint(c, w.text),
      // It would tell what the word says.
      enrichment: reads != null ? null : _buildEnrichment(c, word: w),
    );
  }

  static bool _atRecall(learning.Card c) => c.assistance == learning.Assistance.recall;

  /// A recalled word or letter that can only be asked for by its sound: a
  /// word of the one language the learner understands, or a Latin letter,
  /// whose name often is the letter itself.
  bool _bySound(learning.Card c) =>
      s.hasVoice(c.script) && _atRecall(c) && (s.sameLanguage(c.script) || _latinTrack(c.script) && !c.isWord);

  static String? _movementHint(learning.Card c, String text) => c.script != 'arab'
      ? null
      : switch (c.assistance) {
          learning.Assistance.demo || learning.Assistance.trace => arabicMovementHint(text, first: true),
          learning.Assistance.copy => arabicMovementHint(text, first: false),
          _ => null,
        };

  /// Builds the prompt card for a planner card.
  PromptCardView buildCard(learning.Card c, content.Item item) {
    final cat = s.catalog;
    final langs = s.understood;
    final iso = s.isoFor(c.itemId, c.script);
    final script = cat.trackOrScript(c.script)!;
    final info = ScriptInfo.of(c.script);

    // The Latin letter the learner already knows that this one sounds like.
    content.Item? known = cat.soundAnchorOf(item) ?? cat.shapeAnchorOf(item);
    if (known == null || !known.scriptIds.contains('latn')) {
      final t = (item.translit ?? '').toLowerCase();
      final first = t.isEmpty ? 'a' : t.characters1;
      known = cat.itemsForScript('latn').where((i) => i.glyph == first).firstOrNull ?? cat.itemsForScript('latn').first;
    }
    final knownExample = [
      for (final l in langs) ...known.examples.where((e) => e.lang == l),
    ].firstOrNull;

    String? pick(Map<String, String> m, List<String> keys) {
      for (final k in keys) {
        if (m[k] != null && m[k]!.isNotEmpty) return m[k];
      }
      return null;
    }

    final pack = cat.pack(item.packIds.firstWhere(script.packIds.contains, orElse: () => item.packIds.first))!;
    final latin = _latinTrack(c.script);
    final own = script is Track ? script.language?.tag : null;
    final native = pick(item.names, [if (latin) own! else pack.lang, 'kana', if (c.script == 'hant') 'zh-Hant' else 'zh-Hans', 'he', 'ar']);
    final roman = pick(item.names, ['romanized', 'romaji', 'pinyin', 'iast', 'en']);
    final name = native == null
        ? (roman ?? item.glyph)
        : (latin || roman == null || roman == native ? native : '$native ($roman)');
    final ex = exampleAt(item, iso, s.knownStates[item.stateKey]?.progress.attempts ?? 0);
    final meaning = (ex == null
            ? _meaning(item.meanings, c.script) ?? (item.names['en'] == null ? null : _meaning({'en': item.names['en']!}, c.script))
            : _meaning(ex.meanings, c.script))
        ?.label ?? '';
    final dictation = c.isDictation || _bySound(c);
    final style = _styleOf(c);
    final knownStyle = s.modelStyle('latn');

    return PromptCardView(
      known: KnownGlyphView(
        glyph: known.glyph,
        scriptCode: 'Latn',
        names: [for (final l in langs) known.names[l] ?? known.glyph],
        exampleWord: knownExample?.text ?? '',
        nibWidth: knownStyle.nibWidth,
        nibAngle: knownStyle.nibAngle,
      ),
      knownScriptName: s.nameOf(cat.script('latn')!.name, 'Latin'),
      target: TargetGlyphView(
        glyph: item.glyph,
        scriptCode: iso,
        scriptName: script.packIds.length > 1 ? s.nameOf(pack.name, c.script) : _scriptName(c.script),
        name: name,
        transliteration: latin ? '' : item.translit ?? roman ?? '',
        exampleWord: ex?.text ?? '',
        exampleTransliteration: ex?.translit ?? ex?.reading ?? '',
        exampleMeaning: meaning,
        meaningKey: (ex?.meanings ?? item.meanings)['en'] ?? '',
        askName: askNameOf(script, pack: pack),
        recallHint: latin && ex != null ? ex.text.replaceAll(RegExp(RegExp.escape(item.glyph), caseSensitive: false), '_') : '',
        direction: script.direction == content.ScriptDirection.rtl ? TextDirection.rtl : TextDirection.ltr,
        modelFontFamily: style.fontFamily,
        promptFont: c.hand != null ? style.fontFamily : null,
        squareCell: info.cjk,
        guide: info.guide,
        nibWidth: style.nibWidth,
        beta: s.isBeta(c.script),
        nibAngle: style.nibAngle,
      ),
      level: c.assistance,
      hand: _handTag(c, item.glyph),
      isProbe: c.isProbe,
      isClaim: c.purpose == learning.CardPurpose.claim,
      isDictation: dictation,
      hidesTransliteration: dictation || c.facet == learning.CardFacet.meaningToWrite,
      showKnownSlot: s.showKnownSlot && !latin,
      knownReference: _knownReferenceFor(c),
      movementHint: _movementHint(c, item.glyph),
      enrichment: _buildEnrichment(c, item: item),
    );
  }

  // ------------------------------------------------------------ interface

  @override
  InkController inkFor(PracticeSlot slot) => slot == PracticeSlot.known ? _known : _target;

  @override
  PromptCardView? get card => _roundEnd == null ? _view : null;

  @override
  AttemptFeedbackView? get feedback => _feedback;

  @override
  StrokeDemoView? get demo {
    final font = _card == null ? null : ScriptInfo.of(_card!.script).demoFont;
    return font == null || font == _view?.target.modelFontFamily ? _demo : null;
  }

  @override
  bool get cwcCovered => _cwcCovered;

  @override
  bool get hintRevealed => _hintRevealed;

  @override
  void revealHint() {
    if (_hintRevealed) return;
    _hintRevealed = true;
    _planner?.noteHint();
    notifyListeners();
  }

  @override
  void cancelAutoAdvance() => _cancelAutoAdvance();

  SpeechRateOption get _speechRatePreset => switch (s.speechRate) {
    'slow' => SpeechRateOption.slow,
    'brisk' => SpeechRateOption.brisk,
    _ => SpeechRateOption.normal,
  };

  LetterAudioMode get _letterAudioModeOption => switch (s.letterAudioMode) {
    'sound' => LetterAudioMode.sound,
    'off' => LetterAudioMode.off,
    _ => LetterAudioMode.words,
  };

  @override
  void speakPrompt() {
    final c = _card;
    if (c == null) return;
    s.speechScheduler.unlockFromGesture();
    final locale = s.ttsLocaleFor(c.script);
    final fallbacks = s.ttsFallbacksFor(c.script);
    final rate = adaptedSpeechRate(preset: _speechRatePreset, state: _stateOf(c));
    final text = _word != null
        ? _word!.speakText
        : (_item != null ? letterSoundCue(_item!) : null);
    if (text == null || text.isEmpty) return;
    _audioCard = null;
    unawaited(s.speechScheduler.speakText(
      text: text,
      locale: locale,
      fallbackLocales: fallbacks,
      rate: rate,
      ipa: _word?.ipa ?? _item?.tts.ipa,
    ));
  }

  @override
  void speakExample() {
    final c = _card;
    final item = _item;
    if (c == null || item == null || item.examples.isEmpty) return;
    s.speechScheduler.unlockFromGesture();
    final ex = item.examples.firstWhere((e) => e.text == _view?.target.exampleWord, orElse: () => item.examples.first);
    final rate = adaptedSpeechRate(preset: _speechRatePreset, state: _stateOf(c));
    _audioCard = null;
    unawaited(s.speechScheduler.speakText(
      text: ex.speakText,
      locale: s.ttsLocaleFor(c.script),
      fallbackLocales: s.ttsFallbacksFor(c.script),
      rate: rate,
    ));
  }

  @override
  ReadingGlossView? get activeMarginGloss => _activeMarginGloss;

  @override
  void lookupReadingWord(String word) {
    final c = _card;
    if (c == null || word.trim().isEmpty) return;
    s.speechScheduler.unlockFromGesture();
    final fromCloze = _view?.clozeScene?.readingWords.where((w) => w.word == word).firstOrNull;
    final fromCatalog = s.wordsFor(c.script).where((w) => w.text == word).firstOrNull;
    final gloss = fromCloze ??
        ReadingGlossView(
          word: word,
          speakText: fromCatalog?.speakText ?? word,
          translit: fromCatalog?.translit ?? '',
          meaning: (fromCatalog == null ? null : _meaning(fromCatalog.meanings, c.script)?.label) ?? '',
        );
    _activeMarginGloss = gloss;
    if (!s.ttsMuted) {
      _audioCard = null;
      unawaited(s.speechScheduler.speakText(
        text: gloss.speakText,
        locale: s.ttsLocaleFor(c.script),
        fallbackLocales: s.ttsFallbacksFor(c.script),
        rate: adaptedSpeechRate(preset: _speechRatePreset, state: _stateOf(c)),
      ));
    }
    notifyListeners();
  }

  @override
  void dismissMarginGloss() {
    if (_activeMarginGloss == null) return;
    _activeMarginGloss = null;
    notifyListeners();
  }

  void _prepareCardAudio(learning.Card c) {
    if (s.ttsMuted) return;
    final locale = s.ttsLocaleFor(c.script);
    final fallbacks = s.ttsFallbacksFor(c.script);
    final rate = adaptedSpeechRate(preset: _speechRatePreset, state: _stateOf(c));
    if (c.isDictation || (_view?.isDictation ?? false)) {
      final text = _word != null ? _word!.speakText : (_item != null ? letterSoundCue(_item!) : null);
      if (text != null && text.isNotEmpty) {
        _audioCard = null;
        unawaited(s.speechScheduler.speakText(
          text: text,
          locale: locale,
          fallbackLocales: fallbacks,
          rate: rate,
          ipa: _word?.ipa ?? _item?.tts.ipa,
        ));
      }
      return;
    }
    // N+1 lookahead prefetch for the current card's completion audio.
    final preText = _word != null
        ? _word!.speakText
        : (_item != null && _item!.examples.isNotEmpty ? _item!.examples.first.speakText : null);
    if (preText != null && preText.isNotEmpty) {
      unawaited(s.speechScheduler.prefetch(
        text: preText,
        locale: locale,
        fallbackLocales: fallbacks,
        rate: rate,
      ));
    }
  }

  void _playCompletionAudio(learning.Card c) {
    if (s.ttsMuted) return;
    final locale = s.ttsLocaleFor(c.script);
    final fallbacks = s.ttsFallbacksFor(c.script);
    final state = _stateOf(c);
    final word = _word;
    if (word != null) {
      if (!s.autoSpeakWords) return;
      _audioCard = c;
      final rate = adaptedSpeechRate(preset: _speechRatePreset, state: state);
      unawaited(s.speechScheduler.speakText(
        text: word.speakText,
        locale: locale,
        fallbackLocales: fallbacks,
        rate: rate,
        ipa: word.ipa,
        onSpeakingChanged: setAudioSpeaking,
      ));
      return;
    }
    final item = _item;
    final mode = _letterAudioModeOption;
    if (item == null || mode == LetterAudioMode.off) return;
    _audioCard = c;
    final choice = s.speechScheduler.playLetterCompletion(
      item: item,
      locale: locale,
      fallbackLocales: fallbacks,
      mode: mode,
      ratePreset: _speechRatePreset,
      state: state,
      extraWords: s.wordsFor(c.script),
      meaningOf: (m) => _meaning(m, c.script)?.label ?? '',
      onSpeakingChanged: setAudioSpeaking,
    );
    if (choice != null && _feedback != null) {
      _feedback = _feedback!.withSpokenGloss(choice.inlineGloss);
      notifyListeners();
    }
  }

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
  AutoCheckView? get autoCheck {
    final since = _detector.pendingSince, until = _detector.deadline;
    if (_detector.phase != CheckPhase.pending || since == null || until == null) return null;
    return AutoCheckView(since: since, wait: until.difference(since), held: _detector.held);
  }

  @override
  StrokeHintView? get strokeHint => _strokeHint;

  /// The detector of the current card (tests and diagnostics).
  @visibleForTesting
  CompletionDetector get detector => _detector;

  static GapGroup _groupOf(learning.Assistance a) => switch (a) {
    learning.Assistance.demo || learning.Assistance.trace || learning.Assistance.copy => GapGroup.model,
    _ => GapGroup.memory,
  };

  void _configureDetector(learning.Card c) {
    _detector
      ..auto = s.autoCheck
      ..pace = s.checkPace
      ..tier = c.isWord ? CompletionTier.word : CompletionTier.glyph
      ..velocityFactor = _velocityFactor
      ..gap = s.gapEstimator(c.script, _groupOf(c.assistance)).estimate;
  }

  // ------------------------------------------------------------ automatic check

  bool get _checking => _card != null && (_item != null || _word != null) && _planner != null;

  /// Records what the learner writes with (finger vs stylus/mouse): the
  /// next card's writing size follows it (never the current card's, so the
  /// slot never moves under the pen).
  void _noteInput(InkController ink) {
    final kind = ink.activeStroke?.kind;
    if (kind == null) return;
    s.noteInput(kind == InkPointerKind.touch ? InputClass.coarse : InputClass.fine);
  }

  void _knownEvent(InkEvent e) {
    if (e == InkEvent.penDown) _noteInput(_known);
    if (e != InkEvent.penDown || !_checking) return;
    // Moving on to the other slot checks the target at once.
    if (_target.inkStrokes.isEmpty) return;
    final a = _detector.otherSlot();
    if (a != null) _handle(a);
    _reschedule();
  }

  void _targetEvent(InkEvent e) {
    if (e == InkEvent.penDown) {
      _noteInput(_target);
      if (_assessment == null && _feedback != null) {
        _feedback = null;
        notifyListeners();
      }
    }
    if (!_checking) return;
    final c = _card!;
    switch (e) {
      case InkEvent.penDown:
        s.speechScheduler.unlockFromGesture();
        if (_audioCard == null || identical(_audioCard, c)) {
          s.speechScheduler.cancel();
          _audioCard = null;
        }
        _audioSpeaking = false;
        if (c.assistance == learning.Assistance.coverWriteCompare && !_cwcCovered) {
          _cwcCovered = true;
          notifyListeners();
        }
        // Ink over a recorded verdict leaves it standing: no help returns.
        if (_detector.phase != CheckPhase.recorded) hint.penDown(_penInBox());
        if (_autoAdvanceTimer != null || _advanceAfterAudio) {
          _cancelAutoAdvance();
          _turnWaits = true;
        }
        final shown = _pendingUnfinished ? null : _pendingRecord;
        final a = _detector.penDown();
        _answered = a is ReopenAction ? shown : null;
        unawaited(s.addGaps(c.script, _groupOf(c.assistance), _detector.takeGaps()));
        if (a != null) _handle(a);
        _reschedule();
      case InkEvent.penUp || InkEvent.cancel:
        // Lifting the finger is what browsers count as a tap that may make
        // sound; putting it down often is not.
        s.speechScheduler.unlockFromGesture();
        _answered = null;
        if (_turnWaits) {
          _turnWaits = false;
          _scheduleAutoAdvance(c, _turnPace);
        }
        final at = _checkClock();
        _estimateThen((est) {
          _detector.penUp(est, at: at);
          _restHint(est);
        });
      case InkEvent.undo:
        _cancelAutoAdvance();
        _unmarkRubbedOut();
        if (_target.inkStrokes.isEmpty) {
          final a = _detector.undo(null);
          if (a != null) _handle(a);
          _reschedule();
        } else {
          _estimateThen((est) {
            final a = _detector.undo(est);
            if (a != null) _handle(a);
            _restHint(est);
          });
        }
      case InkEvent.erase || InkEvent.restore:
        s.speechScheduler.unlockFromGesture();
        _cancelAutoAdvance();
        _turnWaits = false;
        final answered = _answered;
        _answered = null;
        if (e == InkEvent.erase && answered != null) unawaited(answered());
        _unmarkRubbedOut();
        // The verdict was about other ink: it goes at once. What it asked for
        // stays.
        if (_detector.phase == CheckPhase.recorded) hint.penDown(null);
        final a = _detector.clear();
        _strokeHint = null;
        if (a != null) _handle(a);
        if (_target.inkStrokes.isEmpty) {
          _estimateSeq++;
          _detector.undo(null);
        } else {
          _estimateThen((est) {
            _detector.undo(est);
            _restHint(est);
          });
        }
        _reschedule();
        notifyListeners();
      case InkEvent.clear:
        _cancelAutoAdvance();
        _unmarkRubbedOut();
        final a = _detector.clear();
        _strokeHint = null;
        if (_cwcCovered && _feedback == null) _cwcCovered = false;
        if (a != null) _handle(a);
        _reschedule();
        notifyListeners();
      case InkEvent.hover:
        _cancelAutoAdvance();
        final wasHeld = _detector.held;
        _detector.hover();
        if (_detector.held != wasHeld) {
          _reschedule();
          notifyListeners();
        }
    }
  }

  /// The pen rests over [est]. Unfinished writing gets the next help, and is
  /// not judged before that help was there. A finished word waits for its
  /// check, not for help.
  void _restHint(CompletionEstimate est) {
    if (est.completeness == Completeness.incomplete) {
      if (hint.penRest()) _detector.awaitHelp();
    } else if (est.completeness != Completeness.complete && _detector.nextWake == null) {
      hint.penRest();
    }
  }

  /// Where the pen is in the box, 0..1 each way (null: no box yet).
  Offset? _penInBox() {
    final f = _target.frame, at = _target.activeStroke?.samples.firstOrNull;
    if (f == null || at == null || f.width <= 0 || f.height <= 0) return null;
    return Offset((at.x - f.left) / f.width, (at.y - f.top) / f.height);
  }

  /// Estimates the target ink, then runs [then] unless the pen came down
  /// again or the card changed meanwhile.
  void _estimateThen(void Function(CompletionEstimate e) then) {
    final c = _card, item = _item, word = _word;
    if (c == null || (item == null && word == null)) return;
    final seq = ++_estimateSeq;
    final frame = _target.frame ?? LessonFrame.fitted(_target.surfaceWidth, _target.surfaceHeight);
    final ink = readInk(_target.inkStrokes, frame);
    final style = _styleOf(c);
    final ref = item != null && _refStrokes?.glyph == item.glyph ? _refStrokes : null;
    final Future<CompletionEstimate> f = ink.isEmpty
        ? Future.value(CompletionEstimate.empty)
        : word != null
        // Word cards: the detector's word estimator (ink extent along the
        // line, overall match, dots) against the rendered word.
        ? s.estimateWord(
            strokes: gradingStrokes(ink),
            frame: gradingFrame(frame),
            word: word.text,
            style: TextStyle(fontFamily: style.fontFamily, fontSize: frame.unit),
            styleKey: style.id,
            script: ScriptInfo.of(c.script).gradingKey,
            track: c.script,
          )
        : s.estimate(
            strokes: gradingStrokes(ink),
            frame: gradingFrame(frame),
            glyph: item!.glyph,
            style: TextStyle(fontFamily: style.fontFamily, fontSize: frame.unit),
            confusables: confusablesOf(s.catalog, item, c.hand),
            styleKey: style.id,
            script: ScriptInfo.of(c.script).gradingKey,
            reference: ref,
          );
    f.then(
      (est) {
        if (seq != _estimateSeq || !identical(c, _card) || _target.activeStroke != null) return;
        if (item != null && _detector.phase != CheckPhase.committed && _detector.phase != CheckPhase.recorded) {
          _updateStrokeHint(c, item, est);
        }
        then(est);
        _reschedule();
        notifyListeners();
      },
      onError: (Object err) {
        // An estimate that fails leaves the check to the tick or the stall.
        if (seq != _estimateSeq || !identical(c, _card)) return;
        then(const CompletionEstimate(Completeness.plausible));
        _reschedule();
        notifyListeners();
      },
    );
  }

  void _updateStrokeHint(learning.Card c, content.Item item, CompletionEstimate est) {
    final ref = _refStrokes;
    final traceLevel = c.assistance == learning.Assistance.demo || c.assistance == learning.Assistance.trace;
    final i = est.expectedNextStroke;
    if (!traceLevel || ref == null || ref.glyph != item.glyph || i == null || i >= ref.strokes.length) {
      _strokeHint = null;
      return;
    }
    if (est.missedInARow >= 2) {
      _strokeHint = StrokeHintView(
        glyph: item.glyph,
        index: i,
        median: _demo?.glyph == item.glyph ? _demo!.strokes[i] : [for (final p in ref.strokes[i].median) Offset(p.x, p.y)],
        cellSpace: ref.isCellSpace,
      );
    } else if (est.missedInARow == 0) {
      _strokeHint = null;
    }
  }

  void _reschedule() {
    _timer?.cancel();
    _timer = null;
    if (!_cardShown) return;
    final w = _detector.nextWake;
    if (w == null) return;
    _timer = Timer(w, () {
      _timer = null;
      final a = _detector.tick();
      if (a != null) _handle(a);
      _reschedule();
      notifyListeners();
    });
  }

  void _handle(CheckAction a) {
    switch (a) {
      case CommitAction():
        _strokeHint = null;
        E2e.log('auto-check commit reason=${a.reason.name} class=${a.estimate.completeness.name}');
        unawaited(_commitAttempt(a));
      case RecordAction():
        final r = _pendingRecord;
        _pendingRecord = null;
        if (r != null) unawaited(r());
      case ReopenAction():
        // Within the grace window: hide the verdict, record nothing.
        _pendingRecord = null;
        if (_counted case final key?) _notes.reopened(key);
        _counted = null;
        _openAgain();
        _target.unread = const {};
        E2e.log('auto-check reopened');
      case RetryAction():
        _openAgain();
        _attemptId = null;
        _target.unread = const {};
        E2e.log('auto-check retry');
    }
    notifyListeners();
  }

  // ------------------------------------------------------------ grading

  /// The check tick: grade now ("check now").
  @override
  void submit() {
    if (_card == null || _busy || _feedback != null && _assessment != null) return;
    if (_target.inkStrokes.isEmpty) {
      _feedback = const AttemptFeedbackView(legible: false, hints: [FeedbackNote('write in the box first', FeedbackTone.maybe)]);
      _assessment = null;
      notifyListeners();
      return;
    }
    // Ink written before the detector knew of it (tests, or a card shown
    // while writing): treat it as written.
    if (_detector.phase == CheckPhase.empty) _detector.penDown();
    final a = _detector.checkNow();
    _reschedule();
    if (a != null) {
      _strokeHint = null;
      unawaited(_commitAttempt(a));
    }
  }

  /// Grades the target slot and records the outcome and the attempt (the
  /// check tick, at once).
  Future<void> submitAttempt() async {
    if (_card == null || _busy || _feedback != null && _assessment != null) return;
    if (_target.inkStrokes.isEmpty) return submit();
    if (_detector.phase == CheckPhase.empty) _detector.penDown();
    final a = _detector.checkNow();
    _reschedule();
    if (a != null) await _commitAttempt(a);
  }

  /// Grades the target slot and shows the verdict. Records it at once for
  /// a check-tick commit, else after the grace window (or on "next").
  Future<void> _commitAttempt(CommitAction commit) async {
    final c = _card, item = _item, word = _word, planner = _planner;
    if (c == null || (item == null && word == null) || planner == null) return;
    final frame = _target.frame ?? LessonFrame.fitted(_target.surfaceWidth, _target.surfaceHeight);
    final ink = readInk(_target.inkStrokes, frame);
    if (ink.isEmpty) return;
    final reached = hint.reached, n = ++_checks;
    unawaited(hint.finish());
    _busy = true;
    notifyListeners();
    try {
      final info = ScriptInfo.of(c.script);
      final style = _styleOf(c);
      // A word is graded against the font rendering of the whole word, and
      // in windows along it (design D12): no confusables, no stroke order.
      final ref = item != null && _refStrokes?.glyph == item.glyph ? _refStrokes : null;
      Future<Assessment> gradeWord(ScriptStyle style, [List<GradingStroke>? other]) => s.gradeWord(
        strokes: other ?? gradingStrokes(ink),
        frame: gradingFrame(frame),
        word: word!.text,
        style: TextStyle(fontFamily: style.fontFamily, fontSize: frame.unit),
        styleKey: style.id,
        script: StyleProfile.defaultFor(info.gradingKey).script,
        track: c.script,
      );
      Future<Assessment> gradeInk(List<GradingStroke> strokes, ScriptStyle style) => word != null
          ? gradeWord(style, strokes)
          : s.grade(
              strokes: strokes,
              frame: gradingFrame(frame),
              glyph: item!.glyph,
              style: TextStyle(fontFamily: style.fontFamily, fontSize: frame.unit),
              confusables: confusablesOf(s.catalog, item, c.hand),
              competitors: competitorsOf(s.catalog, c.script, item),
              styleKey: style.id,
              profile: StyleProfile.forStyle(style.id, info.gradingKey),
              reference: ref,
            );
      var a = await gradeInk(gradingStrokes(ink), style);
      // The right word in the other hand is right.
      final second = planner.hasTwoHands(c) && c.reads == null ? s.secondHandOf(c.script) : null;
      if (word != null && second != null && !a.legible && !a.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) {
        final other = c.hand == null ? second.styleFor(c.script) : s.modelStyle(c.script);
        final there = await gradeWord(other);
        if (there.legible) {
          a = there.copyWith(otherHand: other.id);
        } else if (there.byEye) {
          a = there;
        }
      }
      // The big letter, where the small one is taught: no other letter.
      if (word == null && !a.legible && twoShapes(item!.glyph) && turnedAlone(item.glyph) != null) {
        final big = await s.gradeWord(
          strokes: gradingStrokes(ink),
          frame: gradingFrame(frame),
          word: turnedCase(item.glyph)!,
          style: TextStyle(fontFamily: style.fontFamily, fontSize: frame.unit),
          styleKey: style.id,
          script: StyleProfile.defaultFor(info.gradingKey).script,
          track: c.script,
        );
        // It is that one as it stands, not the small one again.
        if (big.legible && big.otherCase.isEmpty) a = a.copyWith(otherCase: const [0]);
      }
      final byEye = a.byEye;
      final inkPoints = pointsOfInk(gradingStrokes(ink));
      // Why it was refused, before it is shown, so that the sentence changes
      // once for each check. Given up when the ink changes meanwhile.
      bool stale() => !identical(c, _card) || n != _checks || _detector.phase != CheckPhase.committed && _detector.phase != CheckPhase.recorded;
      final causes = a.legible || byEye || a.otherCase.isNotEmpty || stale()
          ? const <Cause>[]
          : await findCauses(
              a,
              NoteContext(text: word?.text ?? item!.glyph, script: info.gradingKey, ink: inkPoints, isWord: word != null),
              (other) => gradeInk([for (final s in other) GradingStroke([for (final p in s) GPoint(p.x, p.y)])], style),
              look: Look(limit: CauseLimits.time, cancelled: stale),
            );
      // The hand it was written in, where its record is kept.
      final written = (c.hand == null) == (a.otherHand == null) ? null : c.hand ?? second?.id ?? ScriptInfo.of(c.script).secondHand?.id;
      // Reopened, rubbed out and checked again, or moved on while grading:
      // drop this verdict.
      if (stale()) return;
      // The learner is still rewriting: what was asked for stays on the page,
      // and no new fault is found in half a letter.
      if (_kept != null && commit.unfinished && commit.reason == CommitReason.stall && !a.legible) {
        _detector.waitOn();
        return;
      }
      final now = s.clock();
      final duration = writingTime(ink);
      // Ink only the eye could compare was no attempt.
      final retry = _detector.retry && !_byEye || _firstRecorded;
      final hard = !retry && reached.index < HintStep.fadeIn.index && !_hintRevealed && planner.openIsHard;
      if (retry && !byEye) planner.noteRetry(legible: a.legible);
      final expected = _firstExpected ?? _expectedFor(c, planner);
      final ratio = expected == null || expected.inMicroseconds <= 0
          ? null
          : duration.inMicroseconds / expected.inMicroseconds;
      final before = _itemState(c);
      final facts = AttemptFacts(
        assessment: a,
        script: c.script,
        itemKey: _keyOf(c, written),
        text: item?.glyph ?? word!.text,
        isWord: word != null,
        square: info.cjk,
        strokes: ink.length,
        firstTry: !retry,
        reached: reached,
        recall: _atRecall(c),
        state: _stateOf(c),
        met: before?.met ?? false,
        bestBeauty: before?.bestBeauty,
        hand: written,
        // Judged against the wrong hand, it only looked unfinished.
        // And what is all there but out of its place only seems to lack a part.
        unfinished: commit.unfinished && a.otherHand == null && causes.isEmpty,
        wordQuality: word == null ? null : wordQuality(a, gradingStrokes(ink), StyleProfile.forStyle(style.id, info.gradingKey), letters: word.text.runes.length),
        mayShine: _rewards.mayShine,
      );
      _assessment = a;
      // Known, but written so that it could be missed: neither right nor wrong.
      final untidy = !retry &&
          item != null &&
          _atRecall(c) &&
          creditFor(c.assistance, reached, known: true).level == learning.Assistance.recall &&
          config.accelerates(_learnerProfile) &&
          config.untidyScripts.contains(info.gradingKey) &&
          learning.knownUntidy(a, met: facts.met || facts.state.isAcquiredOrBetter, config: config);
      // Ink too far outside the box was not read: it says so by being faint.
      _target.unread = ink.length == _target.inkStrokes.length ? const {} : _target.inkStrokes.toSet().difference(ink.toSet());
      final counts = !facts.unfinished || commit.reason == CommitReason.manual;
      final refusals = _notes.refusals(facts.itemKey);
      final teacher = TeacherVerdict.of(
        a,
        causes: causes,
        missing: commit.estimate.missing,
        remarkOn: (n) => remarkFor(n, script: info.gradingKey, track: c.script, text: facts.text, hand: written, last: _cardsSinceRemark == 0 ? null : _lastRemark),
        context: NoteContext(
          text: facts.text,
          script: info.gradingKey,
          ink: inkPoints,
          unread: _unreadShare(ink) > 0.2,
          counts: counts,
          isWord: facts.isWord,
          met: facts.met,
          calligraphy: s.calligraphyFeedback,
          print: written == null,
          memory: _notes,
          itemKey: facts.itemKey,
          spelling: word == null ? null : (at) => speltWord(word.text, at, lang: s.catalog.track(c.script)?.language?.tag ?? ''),
        ),
        facts: facts,
        untidy: untidy,
        unfinished: facts.unfinished,
      );
      _counted = _notes.refusals(facts.itemKey) > refusals ? facts.itemKey : null;
      _feedback = (byEye
          ? const AttemptFeedbackView(legible: false, verdictTone: FeedbackTone.maybe, compare: true)
          : toneFeedback(
        legible: a.legible,
        teacher: teacher,
        paceRatio: ratio,
        hard: hard,
        untidy: untidy,
        facts: facts,
      )).withHighlight(teacher.highlight(a, facts.text));
      if (teacher.remark case final r?) _saw(r);
      _checkedInk = ink;
      _forgetKept();
      _disputed = false;
      _refused = a.legible || byEye || untidy
          ? null
          : BenchRecord(
              asked: facts.text,
              track: c.script,
              at: now,
              frame: frame,
              surface: (_target.surfaceWidth, _target.surfaceHeight),
              strokes: [..._target.inkStrokes],
              said: Said.right,
              result: {'legible': false, 'style': style.id, 'said': ?teacher.hint?.text, 'scores': a.scores.toJson()},
            );
      final reward = _reward = byEye ? null : _rewards.decide(facts);
      E2e.log(
        'attempt graded legible=${a.legible} ${c.script}:${c.itemId} reason=${commit.reason.name}${retry ? ' retry' : ''}',
      );

      // Heard as the verdict appears, first try or retry: not after the
      // grace window and the storage writes. Reopening the attempt stops it.
      if (a.legible) _playCompletionAudio(c);

      final credit = creditFor(c.assistance, reached, known: _stateOf(c).isAcquiredOrBetter);
      final level = credit.level;
      // A copy card shows its answer beside the box: its start is never a
      // search of memory. A memory card's counts when the box was blank.
      final copies = c.assistance.index < learning.Assistance.recall.index;
      final startCounts = copies || hint.startCounts;
      final snapshot = _target.toAttempt(
        id: '${planner.sessionId}-${_done + 1}${retry ? '-retry' : ''}',
        itemId: c.itemId,
        script: c.script,
        styleId: style.id,
        assistance: level,
        frame: frame,
      );
      final gStrokes = gradingStrokes(ink);
      final firstStrokeT = ink.isEmpty ? null : ink.map((st) => st.downT).reduce((x, y) => x < y ? x : y);
      final latencyMs = firstStrokeT == null
          ? null
          : snapshot.originAt.difference(snapshot.presentedAt).inMilliseconds + firstStrokeT ~/ 1000;
      final kin = computeKinematics(gStrokes, initiationLatencyMs: latencyMs);
      final meta = <String, Object?>{
        'session': planner.sessionId,
        'durationMs': duration.inMilliseconds,
        'assessment': a.toJson(),
        'retry': retry,
        'help': ?hint.help,
        ..._rewards.metaOf(reward),
        if (c.hand != null) 'hand': c.hand,
        if (c.reads != null) 'reads': c.reads,
        if (!retry && planner.isEarly) 'early': true,
        if (!retry) 'phase': ?planner.openPhase?.name,
        'otherHand': ?a.otherHand,
        if (untidy) 'untidy': true,
        'kinematics': {
          if (kin.initiationLatencyMs != null) 'initiationLatencyMs': kin.initiationLatencyMs,
          'rhythmVariance': kin.rhythmVariance,
          'velocityPeaksPerStroke': kin.velocityPeaksPerStroke,
          'smoothness': kin.smoothness,
        },
        ..._checkMeta(commit, a, duration, expected, ink, snapshot),
      };
      Future<void> record() async {
        if (!identical(c, _card)) return;
        if (byEye) {
          // Nothing is known about this ink: nothing is counted or kept, and
          // the card is still open for a first attempt.
          _byEye = !_firstRecorded;
          return;
        }
        if (!retry) {
          final synthetic = _activeMorphLine != null || _activeClozeScene != null || _stripTargets != null;
          Duration? exp;
          String storeKey = c.itemId;
          if (!synthetic && untidy) {
            planner.answeredUntidy();
            storeKey = _keyOf(c, written);
          } else if (!synthetic) {
            final outcome = attemptOutcome(
              a,
              itemId: c.itemId,
              script: c.script,
              level: level,
              duration: duration,
              at: now,
              initiationLatencyMs: startCounts ? kin.initiationLatencyMs : null,
              rhythmVariance: kin.rhythmVariance,
              smoothness: kin.smoothness,
              hinted: credit.hinted,
              scheduled: credit.scheduled,
            );
            if (credit.strains) planner.noteHint();
            // The planner learns the start from copy cards itself.
            if (_reads && !copies && startCounts && a.legible) s.handReader.learnPrompt(kin.initiationLatencyMs);
            final updated = planner.recordOutcome(outcome);
            planner.amend(
              updated.key,
              (st) => st.copyWith(
                fullShown: fullShownAfter(st.fullShown, reached, legible: a.legible),
                bestBeauty: _rewards.bestBeautyAfter(st.bestBeauty, a),
              ),
            );
            exp = updated.recent.isEmpty ? null : updated.recent.last.expected;
            if (!_reads && a.legible && level == learning.Assistance.recall && updated.state.isAcquiredOrBetter && exp != null) {
              // A child's cards follow fixed rules, at their own pace.
              final factor = s.baseline.secondsPerStroke / s.plainBaseline.secondsPerStroke;
              s.handReader.learnPace(factor * duration.inMicroseconds / exp.inMicroseconds);
            }
            storeKey = updated.key;
          }
          // Count the first attempt before yielding to storage. A clear
          // during that write starts a retry on this same card.
          _firstExpected = exp;
          _firstRecorded = true;
          if (!untidy) _rewards.recorded(facts, reward, hot: planner.heat.hot);
          _log(c, legible: a.legible, ratio: ratio, hard: hard);
          _done++;
          if (c.isWord) _roundWords++;
          if (a.legible && ratio != null) {
            // Smooth rolling stroke-velocity adaptation (drives single-stroke wait scaling).
            _velocityFactor = (_velocityFactor * 0.75 + ratio.clamp(0.55, 1.35) * 0.25).clamp(0.55, 1.35);
          }
          notifyListeners();
          if (!synthetic) await _persist(planner);
          final id = await s.addAttempt(
            storedAttempt(
              snapshot,
              itemId: storeKey,
              extraMeta: {...meta, if (exp != null) 'expectedMs': exp.inMilliseconds},
            ),
          );
          if (!identical(c, _card) || !identical(a, _assessment)) return;
          _attemptId = id;
          if (a.legible) {
            // The learner's own shapes are kept for the first hand only.
            if (item != null && s.localAdaptation && written == null) {
              unawaited(s.recordPersonalHand(c.script, item.glyph, gStrokes));
            }
            _scheduleAutoAdvance(c, ratio);
          }
        } else {
          // Only the first attempt counts: a retry is practice only.
          final key = _keyOf(c, written);
          final id = await s.addAttempt(
            storedAttempt(
              snapshot,
              itemId: key,
              extraMeta: {...meta, if (expected != null) 'expectedMs': expected.inMilliseconds},
            ),
          );
          if (identical(c, _card) && identical(a, _assessment)) _attemptId = id;
        }
        E2e.log('attempt recorded ${c.script}:${c.itemId}${retry ? ' retry' : ''}');
      }

      if (commit.grace == null) {
        _detector.markRecorded();
        _busy = false;
        notifyListeners();
        await record();
      } else {
        _pendingRecord = record;
        _pendingUnfinished = commit.unfinished;
        notifyListeners();
      }
    } finally {
      if (n == _checks) _busy = false;
      notifyListeners();
    }
  }

  /// The share of the ink in the box's surface that lies too far outside the
  /// box to be read.
  double _unreadShare(List<InkStroke> read) {
    if (read.length == _target.inkStrokes.length) return 0;
    double length(Iterable<InkStroke> l) => l.fold(0, (sum, s) => sum + pathLength([for (final p in s.samples) P2(p.x, p.y)]));
    final all = length(_target.inkStrokes);
    return all <= 0 ? 0 : 1 - length(read) / all;
  }

  /// Where the record of [c], written in [hand], is kept: a letter in its
  /// second hand has its own.
  String _keyOf(learning.Card c, [String? hand]) {
    final key = _learningItem(c)?.stateKey ?? c.itemId;
    return hand == null || c.isWord ? key : '$key@$hand';
  }

  /// The planner's item behind [c] (a letter, or a word).
  learning.LearningItem? _learningItem(learning.Card c) =>
      s.wordEntry(c.itemId)?.item ?? s.itemsFor(c.script).where((i) => i.id == c.itemId).firstOrNull;

  /// Expected time for [c] before its first attempt is recorded.
  Duration? _expectedFor(learning.Card c, learning.SessionPlanner planner) {
    final li = _learningItem(c);
    if (li == null) return null;
    final mastered = planner.masteredCount(c.script);
    return learning.expectedTime(li, s.baseline, config.noveltyFactor(mastered));
  }

  /// Speed, accuracy, proficiency and the automatic-check log (research
  /// §4.9, §6) stored with the attempt.
  Map<String, Object?> _checkMeta(
    CommitAction commit,
    Assessment a,
    Duration duration,
    Duration? expected,
    List<InkStroke> ink,
    Attempt snapshot,
  ) {
    final speed = expected == null ? null : learning.speedScore(duration, expected, longestPause: longestPause(ink));
    final o = a.order;
    final accuracy = learning.accuracyScore(
      legible: a.legible,
      shape: a.scores.match > 0 ? a.scores.match : a.scores.shape,
      proportion: a.scores.proportion,
      position: a.scores.position,
      orderCorrect: o == null ? null : o.countOk && o.orderErrors.isEmpty && o.directionErrors.isEmpty,
    );
    final first = ink.isEmpty ? null : ink.map((st) => st.downT).reduce((x, y) => x < y ? x : y);
    return {
      'fluency': {
        'tier': (_word != null ? learning.FluencyTier.words : learning.FluencyTier.letters).name,
        'speed': speed,
        'accuracy': accuracy,
        'proficiency': learning.proficiency(
          accuracy,
          speed,
          _word != null ? learning.FluencyTier.words : learning.FluencyTier.letters,
        ),
      },
      'autoCheck': {
        'commitReason': commit.reason.name,
        'class': commit.estimate.completeness.name,
        'missing': commit.estimate.missing.toList(),
        'waitMs': commit.wait.inMilliseconds,
        'gapMs': _detector.gap.inMilliseconds,
        'pace': _detector.pace.name,
        'auto': _detector.auto,
        'reopened': _detector.reopens,
        'undos': _detector.undos,
        'hoverAvailable': _detector.hoverSeen || _target.hoverSeen,
      },
      // Latency to first ink (retrieval), kept apart from motor speed.
      if (first != null) 'latencyMs': snapshot.originAt.difference(snapshot.presentedAt).inMilliseconds + first ~/ 1000,
    };
  }

  @override
  void next() {
    final r = _pendingRecord;
    _pendingRecord = null;
    if (r != null) {
      _detector.markRecorded();
      unawaited(r());
    }
    if (_byEye && !_firstRecorded && _activeMorphLine == null && _activeClozeScene == null && _stripTargets == null) {
      _planner?.comparedByEye();
    }
    final skipped = _feedback == null || _assessment == null || _byEye && !_firstRecorded;
    final c = _card;
    if (skipped && c != null) _log(c);
    _done = skipped ? _done + 1 : _done;
    if (_activeMorphLine != null) {
      final line = _activeMorphLine!;
      if (_morphStepIndex + 1 < line.words.length) {
        presentMorphLine(line, stepIndex: _morphStepIndex + 1);
        return;
      }
      _activeMorphLine = null;
    }
    if (_activeClozeScene != null) {
      final scene = _activeClozeScene!;
      if (_clozeBlankIndex + 1 < scene.blanks.length) {
        presentClozeScene(scene, blankIndex: _clozeBlankIndex + 1);
        return;
      }
      _activeClozeScene = null;
    }
    if (_stripTargets != null) {
      _stripTargets = null;
      _stripResults = [];
    }
    if (_feedback?.help == FeedbackHelp.letGo && identical(_planner?.issued.lastOrNull, c)) _planner!.letGo();
    _advance();
    notifyListeners();
  }

  @override
  void rate(bool? up) {
    _cancelAutoAdvance();
    _rating = up;
    final a = _assessment;
    final c = _card;
    if (a != null) {
      final style = c == null ? null : _styleOf(c);
      final profile = c == null || style == null
          ? null
          : StyleProfile.forStyle(style.id, ScriptInfo.of(c.script).gradingKey);
      s.rateAttempt(_attemptId, a, up, styleId: style?.id, profile: profile);
    }
    notifyListeners();
  }

  // ------------------------------------------------------------ the run

  void _log(learning.Card c, {bool? legible, double? ratio, bool hard = false}) => _runLog.add(
    _RunEntry(
      script: c.script,
      word: c.isWord,
      review: c.isReview || c.purpose == learning.CardPurpose.consolidation,
      fresh: c.isNew,
      legible: legible,
      ratio: ratio,
      hard: hard,
    ),
  );

  List<String> get _runScripts => _focus.among(s.targets);

  String _placementNote(String t) {
    final p = _planner;
    if (p != null && p.isPlacing(t)) return 'finding your level';
    final r = p?.proficiency[t] ?? s.proficiency[t];
    if (r == null) return 'from the first letters';
    final lvl = r.placedLevel;
    if (r.placedAt == null || lvl == null) return r.silent ? 'the first cards find your level' : 'from the first letters';
    if (lvl < 0) return 'carrying on where you were';
    final groups = p?.groupsOf(t).length ?? 0;
    if (groups > 0 && lvl >= groups) return 'placed at words';
    return 'placed past ${lvl + 1} letter group${lvl == 0 ? '' : 's'}';
  }

  @override
  RunSettingsView get runSettings {
    return RunSettingsView(
      scripts: [
        for (final t in _runScripts)
          RunScriptSettingView(
            id: t,
            name: _scriptName(t),
            scriptCode: ScriptInfo.of(t).iso,
            placement: _placementNote(t),
          ),
      ],
      focus: focus.line,
      roundCards: roundCards,
      round: _round,
      cards: _runLog.length,
      autoCheck: s.autoCheck,
      checkPace: CheckPaceOption.values.byName(s.checkPace.name),
    );
  }

  RunTallyView _tally(String label, Iterable<_RunEntry> entries, {String? scriptId, CardKind? kind}) {
    final l = entries.toList();
    final checked = l.where((e) => e.legible != null).toList();
    final ratios = [for (final e in checked) ?e.ratio]..sort();
    return RunTallyView(
      label: label,
      cards: l.length,
      checked: checked.length,
      legible: checked.where((e) => e.legible!).length,
      pace: ratios.isEmpty ? null : ratios[ratios.length ~/ 2],
      scriptId: scriptId,
      scriptCode: scriptId == null ? null : ScriptInfo.of(scriptId).iso,
      kind: kind,
    );
  }

  @override
  RunOverviewView get runOverview {
    bool Function(_RunEntry) of(CardKind k) => switch (k) {
      CardKind.letters => (e) => !e.word,
      CardKind.words => (e) => e.word,
      CardKind.reviews => (e) => e.review,
      CardKind.newLetters => (e) => e.fresh,
    };
    return RunOverviewView(
      round: _round,
      focus: focus.line,
      hard: _runLog.where((e) => e.hard).length,
      hardWritten: _runLog.where((e) => e.hard && e.legible == true).length,
      total: _tally('all cards', _runLog),
      scripts: [
        for (final t in _runScripts)
          _tally(_scriptName(t), _runLog.where((e) => e.script == t), scriptId: t),
      ],
      kinds: [
        for (final k in CardKind.values) _tally(kindLabel(k), _runLog.where(of(k)), kind: k),
      ],
    );
  }

  @override
  void restartRun() {
    E2e.log('run restarted');
    _start();
    notifyListeners();
  }

  @override
  void setCardShown(bool shown) {
    if (shown == _cardShown) return;
    _cardShown = shown;
    hint.setShown(shown);
    if (!shown) _cancelAutoAdvance();
    _reschedule();
  }

  @override
  QuickSettingsView get quickSettings => QuickSettingsView(
    ttsMuted: s.ttsMuted,
    autoSpeakWords: s.autoSpeakWords,
    letterAudioMode: LetterAudioMode.values.firstWhere(
      (m) => m.name == s.letterAudioMode,
      orElse: () => LetterAudioMode.words,
    ),
    speechRate: SpeechRateOption.values.firstWhere(
      (r) => r.name == s.speechRate,
      orElse: () => SpeechRateOption.normal,
    ),
    autoAdvance: s.autoAdvance,
    autoCheck: s.autoCheck,
    checkPace: CheckPaceOption.values.byName(s.checkPace.name),
    touchWriting: _target.allowTouch,
    calligraphyFeedback: s.calligraphyFeedback,
    writingSize: s.writingSize,
    pen: s.pen,
  );

  @override
  void setTtsMuted(bool value) => unawaited(s.setSetting(SettingKeys.ttsMuted, value));

  @override
  void setAutoSpeakWords(bool value) => unawaited(s.setSetting(SettingKeys.autoSpeakWords, value));

  @override
  void setLetterAudioMode(LetterAudioMode mode) => unawaited(s.setSetting(SettingKeys.letterAudioMode, mode.name));

  @override
  void setSpeechRate(SpeechRateOption rate) => unawaited(s.setSetting(SettingKeys.speechRate, rate.name));

  @override
  void setAutoAdvance(bool value) {
    if (!value) _cancelAutoAdvance();
    unawaited(s.setSetting(SettingKeys.autoAdvance, value));
  }

  @override
  void setAutoCheck(bool value) => unawaited(s.setSetting(SettingKeys.autoCheck, value));

  @override
  void setCheckPace(CheckPaceOption pace) => unawaited(s.setSetting(SettingKeys.checkPace, pace.name));

  @override
  void setTouchWriting(bool value) {
    _known.allowTouch = _target.allowTouch = value;
    unawaited(s.setSetting(SettingKeys.touchWriting, value));
    notifyListeners();
  }

  @override
  void setCalligraphyFeedback(bool value) => unawaited(s.setSetting(SettingKeys.calligraphyFeedback, value));

  @override
  void setWritingSize(WritingSize size) => unawaited(s.setSetting(SettingKeys.writingSize, size.name));

  @override
  void setPen(PenSettings pen) => unawaited(s.setSetting(SettingKeys.pen, pen.toJson()));

  @override
  InputClass? get observedInput => s.observedInput;

  /// Whether the current card is on screen (tests).
  @override
  bool get cardShown => _cardShown;

  @override
  List<StyleSampleView> get styles {
    final c = _card;
    if (c == null || _view == null) return const [];
    // Recall: the samples would show the answer before it is written.
    if (_view!.hidesModel && _feedback == null) return const [];
    // Where the hands are two, the tag on the slot says which; one model
    // leaves nothing to choose.
    if (c.hand != null || _view!.hand != null && ScriptInfo.of(c.script).styles.length < 2) return const [];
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

/// The label of a kind of card on the run overview.
String kindLabel(CardKind k) => switch (k) {
  CardKind.letters => 'letters',
  CardKind.words => 'words',
  CardKind.reviews => 'reviews',
  CardKind.newLetters => 'new letters',
};

/// One card of the run, for the overview.
class _RunEntry {
  const _RunEntry({
    required this.script,
    required this.word,
    required this.review,
    required this.fresh,
    this.legible,
    this.ratio,
    this.hard = false,
  });

  final bool hard;
  final String script;
  final bool word;
  final bool review;
  final bool fresh;

  /// Null: moved on without a check.
  final bool? legible;
  final double? ratio;
}

extension on String {
  /// First user-perceived letter (good enough for Latin transliterations).
  String get characters1 => String.fromCharCode(runes.first);
}

