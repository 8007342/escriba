import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../bench/bench_file.dart' show BenchRecord;
import 'remarks.dart' show Remark;
import 'section.dart' show PracticeLeaf;
import 'view_models.dart';

/// In-memory sample data behind every page, until the engines are wired.
NotebookViewModels mockViewModels() => NotebookViewModels(
  practice: MockPractice(),
  languages: MockLanguages(),
  alphabets: MockAlphabets(),
  progress: MockProgress(),
  settings: MockSettings(),
);

class MockPractice extends ChangeNotifier implements PracticeViewModel {
  @override
  final HintSequence hint = HintSequence();

  @override
  RewardView? get reward => null;

  @override
  bool get fire => false;

  @override
  Null get scribbles => null;

  @override
  PracticeLeaf openLeaf = PracticeLeaf.now;

  @override
  void noteLeaf(PracticeLeaf leaf) => openLeaf = leaf;

  final Map<String, Object?> _settings = {};

  @override
  Object? setting(String key) => _settings[key];

  @override
  void setSetting(String key, Object? value) {
    _settings[key] = value;
    notifyListeners();
  }

  @override
  bool get canGoAcross => false;

  @override
  void goAcross() {}

  PracticeMode _mode = PracticeMode.mix;
  final Set<String> _onScripts = {};

  @override
  FocusView get focus => FocusView(
    mode: _mode,
    languages: [for (final (id, name, _, _, _, _) in _scripts) FocusLanguageView(id: id, name: name, on: _onScripts.contains(id))],
  );

  @override
  void setMode(PracticeMode mode) {
    _mode = mode;
    notifyListeners();
  }

  @override
  void toggleLanguage(String scriptId) {
    if (!_onScripts.remove(scriptId)) _onScripts.add(scriptId);
    notifyListeners();
  }

  @override
  void allLanguages() {
    _onScripts.clear();
    notifyListeners();
  }

  static const _cards = <PromptCardView>[
    PromptCardView(
      known: KnownGlyphView(glyph: 'B', scriptCode: 'Latn', names: ['B', 'bé', 'be'], exampleWord: 'banana'),
      target: TargetGlyphView(
        glyph: 'Б',
        scriptCode: 'Cyrl',
        scriptName: 'Cyrillic',
        name: 'бэ (be)',
        transliteration: 'b',
        exampleWord: 'банан',
        exampleTransliteration: 'banan',
        exampleMeaning: 'banana',
      ),
      level: AssistanceLevel.trace,
    ),
    PromptCardView(
      known: KnownGlyphView(glyph: 'B', scriptCode: 'Latn', names: ['B', 'bé', 'be'], exampleWord: 'book'),
      target: TargetGlyphView(
        glyph: 'ب',
        scriptCode: 'Arab',
        scriptName: 'Arabic',
        name: 'باء (bāʾ)',
        transliteration: 'b',
        exampleWord: 'باب',
        exampleTransliteration: 'bāb',
        exampleMeaning: 'door',
        direction: TextDirection.rtl,
      ),
      level: AssistanceLevel.copy,
    ),
    PromptCardView(
      known: KnownGlyphView(glyph: 'K', scriptCode: 'Latn', names: ['K', 'ka', 'ka'], exampleWord: 'kilo'),
      target: TargetGlyphView(
        glyph: 'क',
        scriptCode: 'Deva',
        scriptName: 'Devanagari',
        name: 'क (ka)',
        transliteration: 'ka',
        exampleWord: 'कमल',
        exampleTransliteration: 'kamal',
        exampleMeaning: 'lotus',
      ),
      level: AssistanceLevel.recall,
    ),
  ];

  int _i = 0;
  AttemptFeedbackView? _feedback;
  bool? _rating;
  final Map<PracticeSlot, InkController> _ink = {};

  @override
  InkController inkFor(PracticeSlot slot) => _ink.putIfAbsent(slot, InkController.new);

  @override
  AttemptFeedbackView? get keptFeedback => null;

  @override
  Remark? get remark => null;

  @override
  void writeOver() {}

  @override
  bool get canDispute => false;

