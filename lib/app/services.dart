/// The engines behind the notebook, opened once at startup and shared by
/// every view model: content catalog, local repository, learner state,
/// grader and preference model.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;

import '../audio/audio.dart';
import '../content/catalog.dart';
import '../content/explain.dart';
import '../grading/grading.dart';
import '../ink/render/pen.dart' show PenSettings;
import '../learning/learning.dart' as learning;
import '../scribbles/model.dart' show ScribbleSentence;
import '../storage/storage.dart';
import '../sync/cloud_docs.dart';
import '../sync/progress_stamps.dart';
import '../sync/shared_progress.dart';
import '../sync/stamp.dart';
import 'adapters.dart';
import 'platform/pwa_install.dart';
import 'launch_ink.dart';
import 'script_info.dart';
import 'section.dart' show PracticeLeaf;
import 'sentence_words.dart';
import 'writing_size.dart';

/// Grades one attempt (signature of `HandwritingGrader.grade`, so tests can
/// pass a fake).
typedef GradeFn = Future<Assessment> Function({
  required List<GradingStroke> strokes,
  required GradingFrame frame,
  required String glyph,
  required TextStyle style,
  List<String> confusables,
  List<String> competitors,
  String? styleKey,
  StyleProfile? profile,
  RefGlyph? reference,
  bool forReading,
});

/// Grades a written word (signature of `WordGrader.grade`).
typedef GradeWordFn = Future<Assessment> Function({
  required List<GradingStroke> strokes,
  required GradingFrame frame,
  required String word,
  required TextStyle style,
  String? styleKey,
  String? script,
  String? track,
  bool forReading,
});

/// The second look at a letter or a word that was refused: the first verdict on
/// the same ink, with `readable` judged (`HandwritingGrader.read`,
/// `WordGrader.read`).
typedef ReadFn = Future<Assessment> Function(
  Assessment first, {
  required List<GradingStroke> strokes,
  required GradingFrame frame,
  required String glyph,
  required TextStyle style,
  List<String> confusables,
  List<String> competitors,
  String? styleKey,
  StyleProfile? profile,
  RefGlyph? reference,
  Look? look,
});
typedef ReadWordFn = Future<Assessment> Function(
  Assessment first, {
  required List<GradingStroke> strokes,
  required GradingFrame frame,
  required String word,
  required TextStyle style,
  String? styleKey,
  String? script,
  String? track,
  Look? look,
});

/// Estimates whether an attempt is complete after a pen-up (signature of
/// `HandwritingGrader.estimate`, so tests can pass a fake).
typedef EstimateFn = Future<CompletionEstimate> Function({
  required List<GradingStroke> strokes,
  required GradingFrame frame,
  required String glyph,
  required TextStyle style,
  List<String> confusables,
  String? styleKey,
  String? script,
  RefGlyph? reference,
});

/// Completion estimate of a written word (signature of
/// `WordGrader.estimate`).
typedef EstimateWordFn = Future<CompletionEstimate> Function({
  required List<GradingStroke> strokes,
  required GradingFrame frame,
  required String word,
  required TextStyle style,
  String? styleKey,
  String? script,
  String? track,
});

/// Finds reference strokes for a glyph in the given sets (null: none).
typedef RefFinder = Future<RefGlyph?> Function(String glyph, List<String> sets);

/// Pref keys.
abstract final class PrefKeys {
  static const styleVoteState = 'styleVoteState';
  static const preferenceModel = 'preferenceModel';
  static const preferenceModels = 'preferenceModels';
  static const preferenceRatings = 'preferenceRatings';
  static const preferenceRatingsByStyle = 'preferenceRatingsByStyle';
  static const attemptRatings = 'attemptRatings';
  static const practiceDays = 'practiceDays';

  /// Per-script proficiency records (Elo θ, placement), keyed by script.
  static const proficiency = 'proficiency';
  /// In-attempt inter-stroke gaps (ms) per `script|group`, for ĝ.
  static const inkGaps = 'inkGaps';

  /// What the learner practises now (`PracticeFocus`: a mode and some of
  /// the selected languages). The older `practicePreferences` is not read
  /// any more: "more words" never meant "words only".
  static const practiceFocus = 'practiceFocus';

  /// How the learner writes (`HandReader`: pace, ease, which letters come).
  static const handReader = 'handReader';

  /// Strictly local personal-hand prototype bank (never uploaded).
  static const localHandBank = 'localHandBank';
}

/// Setting keys in `Profile.settings`.
abstract final class SettingKeys {
  static const touchWriting = 'touchWriting';

  /// The exercise last used, on which the cover opens: `{"leaf": "now" | "scribble"}`.
  static const openLast = 'open.last';
  static const calligraphyFeedback = 'calligraphyFeedback';

  /// True when the last calibration looked unusual (slow letters dropped,
  /// or the pace clamped to the plausible range).


  /// "check automatically" (default on).
  static const autoCheck = 'autoCheck';

  /// Checking pace: `quick`, `normal` or `patient` (`CheckPace`).
  static const checkPace = 'checkPace';

  /// Auto-advance after legible verdicts (default on).
  static const autoAdvance = 'autoAdvance';

  /// Mute all automatic TTS playback (default off).
  static const ttsMuted = 'ttsMuted';

  /// Auto-pronounce words/phrases on legible completion (default on).
  static const autoSpeakWords = 'autoSpeakWords';

  /// Single-letter completion audio: `words`, `sound` or `off` (default `words`).
  static const letterAudioMode = 'letterAudioMode';

  /// TTS speech rate preset: `slow`, `normal` or `brisk` (default `normal`).
  static const speechRate = 'speechRate';

