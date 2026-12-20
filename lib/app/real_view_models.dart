/// View models over the real engines (content, storage, learning, grading).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../audio/audio.dart' show letterSoundCue;
import '../content/catalog.dart';
import '../content/model.dart' as content;
import '../learning/learning.dart' as learning;
import 'adapters.dart' show fallbackBaseline;
import 'practice_controller.dart';
import 'script_info.dart';
import 'services.dart';
import 'view_models.dart';
import 'platform/save_file.dart';

/// All five view models over one [AppServices].
NotebookViewModels realViewModels(AppServices s) {
  final practice = PracticeController(s);
  return NotebookViewModels(
    practice: practice,
    languages: RealLanguages(s),
    alphabets: RealAlphabets(
      s,
      onPracticeItem: practice.practiceItem,
    ),
    progress: RealProgress(s),
    settings: RealSettings(s),
  );
}

/// Mastery state as the UI shows it.
MasteryState uiState(learning.MasteryState? s) => switch (s) {
  null || learning.MasteryState.newItem => MasteryState.unseen,
  learning.MasteryState.learning => MasteryState.learning,
  learning.MasteryState.acquired => MasteryState.acquired,
  learning.MasteryState.mastered => MasteryState.mastered,
  learning.MasteryState.fluent => MasteryState.fluent,
};

/// A view model that rebuilds whenever the services change.
abstract class _ServicesVm extends ChangeNotifier {
  _ServicesVm(this.s) {
    s.addListener(notifyListeners);
  }

  final AppServices s;

  @override
  void dispose() {
    s.removeListener(notifyListeners);
    super.dispose();
  }
}

// ---------------------------------------------------------------- languages

/// Display names of target languages, by pack language.
const _targetNames = <String, (String, String)>{
  'ar': ('العربية', 'Arabic'),
  'zh-Hans': ('简体中文', 'Chinese (simplified)'),
  'zh-Hant': ('繁體中文', 'Chinese (traditional)'),
  'ru': ('Русский', 'Russian'),
  'ja': ('日本語', 'Japanese'),
  'he': ('עברית', 'Hebrew'),
  'hi': ('हिन्दी', 'Hindi'),
  'ko': ('한국어', 'Korean'),
};

/// Known (reference) languages the Latin pack has names and examples for.
const knownLanguageNames = <String, (String, String)>{
  'en': ('English', 'English'),
  'fr': ('Français', 'French'),
  'es': ('Español', 'Spanish'),
};

class RealLanguages extends _ServicesVm implements LanguagesViewModel {
  @override
  void selectAllLanguages() => s.updateProfile(s.profile.copyWith(targetScripts: _targetOrder));

  @override
  void selectAllTopics() => s.updateProfile(s.profile.copyWith(interests: [for (final topic in interests) topic.id]));

  RealLanguages(super.s);

  @override
  List<LanguageOption> get known => [
    for (final e in knownLanguageNames.entries)
      LanguageOption(
        id: e.key,
        nativeName: e.value.$1,
        englishName: e.value.$2,
        scriptCode: 'Latn',
        selected: s.profile.knownLanguages.contains(e.key),
      ),
  ];

  /// Target scripts in the catalog's default order, then any others.
  List<String> get _targetOrder {
    final all = [for (final t in s.catalog.targetScripts) t.id];
    return [
      for (final id in DefaultSelection.targetScripts)
        if (all.contains(id)) id,
      for (final id in all)
        if (!DefaultSelection.targetScripts.contains(id)) id,
    ];
  }

  @override
  List<LanguageOption> get learning => [for (final id in _targetOrder) _option(id)];

  LanguageOption _option(String scriptId) {
    final script = s.catalog.script(scriptId)!;
    final pack = s.catalog.pack(script.packIds.first)!;
    final names = _targetNames[pack.lang] ?? (pack.nativeName, pack.name['en'] ?? scriptId);
    return LanguageOption(
      id: scriptId,
      nativeName: names.$1,
      englishName: names.$2,
      scriptCode: script.packIds.length > 1 ? ScriptInfo.of(scriptId).iso : pack.script,
      selected: s.profile.targetScripts.contains(scriptId),
      direction: script.direction == content.ScriptDirection.rtl ? TextDirection.rtl : TextDirection.ltr,
    );
  }