  @override
  bool get disputed => false;

  @override
  void dispute() {}

  @override
  bool get cwcCovered => false;

  bool _hintRevealed = false;
  bool _ttsMuted = false;
  bool _autoSpeakWords = true;
  LetterAudioMode _letterAudioMode = LetterAudioMode.words;
  SpeechRateOption _speechRate = SpeechRateOption.normal;
  bool _autoAdvance = true;
  bool _autoCheck = true;
  CheckPaceOption _checkPace = CheckPaceOption.quick;
  bool _touchWriting = true;
  bool _calligraphyFeedback = true;
  WritingSize _writingSize = WritingSize.auto;

  @override
  bool get hintRevealed => _hintRevealed;

  @override
  bool get canSwitchHand => false;

  @override
  void switchHand() {}

  @override
  void cannotRead() {}

  @override
  bool get canSkip => _feedback == null;

  @override
  void claimKnown() {}

  @override
  void notNow() => next();

  @override
  void revealHint() {
    _hintRevealed = true;
    notifyListeners();
  }

  @override
  void cancelAutoAdvance() {}

  @override
  void speakPrompt() {}

  @override
  void speakExample() {}

  @override
  ReadingGlossView? get activeMarginGloss => null;

  @override
  void lookupReadingWord(String word) {}

  @override
  void dismissMarginGloss() {}

  @override
  QuickSettingsView get quickSettings => QuickSettingsView(
    ttsMuted: _ttsMuted,
    autoSpeakWords: _autoSpeakWords,
    letterAudioMode: _letterAudioMode,
    speechRate: _speechRate,
    autoAdvance: _autoAdvance,
    autoCheck: _autoCheck,
    checkPace: _checkPace,
    touchWriting: _touchWriting,
    calligraphyFeedback: _calligraphyFeedback,
    writingSize: _writingSize,
    pen: _pen,
  );

  PenSettings _pen = const PenSettings();

  @override
  void setPen(PenSettings pen) {
    _pen = pen;
    notifyListeners();
  }

  @override
  void setTtsMuted(bool value) {
    _ttsMuted = value;
    notifyListeners();
  }

  @override
  void setAutoSpeakWords(bool value) {
    _autoSpeakWords = value;
    notifyListeners();
  }

  @override
  void setLetterAudioMode(LetterAudioMode mode) {
    _letterAudioMode = mode;
    notifyListeners();
  }

  @override
  void setWritingSize(WritingSize size) {
    _writingSize = size;
    notifyListeners();
  }

  @override
  InputClass? get observedInput => null;

  @override
  void setSpeechRate(SpeechRateOption rate) {
    _speechRate = rate;
    notifyListeners();
  }

  @override
  void setAutoAdvance(bool value) {
    _autoAdvance = value;
    notifyListeners();
  }

  @override
  void setAutoCheck(bool value) {
    _autoCheck = value;
    notifyListeners();
  }

  @override
  void setCheckPace(CheckPaceOption pace) {
    _checkPace = pace;
    notifyListeners();
  }

  @override
  void setTouchWriting(bool value) {
    _touchWriting = value;
    notifyListeners();
  }

  @override
  void setCalligraphyFeedback(bool value) {
    _calligraphyFeedback = value;
    notifyListeners();
  }

  @override
  StrokeDemoView? get demo => null;

  @override
  bool get busy => false;

  @override
  AutoCheckView? get autoCheck => null;

  @override
  StrokeHintView? get strokeHint => null;

  @override
  bool? get rating => _rating;

  @override
  void rate(bool? up) {
    _rating = up;
    notifyListeners();
  }

  @override
  void dispose() {
    hint.dispose();
    for (final c in _ink.values) {
      c.dispose();
    }
    super.dispose();
  }

  final Map<String, bool?> _votes = {};

  @override
  PromptCardView? get card => _cards[_i % _cards.length];

  @override
  AttemptFeedbackView? get feedback => _feedback;

  @override
  int get done => _i;

  @override
  int get planned => 12;

