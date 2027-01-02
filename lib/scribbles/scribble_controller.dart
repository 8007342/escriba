// ignore_for_file: prefer_initializing_formals

/// The scribble on the page: which one it is, what is written in its box, the
/// check, what is recorded, and when the page turns (`nf-scribbles` D5 to D8,
/// D13). The pages, the sticker and the quick settings read it.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart' as pkg_clock;
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../app/adapters.dart';
import '../app/case_reason.dart' as case_;
import '../app/demo_loader.dart';
import '../app/help_credit.dart';
import '../app/hint_sequence.dart';
import '../app/kept_feedback.dart';
import '../app/remarks.dart';
import '../app/teacher_feedback.dart';
import '../app/reading_margin.dart';
import '../app/rewards.dart';
import '../app/nearness.dart';
import '../app/script_info.dart';
import '../app/services.dart';
import '../app/view_models.dart';
import '../audio/audio.dart' show adaptedSpeechRate;
import '../audio/riffle_sound.dart';
import '../bench/bench_file.dart' show BenchRecord, Said;
import '../content/content.dart' show Item, ScriptDirection;
import '../grading/grading_core.dart';
import '../grading/reading.dart' show LookOver, ReadingConfig;
import '../ink/model.dart';
import '../learning/learning.dart' as learning;
import 'answer_judge.dart';
import 'cells.dart';
import 'compose.dart';
import 'deck.dart';
import 'doodles.dart';
import 'face.dart';
import 'hint_flow.dart';
import 'items.dart';
import 'level.dart';
import 'library.dart';
import 'met.dart';
import 'model.dart';
import 'mulberry.dart' show Mulberry32, hash32;
import 'other_answers.dart';
import 'reading.dart';
import 'scribble_config.dart';
import 'scribble_progress.dart';
import 'spec.dart';
import 'slips.dart' show timeToRead;
import 'spoken_place.dart' show spokenText;
import 'steps.dart';

export 'hint_flow.dart' show ScribbleHints;

/// Where the files come from.
class ScribbleSource {
  const ScribbleSource();

  Future<ScribbleIndex> index() async => ScribbleIndex.parse(await rootBundle.loadString('$scribbleAssets/index.json'));
  Future<ScribbleLibrary> library() => ScribbleLibrary.load();

  /// Null: not arrived yet.
  Future<List<ScribbleSentence>?> sentences(String lang) => ScribbleLibrary.loadSentences(lang);

  /// The help with them in the language [within], by their number.
  Future<Map<int, ScribbleHelp>> help(String lang, String within, List<ScribbleSentence> of) => ScribbleLibrary.loadHelp(lang, within, of);
  /// The other words that are right too. Null: not here.
  Future<OtherAnswers?> others(String lang) => OtherAnswers.load(lang);
}

/// The settings of Scribbles in `Profile.settings`.
abstract final class ScribbleKeys {
  static const deck = 'scribble.deck', done = 'scribble.done';
  static const next = 'scribble.next', hints = 'scribble.hints', topic = 'scribble.topic';
  static const from = 'scribble.from', read = 'scribble.read';
  static const sounds = 'scribble.sounds';
}

/// Whether the page turns by itself, and how long after the reading.
enum NextScribble {
  off(null),
  slow(Duration(milliseconds: 4000)),
  fast(Duration(milliseconds: 1200));

  const NextScribble(this.wait);
  final Duration? wait;
}

/// How far the scribble is.
enum ScribblePhase { writing, wrong, right }

/// What is written in the gap: [text] in [style], of the hand [hand] (null:
/// the script's first).
class _Writing {
  const _Writing(this.text, this.style, this.hand);

  final String text;
  final ScriptStyle style;
  final String? hand;
}

/// Another word that is right too, as it was graded.
typedef _Other = ({OtherAnswer word, _Writing by, Assessment seen});

/// A scribble answered right, for the postcard of `nf-share-scribble`:
/// `compose` with the same sentence, [seed] and [template] gives its look on
/// another paper, and [strokes] stand in its box as they stood in [frame].
@immutable
class ScribbleAnswer {
  const ScribbleAnswer({
    required this.sentence,
    required this.seed,
    required this.template,
    required this.strokes,
    required this.frame,
    required this.level,
  });

  /// As it was written: with another word in its gap when that was right too.
  final ScribbleSentence sentence;
  final int seed;
  final String template;

  /// Upright, in the coordinates of [frame].
  final List<InkStroke> strokes;
  final LessonFrame frame;
  final RewardLevel level;
}

/// A part of the answer with its own guide lines and ink (`r4-page` D2), as
/// its box sees it.
class ScribbleCell implements WritingBoxView {
  ScribbleCell._(this._c, this.ink);

  final ScribbleController _c;
  final InkController ink;
  String text = '';
  StrokeDemoView? _demo;

  /// After a check: whether this part can be read, and the marks on its ink.
  bool? right;
  InkHighlightView? marks;
  List<InkStroke> _checked = const [];

  /// Of the check before, while the answer is written again: its marks.
  final _kept = KeptFeedback();
  AttemptFeedbackView? get kept => _c.feedback == null ? _kept.view : null;

  @override
  HintSequence get hint => _c.hint;

  /// The strokes are shown where the next ones are to be written.
  @override
  StrokeDemoView? get demo => identical(_c._next, this) ? _demo : null;
  @override
  RewardView? get reward => identical(_c.cells.last, this) ? _c.reward : null;
  @override
  bool get fire => false;
  @override
  void addListener(VoidCallback listener) => _c.addListener(listener);
  @override
  void removeListener(VoidCallback listener) => _c.removeListener(listener);
}

class ScribbleController extends ChangeNotifier implements WritingBoxView {
  /// [planner]: the session under way, told of every item that changes.
  /// [card]: the box of the practice card, which knows whether a pen is used.
  /// [confusables] and [competitors]: the letters one may be taken for.
  ScribbleController(
    this.s, {
    required learning.SessionPlanner? Function() planner,
    required InkController card,
    required List<String> Function(Item item, String? hand) confusables,
    required List<String> Function(String track, Item item) competitors,
  }) : _planner = planner,
       _card = card,
       _confusables = confusables,
       _competitors = competitors {
    cells = [_cell(0)];
    hint
      ..prefs = (() => s.hintPrefs)
      ..setShown(false);
    flow.addListener(notifyListeners);
    s.speech.isSpeaking.addListener(_voice);
    s.addListener(_servicesChanged);
  }

  /// Tests give their own.
  static ScribbleSource source = const ScribbleSource();

  final AppServices s;
  final learning.SessionPlanner? Function() _planner;
  final InkController _card;
  final List<String> Function(Item item, String? hand) _confusables;
  final List<String> Function(String track, Item item) _competitors;

  late final Rewards _rewards = Rewards(s);
  late final _scheduler = learning.ReviewScheduler(config: _planner()?.config ?? const learning.PacingConfig());

  @override
  final HintSequence hint = HintSequence(
    // Longer on the whole model than a card stands before the strokes come.
    config: const HintTimingConfig(fullBase: 4.5, fullBaseNew: 3.5, fullMax: 10),
    strokesYield: true,
  );

  /// When help comes, and the notes round the page.
  late final HintFlow flow = HintFlow(hint, prefs: () => s.hintPrefs);
  void _voice() => flow.voice = s.speech.isSpeaking.value;

  /// The ink of the first box; most scribbles have no other.
  final InkController ink = InkController();

  /// The parts of the answer on the page, in reading order, and all there ever
  /// were.
  late List<ScribbleCell> cells;
  final List<ScribbleCell> _allCells = [];

  ScribbleCell _cell(int i) {
    while (_allCells.length <= i) {
      final own = _allCells.isEmpty ? ink : InkController();
      own.onEvent = (e) => _inkEvent(e, own);
      _allCells.add(ScribbleCell._(this, own));
    }
    return _allCells[i];
  }

  /// The first part without ink.
  ScribbleCell get _next => cells.where((c) => c.ink.strokes.isEmpty).firstOrNull ?? cells.last;
  bool get _written => cells.any((c) => c.ink.strokes.isNotEmpty);
  bool get _blank => cells.every((c) => c.ink.inkStrokes.isEmpty);

  /// Several words have a box each.
  bool apart = false;

  /// Gives the parts their text, once the page is laid out.
  void _share(ScribbleSpec spec) {
    final texts = spec.cells.isEmpty ? [_writing.text] : [for (final c in spec.cells) c.text];
    if (listEquals(texts, [for (final c in cells) c.text])) return;
    cells = [for (final (i, t) in texts.indexed) _cell(i)..text = t];
    for (final c in cells.skip(1)) {
      _ready(c.ink);
    }
    for (final c in cells) {
      c
        .._demo = null
        ..right = null
        ..marks = null;
    }
    if (cells.length > 1) _loadDemos(sentence!);
  }

  void _ready(InkController ink, {DateTime? now}) => ink
    ..allowTouch = s.touchWriting && _card.allowTouch && this.ink.allowTouch
    ..onFirstPen = _pen
    ..startAttempt(presentedAt: now ?? s.clock());
  late final CompletionDetector _detector = CompletionDetector(clock: pkg_clock.clock.now);
  Timer? _check;

  // ------------------------------------------------------------- the files

  ScribbleIndex? index;
  ScribbleLibrary? library;
  final Map<String, List<ScribbleSentence>> _sentences = {};
  Future<void>? _loading;
  bool _disposed = false;

  /// The languages learned that have scribbles, as in [index].
  List<String> get languages => [for (final t in s.targets) ?index?.ofTrack(t)];

  /// There is a sticker, and a page behind it.
  bool get offered => languages.isNotEmpty;

  /// The files are not here, and nothing is on its way.
  bool get missing => offered && sentence == null && _asked && _loading == null;
  bool _asked = false;

  /// Asks which languages have scribbles: enough for the sticker.
  Future<void> loadIndex() async {
    if (index != null) return;
    try {
      index = await source.index();
    } catch (_) {
      return;
    }
    if (_disposed) return;
    notifyListeners();
    // The notebook opens on a scribble: it is there when the cover is.
    if (_opened || _here) unawaited(load());
  }