  @override
  List<InterestOption> get interests => [
    for (final d in s.catalog.domains?.domains ?? const <content.Domain>[])
      InterestOption(
        id: d.id,
        label: (d.name['en'] ?? d.id).toLowerCase(),
        selected: s.profile.interests.contains(d.id),
        hobby: d.kind == 'hobby',
      ),
  ];

  List<String> _toggle(List<String> list, String id, bool on, List<String> order) {
    final set = {...list};
    on ? set.add(id) : set.remove(id);
    return [
      for (final o in order)
        if (set.contains(o)) o,
      for (final o in set)
        if (!order.contains(o)) o,
    ];
  }

  @override
  void setKnown(String id, bool selected) {
    final next = _toggle(s.profile.knownLanguages, id, selected, knownLanguageNames.keys.toList());
    if (next.isEmpty) return; // keep at least one reference language
    s.updateProfile(s.profile.copyWith(knownLanguages: next));
  }

  /// Deselecting a target only removes it from planning; its item states
  /// stay in storage, so re-ticking resumes where the learner left off.
  @override
  void setLearning(String id, bool selected) =>
      s.updateProfile(s.profile.copyWith(targetScripts: _toggle(s.profile.targetScripts, id, selected, _targetOrder)));

  @override
  void setInterest(String id, bool selected) {
    final order = [for (final d in s.catalog.domains?.domains ?? const <content.Domain>[]) d.id];
    s.updateProfile(s.profile.copyWith(interests: _toggle(s.profile.interests, id, selected, order)));
  }
}

// ---------------------------------------------------------------- alphabets

class RealAlphabets extends _ServicesVm implements AlphabetsViewModel {
  RealAlphabets(super.s, {this.onPracticeItem});

  final void Function(String scriptId, String itemId)? onPracticeItem;

  String? _selected;
  String? _inspectedId;

  /// One page per pack of each selected target (Japanese: hiragana,
  /// katakana, kanji).
  @override
  List<ScriptSummaryView> get scripts => [
    for (final t in s.targets)
      for (final pid in s.catalog.script(t)!.packIds) _summary(t, s.catalog.pack(pid)!),
  ];

  ScriptSummaryView _summary(String scriptId, content.ContentPack p) {
    final multi = s.catalog.script(scriptId)!.packIds.length > 1;
    return ScriptSummaryView(
      id: p.id,
      scriptCode: p.script,
      name: (multi ? p.name['en'] : p.scriptName['en']) ?? p.id,
      nativeName: multi ? p.nativeName : p.scriptNativeName,
      direction: p.direction == content.ScriptDirection.rtl ? TextDirection.rtl : TextDirection.ltr,
    );
  }

  @override
  String get selectedId {
    final ids = [for (final x in scripts) x.id];
    if (_selected != null && ids.contains(_selected)) return _selected!;
    return ids.isEmpty ? '' : ids.first;
  }

  @override
  void select(String id) {
    _selected = id;
    _inspectedId = null;
    notifyListeners();
  }

  content.ContentPack? get _pack => s.catalog.pack(selectedId);

  @override
  GlyphDetailView? get selectedGlyph {
    final id = _inspectedId;
    final p = _pack;
    if (id == null || p == null) return null;
    final it = s.catalog.item(id);
    if (it == null) return null;
    final name = it.names[p.lang] ?? it.names['romanized'] ?? it.names['en'] ?? it.glyph;
    return GlyphDetailView(
      id: it.id,
      glyph: it.glyph,
      scriptId: p.scriptId,
      scriptCode: p.script,
      name: name,
      translit: it.translit ?? '',
      ipa: it.tts.ipa ?? it.sound,
      forms: it.forms,
      examples: [
        for (final ex in it.examples.take(4))
          '${ex.text}${ex.translit != null && ex.translit!.isNotEmpty ? ' (${ex.translit})' : ''}${ex.meanings['en'] != null ? ' = ${ex.meanings['en']}' : ''}',
      ],
      note: it.notes.isNotEmpty ? it.notes.first : null,
      state: uiState(s.states[it.id]?.state),
    );
  }