  @override
  void submit() {
    _feedback = const AttemptFeedbackView(
      legible: true,
      hints: [FeedbackNote('close the bowl at the baseline', FeedbackTone.maybe)],
      paceRatio: 1.4,
      paceNote: 'speed comes with practice',
      paceTone: FeedbackTone.good,
    );
    notifyListeners();
  }

  @override
  void next() {
    _i++;
    _feedback = null;
    notifyListeners();
  }

  @override
  List<StyleSampleView> get styles {
    final t = card!.target;
    return [
      StyleSampleView(
        id: '${t.scriptCode}-print',
        name: 'print',
        sample: t.glyph,
        scriptCode: t.scriptCode,
        vote: _votes['${t.scriptCode}-print'],
      ),
      StyleSampleView(
        id: '${t.scriptCode}-hand',
        name: 'handwritten',
        sample: t.glyph,
        scriptCode: t.scriptCode,
        fontFamily: 'Caveat',
        vote: _votes['${t.scriptCode}-hand'],
      ),
    ];
  }

  @override
  void vote(String styleId, bool? up) {
    _votes[styleId] = up;
    notifyListeners();
  }

  @override
  RoundEndView? get roundEnd => null;

  @override
  void anotherRound() {}

  @override
  void startOverShape() {
    resetInk();
    hint.restart(shape: true);
  }

  @override
  void resetInk() {
    inkFor(PracticeSlot.target).startAttempt();
    _feedback = null;
    notifyListeners();
  }


  /// Whether the card page is on screen (tests).
  @override
  bool cardShown = true;

  /// Times the run was started over (tests).
  int restarts = 0;

  static const _scripts = [
    ('cyrl', 'Cyrillic', 'Cyrl', 5, 4, 1.1),
    ('arab', 'Arabic', 'Arab', 4, 3, 1.4),
    ('deva', 'Devanagari', 'Deva', 3, 2, 1.7),
  ];

  @override
  RunSettingsView get runSettings => RunSettingsView(
    scripts: const [
      RunScriptSettingView(
        id: 'cyrl',
        name: 'Cyrillic',
        scriptCode: 'Cyrl',
        placement: 'placed past 1 letter group',
      ),
      RunScriptSettingView(
        id: 'arab',
        name: 'Arabic',
        scriptCode: 'Arab',
        placement: 'from the first letters',
      ),
      RunScriptSettingView(id: 'deva', name: 'Devanagari', scriptCode: 'Deva', placement: 'the first cards find your level'),
    ],
    roundCards: planned,
    round: 1,
    cards: _i,
    autoCheck: true,
    checkPace: CheckPaceOption.normal,
    focus: focus.line,
  );

  @override
  RunOverviewView get runOverview {
    final scripts = [
      for (final (id, name, code, cards, legible, pace) in _scripts)
        RunTallyView(
          label: name,
          cards: cards,
          checked: cards,
          legible: legible,
          pace: pace,
          scriptId: id,
          scriptCode: code,
        ),
    ];
    const counts = {CardKind.letters: 10, CardKind.words: 2, CardKind.reviews: 4, CardKind.newLetters: 3};
    const labels = {
      CardKind.letters: 'letters',
      CardKind.words: 'words',
      CardKind.reviews: 'reviews',
      CardKind.newLetters: 'new letters',
    };
    return RunOverviewView(
      round: 1,
      focus: focus.line,
      total: const RunTallyView(label: 'all cards', cards: 12, checked: 12, legible: 9, pace: 1.3),
      scripts: scripts,
      kinds: [
        for (final k in CardKind.values)
          RunTallyView(label: labels[k]!, cards: counts[k]!, checked: counts[k]!, legible: counts[k]! - 1, kind: k),
      ],
    );
  }

  @override
  void restartRun() {
    restarts++;
    _i = 0;
    _feedback = null;
    notifyListeners();
  }

  @override
  void setCardShown(bool shown) => cardShown = shown;
}