  /// Show the ungraded known-script writing slot alongside the target slot (default off after calibration).
  static const showKnownSlot = 'showKnownSlot';

  /// Writing (lesson-box) size: `auto`, `small`, `medium` or `large` (`WritingSize`).
  static const writingSize = 'writingSize';

  /// The learner's pen ([PenSettings]).
  static const pen = 'pen';

  /// Enable local-only personal-hand prototype adaptation (default on, stays strictly on device).
  static const localAdaptation = 'localAdaptation';

  /// What earlier versions stored per script with a second hand: `mostly`,
  /// `some` or `paused`. Only read.
  static const hands = 'hands';

  /// And the track's id: which hand its cards show (`HandChoice`).
  static const hand = 'hand.';
}

class AppServices extends ChangeNotifier {
  AppServices._({
    required this.catalog,
    required this.repo,
    required this.persistent,
    required GradeFn? grade,
    required RefFinder? refs,
    GradeWordFn? gradeWord,
    EstimateWordFn? estimateWord,
    EstimateFn? estimate,
    SpeechService? speech,
    NeuralRecognizer? neural,
    PwaInstallBridge? pwaInstall,
    DateTime Function()? clock,
    this.deviceLanguage,
    this.sharing = false,
  }) : clock = clock ?? DateTime.now {
    this.speech = speech ?? createPlatformSpeechService();
    speechScheduler = SpeechScheduler(this.speech);
    this.neural = neural ?? createPlatformNeuralRecognizer();
    this.pwaInstall = pwaInstall ?? createPwaInstallBridge();
    this.pwaInstall.canInstall.addListener(notifyListeners);
    final grader = HandwritingGrader(neural: this.neural);
    _grader = grader;
    this.grade = grade ??
        ({
          required strokes,
          required frame,
          required glyph,
          required style,
          confusables = const [],
          competitors = const [],
          styleKey,
          profile,
          reference,
          forReading = false,
        }) => grader.grade(
          strokes: strokes,
          frame: frame,
          glyph: glyph,
          style: style,
          confusables: confusables,
          competitors: competitors,
          styleKey: styleKey,
          profile: profile,
          reference: reference,
          preference: preferenceFor(styleKey, profile),
          guidedCalligraphy: !(styleKey?.contains('cursive') ?? false),
          scriptId: profile?.script,
          otherHands: otherHandsOf(styleKey, glyph, frame.unit),
          forReading: forReading,
        );
    final loader = RefGlyphLoader();
    this.refs = refs ?? loader.find;
    final letters = LookalikeIndex(catalog);
    final words = WordGrader(
      renderer: grader.renderer,
      config: grader.config,
      neural: this.neural,
      references: (script, glyph) => this.refs(glyph, ScriptInfo.refSetsForGrading(script)),
      lookalikes: letters.of,
      alphabet: letters.alphabetOf,
    );
    this.gradeWord = gradeWord ?? words.grade;
    // A fake grader is asked again, as it has no second look of its own.
    read = grade == null
        ? grader.read
        : (first, {required strokes, required frame, required glyph, required style, confusables = const [], competitors = const [], styleKey, profile, reference, look}) => grade(
            strokes: strokes,
            frame: frame,
            glyph: glyph,
            style: style,
            confusables: confusables,
            competitors: competitors,
            styleKey: styleKey,
            profile: profile,
            reference: reference,
            forReading: true,
          );
    readWord = gradeWord == null
        ? words.read
        : (first, {required strokes, required frame, required word, required style, styleKey, script, track, look}) => gradeWord(
            strokes: strokes,
            frame: frame,
            word: word,
            style: style,
            styleKey: styleKey,
            script: script,
            track: track,
            forReading: true,
          );
    this.estimate = estimate ?? grader.estimate;
    this.estimateWord = estimateWord ?? words.estimate;
  }

  /// Opens [repo] (already opened by the caller or not) and loads the
  /// learner's state. [deviceLanguage] is what a first start ticks under
  /// "I understand" (null: the profile defaults).
  static Future<AppServices> open({
    required Catalog catalog,
    required Repository repo,
    bool persistent = true,
    GradeFn? grade,
    RefFinder? refs,
    GradeWordFn? gradeWord,
    EstimateWordFn? estimateWord,
    EstimateFn? estimate,
    SpeechService? speech,
    NeuralRecognizer? neural,
    PwaInstallBridge? pwaInstall,
    DateTime Function()? clock,
    String? deviceLanguage,
    bool sharing = false,
  }) async {
    final s = AppServices._(
      catalog: catalog,
      repo: repo,
      persistent: persistent,
      grade: grade,
      refs: refs,
      gradeWord: gradeWord,
      estimateWord: estimateWord,
      estimate: estimate,
      speech: speech,
      neural: neural,
      pwaInstall: pwaInstall,
      clock: clock,
      deviceLanguage: deviceLanguage,
      sharing: sharing,
    );
    await s._load();
    s
      ..addListener(s._wantVoices)
      .._wantVoices();
    if (handFontsByThemselves) s._loadHandFonts();
    return s;
  }

  final Catalog catalog;
  final Repository repo;

  /// Whether changes are stamped, to be shared with the learner's other
  /// devices. Nothing in the app switches it on yet
  /// (openspec/changes/progress-sync).
  final bool sharing;
  ProgressStamps? _stamps;

  /// The device's language (BCP 47 or bare code), read locally.
  final String? deviceLanguage;

  /// False when IndexedDB was unavailable and data lives in memory only.
  final bool persistent;
  final DateTime Function() clock;
  late final GradeFn grade;
  late final GradeWordFn gradeWord;
  late final ReadFn read;
  late final ReadWordFn readWord;