  @override
  void inspectGlyph(String? itemId) {
    _inspectedId = _inspectedId == itemId ? null : itemId;
    notifyListeners();
  }

  @override
  void speakInspectedGlyph() {
    final id = _inspectedId;
    final p = _pack;
    if (id == null || p == null) return;
    final it = s.catalog.item(id);
    if (it == null) return;
    s.speechScheduler.unlockFromGesture();
    final choice = s.speechScheduler.rotator.nextFor(it, extraWords: s.wordsFor(p.scriptId));
    final text = choice?.speakText ?? letterSoundCue(it);
    unawaited(s.speechScheduler.speakText(
      text: text,
      locale: s.ttsLocaleFor(p.scriptId),
      fallbackLocales: s.ttsFallbacksFor(p.scriptId),
    ));
  }

  @override
  void practiceInspectedGlyph() {
    final id = _inspectedId;
    final p = _pack;
    if (id == null || p == null) return;
    onPracticeItem?.call(p.scriptId, id);
  }

  @override
  List<GlyphCellView> get glyphs {
    final p = _pack;
    if (p == null) return const [];
    return [
      for (final it in s.catalog.itemsForPack(p.id))
        GlyphCellView(id: it.id, glyph: it.glyph, state: uiState(s.states[it.id]?.state), label: it.translit),
    ];
  }

  @override
  List<StyleSampleView> get styles {
    final p = _pack;
    if (p == null) return const [];
    final sample = s.catalog.itemsForPack(p.id).where((i) => i.kind != 'stroke').take(3).map((i) => i.glyph).join();
    return [
      for (final st in ScriptInfo.of(p.scriptId).styles)
        StyleSampleView(
          id: st.id,
          name: st.name,
          sample: sample,
          scriptCode: p.script,
          fontFamily: st.fontFamily,
          vote: s.styleVoteState[st.id],
        ),
    ];
  }

  @override
  void vote(String styleId, bool? up) => s.voteStyle(styleId, up);
}

// ---------------------------------------------------------------- progress

const _tierNames = <learning.ContentTier, String>{
  learning.ContentTier.strokes: 'strokes',
  learning.ContentTier.glyphs: 'single letters',
  learning.ContentTier.formsInContext: 'letter forms',
  learning.ContentTier.shortWords: '2–3 letter words',
  learning.ContentTier.words: 'frequent words',
  learning.ContentTier.phrases: 'short phrases',
  learning.ContentTier.sentences: 'short sentences',
  learning.ContentTier.quotes: 'proverbs & quotes',
  learning.ContentTier.verses: 'verses',
  learning.ContentTier.shortParagraphs: 'paragraphs',
  learning.ContentTier.domainParagraphs: 'topic paragraphs',
  learning.ContentTier.freeWriting: 'dictation & free writing',
};

class RealProgress extends _ServicesVm implements ProgressViewModel {
  RealProgress(super.s, {this.config = const learning.PacingConfig()});

  final learning.PacingConfig config;

  String _name(String scriptId) {
    final sc = s.catalog.script(scriptId)!;
    return sc.packIds.length > 1
        ? (_targetNames[s.catalog.pack(sc.packIds.first)!.lang]?.$2 ?? sc.name['en'] ?? scriptId)
        : (sc.name['en'] ?? scriptId);
  }

  Map<MasteryState, int> _counts(String scriptId) {
    final out = <MasteryState, int>{};
    for (final key in {for (final i in s.itemsFor(scriptId)) i.stateKey}) {
      final st = uiState(s.states[key]?.state);
      if (st != MasteryState.unseen) out[st] = (out[st] ?? 0) + 1;
    }
    return out;
  }