class MockLanguages extends ChangeNotifier implements LanguagesViewModel {
  static const _names = [
    ('en', 'English', 'English', 'Latn'),
    ('es', 'Español', 'Spanish', 'Latn'),
    ('fr', 'Français', 'French', 'Latn'),
    ('ja', '日本語', 'Japanese', 'Jpan'),
    ('ar', 'العربية', 'Arabic', 'Arab'),
    ('zh-Hans', '简体中文', 'Simplified Chinese', 'Hans'),
    ('zh-Hant', '繁體中文', 'Traditional Chinese', 'Hant'),
    ('ru', 'Русский', 'Russian', 'Cyrl'),
    ('he', 'עברית', 'Hebrew', 'Hebr'),
    ('hi', 'हिन्दी', 'Hindi', 'Deva'),
    ('ko', '한국어', 'Korean', 'Hang'),
  ];

  static const _explains = {'en', 'es', 'fr'};
  final Set<String> _understood = {'en', 'fr'};
  final Set<String> _learning = {'ja', 'ar', 'zh-Hans', 'zh-Hant', 'ru', 'he', 'hi'};

  @override
  List<LanguageRow> get rows => [
    for (final (tag, own, name, script) in _names)
      LanguageRow(
        tag: tag,
        ownName: own,
        name: name,
        scriptCode: script,
        direction: tag == 'ar' || tag == 'he' ? TextDirection.rtl : TextDirection.ltr,
        understood: _understood.contains(tag),
        learning: _learning.contains(tag),
        canUnderstand: _explains.contains(tag),
        note: _explains.contains(tag) ? null : 'explanations in this language are not ready yet',
      ),
  ];

  @override
  void setUnderstood(String tag, bool on) {
    if (on ? !_explains.contains(tag) : _understood.length == 1) return;
    on ? _understood.add(tag) : _understood.remove(tag);
    notifyListeners();
  }

  @override
  void setLearning(String tag, bool on) {
    on ? _learning.add(tag) : _learning.remove(tag);
    notifyListeners();
  }

  @override
  void learnAllLanguages() {
    _learning.addAll([for (final (tag, _, _, _) in _names) if (!_understood.contains(tag)) tag]);
    notifyListeners();
  }

  @override
  void selectAllTopics() {
    for (final topic in interests) {
      setInterest(topic.id, true);
    }
  }

  final List<InterestOption> _interests = const [
    InterestOption(id: 'food', label: 'food & cooking', selected: true),
    InterestOption(id: 'travel', label: 'travel', selected: false),
    InterestOption(id: 'nature', label: 'nature', selected: true),
    InterestOption(id: 'family', label: 'family', selected: false),
    InterestOption(id: 'gardening', label: 'gardening', selected: true, hobby: true),
    InterestOption(id: 'crochet', label: 'crochet', selected: false, hobby: true),
    InterestOption(id: 'astronomy', label: 'astronomy', selected: true, hobby: true),
    InterestOption(id: 'music', label: 'music', selected: false, hobby: true),
  ].toList();

  @override
  List<InterestOption> get interests => List.unmodifiable(_interests);

  @override
  String? get topicsNote => null;

  @override
  void setInterest(String id, bool selected) {
    final i = _interests.indexWhere((o) => o.id == id);
    if (i < 0) return;
    final o = _interests[i];
    _interests[i] = InterestOption(id: o.id, label: o.label, selected: selected, hobby: o.hobby);
    notifyListeners();
  }
}

class MockAlphabets extends ChangeNotifier implements AlphabetsViewModel {
  static const _scripts = [
    ScriptSummaryView(id: 'ru', scriptCode: 'Cyrl', name: 'Cyrillic', nativeName: 'кириллица'),
    ScriptSummaryView(
      id: 'ar',
      scriptCode: 'Arab',
      name: 'Arabic',
      nativeName: 'العربية',
      direction: TextDirection.rtl,
    ),
    ScriptSummaryView(id: 'he', scriptCode: 'Hebr', name: 'Hebrew', nativeName: 'עברית', direction: TextDirection.rtl),
    ScriptSummaryView(id: 'hi', scriptCode: 'Deva', name: 'Devanagari', nativeName: 'देवनागरी'),
    ScriptSummaryView(id: 'ja-hira', scriptCode: 'Jpan', name: 'Hiragana', nativeName: 'ひらがな'),
    ScriptSummaryView(id: 'zh-Hans', scriptCode: 'Hans', name: 'Hanzi', nativeName: '汉字'),
  ];