  /// Completion estimate of a written word (the detector's word
  /// estimator over the rendered word).
  late final EstimateWordFn estimateWord;
  late final EstimateFn estimate;
  late final RefFinder refs;
  late final SpeechService speech;
  late final SpeechScheduler speechScheduler;
  late final NeuralRecognizer neural;
  late final PwaInstallBridge pwaInstall;
  final LocalHandAdapter localHand = LocalHandAdapter();
  HandwritingGrader? _grader;

  bool get localAdaptation => (profile.settings[SettingKeys.localAdaptation] as bool?) ?? true;
  bool get canInstallPwa => pwaInstall.canInstall.value;

  Future<void> recordPersonalHand(String script, String glyph, List<GradingStroke> strokes) async {
    if (!localAdaptation || strokes.isEmpty) return;
    localHand.record(script: script, targetGlyph: glyph, strokes: strokes);
    neural.addPersonalPrototype(script, glyph, strokes);
    await repo.putPref(PrefKeys.localHandBank, localHand.toJsonList());
  }

  /// Whether a voice may read [track] aloud: a voice of another language
  /// would teach wrong sounds.
  bool hasVoice(String track) => catalog.track(track)?.hasVoice ?? true;

  /// BCP-47 TTS locale declared for [scriptId]'s primary pack (empty: no
  /// voice reads it).
  String ttsLocaleFor(String scriptId) {
    if (!hasVoice(scriptId)) return '';
    final own = catalog.track(scriptId)?.language?.ttsLocale;
    if (own != null && own.isNotEmpty) return own;
    final script = catalog.trackOrScript(scriptId);
    if (script != null) {
      for (final pid in script.packIds) {
        final p = catalog.pack(pid);
        if (p != null && p.ttsLocale != null && p.ttsLocale!.isNotEmpty) return p.ttsLocale!;
      }
    }
    return switch (scriptId) {
      'arab' => 'ar-SA',
      'cyrl' => 'ru-RU',
      'deva' => 'hi-IN',
      'hang' => 'ko-KR',
      'hans' => 'zh-CN',
      'hant' => 'zh-TW',
      'hebr' => 'he-IL',
      'jpan' => 'ja-JP',
      _ => 'en-US',
    };
  }

  /// Better voices for the languages being learned (none while muted).
  void _wantVoices() => speech.wantVoices([
    if (!ttsMuted)
      for (final t in targets)
        if (hasVoice(t)) ttsLocaleFor(t),
  ]);

  /// Fallback BCP-47 TTS locales declared for [scriptId].
  List<String> ttsFallbacksFor(String scriptId) {
    if (!hasVoice(scriptId)) return const [];
    final own = catalog.track(scriptId)?.language?.ttsFallbacks ?? const <String>[];
    if (own.isNotEmpty) return own;
    final script = catalog.trackOrScript(scriptId);
    if (script != null) {
      for (final pid in script.packIds) {
        final p = catalog.pack(pid);
        if (p != null && p.ttsFallbacks.isNotEmpty) return p.ttsFallbacks;
      }
    }
    return const [];
  }

  /// Fonts changed (a font finished loading after the first frame): the
  /// cached reference renderings may have been drawn with a fallback or
  /// blank glyph, so they are dropped and rendered again on next use.
  /// The middle lines of [glyph] as [font] draws it, in the em square stroke
  /// data is written in (null: not known).
  Future<Rect?> modelInk(String glyph, String font) async {
    const side = 200.0, unit = side * 0.8, line = side * 0.1 + unit * 0.88;
    const frame = GradingFrame(box: GRect.fromLTWH(0, 0, side, side), baselineY: line, unit: unit);
    final mask = await _grader?.renderer.render(glyph, TextStyle(fontFamily: font), frame, styleKey: font);
    final b = mask?.skeletonBounds;
    if (b == null) return null;
    final map = GridMapping(frame);
    double x(double g) => (map.originX + g / map.scale - (side - unit) / 2) / unit;
    double y(double g) => (map.originY + g / map.scale - (line - 0.88 * unit)) / unit;
    return Rect.fromLTRB(x(b.minX), y(b.minY), x(b.maxX), y(b.maxY));
  }

  void fontsChanged() => _grader?.renderer.clear();

  Profile profile = Profile.defaults();
  Map<String, learning.ItemState> states = {};
  Map<String, bool?> styleVoteState = {};
  late PreferenceModel preference;
  Map<String, PreferenceModel> preferenceModels = {};
  List<PreferenceRating> ratings = [];
  Map<String, List<PreferenceRating>> ratingsByStyle = {};
  Set<String> practiceDays = {};
  final Map<String, GapEstimator> _gaps = {};

  /// Per-script proficiency (Elo θ and placement), by script id. Missing
  /// for a script the learner has not been placed in.
  Map<String, learning.ScriptProficiency> proficiency = {};

  /// What the learner practises now (everything when never set).
  learning.PracticeFocus practiceFocus = learning.PracticeFocus.everything;

  /// What the app has learned about how this learner writes: how quickly,
  /// and which letters come easily. Kept on the device only.
  learning.HandReader handReader = learning.HandReader();

  /// Times everything was erased: practice starts anew after each.
  int erasures = 0;

  final Map<String, List<learning.LearningItem>> _items = {};