  /// Fetches what is missing: the sentences of every language learned too, so
  /// that they are there without a network.
  Future<void> load() => _loading ??= _load().whenComplete(() {
    _loading = null;
    _asked = true;
    if (_disposed) return;
    if (_here && sentence == null && _deckNow != null) reopen();
    notifyListeners();
  });

  Future<void> _load() async {
    try {
      index ??= await source.index();
      for (var tried = <String>{}; ;) {
        final lang = languages.where((l) => !_sentences.containsKey(l) && tried.add(l)).firstOrNull;
        if (lang == null) break;
        final l = await source.sentences(lang);
        if (l != null) _sentences[lang] = l;
      }
      for (final lang in languages) {
        await _loadHelp(lang);
      }
      if (offered) library ??= await source.library();
      languages.forEach(_loadOthers);
    } catch (_) {
      // Not here yet: the next tap asks again.
    }
  }

  // --------------------------------------------------------------- the help

  /// By language, and the language it is in.
  final Map<(String, String), Map<int, ScribbleHelp>> _help = {};
  final Set<(String, String)> _helping = {}, _helpless = {};

  (String, String) _helpKey(String lang) => (lang, helpLanguage(lang, s.understood));

  Future<void> _loadHelp(String lang) async {
    final k = _helpKey(lang), of = _sentences[lang];
    if (of == null || _help.containsKey(k) || !_helping.add(k)) return;
    try {
      final got = await source.help(lang, k.$2, of);
      if (got.isNotEmpty) _help[k] = got;
    } catch (_) {
      // Without it the page has fewer hints.
    } finally {
      _helping.remove(k);
    }
  }

  /// What explains the scribble on the page (null: nothing does, or it has not
  /// arrived). A sentence made from another by widening its gap has the
  /// other's.
  ScribbleHelp? get help {
    final x = sentence;
    if (x == null || x.isWhole) return null;
    final all = _help[_helpKey(x.lang)];
    return all?[x.number] ?? all?[x.number % ScribbleConfig.stepsApart];
  }

  /// How its words sound in Latin letters; without the missing ones before
  /// the answer.
  List<WordReading> get readings => sentence == null ? const [] : transliterationOf(sentence!, answered: answer != null && !wroteOther);

  /// Whether that stands over the words.
  bool get soundsShown => s.profile.settings[ScribbleKeys.sounds] == true;
  set soundsShown(bool v) => unawaited(s.setSetting(ScribbleKeys.sounds, v));

  final Map<String, OtherAnswers> _others = {};
  final Set<String> _othersComing = {};

  /// Nothing waits for these lists: until they are here only the exact word is
  /// right.
  void _loadOthers(String lang) {
    if (_others.containsKey(lang) || !_othersComing.add(lang)) return;
    unawaited(
      source.others(lang).then<void>((l) {
        if (l == null || _disposed) return;
        _others[lang] = l;
        // The box keeps room for them, if nothing is written yet.
        if (sentence?.lang == lang && answer == null && !_written && also.isNotEmpty) notifyListeners();
      }, onError: (Object _) {}).whenComplete(() => _othersComing.remove(lang)),
    );
  }

  void _servicesChanged() {
    _detector
      ..auto = s.autoCheck
      ..pace = s.checkPace;
    if (_touch != s.touchWriting) {
      _touch = s.touchWriting;
      for (final c in _allCells) {
        c.ink.allowTouch = s.touchWriting;
      }
    }
    if (_opened && _loading == null && languages.any((l) => !_sentences.containsKey(l))) unawaited(load());
    for (final l in languages) {
      if (_sentences.containsKey(l) && !_help.containsKey(_helpKey(l)) && !_helping.contains(_helpKey(l)) && !_helpless.contains(_helpKey(l))) {
        _helpless.add(_helpKey(l));
        unawaited(_loadHelp(l).then((_) => _disposed ? null : notifyListeners()));
      }
    }
    notifyListeners();
  }

  late bool _touch = s.touchWriting;

  // ----------------------------------------------------------- the settings

  T _choice<T extends Enum>(List<T> of, String key, T or) => of.asNameMap()[s.profile.settings[key]] ?? or;

  NextScribble get nextScribble => _choice(NextScribble.values, ScribbleKeys.next, NextScribble.slow);
  set nextScribble(NextScribble v) {
    unawaited(s.setSetting(ScribbleKeys.next, v.name));
    holdTurn();
  }

  /// The hints a scribble starts with. The open one follows while nothing is
  /// written on it.
  ScribbleHints get hints => ScribbleHints.of(s.profile.settings[ScribbleKeys.hints]);
  set hints(ScribbleHints v) {
    unawaited(s.setSetting(ScribbleKeys.hints, v.name));
    if (sentence != null && !_written && _phase == ScribblePhase.writing) flow.startWith(v);
  }

  /// The least a scribble asks for; the level decides above it.
  ScribbleTask get from => _choice(ScribbleTask.values, ScribbleKeys.from, ScribbleTask.word);
  set from(ScribbleTask v) => unawaited(s.setSetting(ScribbleKeys.from, v.name));

  /// The topic picked for Scribbles alone (null: the learner's topics).
  String? get topic {
    final t = s.profile.settings[ScribbleKeys.topic];
    return t is String && topics.any((x) => x.$1 == t) ? t : null;
  }

  set topic(String? v) => unawaited(s.setSetting(ScribbleKeys.topic, v));

  /// The topics to pick from: id and name.
  List<(String, String)> get topics {
    final some = index?.topicsFor(languages).toSet() ?? const <String>{};
    return [
      for (final d in s.catalog.domains?.domains ?? const [])
        if (some.contains(d.id)) (d.id, s.nameOf(d.name, d.id).toLowerCase()),
    ];
  }

  // ------------------------------------------------------------ which one

  ScribbleSentence? sentence;
  int seed = 0;
  ScribbleDeck? _deck;
  String? _deckOf;
  ScribbleSpec? _spec;
  String? _template;

  /// The look is made anew when the paper changes.
  ScribblePage? _page;

  /// The deck for today's languages, topics and files (null: no files yet).
  ScribbleDeck? get _deckNow {
    final here = {for (final l in languages) l: ?_sentences[l]};
    if (here.isEmpty || library == null) return null;
    final p = s.profile;
    final of = '${here.keys}|${p.interests}|$topic|${s.understood}';
    if (_deck != null && _deckOf == of) return _deck;
    _deckOf = of;
    final now = s.clock();
    return _deck = ScribbleDeck(
      languages: {for (final l in here.keys) l: _steps(l)},
      ticked: p.interests.toSet(),
      picked: topic,
      level: _levelIn,
      fits: _fits,
      deck: p.settings[ScribbleKeys.deck],
      done: p.settings[ScribbleKeys.done],
      newSeed: now.microsecondsSinceEpoch & 0xFFFFFFFF,
    );
  }

  /// The width of the paper a scribble was last laid out on; before the first,
  /// what the screen lets expect.
  double? _paper;
  double get _width {
    if (_paper case final w?) return w;
    final view = PlatformDispatcher.instance.implicitView;
    if (view == null) return 337;
    final size = view.physicalSize / view.devicePixelRatio;
    return size.width * (size.width > size.height ? 0.44 : 0.86);
  }

  /// Whether a whole sentence would be written large enough.
  bool _fits(ScribbleSentence x) {
    if (!x.isWhole) return true;
    final room = math.min(_width * ScribbleConfig.boxWidest, _width * 0.88 - 84);
    final long = linesOf(x.answer, ScribbleConfig.mostLines).map((l) => l.length).reduce(math.max);
    return room / (long * (ScribbleFace.of(x.lang).square ? 0.95 : 0.6) + 0.5) >= ScribbleConfig.leastWriting;
  }

  /// How well this learner's writing was read in a language: `ok` words read
  /// at the first or second try, `no` sentences refused in a row, `rest`
  /// scribbles before the next sentence (`one`, the points for single
  /// characters of before `r4-pace`, stays as it is).
  Map<String, int> _readIn(String lang) {
    final all = s.profile.settings[ScribbleKeys.read], of = all is Map ? all[lang] : null;
    return {for (final k in const ['ok', 'no', 'rest', 'one']) k: of is Map && of[k] is int ? of[k] as int : 0};
  }

  void _setRead(String lang, Map<String, int> v) {
    final all = s.profile.settings[ScribbleKeys.read];
    unawaited(s.setSetting(ScribbleKeys.read, {if (all is Map) ...all.cast<String, Object?>(), lang: v}));
  }

  /// Takes down that an answer was [read], at the try [_misses] counts from 0.
  void _noteRead(ScribbleSentence x, {required bool read}) {
    if (!read && !(x.isWhole && _misses == 0)) return;
    final v = _readIn(x.lang);
    if (read) {
      if (_misses <= 1) v['ok'] = math.min(99, v['ok']! + 1);
      if (x.isWhole) v['no'] = 0;
    } else {
      v['no'] = v['no']! + 1;
      if (v['no']! >= ScribbleConfig.refusals) {
        v
          ..['no'] = 0
          ..['rest'] = ScribbleConfig.rest;
      }
    }
    _setRead(x.lang, v);
  }

  /// The learner's level in [lang], as the Mix sees them now.
  ScribbleLevel _levelIn(String lang) {
    final track = index!.languages[lang]!.track, planner = _planner();
    final read = _readIn(lang), near = s.nearnessOf(track);
    final met = _metIn(lang, track, planner);
    return ScribbleLevel(
      planner?.proficiency[track] ??
          s.proficiency[track] ??
          learning.ScriptProficiency.fromReport(track, near.writes ? learning.SelfReport.fluent : learning.SelfReport.never),
      near: near,
      met: (x) => met(x.answer),
      from: from,
      sentences: read['ok']! >= ScribbleConfig.readBefore && read['rest'] == 0,
      words: read['ok']!,
    );
  }