  static const _glyphs = <String, String>{
    'ru': 'А О К М Т Е В Н Р С У Х Я П Г Л Д Б З Э И Й Ю Ё Ф Ш Щ Ж Ц Ч Ы Ь Ъ',
    'ar': 'ا ب ت ث ج ح خ د ذ ر ز س ش ص ض ط ظ ع غ ف ق ك ل م ن ه و ي',
    'he': 'א ב ג ד ה ו ז ח ט י כ ל מ נ ס ע פ צ ק ר ש ת',
    'hi': 'अ आ इ ई उ ऊ ए ऐ ओ औ क ख ग घ च छ ज झ ट ठ ड ढ त थ द ध न प फ ब भ म',
    'ja-hira': 'あ い う え お か き く け こ さ し す せ そ た ち つ て と',
    'zh-Hans': '一 二 三 十 人 大 口 日 月 山 水 火 木 中 小',
  };

  String _selected = 'ru';
  final Map<String, bool?> _votes = {};

  @override
  HandsView? get hands => null;

  @override
  void chooseHands(HandChoice choice) {}

  @override
  List<ScriptSummaryView> get scripts => _scripts;

  @override
  String get selectedId => _selected;

  @override
  void select(String id) {
    _selected = id;
    notifyListeners();
  }

  @override
  List<GlyphCellView> get glyphs {
    final g = _glyphs[_selected]!.split(' ');
    MasteryState st(int i) => i < 3
        ? MasteryState.fluent
        : i < 6
        ? MasteryState.mastered
        : i < 10
        ? MasteryState.acquired
        : i < 14
        ? MasteryState.learning
        : MasteryState.unseen;
    return [for (var i = 0; i < g.length; i++) GlyphCellView(id: '$_selected-$i', glyph: g[i], state: st(i))];
  }

  @override
  List<StyleSampleView> get styles {
    final s = _scripts.firstWhere((s) => s.id == _selected);
    final sample = _glyphs[_selected]!.split(' ').take(3).join();
    return [
      StyleSampleView(
        id: '$_selected-print',
        name: 'print',
        sample: sample,
        scriptCode: s.scriptCode,
        vote: _votes['$_selected-print'],
      ),
      StyleSampleView(
        id: '$_selected-school',
        name: 'school hand',
        sample: sample,
        scriptCode: s.scriptCode,
        fontFamily: 'Kalam',
        vote: _votes['$_selected-school'],
      ),
      StyleSampleView(
        id: '$_selected-quick',
        name: 'quick hand',
        sample: sample,
        scriptCode: s.scriptCode,
        fontFamily: 'Caveat',
        vote: _votes['$_selected-quick'],
      ),
    ];
  }

  @override
  GlyphDetailView? get selectedGlyph => null;

  @override
  void inspectGlyph(String? itemId) {}

  @override
  void speakInspectedGlyph() {}

  @override
  void practiceInspectedGlyph() {}

  @override
  void vote(String styleId, bool? up) {
    _votes[styleId] = up;
    notifyListeners();
  }
}

class MockProgress extends ChangeNotifier implements ProgressViewModel {
  @override
  List<BestQualityView> get bestQualities => const [];

  @override
  List<ScriptProgressView> get scripts => const [
    ScriptProgressView(
      name: 'Cyrillic',
      total: 33,
      counts: {MasteryState.learning: 4, MasteryState.acquired: 4, MasteryState.mastered: 3, MasteryState.fluent: 3},
    ),
    ScriptProgressView(name: 'Arabic', total: 28, counts: {MasteryState.learning: 3, MasteryState.acquired: 2}),
    ScriptProgressView(name: 'Hiragana', total: 46, counts: {MasteryState.learning: 5, MasteryState.acquired: 1}),
    ScriptProgressView(name: 'Hebrew', total: 22, counts: {MasteryState.learning: 2}),
  ];