  Future<void> _load() async {
    final device = deviceLanguage;
    _stamps = sharing
        ? await ProgressStamps.load(repo, now: clock, firstKnown: device == null ? null : [firstUnderstood(device)])
        : null;
    profile = await repo.loadProfile();
    if (deviceLanguage != null && !await repo.hasProfile()) {
      profile = profile.copyWith(knownLanguages: [firstUnderstood(deviceLanguage!)]);
    }
    launchInk = await LaunchInk.next(repo, profile.settings[SettingKeys.pen]);
    states = {
      for (final e in (await repo.allItemStates()).entries)
        e.key: learning.ItemState.fromJson(Map<String, dynamic>.from(e.value)),
    };
    final votes = await repo.pref(PrefKeys.styleVoteState);
    styleVoteState = votes is Map ? {for (final e in votes.entries) e.key as String: e.value as bool?} : {};
    final pm = await repo.pref(PrefKeys.preferenceModel);
    preference = pm is Map
        ? PreferenceModel.fromJson(Map<String, dynamic>.from(pm))
        : PreferenceModel.fromStyle(StyleProfile.defaultFor('latn'));
    final pms = await repo.pref(PrefKeys.preferenceModels);
    preferenceModels = {
      if (pms is Map)
        for (final e in pms.entries)
          if (e.value is Map) '${e.key}': PreferenceModel.fromJson(Map<String, dynamic>.from(e.value as Map)),
    };
    final rs = await repo.pref(PrefKeys.preferenceRatings);
    final lh = await repo.pref(PrefKeys.localHandBank);
    localHand.loadFromJsonList(lh is List ? lh.cast<Object?>() : const []);
    ratings = [
      if (rs is List)
        for (final r in rs.cast<Map>())
          PreferenceRating({
            for (final e in (r['scores'] as Map).entries) e.key as String: (e.value as num).toDouble(),
          }, liked: r['liked'] as bool),
    ];
    final rbs = await repo.pref(PrefKeys.preferenceRatingsByStyle);
    ratingsByStyle = {
      if (rbs is Map)
        for (final e in rbs.entries)
          if (e.value is List)
            '${e.key}': [
              for (final r in (e.value as List).cast<Map>())
                PreferenceRating({
                  for (final s in (r['scores'] as Map).entries) s.key as String: (s.value as num).toDouble(),
                }, liked: r['liked'] as bool),
            ],
    };
    final days = await repo.pref(PrefKeys.practiceDays);
    practiceDays = days is List ? days.cast<String>().toSet() : {};
    final prof = await repo.pref(PrefKeys.proficiency);
    proficiency = {
      if (prof is Map)
        for (final e in prof.entries)
          if (e.value is Map) '${e.key}': learning.ScriptProficiency.fromJson(Map<String, dynamic>.from(e.value as Map)),
    };
    practiceFocus = learning.PracticeFocus.fromJson(await repo.pref(PrefKeys.practiceFocus));
    handReader = learning.HandReader.fromJson(await repo.pref(PrefKeys.handReader));
    _gaps.clear();
    final gaps = await repo.pref(PrefKeys.inkGaps);
    if (gaps is Map) {
      for (final e in gaps.entries) {
        final parts = (e.key as String).split('|');
        if (parts.length != 2) continue;
        final group = GapGroup.values.where((g) => g.name == parts[1]).firstOrNull;
        if (group == null || e.value is! List) continue;
        _gaps[e.key as String] = GapEstimator(
          coldStart: GapEstimator.coldStartFor(group, child: _childPace),
          gaps: [for (final ms in (e.value as List).cast<num>()) Duration(milliseconds: ms.round())],
        );
      }
    }
    _grader?.preference = preference;
  }

  /// What a first start ticks under "I understand": the device's language
  /// when the app explains things in it, else English.
  String firstUnderstood(String device) {
    final code = device.split(RegExp('[-_]')).first.toLowerCase();
    return (catalog.language(code)?.explains ?? false) ? code : 'en';
  }

  /// The languages the learner understands that the catalog knows, in the
  /// profile's order. Never empty: English when nothing else is left.
  List<String> get understood {
    final l = catalog.languages.isEmpty
        ? profile.knownLanguages
        : [for (final t in profile.knownLanguages) if (catalog.language(t) != null) t];
    return l.isEmpty ? const ['en'] : l;
  }

  /// The version of [texts] to show the learner (see `explain`). [track]: the
  /// track the text belongs to; its own language explains nothing there.
  Explained? explained(Map<String, String> texts, {String? track, bool needed = true}) =>
      explain(texts, understood, needed: needed, own: track == null ? null : catalog.track(track)?.language?.tag);

  /// The learner understands nothing but the language of [track]: its words
  /// come by sound and model, without a translation.
  bool sameLanguage(String track) {
    final own = catalog.track(track)?.language?.tag;
    return own != null && understood.every((l) => l == own);
  }

  /// A name ([names] by language) in a language the learner understands.
  String nameOf(Map<String, String> names, String fallback) =>
      explain(names, understood, needed: true)?.label ?? fallback;

  // ------------------------------------------------------------ catalog views

  /// Learning items of a catalog script (cached until the languages the
  /// learner understands change).
  List<learning.LearningItem> itemsFor(String scriptId) {
    final known = understood;
    if (!listEquals(known, _itemsUnderstood)) {
      _items.clear();
      _itemsUnderstood = known;
    }
    return _items.putIfAbsent(scriptId, () => learningItemsFor(catalog, scriptId, understood: known));
  }

  List<String> _itemsUnderstood = const [];

  /// The learner already writes the letters of [track]: a language they
  /// understand uses the same writing system. Only for tracks taught in the
  /// letters the learner knows (Latin): the characters shared by two Chinese
  /// tracks are not proof of writing.
  bool writesAlready(String track) {
    final t = catalog.track(track);
    return t != null &&
        t.isLatin &&
        understood.any((l) => catalog.language(l)?.writingSystem == t.writingSystem);
  }

  final Map<String, List<WordEntry>> _words = {};
  final Map<String, WordEntry> _wordById = {};
  String _wordInterests = '';