  MetWords _metIn(String lang, String track, learning.SessionPlanner? planner) {
    final items = s.itemsFor(track), byKey = {for (final i in items) i.stateKey: i};
    final done = SentenceSet.decode(switch (s.profile.settings[ScribbleKeys.done]) { final Map m => m[lang], _ => null });
    return MetWords(
      letterKeys(s.catalog, track, items),
      hangul: track == 'hang',
      has: (k) => s.states.containsKey(k) || (planner?.hasMet(byKey[k]!) ?? false),
      written: [
        for (final w in s.wordsFor(track))
          if (s.states.containsKey(w.item.stateKey)) w.text,
        for (final x in _steps(lang))
          if (x.task == ScribbleTask.word && done.has(x.number)) x.answer,
      ],
      after: ScribbleConfig.metAfter,
    );
  }

  /// What can be asked in a language, as its file and the languages understood
  /// give it.
  final Map<String, (Object, List<ScribbleSentence>)> _made = {};
  List<ScribbleSentence> _steps(String lang) {
    final of = '${s.understood}', made = _made[lang];
    if (made != null && made.$1 == of) return made.$2;
    final l = withSteps(_sentences[lang] ?? const [], s.understood);
    if (_sentences[lang] != null) _made[lang] = (of, l);
    return l;
  }

  /// Another one. Nothing is recorded of the one before, unless it was right.
  void next() => _show((deck, now) => deck.next(now));

  /// The app opens on a scribble: the last one, if that was a moment ago.
  void reopen() => _show((deck, now) => deck.reopen(now));

  void _show(ScribbleSentence? Function(ScribbleDeck deck, DateTime now) pick) {
    _clear();
    final deck = _deckNow;
    if (deck == null) {
      sentence = null;
      unawaited(load());
      notifyListeners();
      return;
    }
    final before = deck.seed, now = s.clock();
    final x = pick(deck, now);
    // The same showing again looks the same.
    _template = deck.seed == before ? deck.recentTemplates.firstOrNull : null;
    sentence = x;
    seed = deck.seed;
    if (x != null) {
      if (deck.seed != before) {
        final v = _readIn(x.lang);
        if (v['rest']! > 0) _setRead(x.lang, v..['rest'] = v['rest']! - 1);
      }
      _begin(x, now);
    }
    _keepDeck();
    notifyListeners();
  }

  void _keepDeck() {
    final deck = _deck;
    if (deck != null) unawaited(s.setSetting(ScribbleKeys.deck, deck.deckJson));
  }

  static const _doodlesKey = 'scribble.doodles';
  DoodleMemory? _doodles;

  /// [spec] with the small drawings of idle hands where nothing else is or
  /// will be ([taken]), and none of the last pages'.
  ScribbleSpec sprinkled(ScribbleSpec spec, ScribblePage page, List<Turned> taken, {required bool spread}) =>
      _doodled(spec, false, (x, lib, m) => sprinkle(spec, x, lib, page: page, taken: taken, memory: m, spread: spread));

  /// The same for the left page of two; null while there is no scribble.
  ScribbleSpec? sprinkledBeside(ScribblePage page, List<Turned> taken) =>
      _doodled<ScribbleSpec?>(null, true, (x, lib, m) => sprinkleBeside(x, seed, lib, page: page, taken: taken, memory: m));

  T _doodled<T extends ScribbleSpec?>(T none, bool beside, T Function(ScribbleSentence, ScribbleLibrary, DoodleMemory) make) {
    final x = sentence, lib = library;
    if (x == null || lib == null) return none;
    final memory = _doodles ??= DoodleMemory.parse(s.profile.settings[_doodlesKey]), before = memory.encode();
    final out = make(x, lib, memory);
    if (out != null) memory.showed(out, beside: beside);
    final now = memory.encode();
    if (now != before) scheduleMicrotask(_disposed ? () {} : () => unawaited(s.setSetting(_doodlesKey, now)));
    return out;
  }

  /// The other words that are right too, for the width of the box.
  List<String> get also => switch (sentence) {
    final x? => [for (final o in _others[x.lang]?.of(x) ?? const <OtherAnswer>[]) o.text],
    _ => const [],
  };

  /// Whether another word than the missing one was written, and was right.
  bool get wroteOther => answer != null && answer!.sentence.answer != sentence?.answer;

  /// The page of the scribble as it is laid out on [page]. The same paper
  /// gives the same page; what is written stays while the paper changes only a
  /// little (a browser bar that comes and goes).
  ScribbleSpec? layOut(ScribblePage page) {
    final x = sentence, lib = library, old = _spec, last = _page;
    if (x == null || lib == null) return null;
    if (old != null && last != null) {
      final written = _written;
      bool near(double a, double b) => (a - b).abs() <= (written ? b * 0.08 : 0.01);
      // What is written stays where it is when the other hand is chosen.
      if ((written || last.leftHanded == page.leftHanded && last.spare == page.spare && last.pictures == page.pictures && last.above == page.above && last.foot == page.foot && last.under == page.under && last.cue == page.cue && last.floor == page.floor && listEquals(last.also, page.also)) &&
          near(page.size.width, last.size.width) &&
          near(page.size.height, last.size.height)) {
        return old;
      }
      // Other paper, another box: what was written lay in the old one.
      if (written) scheduleMicrotask(_phase == ScribblePhase.right ? () {} : erase);
    }
    final known = _template;
    final spec = compose(
      x,
      lib,
      page,
      seed,
      face: ScribbleFace.of(x.lang, family: family),
      recent: _deck?.recentTemplates ?? const [],
      template: known,
    );
    if (known == null) {
      _template = spec.template;
      _deck?.showed(spec.template);
      scheduleMicrotask(_disposed ? () {} : _keepDeck);
    }
    _page = page;
    _paper = page.size.width;
    _share(spec);
    return _spec = spec;
  }

  /// The sentence as it is read aloud: with the learner's own word, once that
  /// was right.
  ScribbleSentence? get said => answer?.sentence ?? sentence;

  // ----------------------------------------------------------- what is asked

  late String track;

  /// The key of the item asked for (null: nothing the app teaches), and the
  /// item.
  String? itemKey;
  learning.LearningItem? _item;

  /// What stands in the gap when it is right; a letter inside an Arabic word
  /// has its joined shape there.
  late _Writing _writing;
  ({String text, ScriptStyle style, String? hand}) get writing =>
      (text: _writing.text, style: _writing.style, hand: _writing.hand);

  /// The font of the whole sentence: a second hand's own (null: the
  /// notebook's handwriting).
  String? get family => _writing.hand == null ? null : _writing.style.fontFamily;

  /// The other ways of writing it that are right too: the letter as it stands
  /// alone, and the script's other hand.
  List<_Writing> _also = const [];

  @override
  StrokeDemoView? demo;
  RefGlyph? _judged;

  ScriptInfo get info => ScriptInfo.of(track);

  /// One character, judged as a letter.
  Item? get _glyph => _item == null || _item!.isWord ? null : s.catalog.item(_item!.id);
  bool get isSingle => sentence!.isLetter || sentence!.answer.runes.length == 1;
  bool get square => info.cjk;
  TextDirection get direction =>
      s.catalog.trackOrScript(track)?.direction == ScriptDirection.rtl ? TextDirection.rtl : TextDirection.ltr;

  void _begin(ScribbleSentence x, DateTime now) {
    _loadOthers(x.lang);
    track = index!.languages[x.lang]!.track;
    final items = {
      for (final w in s.wordsFor(track)) w.item.stateKey: w.item,
      for (final i in s.itemsFor(track)) i.stateKey: i,
    };
    itemKey = scribbleItemKey(x, track, items.containsKey);
    _item = items[itemKey];
    final second = info.secondHand;
    // Either hand is right from the first day; the model is in the one the
    // learner writes in, or chose.
    final open = second != null && _hasTwoHands(x);
    final practised = open && (_planner()?.inSecondHand(track) ?? false) ? second.id : null;
    final text = joined(x);
    _Writing by(String? hand, String text) => _Writing(text, s.modelStyle(track, hand: hand), hand);
    _writing = by(practised, text);
    _also = [
      if (text != x.answer) by(practised, x.answer),
      // The full stop is printed, so a small first letter is no mistake.
      if (x.isWhole && _small(x.answer) != x.answer) by(practised, _small(x.answer)),
      if (open) by(practised == null ? second.id : null, x.answer),
      // One letter has a judge that knows no big ones.
      if (isSingle) if (turnedAlone(x.answer) case final o?) by(practised, o),
    ];
    final read = _readIn(x.lang)['ok']!;
    apart = x.answer.contains(' ') && !x.isWhole && (read < ScribbleConfig.apartUntil || Mulberry32.stream(seed, 'apart').chance(0.25));
    cells = [
      _cell(0)
        ..text = text
        .._demo = null
        ..marks = null
        ..right = null,
    ];
    _misses = 0;
    _corrected = _counted = false;
    _notes.leave();
    _forget();
    _phase = ScribblePhase.writing;
    final inputs = _hintInputs(x);
    hint
      ..start(inputs)
      ..setShown(_shown);
    _withModel = _levelIn(x.lang).needsModel(x) && s.hintPrefs.upTo(learning.HintProgress.letter);
    // Seen from the start: it counts as copied, not as known.
    if (_withModel) hint.restart(shape: true);
    // Without the model it would tell a part of the answer.
    final rested = _remarks.opens();
    _remark = !rested || !_withModel ? null : firstRemark(script: info.gradingKey, track: track, text: _writing.text, hand: _writing.hand, seen: _remarks.seen);
    flow.start(hints, inputs);
    _rewards.cardShown();
    _configure();
    ink.allowTouch = s.touchWriting && _card.allowTouch;
    _ready(ink, now: now);
    _loadDemo(x);
  }

  /// The word is too new to be asked without its model (`r4-pace` D8).
  bool _withModel = false;

  static String _small(String t) => t.isEmpty ? t : t[0].toLowerCase() + t.substring(1);