  @override
  String get tierScriptName => 'Cyrillic';

  @override
  List<TierView> get tiers => const [
    TierView(number: 1, name: 'strokes', unlocked: true, done: true),
    TierView(number: 2, name: 'single letters', unlocked: true, done: true),
    TierView(number: 3, name: 'letter forms', unlocked: true, done: false),
    TierView(number: 4, name: '2–3 letter words', unlocked: true, done: false),
    TierView(number: 5, name: 'frequent words', unlocked: false, done: false, hint: '80% of group 1'),
    TierView(number: 6, name: 'short phrases', unlocked: false, done: false),
    TierView(number: 7, name: 'short sentences', unlocked: false, done: false, hint: '50% of your speed'),
    TierView(number: 8, name: 'proverbs & quotes', unlocked: false, done: false),
    TierView(number: 9, name: 'verses', unlocked: false, done: false),
    TierView(number: 10, name: 'paragraphs', unlocked: false, done: false, hint: '70% of your speed'),
    TierView(number: 11, name: 'topic paragraphs', unlocked: false, done: false),
    TierView(number: 12, name: 'dictation & free writing', unlocked: false, done: false),
  ];

  @override
  int get sessions => 13;

  @override
  FluencyView? get fluency => const FluencyView(
    accuracy: 0.92,
    speed: 0.64,
    proficiency: 0.84,
    lettersPerMinute: 21,
    relative: 0.55,
    speedCounts: true,
  );
}

class MockSettings extends ChangeNotifier implements SettingsViewModel {
  @override
  List<BenchRecord> disputes = [];

  @override
  void removeDispute(BenchRecord r) {
    disputes = [for (final x in disputes) if (!identical(x, r)) x];
    notifyListeners();
  }

  @override
  Future<bool> saveDisputes() async => true;

  final Map<String, Object?> _settings = {};

  @override
  Object? setting(String key) => _settings[key];

  @override
  void setSetting(String key, Object? value) {
    _settings[key] = value;
    notifyListeners();
  }

  @override
  bool childProfile = false;

  @override
  List<String> get learnedTracks => const ['cyrl', 'arab', 'deva'];

  bool _touch = true;
  bool _callig = true;
  int erased = 0;

  @override
  bool get touchWriting => _touch;
  @override
  set touchWriting(bool v) {
    _touch = v;
    notifyListeners();
  }

  @override
  bool get calligraphyFeedback => _callig;
  @override
  set calligraphyFeedback(bool v) {
    _callig = v;
    notifyListeners();
  }

  bool _auto = true;
  CheckPaceOption _pace = CheckPaceOption.quick;

  @override
  bool get autoCheck => _auto;
  @override
  set autoCheck(bool v) {
    _auto = v;
    notifyListeners();
  }

  @override
  CheckPaceOption get checkPace => _pace;
  @override
  set checkPace(CheckPaceOption v) {
    _pace = v;
    notifyListeners();
  }

  @override
  String get baseline => '38 letters/min';

  bool _localAdapt = true;

  @override
  bool get localAdaptation => _localAdapt;
  @override
  set localAdaptation(bool v) {
    _localAdapt = v;
    notifyListeners();
  }

  @override
  bool get canInstallPwa => false;

  @override
  Future<void> installPwa() async {}

  @override
  String? get storageNote => null;

  @override
  void eraseAll() {
    erased++;
    notifyListeners();
  }

  @override
  List<Attribution> get attributions => const [
    Attribution(work: 'Kalam (UI font)', author: 'Indian Type Foundry', licence: 'SIL OFL 1.1'),
    Attribution(work: 'Caveat (UI font)', author: 'The Caveat Project Authors', licence: 'SIL OFL 1.1'),
    Attribution(work: 'Flutter, Flame', author: 'Google, Blue Fire', licence: 'BSD-3 / MIT'),
  ];

  @override
  List<String> get authorLanguageNames => const ['English', 'Spanish', 'French'];

  @override
  List<String> get betaLanguageNames => const ['Japanese', 'Arabic', 'Hebrew'];
}