  /// Practice words of a script (spelled with its letters; the learner's
  /// interests first). Cached until the interests change.
  List<WordEntry> wordsFor(String scriptId) {
    final key = '${profile.interests.join(',')}|${profile.knownLanguages.join(',')}';
    if (key != _wordInterests) {
      _words.clear();
      _wordById.clear();
      _wordInterests = key;
    }
    return _words.putIfAbsent(scriptId, () {
      final l = wordEntriesFor(
        catalog,
        scriptId,
        itemsFor(scriptId),
        interests: profile.interests,
        knownLanguages: understood,
        explained: _sentenceWords[scriptId] ?? const [],
      );
      for (final w in l) {
        _wordById[w.item.id] = w;
      }
      return l;
    });
  }

  /// The Scribbles sentences of a language (null: not there). Set at startup.
  Future<List<ScribbleSentence>?> Function(String lang)? sentencesOf;
  final Map<String, List<SentenceWord>> _sentenceWords = {};

  /// Languages whose sentences give the regular cards no words: an Arabic
  /// word's reading there carries the endings of its place in the sentence.
  static const _noSentenceWords = {'ar'};

  /// Takes in the words the Scribbles sentences of [track] explain. Whether
  /// [wordsFor] has more than before.
  Future<bool> loadSentenceWords(String track) async {
    final load = sentencesOf, lang = catalog.track(track)?.language?.tag;
    if (load == null || lang == null || _noSentenceWords.contains(lang) || _sentenceWords.containsKey(track)) return false;
    final sentences = await load(lang);
    if (sentences == null || _sentenceWords.containsKey(track)) return false;
    _sentenceWords[track] = wordsOfSentences(sentences, needsSound: !catalog.track(track)!.isLatin);
    _words.remove(track);
    return true;
  }

  /// The word with planner item id [id] (null: not a word).
  WordEntry? wordEntry(String id) => _wordById[id];

  /// Target scripts the learner has never practised and has no
  /// proficiency record for: a fresh, wiped or anonymous profile, to place.
  List<String> get unplacedTargets => [
    for (final t in targets)
      if (!proficiency.containsKey(t) && !itemsFor(t).any((i) => states.containsKey(i.stateKey))) t,
  ];

  /// Stores proficiency records.
  Future<void> saveProficiency(Iterable<learning.ScriptProficiency> records) async {
    for (final r in records) {
      _stamps?.change(_stamps!.proficiency, r.script, r.toJson(), proficiency[r.script]?.toJson());
      proficiency[r.script] = r;
    }
    _sharedChange();
    await _putProficiency();
  }

  Future<void> _putProficiency() async {
    await repo.putPref(PrefKeys.proficiency, {
      for (final e in proficiency.entries)
        e.key: {...e.value.toJson(), ProgressStamps.key: ?_stamps?.proficiency[e.key]?.toJson()},
    });
  }

  /// Stores what the learner practises now.
  Future<void> savePracticeFocus(learning.PracticeFocus f) async {
    practiceFocus = f;
    await repo.putPref(PrefKeys.practiceFocus, f.toJson());
  }

  /// Selected target scripts that exist in the catalog, in profile order.
  List<String> get targets => [
    for (final t in profile.targetScripts)
      if (catalog.track(t) != null) t,
  ];

  /// Where the learner's pace starts from: what earlier versions measured, or
  /// a usual one.
  learning.Baseline get plainBaseline => learningBaseline(profile.baseline) ?? (_childPace ? childBaseline : fallbackBaseline);

  /// The learner's own pace, as far as their writing has shown it.
  learning.Baseline get baseline => handReader.paced(plainBaseline);

  bool get touchWriting => (profile.settings[SettingKeys.touchWriting] as bool?) ?? true;
  /// Calligraphy notes: on unless the learner turned them off.
  bool get calligraphyFeedback => (profile.settings[SettingKeys.calligraphyFeedback] as bool?) ?? true;


  /// The pacing profile. The learner's age band is read here only (tested by
  /// `test/learning/age_band_guard_test.dart`): everything else asks for the
  /// numbers of the profile.
  learning.LearnerProfile get learnerProfile => switch (profile.ageBand) {
    AgeBand.adult => learning.LearnerProfile.adult,
    AgeBand.child => learning.LearnerProfile.child,
  };
  bool get _childPace => learnerProfile == learning.LearnerProfile.child;

  /// "check automatically" (learner-profile spec, "Checking settings").
  bool get autoCheck => (profile.settings[SettingKeys.autoCheck] as bool?) ?? true;

  /// Auto-advance after legible verdicts (default on).
  bool get autoAdvance => (profile.settings[SettingKeys.autoAdvance] as bool?) ?? true;

  /// Mute all automatic TTS playback (default off).
  bool get ttsMuted => (profile.settings[SettingKeys.ttsMuted] as bool?) ?? false;

  /// Auto-pronounce words and phrases when written legibly (default on).
  bool get autoSpeakWords => (profile.settings[SettingKeys.autoSpeakWords] as bool?) ?? true;

  /// Single-letter completion audio mode (`words`, `sound`, `off`).
  String get letterAudioMode => (profile.settings[SettingKeys.letterAudioMode] as String?) ?? 'words';

  /// Speech rate preset (`slow`, `normal`, `brisk`).
  String get speechRate => (profile.settings[SettingKeys.speechRate] as String?) ?? 'normal';

  /// The learner's writing size (default `auto`: by input class).
  PenSettings get pen => launchInk.on(PenSettings.fromJson(profile.settings[SettingKeys.pen]));

  /// The ink of this launch, until the learner picks one.
  LaunchInk launchInk = const LaunchInk();

  /// Whether the language of [scriptId] is still a beta.
  bool isBeta(String scriptId) => catalog.track(scriptId)?.language?.beta ?? false;