  @override
  List<ScriptProgressView> get scripts => [
    for (final t in s.targets)
      ScriptProgressView(name: _name(t), counts: _counts(t), total: {for (final i in s.itemsFor(t)) i.stateKey}.length),
  ];

  /// The target with the most items seen (the first target when none).
  String? get _tierScript {
    final ts = s.targets;
    if (ts.isEmpty) return null;
    var best = ts.first;
    var n = -1;
    for (final t in ts) {
      final seen = _counts(t).values.fold(0, (a, b) => a + b);
      if (seen > n) {
        n = seen;
        best = t;
      }
    }
    return best;
  }

  @override
  String get tierScriptName => _tierScript == null ? '—' : _name(_tierScript!);

  @override
  List<TierView> get tiers {
    final t = _tierScript;
    if (t == null) return const [];
    final items = s.itemsFor(t);
    final statuses = learning.UnlockEvaluator(config: config).tierStatuses(
      scriptItems: items,
      states: s.states,
      baseline: s.baseline ?? const learning.Baseline(lettersPerMinute: 30, secondsPerStroke: 0.8),
    );
    final unlockedGates = {
      for (final e in statuses.entries)
        if (e.value != learning.TierStatus.locked) learning.gateFor(e.key).index,
    };
    final topGate = unlockedGates.isEmpty ? 0 : unlockedGates.reduce((a, b) => a > b ? a : b);
    final group = s.catalog.teachingGroups(t).isEmpty ? null : s.catalog.teachingGroups(t).first.label;
    String? hint(learning.ContentTier tier) => switch (learning.gateFor(tier)) {
      learning.UnlockGate.none => null,
      learning.UnlockGate.knownLetters => '${config.wordsMinAcquiredLetters} letters learned',
      learning.UnlockGate.firstGroup =>
        '${(config.wordsUnlockAcquiredShare * 100).round()}% of ${group == null ? 'the first letters' : '“$group”'}',
      learning.UnlockGate.sentenceSpeed => '${(config.sentenceUnlockSpeedShare * 100).round()}% of your speed',
      learning.UnlockGate.paragraphSpeed => '${(config.paragraphUnlockSpeedShare * 100).round()}% of your speed',
    };
    return [
      for (final tier in learning.ContentTier.values)
        TierView(
          number: tier.index + 1,
          name: _tierNames[tier]!,
          unlocked: statuses[tier] != learning.TierStatus.locked,
          done: statuses[tier] != learning.TierStatus.locked && learning.gateFor(tier).index < topGate,
          hint: hint(tier),
        ),
    ];
  }

  @override
  int get sessions => s.practiceDays.length;

  @override
  FluencyView? get fluency {
    final t = _tierScript;
    if (t == null) return null;
    final f = learning.scriptFluency(
      {for (final i in s.itemsFor(t)) i.stateKey},
      s.states,
      s.baseline ?? fallbackBaseline,
      window: config.recentSpeedWindow,
    );
    if (f == null) return null;
    return FluencyView(
      accuracy: f.meanAccuracy,
      speed: f.medianSpeed,
      proficiency: f.proficiency,
      lettersPerMinute: f.correctUnitsPerMinute,
      relative: f.relative,
      speedCounts: f.speedCounts,
    );
  }
}

// ---------------------------------------------------------------- settings