  void _pen() {
    for (final c in _allCells) {
      if (c.ink.activeStroke?.kind == InkPointerKind.touch) c.ink.cancelStroke();
      c.ink.allowTouch = false;
    }
    _card.notePen();
  }

  /// Whether the answer of [x] can be written in the script's second hand.
  bool _hasTwoHands(ScribbleSentence x) {
    final planner = _planner(), item = _item;
    if (planner == null || !planner.hasSecondHand(track)) return false;
    if (item == null) return !x.isLetter;
    return planner.hasTwoHands(
      learning.Card(itemId: item.id, script: track, assistance: learning.Assistance.recall, isNew: false, isReview: false),
    );
  }

  /// What is written for [x]: a letter inside an Arabic word keeps the joined
  /// form it has there.
  static String joined(ScribbleSentence x) {
    if (!x.isLetter || !ScribbleFace.of(x.lang).joined) return x.answer;
    final [before, after] = x.text.split('{}');
    final (a, b) = arabicJoins(before, x.answer, after);
    return '${a == before ? '' : '\u200D'}${x.answer}${b == after ? '' : '\u200D'}';
  }

  learning.ItemState? get _state => itemKey == null ? null : s.states[_storeKey(_writing.hand)];

  /// A letter in a second hand has its own record.
  String _storeKey(String? hand) => hand == null || _item!.isWord ? itemKey! : '$itemKey@$hand';

  HintInputs _hintInputs(ScribbleSentence x) {
    final st = _state;
    final tries = [
      for (final r in st?.recent ?? const <learning.AttemptRecord>[])
        if (r.level == learning.Assistance.recall) r.legible,
    ];
    return HintInputs(
      state: st?.state ?? learning.MasteryState.newItem,
      strokes: _item?.strokeCount ?? 2 * x.answer.runes.length,
      characters: x.isLetter ? 1 : x.answer.runes.length,
      known: tries.isEmpty ? 0.5 : tries.where((l) => l).length / tries.length,
      fullShown: st?.fullShown ?? 0,
      patience: s.handReader.patience,
      rtl: direction == TextDirection.rtl,
      square: square,
      // [flow] says when.
      byItself: false,
    );
  }

  void _loadDemo(ScribbleSentence x) {
    final item = _item;
    // Strokes lie on the font they were fitted to. A letter inside an Arabic
    // word has those of its joined form.
    final joined = _writing.text != x.answer;
    if ((info.demoFont ?? _writing.style.fontFamily) != _writing.style.fontFamily) return;
    unawaited(
      loadDemo(
        s,
        learning.Card(itemId: item?.id ?? x.answer, script: track, assistance: learning.Assistance.recall, isNew: false, isReview: false, hand: _writing.hand),
        item: joined ? null : _glyph,
        // Any answer, whether the app teaches the word or not.
        text: _writing.text,
        isCurrent: () => !_disposed && identical(sentence, x),
        show: (d, {judged}) {
          if (d.glyph != _writing.text) return;
          demo = d;
          cells.first._demo ??= cells.length == 1 ? d : null;
          if (judged != null) _judged = judged;
          hint.strokesReady();
          flow.look();
          notifyListeners();
        },
      ),
    );
  }

  /// The strokes of each part, when there are several.
  void _loadDemos(ScribbleSentence x) {
    if ((info.demoFont ?? _writing.style.fontFamily) != _writing.style.fontFamily) return;
    final of = cells;
    for (final c in of) {
      unawaited(
        loadDemo(
          s,
          learning.Card(itemId: c.text, script: track, assistance: learning.Assistance.recall, isNew: false, isReview: false, hand: _writing.hand),
          item: null,
          text: c.text,
          isCurrent: () => !_disposed && identical(sentence, x) && identical(cells, of),
          show: (d, {judged}) {
            if (d.glyph != c.text) return;
            c._demo = d;
            demo ??= d;
            hint.strokesReady();
            flow.look();
            notifyListeners();
          },
        ),
      );
    }
  }

  // --------------------------------------------------------------- the state

  ScribblePhase _phase = ScribblePhase.writing;
  ScribblePhase get phase => _phase;
  bool _busy = false;
  bool get busy => _busy;

  /// Not plainly right, and so looked at again: can it be read?
  bool _closer = false;
  bool get looksCloser => _closer;

  AttemptFeedbackView? feedback;

  /// What the teacher said last of each item.
  final _notes = NoteMemory();

  /// The item whose refusal was counted and may still be reopened.
  String? _refusedKey;

  /// The check that is being rewritten, and the ink of the last one.
  final _kept = KeptFeedback();
  List<InkStroke> _checkedInk = const [];

  /// What stays of the last check while the learner writes again.
  AttemptFeedbackView? get keptFeedback => feedback == null ? _kept.view : null;

  /// Every stroke on the page, in whichever box.
  List<InkStroke> get _allInk => [for (final c in cells) ...c.ink.inkStrokes];

  /// The verdict goes; its sentence and its marks stay until the next check.
  void _openAgain() {
    if (feedback case final fb?) {
      _kept.open(fb, _checkedInk);
      if (cells.length > 1) {
        for (final c in cells) {
          c._kept.open(fb.withHighlight(c.marks), c._checked);
        }
      }
    }
    feedback = null;
    reward = null;
    answer = null;
    _unmark();
    _rubbed();
  }

  /// Marks go with their strokes.
  void _rubbed() {
    final now = _allInk;
    _kept.rubbed(now);
    for (final c in cells) {
      c._kept.rubbed(now);
    }
  }

  /// The strokes as they lie on the page: one written over the edge of its
  /// line was judged as a copy in the next line (`sortLines`).
  List<InkStroke> _asWritten(List<InkStroke> line) {
    final all = _allInk, own = all.toSet();
    return [
      for (final s in line)
        own.contains(s) ? s : all.where((o) => o.downT == s.downT && o.upT == s.upT && o.samples.length == s.samples.length).firstOrNull ?? s,
    ];
  }

  void _forget() {
    _kept.forget();
    for (final c in _allCells) {
      c._kept.forget();
    }
    _refusedKey = null;
    _refused = null;
    _disputed = false;
    _remark = null;
  }

  // ------------------------------------------------ remarks, and the learner's word

  late final _remarks = RemarkMemory(s);
  Remark? _remark;

  /// The remark for this scribble, met for the first time, while it is written
  /// (null: none). The page shows it where it has room, and says so.
  Remark? get remark => feedback == null && keptFeedback == null ? _remark : null;

  /// [r] stands on the page.
  void remarkShown(Remark r) => _disposed ? null : _remarks.saw(r);

  BenchRecord? _refused;
  bool _disputed = false;

  /// "but I wrote it right!" may be said of the verdict on the page.
  bool get canDispute => _refused != null && feedback != null && !_disputed;
  bool get disputed => _disputed && feedback != null;

  /// Keeps the refused writing on this device. The verdict and what is known
  /// of the learner stay as they are.
  void dispute() {
    final r = _refused;
    if (r == null || !canDispute) return;
    _disputed = true;
    unawaited(s.disputes.add(r));
    notifyListeners();
  }

  /// An empty box, and the model to write over.
  void writeOver() {
    erase();
    if (hint.canTap) hint.tap();
  }

  /// On to another scribble: this one comes back another day.
  void letGo() => onTurn == null ? next() : onTurn!(asked: true);

  @override
  RewardView? reward;

  /// Never lit here: a scribble is outside the round's heat.
  @override
  bool get fire => false;

  /// The one just answered right (null: not yet).
  ScribbleAnswer? answer;

  /// Wrong answers checked so far, and whether the model was shown for one.
  int _misses = 0;
  bool _corrected = false;

  /// The verdict is shown; recording waits for the grace window.
  VoidCallback? _record;

  /// Rubbing out by scribbling (`r2-card` D7): the record a pen-down in the
  /// grace dropped, stored if that stroke rubs out; and a right answer was
  /// stored, so nothing more counts.
  VoidCallback? _answered;
  bool _unfinished = false, _counted = false;

  /// It is the page now open, and nothing lies over it.
  bool _here = false, _shown = false;
  bool _open = false, _opened = false, _covered = false;

  /// The notebook lies on this page ([here]), and it can be seen ([open]).
  /// Leaving it for another page leaves the scribble for good.
  void setShown({required bool open, required bool here}) {
    if (_disposed) return;
    if (open && !_opened) {
      _opened = true;
      // Once the notebook lies open, not while it opens.
      scheduleMicrotask(() => _disposed ? null : unawaited(load()));
    }
    _open = open;
    final left = _here && !here, came = here && !_here;
    _here = here;
    if (!_showing() && !left && !came) return;
    if (left) {
      _settle();
      s.speechScheduler.cancel();
      _left = true;
    }
    // The notebook says so while it builds.
    if (came) {
      scheduleMicrotask(() {
        if (!_disposed && _here && sentence == null) reopen();
        if (!_disposed && _here && _left) next();
      });
    }
  }

  bool _left = false;

  /// Pages run past over it: the box waits with its help until they lie.
  set covered(bool v) {
    if (_disposed) return;
    _covered = v;
    _showing();
  }

  /// Tells the box whether it can be seen; false: as before.
  bool _showing() {
    final shown = _open && _here && !_covered;
    if (shown == _shown) return false;
    _shown = shown;
    hint.setShown(shown);
    flow.shown = shown;
    if (!shown) holdTurn();
    _wake();
    return true;
  }

  /// Stores a verdict that still waited for its grace.
  void _settle() {
    _detector.markRecorded();
    final r = _record;
    _record = null;
    r?.call();
  }

  void _clear() {
    if (_record != null) _settle();
    holdTurn();
    _check?.cancel();
    _check = null;
    _seq++;
    _detector.reset();
    hint.stop();
    flow.stop();
    _saying++;
    _sounded.clear();
    s.speechScheduler.cancel();
    feedback = null;
    reward = null;
    answer = null;
    demo = null;
    _judged = null;
    _spec = null;
    _page = null;
    _left = false;
    _busy = false;
    _closer = false;
    _held = false;
  }

  /// A hint icon was tapped.
  void moreHints() {
    holdTurn();
    flow.more();
  }