  WritingSize get writingSize => writingSizeOf(profile.settings[SettingKeys.writingSize]);

  /// What the learner last wrote with in this session (null: nothing yet).
  InputClass? get observedInput => _observedInput;
  InputClass? _observedInput;

  /// Records the kind of pointer that just put ink down.
  void noteInput(InputClass c) {
    if (_observedInput == c) return;
    _observedInput = c;
    notifyListeners();
  }

  /// Whether to keep the ungraded known-script writing slot visible after calibration.
  bool get showKnownSlot => (profile.settings[SettingKeys.showKnownSlot] as bool?) ?? false;

  /// The checking pace until the learner picks one: quick for adults,
  /// patient for children.
  CheckPace get checkPace =>
      CheckPace.byName(profile.settings[SettingKeys.checkPace] as String?) ??
      (_childPace ? CheckPace.patient : CheckPace.quick);

  /// The learner's inter-stroke gap estimator for [scriptId] and [group].
  GapEstimator gapEstimator(String scriptId, GapGroup group) => _gaps.putIfAbsent(
    '$scriptId|${group.name}',
    () => GapEstimator(coldStart: GapEstimator.coldStartFor(group, child: _childPace)),
  );

  /// Adds measured in-attempt gaps and stores them.
  Future<void> addGaps(String scriptId, GapGroup group, List<Duration> gaps) async {
    if (gaps.isEmpty) return;
    final g = gapEstimator(scriptId, group);
    for (final d in gaps) {
      g.add(d);
    }
    await repo.putPref(PrefKeys.inkGaps, {
      for (final e in _gaps.entries) e.key: [for (final d in e.value.gaps) d.inMilliseconds],
    });
  }

  /// The ISO code of the pack an item comes from inside [scriptId]
  /// (`Hira` for a hiragana item in `jpan`).
  String isoFor(String itemId, String scriptId) {
    final it = catalog.item(itemId);
    if (it != null) {
      for (final pid in catalog.trackOrScript(scriptId)?.packIds ?? const <String>[]) {
        if (it.packIds.contains(pid)) return catalog.pack(pid)!.script;
      }
    }
    return ScriptInfo.of(scriptId).iso;
  }

  /// The learner's model hand for [scriptId]: the thumbed-up style, else
  /// the first style not thumbed down.
  ScriptStyle modelStyle(String scriptId, {String? hand}) {
    final info = ScriptInfo.of(scriptId);
    if (hand != null && info.secondHand?.id == hand) return info.secondHand!.styleFor(scriptId);
    for (final s in info.styles) {
      if (styleVoteState[s.id] == true) return s;
    }
    if (scriptId.startsWith('latn-') && styleVoteState[info.trackStyle.id] != false) return info.trackStyle;
    for (final s in info.styles) {
      if (styleVoteState[s.id] != false) return s;
    }
    return info.styles.first;
  }

  // ------------------------------------------------------------ hands

  /// The hand the cards of [scriptId] are shown in. Either is right.
  HandChoice handChoice(String scriptId) {
    final chosen = HandChoice.values.asNameMap()[profile.settings['${SettingKeys.hand}$scriptId']];
    if (chosen != null) return chosen;
    // Before either hand was right, the second one could be put off.
    final before = profile.settings[SettingKeys.hands];
    return before is Map && before[scriptId] == 'paused' ? HandChoice.first : HandChoice.auto;
  }

  Future<void> setHandChoice(String scriptId, HandChoice choice) =>
      setSetting('${SettingKeys.hand}$scriptId', choice.name);

  /// Tests turn it off: a font that arrives after a test's last frame is an
  /// error there. They ask with [handFontsLoaded].
  @visibleForTesting
  static bool handFontsByThemselves = true;

  final Map<String, Future<void>> _fontsAsked = {};
  final Set<String> _fontsHere = {};

  /// Loads the fonts of second hands that are not loaded with the app, for
  /// the languages being learned. They are bundled: nothing is fetched.
  void _loadHandFonts() {
    for (final t in targets) {
      final hand = ScriptInfo.of(t).secondHand;
      if (hand == null || !hand.onDemand) continue;
      final font = hand.styleFor(t).fontFamily;
      _fontsAsked[font] ??= () async {
        try {
          await (FontLoader(font)..addFont(rootBundle.load('assets/fonts/script/$font-Regular.ttf'))).load();
        } catch (_) {
          return; // Without it the script has one hand.
        }
        _fontsHere.add(font);
        fontsChanged();
        notifyListeners();
      }();
    }
  }

  /// Loads what the second hands of the languages learned need (tests).
  Future<void> handFontsLoaded() {
    _loadHandFonts();
    return Future.wait(_fontsAsked.values);
  }

  /// The second hand of [scriptId], when it can be written now.
  ScriptHand? secondHandOf(String scriptId) {
    final hand = ScriptInfo.of(scriptId).secondHand;
    return hand == null || hand.onDemand && !_fontsHere.contains(hand.styleFor(scriptId).fontFamily) ? null : hand;
  }

  /// Every item's state, a letter with two hands by the better one: what the
  /// learner knows.
  Map<String, learning.ItemState> get knownStates => learning.byBetterHand(states);

  /// The second hand of [scriptId] as the planner sees it (null: none).
  learning.HandSpec? handSpec(String scriptId) {
    final hand = secondHandOf(scriptId);
    if (hand == null) return null;
    return learning.HandSpec(
      id: hand.id,
      choice: handChoice(scriptId),
      shapes: {
        for (final i in itemsFor(scriptId))
          i.stateKey: ?switch (catalog.item(i.id)?.glyph) {
            final g? when g.runes.length == 1 => hand.shapeOf(g),
            _ => null,
          },
      },
    );
  }