/// Fonts and reference data credited on the Settings page (the packs add
/// their own sources from the catalog).
const bundledAttributions = <Attribution>[
  Attribution(work: 'Kalam (UI font)', author: 'Indian Type Foundry', licence: 'SIL OFL 1.1'),
  Attribution(work: 'Caveat (UI font)', author: 'The Caveat Project Authors', licence: 'SIL OFL 1.1'),
  Attribution(
    work: 'Noto Sans, Noto Sans Hebrew, Noto Sans Devanagari',
    author: 'The Noto Project Authors',
    licence: 'SIL OFL 1.1',
  ),
  Attribution(work: 'Amiri', author: 'The Amiri Project Authors', licence: 'SIL OFL 1.1'),
  Attribution(work: 'LXGW WenKai, LXGW WenKai TC', author: 'LXGW', licence: 'SIL OFL 1.1'),
  Attribution(work: 'Klee One', author: 'Fontworks Inc.', licence: 'SIL OFL 1.1'),
  Attribution(work: 'Gowun Dodum', author: 'The Gowun Dodum Project Authors (Yanghee Ryu)', licence: 'SIL OFL 1.1'),
  Attribution(
    work: 'Make Me a Hanzi stroke data',
    author: 'Shaunak Kishore; Arphic Technology',
    licence: 'Arphic Public License',
  ),
  Attribution(work: 'KanjiVG stroke data', author: 'Ulrich Apel', licence: 'CC BY-SA 3.0'),
  Attribution(work: 'Flutter, Flame', author: 'Google, Blue Fire', licence: 'BSD-3 / MIT'),
];

class RealSettings extends _ServicesVm implements SettingsViewModel {
  RealSettings(super.s, {Future<bool> Function(String name, String text)? save}) : _save = save ?? saveTextFile;

  final Future<bool> Function(String name, String text) _save;
  String? _exportNote;

  @override
  bool get touchWriting => s.touchWriting;
  @override
  set touchWriting(bool v) => s.setSetting(SettingKeys.touchWriting, v);

  @override
  bool get calligraphyFeedback => s.calligraphyFeedback;
  @override
  set calligraphyFeedback(bool v) => s.setSetting(SettingKeys.calligraphyFeedback, v);

  @override
  bool get autoCheck => s.autoCheck;
  @override
  set autoCheck(bool v) => s.setSetting(SettingKeys.autoCheck, v);

  @override
  CheckPaceOption get checkPace => CheckPaceOption.values.byName(s.checkPace.name);
  @override
  set checkPace(CheckPaceOption v) => s.setSetting(SettingKeys.checkPace, v.name);

  @override
  String? get baseline {
    final b = s.baseline;
    return b == null ? null : '${b.lettersPerMinute.round()} letters/min';
  }

  @override
  String? get baselineNote =>
      s.baseline != null && s.calibrationUnusual ? 'pace looked unusual — measure again later' : null;

  @override
  void recalibrate() => s.requestRecalibration();

  @override
  String? get storageNote =>
      s.persistent ? null : "this browser won't keep my notes: practice is lost when the page closes";

  @override
  String? get exportNote => _exportNote;

  @override
  bool get localAdaptation => s.localAdaptation;
  @override
  set localAdaptation(bool v) => s.setSetting(SettingKeys.localAdaptation, v);

  @override
  bool get canInstallPwa => s.canInstallPwa;

  @override
  Future<void> installPwa() async {
    await s.pwaInstall.promptInstall();
    notifyListeners();
  }

  @override
  void exportAnonymousStrokes() async {
    final ndjson = s.localHand.exportCc0Ndjson();
    if (ndjson.isEmpty) {
      _exportNote = 'write a few letters first before exporting';
      notifyListeners();
      return;
    }
    const name = 'escriba-anonymous-strokes-cc0.ndjson';
    final ok = await _save(name, ndjson);
    _exportNote = ok ? 'saved $name (CC0, anonymous)' : 'could not save a file here';
    notifyListeners();
  }

  @override
  void export() async {
    final json = await s.exportJson();
    final name = 'escriba-${s.clock().toIso8601String().substring(0, 10)}.json';
    final ok = await _save(name, json);
    _exportNote = ok ? 'saved $name' : 'could not save a file here';
    notifyListeners();
  }

  @override
  void eraseAll() {
    _exportNote = null;
    s.eraseAll();
  }

  @override
  List<Attribution> get attributions => [
    for (final a in s.catalog.attributions)
      Attribution(
        work: a.packName['en'] ?? a.packId,
        author: [for (final src in a.sources) src.name].join('; '),
        licence: a.licenses.join(', '),
      ),
    ...bundledAttributions,
  ];
}