  @override
  void dispose() {
    if (_disposed) return;
    if (_record != null) _settle();
    _disposed = true;
    _check?.cancel();
    _turn?.cancel();
    s.removeListener(_servicesChanged);
    s.speech.isSpeaking.removeListener(_voice);
    flow.dispose();
    for (final c in _allCells) {
      c.ink
        ..onEvent = null
        ..dispose();
    }
    hint.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------- the pen

  void _configure() => _detector
    ..reset()
    ..auto = s.autoCheck
    ..pace = s.checkPace
    ..tier = isSingle ? CompletionTier.glyph : CompletionTier.word
    ..gap = s.gapEstimator(track, GapGroup.memory).estimate;

  int _seq = 0;

  void _inkEvent(InkEvent e, InkController ink) {
    if (sentence == null) return;
    // A stroke ends in a lifted pen, or in ink rubbed out or put back.
    switch (e) {
      case InkEvent.penDown:
        flow.pen = true;
      case InkEvent.penUp || InkEvent.cancel || InkEvent.erase || InkEvent.restore:
        flow.pen = false;
      case InkEvent.undo || InkEvent.clear || InkEvent.hover:
        break;
    }
    switch (e) {
      case InkEvent.penDown:
        holdTurn();
        _saying++;
        s.speechScheduler
          ..unlockFromGesture()
          ..cancel();
        final f = ink.frame, at = ink.activeStroke?.samples.firstOrNull;
        s.noteInput(ink.activeStroke?.kind == InkPointerKind.touch ? InputClass.coarse : InputClass.fine);
        if (_detector.phase == CheckPhase.recorded) {
          // More ink on a right answer changes nothing; on a wrong one it is
          // the next try.
          if (_phase == ScribblePhase.right) return;
          _writeOn();
        }
        hint.penDown(f == null || at == null ? null : Offset((at.x - f.left) / f.width, (at.y - f.top) / f.height));
        final shown = _unfinished ? null : _record;
        final a = _detector.penDown();
        _answered = a is ReopenAction ? shown : null;
        unawaited(s.addGaps(track, GapGroup.memory, _detector.takeGaps()));
        if (a != null) _handle(a);
        _wake();
      case InkEvent.penUp || InkEvent.cancel:
        s.speechScheduler.unlockFromGesture();
        _answered = null;
        if (_detector.phase == CheckPhase.recorded) return;
        unawaited(_estimate(pkg_clock.clock.now()));
      case InkEvent.erase || InkEvent.restore:
        final answered = _answered;
        _answered = null;
        if (e == InkEvent.erase) answered?.call();
        _record = null;
        _writeOn();
        _rubbed();
        unawaited(_estimate(pkg_clock.clock.now(), rubbed: true));
      case InkEvent.hover:
        final held = _detector.held;
        _detector.hover();
        if (_detector.held != held) {
          _wake();
          notifyListeners();
        }
      case InkEvent.undo || InkEvent.clear:
        _rubbed();
    }
  }

  /// The verdict goes, the ink stays.
  void _writeOn() {
    _configure();
    _phase = ScribblePhase.writing;
    flow.on = true;
    _openAgain();
    notifyListeners();
  }

  void _unmark() {
    for (final c in _allCells) {
      c
        ..right = null
        ..marks = null
        ..ink.unread = const {};
    }
  }

  /// The eraser: an empty box, and the help begins again.
  void erase() {
    if (_disposed || sentence == null || _busy || _phase == ScribblePhase.right) return;
    if (_record != null) _settle();
    _seq++;
    _writeOn();
    hint.restart(shape: _withModel);
    for (final c in cells) {
      c.ink.startAttempt(presentedAt: s.clock());
    }
    _rubbed();
    _wake();
  }

  bool get canErase => !_busy && _phase != ScribblePhase.right;

  static LessonFrame _frameOf(InkController ink) => ink.frame ?? LessonFrame.fitted(ink.surfaceWidth, ink.surfaceHeight);
  LessonFrame get _frame => _frameOf(ink);

  /// What is read in each part.
  List<LineInk> _lines() {
    var l = [for (final c in cells) (strokes: c.ink.inkStrokes, frame: _frameOf(c.ink))];
    if (_spec?.stacked ?? false) l = sortLines(l);
    return [for (final x in l) (strokes: x.strokes.isEmpty ? x.strokes : readInk(x.strokes, x.frame), frame: x.frame)];
  }

  Future<CompletionEstimate> _estimateOf(LineInk l, String text) async => l.strokes.isEmpty
      ? CompletionEstimate.empty
      : await s.estimateWord(
          strokes: gradingStrokes(l.strokes),
          frame: gradingFrame(l.frame),
          word: text,
          style: TextStyle(fontFamily: _writing.style.fontFamily, fontSize: l.frame.unit),
          styleKey: _writing.style.id,
          script: info.gradingKey,
          track: track,
        );

  /// Several parts are as complete as the least of them; or as all of it is,
  /// for who breaks the lines elsewhere.
  Future<CompletionEstimate> _estimateParts() async {
    final lines = _lines(), of = cells;
    CompletionEstimate? least;
    int rank(CompletionEstimate e) => switch (e.completeness) {
      Completeness.complete => 0,
      Completeness.plausible => 1,
      Completeness.overfull => 2,
      Completeness.incomplete => 3,
    };
    for (final (i, l) in lines.indexed) {
      final e = await _estimateOf(l, of[i].text);
      if (least == null || rank(e) > rank(least)) least = e;
    }
    if (rank(least!) < 2) return least;
    final all = await _estimateOf(endToEnd(lines, rtl: direction == TextDirection.rtl), _writing.text);
    return rank(all) < 2 ? all : least;
  }

  /// [rubbed]: ink was rubbed out or put back, not written.
  Future<void> _estimate(DateTime at, {bool rubbed = false}) async {
    final n = ++_seq, frame = _frame, w = _writing, glyph = _glyph;
    final strokes = gradingStrokes(readInk(ink.inkStrokes, frame));
    final style = TextStyle(fontFamily: w.style.fontFamily, fontSize: frame.unit);
    CompletionEstimate est;
    try {
      est = cells.length > 1
          ? await _estimateParts()
          : strokes.isEmpty
          ? CompletionEstimate.empty
          : glyph == null || w.text != glyph.glyph
          ? await s.estimateWord(
              strokes: strokes,
              frame: gradingFrame(frame),
              word: w.text,
              style: style,
              styleKey: w.style.id,
              script: info.gradingKey,
              track: track,
            )
          : await s.estimate(
              strokes: strokes,
              frame: gradingFrame(frame),
              glyph: glyph.glyph,
              style: style,
              confusables: _confusables(glyph, w.hand),
              styleKey: w.style.id,
              script: info.gradingKey,
              reference: _judged,
            );
    } catch (_) {
      // The check is then left to the tick or the stall.
      est = const CompletionEstimate(Completeness.plausible);
    }
    if (n != _seq || _disposed || cells.any((c) => c.ink.activeStroke != null)) return;
    if (rubbed) {
      _detector.undo(_blank ? null : est);
    } else {
      _detector.penUp(est, at: at);
    }
    _wake();
    notifyListeners();
  }

  void _wake() {
    _check?.cancel();
    _check = null;
    if (!_shown || _disposed) return;
    final w = _detector.nextWake;
    if (w == null) return;
    _check = Timer(w, () {
      final a = _detector.tick();
      if (a != null) _handle(a);
      _wake();
      notifyListeners();
    });
  }

  void _handle(CheckAction a) {
    switch (a) {
      case CommitAction():
        unawaited(_commit(a));
      case RecordAction():
        final r = _record;
        _record = null;
        r?.call();
      case ReopenAction() || RetryAction():
        // Within the grace: the verdict goes, nothing is recorded.
        _record = null;
        if (_refusedKey case final key? when a is ReopenAction) _notes.reopened(key);
        _refusedKey = null;
        _phase = ScribblePhase.writing;
        flow.on = true;
        _openAgain();
    }
    notifyListeners();
  }

  /// A pending automatic check (null: none).
  AutoCheckView? get autoCheck {
    final since = _detector.pendingSince, until = _detector.deadline;
    if (_detector.phase != CheckPhase.pending || since == null || until == null) return null;
    return AutoCheckView(since: since, wait: until.difference(since), held: _detector.held);
  }

  // --------------------------------------------------------------- the check

  /// The tick: check now (null: nothing to check).
  VoidCallback? get check => _busy || feedback != null || _blank ? null : () => unawaited(_checkNow());

  Future<void> _checkNow() async {
    if (_detector.phase == CheckPhase.empty) _detector.penDown();
    final a = _detector.checkNow();
    _wake();
    if (a != null) await _commit(a);
  }

  /// The plain verdict; with [first], that verdict, the second look at it:
  /// can it be read, however ugly? [look] bounds it.
  Future<Assessment> _grade(_Writing w, List<GradingStroke> strokes, LessonFrame frame, {Assessment? first, Look? look}) {
    final glyph = _glyph, on = gradingFrame(frame);
    final style = TextStyle(fontFamily: w.style.fontFamily, fontSize: frame.unit);
    if (glyph == null || w.text != glyph.glyph) {
      final script = StyleProfile.defaultFor(info.gradingKey).script;
      return first == null
          ? s.gradeWord(strokes: strokes, frame: on, word: w.text, style: style, styleKey: w.style.id, script: script, track: track)
          : s.readWord(first, look: look, strokes: strokes, frame: on, word: w.text, style: style, styleKey: w.style.id, script: script, track: track);
    }
    final confusables = _confusables(glyph, w.hand), competitors = _competitors(track, glyph);
    final profile = StyleProfile.forStyle(w.style.id, info.gradingKey), reference = w.hand == _writing.hand ? _judged : null;
    return first == null
        ? s.grade(
            strokes: strokes,
            frame: on,
            glyph: glyph.glyph,
            style: style,
            confusables: confusables,
            competitors: competitors,
            styleKey: w.style.id,
            profile: profile,
            reference: reference,
          )
        : s.read(
            first,
            look: look,
            strokes: strokes,
            frame: on,
            glyph: glyph.glyph,
            style: style,
            confusables: confusables,
            competitors: competitors,
            styleKey: w.style.id,
            profile: profile,
            reference: reference,
          );
  }

  /// How long the second look at an answer may take, over all hands.
  @visibleForTesting
  static Duration readingTime = ReadingConfig.time;

  /// The plain verdicts on [strokes] as each other word that is right in [x],
  /// in every hand.
  Future<List<_Other>> _gradeOthers(ScribbleSentence x, List<GradingStroke> strokes, LessonFrame frame, bool Function() stale) async {
    final out = <_Other>[], look = Look(limit: readingTime, cancelled: stale);
    try {
      for (final o in _others[x.lang]?.of(x) ?? const <OtherAnswer>[]) {
        for (final hand in [_writing, ..._also]) {
          await look.rest();
          final by = _Writing(o.text, hand.style, hand.hand);
          out.add((word: o, by: by, seen: await _grade(by, strokes, frame)));
        }
      }
    } on LookOver {
      // The time is over, or nobody waits.
    }
    return out;
  }

  int _checks = 0;

  Future<void> _commit(CommitAction commit) async {
    final x = sentence;
    if (x == null) return;
    final parts = cells, many = parts.length > 1;
    final lines = many ? _lines() : const <LineInk>[];
    final (strokes: read, :frame) = many ? endToEnd(lines, rtl: direction == TextDirection.rtl) : (strokes: readInk(ink.inkStrokes, _frame), frame: _frame);
    if (read.isEmpty) return;
    // After a correction the model has been seen.
    final reached = _corrected && hint.reached.index < HintStep.full.index ? HintStep.full : hint.reached;
    unawaited(hint.finish());
    flow.stop();
    _busy = true;
    notifyListeners();
    // Nobody waits for the verdict any more: the pen is down again, ink was
    // rubbed out, or another scribble lies there.
    final written = _seq, check = ++_checks;
    bool stale() =>
        _disposed ||
        !identical(x, sentence) ||
        check != _checks ||
        written != _seq ||
        _detector.phase != CheckPhase.committed && _detector.phase != CheckPhase.recorded;
    final strokes = gradingStrokes(read);
    var w = _writing;
    Assessment seen;
    String? other;
    OtherAnswer? too;
    List<Assessment?>? each;
    var causes = const <Cause>[];
    var at = -1, waits = false;
    try {
      if (many) {
        // Part by part; then all of it, for who shared it out in another way.
        each = await _gradeParts(parts, lines, stale);
        if (each.every((a) => a != null && (a.reads || a.byEye))) {
          // What is said of it comes from the one with a wrong capital, else
          // from the least sure one.
          seen = each.nonNulls.where((a) => a.otherCase.isNotEmpty).firstOrNull ?? each.nonNulls.reduce((a, b) => b.byEye && !a.byEye || a.byEye == b.byEye && b.scores.match < a.scores.match ? b : a);
        } else {
          final (all, by) = await _gradeIn([w, ..._also], strokes, frame, stale);
          final right = all.reads || all.byEye && each.every((a) => a == null || a.reads || a.byEye);
          if (right) {
            each = null;
            w = by;
          }
          final (Assessment, _Writing, OtherAnswer?) fits = right || stale() ? (all, by, null) : await _readAny(const [], await _gradeOthers(x, strokes, frame, stale), all, by, strokes, frame, stale);
          if (fits.$3 != null) {
            each = null;
            (seen, w, too) = fits;
          } else {
          seen = right ? all : each?.nonNulls.where((a) => !a.reads && !a.byEye).firstOrNull ?? all;
          }
        }
      } else {
        // Most answers are plainly right; only the others are read slowly.
        var a = await _grade(w, strokes, frame);
        final plain = [(w, a)];
        for (final other in a.legible ? const <_Writing>[] : _also) {
          if (stale()) break;
          final b = await _grade(other, strokes, frame);
          plain.add((other, b));
          if (!b.legible) continue;
          a = _spoken(b, other);
          w = other;
          break;
        }
        if (!a.legible && !stale()) {
          _closer = true;
          notifyListeners();
          await untilDrawn();
          (a, w, too) = await _readAny(plain, await _gradeOthers(x, strokes, frame, stale), a, w, strokes, frame, stale);
        }
        if (!a.reads && !a.byEye && !stale()) {
          if (await _otherWord(x, strokes, frame, stale, unfinished: commit.unfinished) case (final word, final b, final by)?) {
            if (AnswerJudge.completes(x, word)) {
              a = b;
              w = by;
            } else {
              other = word;
            }
          }
        }
        seen = a;
      }
      at = each == null ? -1 : each.indexOf(seen);
      // The learner is still writing it again: no new fault is found in half a
      // word, and what was asked for stays on the page.
      waits = _kept.view != null && other == null && commit.unfinished && commit.reason == CommitReason.stall && !seen.passed.legible && !seen.byEye;
      // Why it was refused, before it is shown.
      if (!waits && !seen.passed.legible && !seen.byEye && other == null && seen.otherCase.isEmpty && !stale()) {
        final by = at < 0 ? w : _Writing(parts[at].text, _writing.style, _writing.hand);
        final on = at < 0 ? frame : lines[at].frame;
        causes = await findCauses(
          seen,
          NoteContext(
            text: by.text,
            script: info.gradingKey,
            ink: pointsOfInk(at < 0 ? strokes : gradingStrokes(lines[at].strokes)),
            isWord: !(isSingle && by.text.runes.length == 1),
          ),
          (ink) => _grade(by, [for (final s in ink) GradingStroke([for (final p in s) GPoint(p.x, p.y)])], on),
          look: Look(limit: CauseLimits.time, cancelled: stale),
        );
      }
    } finally {
      // Another scribble, or newer ink, has its own check.
      if (identical(x, sentence) && check == _checks) _busy = _closer = false;
    }
    if (_disposed || !identical(x, sentence) || check != _checks) return;
    if (waits || stale()) {
      // Written on while it was judged.
      if (waits && !stale()) _detector.waitOn();
      flow.on = true;
      notifyListeners();
      return;
    }
    // From here on what can be read is right; only its marks stay.
    final a = seen.passed;
    // Another word says nothing about the one that is taught here.
    final taught = too == null || too.same ? itemKey : null;
    final single = isSingle && w.text.runes.length == 1;
    final said = too == null ? x : withAnswer(x, too.text);
    final before = taught == null ? null : s.states[_storeKey(w.hand)];
    final facts = AttemptFacts(
      assessment: a,
      script: track,
      itemKey: taught ?? '',
      text: said.answer,
      isWord: !single,
      square: square,
      strokes: read.length,
      firstTry: _misses == 0 && !_counted,
      reached: reached,
      recall: true,
      state: before?.state ?? learning.MasteryState.newItem,
      met: before?.met ?? false,
      bestBeauty: before?.bestBeauty,
      hand: w.hand,
      // What is all there but out of its place only seems to lack a part.
      unfinished: commit.unfinished && causes.isEmpty,
      wordQuality: single || seen.ugly ? null : _qualityOf(a, w, each, parts, lines, strokes),
      mayShine: _rewards.mayShine,
    );
    _phase = a.legible ? ScribblePhase.right : ScribblePhase.wrong;
    _held = false;
    if (!many) ink.unread = read.length == ink.inkStrokes.length ? const {} : ink.inkStrokes.toSet().difference(read.toSet());
    // What was written, as it is spelt here.
    final spelt = w.text.toLowerCase() == x.answer.toLowerCase() ? x.answer : w.text;
    final noteKey = taught ?? 'scribble.${x.id}', refusals = _notes.refusals(noteKey);
    // [from]: where the part that was written begins in the answer. [main]: the
    // one that is spoken of; only it is remembered.
    TeacherVerdict teach(Assessment a, String text, List<GradingStroke> strokes, {int? from, bool main = true}) => TeacherVerdict.of(
      a,
      causes: main ? causes : const [],
      missing: main ? commit.estimate.missing : const {},
      remarkOn: !main ? null : (n) => remarkFor(n, script: info.gradingKey, track: track, text: text, hand: w.hand, last: _remarks.last),
      context: NoteContext(
        text: from == null ? spelt : text,
        script: info.gradingKey,
        ink: pointsOfInk(strokes),
        isWord: !single,
        met: facts.met,
        calligraphy: s.calligraphyFeedback,
        print: w.hand == null,
        // Another word says nothing about the letters of this one.
        memory: main && other == null ? _notes : NoteMemory(),
        itemKey: noteKey,
        counts: !facts.unfinished || commit.reason == CommitReason.manual,
        unread: main && !many && _unreadShare(read) > 0.2,
        spelling: (at) => from == null ? _spelt(spelt, at) : _spelt(x.answer, from + at),
      ),
      facts: facts,
      // What can be read has nothing missing.
      unfinished: facts.unfinished && !a.legible,
    );
    final starts = <int>[];
    for (final c in parts) {
      final after = starts.isEmpty ? 0 : starts.last + parts[starts.length - 1].text.length;
      starts.add(math.max(after, x.answer.indexOf(c.text, after)));
    }
    final teacher = at < 0 ? teach(a, w.text, strokes) : teach(a, parts[at].text, gradingStrokes(lines[at].strokes), from: starts[at]);
    _forget();
    if (_notes.refusals(noteKey) > refusals) _refusedKey = noteKey;
    _checkedInk = at < 0 ? read : _asWritten(lines[at].strokes);
    if (many) {
      for (final (i, c) in parts.indexed) {
        final own = each?[i];
        c.right = own == null ? a.legible : own.passed.legible;
        c._checked = _asWritten(lines[i].strokes);
        if (own == null) continue;
        final t = i == at ? teacher : teach(own.passed, c.text, gradingStrokes(lines[i].strokes), from: starts[i], main: false);
        c.marks = own.ugly ? t.highlight(own.passed, c.text)?.withoutMarks : t.highlight(own.passed, c.text);
      }
    }
    // Joined writing only the eye can compare is neither right nor wrong.
    feedback = other != null
        ? AttemptFeedbackView(
            legible: false,
            verdictTone: FeedbackTone.maybe,
            hints: [FeedbackNote('this reads "$other", the word was "${x.answer}"', FeedbackTone.maybe)],
          )
        : (a.byEye
        ? const AttemptFeedbackView(legible: false, verdictTone: FeedbackTone.maybe, compare: true)
        : seen.ugly
        ? uglyFeedback(hash32([seed, read.length]))
        : toneFeedback(
      legible: a.legible,
      teacher: teacher,
      facts: facts,
    )).withHighlight(other == null && !seen.ugly ? teacher.highlight(a, w.text) : teacher.highlight(a, w.text)?.withoutMarks);
    if (too case final o?) {
      // Of the word that was written, only its big or small letter is spoken of.
      final spelling = teacher.note?.id == NoteId.letterCase ? teacher.hint : null;
      feedback = feedback!.withHints([
        FeedbackNote(switch ((o.same, spelling)) {
          (_, _?) => 'fits too! it had: ${x.answer}',
          (true, _) => 'that is right too! the sentence had: ${x.answer}',
          _ => 'that fits too! the sentence had: ${x.answer}',
        }, FeedbackTone.good),
        ?spelling,
      ]);
    }
    reward = a.byEye || other != null ? null : _rewards.decide(facts);
    if (!a.legible && !a.byEye) {
      _refused = BenchRecord(
        asked: w.text,
        track: track,
        at: s.clock(),
        frame: frame,
        surface: many ? (frame.width, frame.height) : (ink.surfaceWidth, ink.surfaceHeight),
        strokes: [for (final k in many ? read : ink.inkStrokes) k.copy()],
        said: Said.right,
        result: {'legible': false, 'style': w.style.id, 'said': ?feedback!.hints.firstOrNull?.text, 'scores': a.scores.toJson()},
      );
    }
    final spec = _spec;
    if (a.legible) {
      answer = ScribbleAnswer(
        sentence: said,
        seed: seed,
        template: spec?.template ?? '',
        strokes: [for (final k in read) k.copy()],
        // Side by side, as if it had been written on one line.
        frame: frame,
        level: reward?.level ?? RewardLevel.pass,
      );
    }
    _unfinished = commit.unfinished;
    // Another word, well written, is no miss: only the model is known now.
    _record = other != null ? () => _corrected = true : _recorder(x, a, w, facts, reward, read, frame, ugly: seen.ugly, too: too);
    if (commit.grace == null) _settle();
    if (a.legible) unawaited(_read(said));
    notifyListeners();
  }

  /// How finely a whole answer is written: as its worst part (null: not known).
  QualityResult? _qualityOf(Assessment a, _Writing w, List<Assessment?>? each, List<ScribbleCell> parts, List<LineInk> lines, List<GradingStroke> strokes) {
    final style = StyleProfile.forStyle(w.style.id, info.gradingKey);
    if (each == null) return wordQuality(a, strokes, style, letters: w.text.runes.where((r) => r != 0x20).length);
    QualityResult? worst;
    for (final (i, own) in each.indexed) {
      final text = parts[i].text;
      final q = own == null || own.ugly ? null : wordQuality(own.passed, gradingStrokes(lines[i].strokes), style, letters: text.runes.where((r) => r != 0x20).length);
      if (q == null) return null;
      if (worst == null || q.beauty < worst.beauty) worst = q;
    }
    return worst;
  }

  /// The share of the ink that was too far outside the box to be read.
  double _unreadShare(List<InkStroke> read) {
    if (read.length == ink.inkStrokes.length) return 0;
    double length(Iterable<InkStroke> l) => l.fold(0, (sum, s) => sum + pathLength([for (final p in s.samples) P2(p.x, p.y)]));
    final all = length(ink.inkStrokes);
    return all <= 0 ? 0 : 1 - length(read) / all;
  }

  /// Another word that fits, plainly written; then what can be read at all, the
  /// word asked for ([plain]) first. One look for all of it. Else [a] as [w].
  Future<(Assessment, _Writing, OtherAnswer?)> _readAny(
    List<(_Writing, Assessment)> plain,
    List<_Other> others,
    Assessment a,
    _Writing w,
    List<GradingStroke> strokes,
    LessonFrame frame,
    bool Function() stale,
  ) async {
    final best = others.where((o) => o.seen.legible).fold<_Other?>(null, (b, o) => b == null || o.seen.scores.match > b.seen.scores.match ? o : b);
    if (best != null) return (best.seen, best.by, best.word);
    final look = Look(limit: readingTime, cancelled: stale);
    for (final (word, hand, first) in [
      for (final (hand, first) in plain) (null, hand, first),
      for (final o in others) (o.word, o.by, o.seen),
    ]) {
      if (stale()) break;
      final b = await _grade(hand, strokes, frame, first: first, look: look);
      if (!b.reads && (word != null || !b.byEye || a.byEye)) continue;
      a = _spoken(b, hand);
      w = hand;
      if (b.reads) return (a, w, word);
    }
    return (a, w, null);
  }

  /// The verdict on [strokes] in the first of [hands] that can be read, else
  /// the best there is: plainly first, then with a second look.
  Future<(Assessment, _Writing)> _gradeIn(List<_Writing> hands, List<GradingStroke> strokes, LessonFrame frame, bool Function() stale, [String? asked]) async {
    final plain = <(_Writing, Assessment)>[];
    for (final h in hands) {
      if (plain.isNotEmpty && stale()) break;
      final a = await _grade(h, strokes, frame);
      if (a.legible) return (_spoken(a, h, asked), h);
      plain.add((h, a));
    }
    var (w, a) = plain.first;
    if (stale()) return (a, w);
    if (!_closer) {
      _closer = true;
      notifyListeners();
      await untilDrawn();
    }
    final look = Look(limit: readingTime, cancelled: stale);
    for (final (h, first) in plain) {
      if (stale()) break;
      final b = await _grade(h, strokes, frame, first: first, look: look);
      if (!b.reads && (!b.byEye || a.byEye)) continue;
      a = _spoken(b, h, asked);
      w = h;
      if (b.reads) break;
    }
    return (a, w);
  }

  /// Each part with its own words (null: nothing is written there).
  Future<List<Assessment?>> _gradeParts(List<ScribbleCell> parts, List<LineInk> lines, bool Function() stale) async {
    final out = <Assessment?>[];
    for (final (i, c) in parts.indexed) {
      final l = lines[i];
      if (l.strokes.isEmpty) {
        out.add(null);
        continue;
      }
      final hands = <_Writing>[];
      for (final h in [_writing, ..._also]) {
        // The other texts differ in the first letter only.
        final t = h.text == _writing.text || i > 0 ? c.text : _small(c.text);
        if (!hands.any((o) => o.text == t && o.hand == h.hand)) hands.add(_Writing(t, h.style, h.hand));
      }
      out.add((await _gradeIn(hands, gradingStrokes(l.strokes), l.frame, stale, c.text)).$1);
      if (stale()) break;
    }
    while (out.length < parts.length) {
      out.add(null);
    }
    return out;
  }
  /// [a] of the answer in its other case: what is off is known by that.
  Assessment _spoken(Assessment a, _Writing w, [String? asked]) {
    final own = asked ?? sentence!.answer;
    return w.text == own || w.text.toLowerCase() != own.toLowerCase() ? a : a.copyWith(otherCase: otherCases(own, w.text));
  }

  /// The word the letter [at] of [written] belongs to, and its rule: the answer,
  /// or another word in its place.
  SpeltWord _spelt(String written, int at) {
    final x = sentence!;
    final [before, after] = x.text.split('{}');
    if (!x.isLetter) return case_.speltWord(written, at, lang: x.lang, atStart: case_.startsSentence(before));
    // The word round the gap.
    final a = RegExp(r'[\p{L}\p{M}]*$', unicode: true).stringMatch(before)!, b = RegExp(r'^[\p{L}\p{M}]*', unicode: true).stringMatch(after)!;
    return case_.speltWord('$a$written$b', a.length, lang: x.lang, atStart: case_.startsSentence(before));
  }

  /// What to say of big letters before the answer is written (null: nothing).
  /// For the page to show beside the gap (`r4-capitals` D5).
  String? get caseCue => switch (sentence) {
    final x? => x.isWhole ? null : case_.caseCue(x.answer, letter: x.isLetter),
    null => null,
  };

  /// The other word of the language that [strokes] show, when the one asked
  /// for was not read in them.
  Future<(String, Assessment, _Writing)?> _otherWord(ScribbleSentence x, List<GradingStroke> strokes, LessonFrame frame, bool Function() stale, {required bool unfinished}) async {
    var least = double.infinity, most = -double.infinity;
    for (final k in strokes) {
      for (final p in k.points) {
        least = math.min(least, p.x);
        most = math.max(most, p.x);
      }
    }
    final letters = (most - least) / frame.unit / (square ? 1 : 0.52);
    final look = Look(limit: AnswerJudge.patience, cancelled: stale);
    // The one that fits best: a short word is easily seen in another.
    (String, Assessment, _Writing)? best;
    for (final w in AnswerJudge.others(x, [for (final e in s.wordsFor(track)) e.text], letters)) {
      // The beginning of a word is not a shorter one.
      if (unfinished && w.runes.length < x.answer.runes.length) continue;
      try {
        await look.rest();
        final by = _Writing(w, _writing.style, _writing.hand);
        // Only what is well written names another word.
        final a = await _grade(by, strokes, frame);
        if (a.legible && a.scores.match > (best?.$2.scores.match ?? -1)) best = (w, a, by);
      } catch (_) {
        // The time is over, or nobody waits.
        break;
      }
    }
    return best;
  }

  /// Stores the attempt, and what a right one changes. Taken down now, done
  /// when the grace is over.
  VoidCallback _recorder(
    ScribbleSentence x,
    Assessment a,
    _Writing w,
    AttemptFacts facts,
    RewardView? shown,
    List<InkStroke> read,
    LessonFrame frame, {
    required bool ugly,
    OtherAnswer? too,
  }) {
    final now = s.clock(), track = this.track;
    final planner = _planner(), item = _item;
    final key = facts.itemKey.isEmpty ? null : _storeKey(w.hand);
    final kept = ink.toAttempt(
      id: '${planner?.sessionId}-scribble-${now.microsecondsSinceEpoch}',
      itemId: key ?? 'scribble.${x.id}',
      script: track,
      styleId: w.style.id,
      assistance: learning.Assistance.recall,
      frame: frame,
    );
    // Written in parts: all of it, on one line.
    final snapshot = cells.length == 1
        ? kept
        : Attempt(
            id: kept.id,
            itemId: kept.itemId,
            script: kept.script,
            styleId: kept.styleId,
            assistance: kept.assistance,
            presentedAt: kept.presentedAt,
            originAt: kept.originAt,
            frame: frame,
            caps: kept.caps,
            strokes: read,
          );
    final kin = computeKinematics(gradingStrokes(read));
    final level = _levelIn(x.lang), difficulty = level.difficultyOf(x), ahead = level.isAhead(x);
    final duration = writingTime(read);
    final meta = <String, Object?>{
      'session': ?planner?.sessionId,
      'durationMs': duration.inMilliseconds,
      'assessment': a.toJson(),
      'retry': !facts.firstTry,
      'help': facts.reached.name,
      if (ugly) 'ugly': true,
      'hand': ?w.hand,
      'scribble': {'id': x.id, 'seed': seed, 'template': ?_template, 'wrote': ?too?.text},
    };
    return () {
      // Nothing is known about this ink, so nothing is counted or kept; but
      // the model was laid over it to compare.
      if (a.byEye) {
        _corrected = true;
        return;
      }
      final credit = creditFor(learning.Assistance.recall, facts.reached, known: false);
      final unaided = credit.level.index >= learning.Assistance.recall.index;
      _noteRead(x, read: a.legible);
      // The first try counts; those after it have seen the model. A word
      // asked ahead of the estimate says something only when it comes.
      if (planner != null && facts.firstTry && (a.legible || !x.isWhole) && (!ahead || a.legible && unaided)) {
        unawaited(
          s.saveProficiency([
            planner.wroteOutside(
              track,
              b: difficulty,
              word: !x.isLetter,
              legible: a.legible,
              level: credit.level,
              hinted: credit.hinted,
              timeRatio: key == null || item == null ? null : duration.inMicroseconds / math.max(1, planner.expectedFor(item).inMicroseconds),
            ),
          ]),
        );
      }
      if (!a.legible) {
        _misses++;
        _corrected = true;
      } else if (!_counted) {
        _counted = true;
        _deck?.answered(x);
        if (_deck case final deck?) unawaited(s.setSetting(ScribbleKeys.done, deck.doneJson));
        _rewards.recorded(facts, shown, hot: false);
        meta.addAll(_rewards.metaOf(shown));
        if (key != null && item != null && planner != null) {
          final st = afterScribble(
            s.states[key],
            key: key,
            item: item,
            reached: facts.reached,
            planner: planner,
            scheduler: _scheduler,
            hand: w.hand,
            beauty: a.quality?.beauty,
            attempt: (level, {required hinted, required scheduled}) => attemptOutcome(
              a,
              itemId: item.id,
              script: track,
              level: level,
              duration: duration,
              at: now,
              rhythmVariance: kin.rhythmVariance,
              smoothness: kin.smoothness,
              hinted: hinted,
              scheduled: scheduled,
            ),
          );
          planner.adopt(st);
          unawaited(s.saveState(st));
        }
      }
      unawaited(s.addAttempt(storedAttempt(snapshot, itemId: snapshot.itemId, extraMeta: meta)));
    };
  }

  // ---------------------------------------------------------- right: onwards

  late final RiffleSound _riffle = RiffleSound(s.speech);

  /// The pages run past. [gesture]: a tap brought it.
  void playRiffle(RiffleTiming timing, {required bool gesture}) {
    if (gesture) s.speechScheduler.unlockFromGesture();
    _riffle.play(timing, muted: s.ttsMuted, gesture: gesture);
  }

  Timer? _turn;

  /// Turns the page; set by who lies over the pages. [asked]: by a tap.
  void Function({required bool asked})? onTurn;

  /// The mouth, and a tap on a word, have a voice.
  bool get canSpeak => !s.ttsMuted && s.hasVoice(track);

  /// What is being said begins here in the text of the page.
  int saidFrom = 0;
  int _saying = 0;

  /// The silence that stands for the missing word.
  static const gapPause = Duration(milliseconds: 700);

  Future<void> _say(String text, int from) async {
    saidFrom = from;
    try {
      await s.speechScheduler.speakText(
        text: text,
        locale: s.ttsLocaleFor(track),
        fallbackLocales: s.ttsFallbacksFor(track),
        rate: adaptedSpeechRate(preset: SpeechRateOption.values.asNameMap()[s.speechRate] ?? SpeechRateOption.normal),
      );
    } catch (_) {
      // No voice: on without it.
    }
  }

  /// What may be read aloud now, with its place in the text: all of it, or
  /// what stands before and after the gap.
  List<(String, int)> get aloud {
    final x = sentence;
    if (x == null) return const [];
    final all = spokenText(x);
    if (answer != null) return [(all, 0)];
    final from = x.text.indexOf('{}'), to = from + x.answer.length;
    return [
      for (final (a, b) in [(0, from), (to, all.length)])
        if (RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(all.substring(a, b)))
          () {
            final t = all.substring(a, b), lead = t.length - t.trimLeft().length;
            return (t.trim(), a + lead);
          }(),
    ];
  }

  /// How strongly the Latin letters over the word from [from] to [to] are
  /// written: pale over a word that was learned, and no more over one that is
  /// mastered, until the word is tapped. A word the learner never met has them
  /// always. The same as long as the page lies.
  double soundOf(WordReading w) => _sounded[w] ??= () {
    final x = sentence;
    if (x == null) return 1.0;
    final word = (w.inTitle ? x.title! : spokenText(x)).substring(w.start, w.end);
    for (final t in {word, word.toLowerCase()}) {
      if (s.states['word.$track.$t'] case final known?) {
        return known.state.index >= learning.MasteryState.mastered.index
            ? 0.0
            : known.state.isAcquiredOrBetter
            ? 0.5
            : 1.0;
      }
    }
    return 1.0;
  }();
  final Map<WordReading, double> _sounded = {};

  /// A tapped word has its Latin letters back at once.
  void _soundAgain(bool Function(WordReading w) where) {
    final back = [for (final w in readings) if (where(w) && soundOf(w) < 1) w];
    if (back.isEmpty || !soundsShown) return;
    for (final w in back) {
      _sounded[w] = 1;
    }
    notifyListeners();
  }

  /// The mouth: reads the page, silent where the word is missing. A second tap
  /// stops it.
  Future<void> readAloud() async {
    holdTurn();
    final parts = aloud, mine = ++_saying;
    s.speechScheduler.unlockFromGesture();
    if (s.speech.isSpeaking.value) return s.speechScheduler.cancel();
    for (final (i, (text, from)) in parts.indexed) {
      if (i > 0) await Future<void>.delayed(gapPause);
      if (_disposed || mine != _saying || !_shown) return;
      await _say(text, from);
    }
  }

  /// Says what stands from [from] to [to] in the text of the page; nothing of
  /// the missing word before it was written.
  void sayWord(int from, int to) {
    final x = sentence;
    if (x == null) return;
    final gap = x.text.indexOf('{}'), end = gap + said!.answer.length;
    if (answer == null && from < end && to > gap) return;
    // The Latin letters belong to the sentence as it was.
    final longer = from >= end ? said!.answer.length - x.answer.length : 0;
    _soundAgain((w) => !w.inTitle && w.start < to - longer && w.end > from - longer);
    if (!canSpeak) return;
    _saying++;
    s.speechScheduler.unlockFromGesture();
    unawaited(_say(spokenText(said!).substring(from, to), from));
  }

  /// Says the title.
  void sayTitle() {
    final t = sentence?.title;
    if (t == null || sentence!.isWhole) return;
    _soundAgain((w) => w.inTitle);
    if (!canSpeak) return;
    _saying++;
    s.speechScheduler.unlockFromGesture();
    unawaited(_say(t, -1));
  }

  DateTime _answered0 = DateTime(0);

  /// Reads the sentence aloud, then waits for the page to turn.
  Future<void> _read(ScribbleSentence x) async {
    final spoken = answer;
    _answered0 = pkg_clock.clock.now();
    _saying++;
    if (canSpeak) await _say(spokenText(x), 0);
    if (_held || !identical(spoken, answer)) return;
    _waitToTurn();
  }

  void _waitToTurn() {
    final wait = nextScribble.wait, spoken = answer;
    if (_disposed || wait == null || !_shown || spoken == null) return;
    // The shine is seen to its end, and what is explained can be read.
    final passed = pkg_clock.clock.now().difference(_answered0);
    var rest = wait;
    for (final least in [
      reward?.hold ?? Duration.zero,
      if (spoken.level == RewardLevel.woah) ScribbleConfig.woahStays,
      if (help?.note case final n?) timeToRead(n),
    ]) {
      if (least - passed > rest) rest = least - passed;
    }
    _turn?.cancel();
    _turn = Timer(rest, () => onTurn?.call(asked: false));
  }

  /// The sheet to share the page is open, or closed again: meanwhile the page
  /// stays, and then it goes on as it would have.
  void sharing({required bool open}) {
    if (open) return holdTurn();
    _held = false;
    _waitToTurn();
  }

  bool _held = false;

  /// The page stays until the learner turns it: a hand is on it.
  void holdTurn() {
    _turn?.cancel();
    _turn = null;
    _held = _phase == ScribblePhase.right && answer != null;
  }

  @visibleForTesting
  bool get turnsByItself => _turn != null;
}