  /// The hands [glyph] may have been written in instead of the one with
  /// [styleKey].
  List<OtherHand> otherHandsOf(String? styleKey, String glyph, double unit) {
    final out = <String, OtherHand>{};
    for (final id in targets) {
      final info = ScriptInfo.of(id), second = secondHandOf(id);
      if (second == null) continue;
      final isSecond = second.id == styleKey;
      if (!isSecond && !info.styles.any((x) => x.id == styleKey) || second.shapeOf(glyph) == null) continue;
      final other = isSecond ? modelStyle(id) : second.styleFor(id);
      out[other.fontFamily] ??= OtherHand(
        other.id,
        TextStyle(fontFamily: other.fontFamily, fontSize: unit),
        confusables: [
          if (isSecond)
            for (final it in catalog.itemsForScript(id).where((i) => i.glyph == glyph).take(1))
              for (final x in catalog.confusablesOf(it)) x.glyph,
        ],
      );
    }
    return [...out.values];
  }

  // ------------------------------------------------------------ writes

  Future<void> updateProfile(Profile next) async {
    final p = _stamps?.chosen(profile, next) ?? next;
    profile = p;
    _sharedChange();
    if (handFontsByThemselves) _loadHandFonts();
    notifyListeners();
    await repo.saveProfile(p);
  }

  Future<void> setSetting(String key, Object? value) =>
      updateProfile(profile.copyWith(settings: {...profile.settings, key: value}));

  /// How fast and how far the help in the writing box comes by itself.
  learning.HintPrefs get hintPrefs => learning.HintPrefs.of((k) => profile.settings[k]);

  /// The exercise to open on: the card, or a scribble. The run's other pages
  /// are not exercises and leave it as it was.
  PracticeLeaf get openLeaf => switch (profile.settings[SettingKeys.openLast]) {
    {'leaf': 'scribble'} => PracticeLeaf.scribble,
    _ => PracticeLeaf.now,
  };
  Future<void> saveOpenLeaf(PracticeLeaf leaf) async {
    if (leaf != openLeaf && (leaf == PracticeLeaf.now || leaf == PracticeLeaf.scribble)) {
      await setSetting(SettingKeys.openLast, {'leaf': leaf.name});
    }
  }

  /// Stores what the app has learned about how the learner writes.
  Future<void> saveHandReader() => repo.putPref(PrefKeys.handReader, handReader.toJson());

  /// Stores an updated item state (under its state key).
  Future<void> saveState(learning.ItemState s) async {
    final json = s.toJson(), stamps = _stamps;
    final stored = stamps == null ? json : stamps.change(stamps.items, s.key, json, states[s.key]?.toJson());
    states[s.key] = s;
    _sharedChange();
    await repo.putItemState(s.key, stored);
  }

  /// Stores an attempt and marks today as a practice day.
  Future<int> addAttempt(StoredAttempt a) async {
    final id = await repo.addAttempt(a);
    final day = a.createdAt.toLocal().toIso8601String().substring(0, 10);
    if (practiceDays.add(day)) {
      _stamps?.changed.add(daysDoc);
      _sharedChange();
      await repo.putPref(PrefKeys.practiceDays, practiceDays.toList()..sort());
    }
    if (!await repo.hasProfile()) await repo.saveProfile(profile);
    return id;
  }

  /// Thumbs on a style (true up, false down, null none). Up votes count
  /// toward the model hand (repository counters and the preference model).
  Future<void> voteStyle(String styleId, bool? up) async {
    final before = styleVoteState[styleId];
    styleVoteState[styleId] = up;
    if (up == true && before != true) {
      preference.voteStyle(styleId);
      await repo.voteStyle(styleId);
    } else if (up != true && before == true) {
      await repo.voteStyle(styleId, delta: -1);
      final n = (preference.styleVotes[styleId] ?? 1) - 1;
      if (n <= 0) {
        preference.styleVotes.remove(styleId);
      } else {
        preference.styleVotes[styleId] = n;
      }
    }
    notifyListeners();
    await repo.putPref(PrefKeys.styleVoteState, styleVoteState);
    await repo.putPref(PrefKeys.preferenceModel, preference.toJson());
  }

  /// Returns the per-style [PreferenceModel] for [styleKey] (creating one seeded
  /// from [profile] on first use). Falls back to the legacy global [preference]
  /// when [styleKey] is null.
  PreferenceModel preferenceFor(String? styleKey, StyleProfile? profile) {
    if (styleKey == null || styleKey.isEmpty) return preference;
    return preferenceModels.putIfAbsent(
      styleKey,
      () => PreferenceModel.fromStyle(profile ?? StyleProfile.defaultFor('latn')),
    );
  }

  /// Thumbs on an attempt: retrains the per-style preference model when the
  /// attempt was legible and has quality scores, and stores the rating.
  Future<void> rateAttempt(int? attemptId, Assessment a, bool? liked, {String? styleId, StyleProfile? profile}) async {
    if (attemptId != null) {
      final all = await repo.pref(PrefKeys.attemptRatings);
      final map = all is Map ? Map<String, Object?>.from(all) : <String, Object?>{};
      map['$attemptId'] = liked;
      await repo.putPref(PrefKeys.attemptRatings, map);
    }
    final q = a.quality;
    if (!a.legible || q == null || liked == null) return;
    final rating = PreferenceRating(q.scores, liked: liked);
    if (styleId != null && styleId.isNotEmpty) {
      final model = preferenceFor(styleId, profile);
      final list = ratingsByStyle.putIfAbsent(styleId, () => []);
      list.add(rating);
      model.train(list);
      await repo.putPref(PrefKeys.preferenceRatingsByStyle, {
        for (final e in ratingsByStyle.entries)
          e.key: [
            for (final r in e.value) {'scores': r.scores, 'liked': r.liked},
          ],
      });
      await repo.putPref(PrefKeys.preferenceModels, {
        for (final e in preferenceModels.entries) e.key: e.value.toJson(),
      });
    } else {
      ratings.add(rating);
      preference.train(ratings);
      await repo.putPref(PrefKeys.preferenceRatings, [
        for (final r in ratings) {'scores': r.scores, 'liked': r.liked},
      ]);
      await repo.putPref(PrefKeys.preferenceModel, preference.toJson());
    }
  }

  /// Erases every record and returns to first-run defaults.
  Future<void> eraseAll() async {
    final stamps = _stamps;
    // Not shared: erased here only. A new generation would erase the other
    // devices on the day sharing is switched on.
    await _startAgain(stamps == null || !stamps.shares ? stamps?.generation : stamps.clock.next(replaces: stamps.generation));
    await onErased?.call();
  }

  Future<void> _startAgain(Stamp? generation) async {
    await repo.eraseAll(keep: generation == null ? const {} : _stamps!.erased(generation));
    erasures++;
    await _load();
    notifyListeners();
  }

  // ------------------------------------------------------------ sharing

  /// Something shared changed here: see [takeSharedChanges].
  VoidCallback? onSharedChange;

  /// Everything was erased here, by the learner.
  Future<void> Function()? onErased;

  /// Another device's states and levels were taken over and stored.
  void Function(List<learning.ItemState>, List<learning.ScriptProficiency>)? onArrived;

  void _sharedChange() {
    if (_stamps?.changed.isNotEmpty ?? false) onSharedChange?.call();
  }

  /// The names of the documents that changed since the last call.
  Set<String> takeSharedChanges() {
    final changed = {...?_stamps?.changed};
    _stamps?.changed.clear();
    return changed;
  }

  bool get sharesProgress => _stamps?.shares ?? false;
  Future<void> setSharesProgress(bool on) async {
    final at = _stamps;
    if (at == null) return;
    at.shares = on;
    notifyListeners();
    await repo.putPref(ProgressStamps.offPref, on ? null : true);
  }

  /// The progress on this device as other devices may see it. Answers are
  /// not in it: nothing reads those of another device yet.
  SharedProgress? get shared => sharedOnly(null);

  /// Of items and levels only those whose documents are [named].
  SharedProgress? sharedOnly(Set<String>? named) {
    final at = _stamps;
    if (at == null) return null;
    final l = at.languages;
    return SharedProgress(
      generation: at.generation,
      items: {
        for (final e in states.entries)
          if (named == null || named.contains(itemDoc(e.key)))
            e.key: SharedItem.of(at.items[e.key]!, sharedState(e.value.toJson())),
      },
      proficiency: {
        for (final e in proficiency.entries)
          if (named == null || named.contains(levelDoc(e.key)))
            e.key: Shared(at.proficiency[e.key]!, sharedLevel(e.value.toJson())),
      },
      languages: l == null ? null : sharedLanguages(l, profile),
      days: {...practiceDays},
    );
  }

  /// Takes over what is newer in [other]. An open practice round gets it
  /// through [onArrived], and the next answer builds on it.
  Future<void> adopt(SharedProgress other) async {
    if (_stamps == null) return;
    if (other.generation > _stamps!.generation) await _startAgain(other.generation);
    final named = {...other.items.keys.map(itemDoc), ...other.proficiency.keys.map(levelDoc)};
    // From here to the first write nothing waits, so no change gets between.
    final at = _stamps!, mine = sharedOnly(named)!, all = mine.merge(other);
    final changed = <String, Map<String, Object?>>{};
    for (final e in all.items.entries) {
      final old = mine.items[e.key], now = e.value;
      if (now.value == null || old != null && old.state.stamp == now.state.stamp && old.bestBeauty == now.bestBeauty) continue;
      states[e.key] = learning.ItemState.fromJson(now.value!);
      at.items[e.key] = now.state.stamp;
      at.clock.see(now.state.stamp);
      changed[e.key] = {...now.value!, ProgressStamps.key: now.state.stamp.toJson()};
    }
    final levels = <learning.ScriptProficiency>[];
    for (final e in all.proficiency.entries) {
      if (e.value.value == null || e.value.stamp == at.proficiency[e.key]) continue;
      proficiency[e.key] = learning.ScriptProficiency.fromJson(e.value.value!);
      at.proficiency[e.key] = e.value.stamp;
      at.clock.see(e.value.stamp);
      levels.add(proficiency[e.key]!);
    }
    final l = all.languages, chosen = l?.value;
    final languages = chosen != null && l!.stamp != at.languages;
    if (languages) {
      at.languages = l.stamp;
      at.clock.see(l.stamp);
      profile = profile.copyWith(
        knownLanguages: (chosen['known'] as List).cast<String>(),
        targetScripts: (chosen['targets'] as List).cast<String>(),
        settings: {...profile.settings, ProgressStamps.languagesKey: l.stamp.toJson()},
      );
    }
    final days = all.days.length > practiceDays.length;
    practiceDays = {...all.days};
    if (changed.isEmpty && levels.isEmpty && !languages && !days) return;
    if (languages && handFontsByThemselves) _loadHandFonts();
    onArrived?.call([for (final k in changed.keys) states[k]!], levels);
    notifyListeners();
    final p = profile;
    await Future.wait([
      if (changed.isNotEmpty) repo.putItemStates(changed),
      if (levels.isNotEmpty) _putProficiency(),
      if (languages) repo.saveProfile(p),
      if (days) repo.putPref(PrefKeys.practiceDays, practiceDays.toList()..sort()),
    ]);
  }
}
