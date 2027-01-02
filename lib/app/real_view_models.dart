/// View models over the real engines (content, storage, learning, grading).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../bench/bench_file.dart' show BenchRecord;
import '../axolotl/first_launch.dart' show FirstLaunch;
import '../audio/audio.dart' show letterSoundCue;
import '../content/catalog.dart';
import '../content/language.dart';
import '../content/model.dart' as content;
import '../learning/learning.dart' as learning;
import 'adapters.dart' show worldWords;
import 'platform/save_text.dart';
import 'practice_controller.dart';
import 'rewards.dart';
import 'script_info.dart';
import 'services.dart';
import 'view_models.dart';

/// All five view models over one [AppServices].
NotebookViewModels realViewModels(AppServices s, {FirstLaunch? hello}) {
  final practice = PracticeController(s);
  return NotebookViewModels(
    hello: hello,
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

class RealLanguages extends _ServicesVm implements LanguagesViewModel {
  @override
  void learnAllLanguages() => s.updateProfile(s.profile.copyWith(targetScripts: _ordered({
    ...s.profile.targetScripts,
    for (final l in s.catalog.languages)
      if (!s.understood.contains(l.tag) && !l.beta) l.trackId,
  }, _targetOrder)));

  @override
  void selectAllTopics() => s.updateProfile(
    s.profile.copyWith(interests: _ordered({...s.profile.interests, for (final topic in interests) topic.id}, _topicOrder)),
  );

  RealLanguages(super.s);

  /// Tracks in the default order, then the others in table order.
  List<String> get _targetOrder => [
    ...DefaultSelection.targetScripts,
    for (final l in s.catalog.languages)
      if (!DefaultSelection.targetScripts.contains(l.trackId)) l.trackId,
  ];

  /// Languages understood, in the order explanations are looked up: the
  /// original three first, then the others in table order.
  List<String> get _understoodOrder => [
    ...DefaultSelection.knownLanguages,
    for (final l in s.catalog.languages)
      if (!DefaultSelection.knownLanguages.contains(l.tag)) l.tag,
  ];

  @override
  List<LanguageRow> get rows => [for (final l in s.catalog.languages) _row(l)];

  LanguageRow _row(Language l) {
    final understood = s.profile.knownLanguages.contains(l.tag);
    return LanguageRow(
      tag: l.tag,
      ownName: l.ownName,
      name: s.nameOf(l.names, l.ownName),
      scriptCode: ScriptInfo.of(l.trackId).iso,
      direction: l.isRtl ? TextDirection.rtl : TextDirection.ltr,
      understood: understood,
      learning: s.profile.targetScripts.contains(l.trackId),
      canUnderstand: understood || l.explains,
      beta: l.beta,
      note: l.explains ? null : 'explanations in this language are not ready yet',
    );
  }

  List<content.Domain> get _topics => [
    for (final d in s.catalog.domains?.domains ?? const <content.Domain>[])
      if (d.id != worldWords) d,
  ];

  List<String> get _topicOrder => [for (final d in s.catalog.domains?.domains ?? const <content.Domain>[]) d.id];

  static bool _has(content.Domain d, String tag) =>
      d.words.any((w) => w.meanings.containsKey(tag) || w.spellings.containsKey(tag));

  List<String> get _learned => [
    for (final l in s.catalog.languages)
      if (s.profile.targetScripts.contains(l.trackId)) l.tag,
  ];

  /// The topics that lead somewhere; all of them when none does.
  List<content.Domain> get _listed {
    final all = _topics, learned = _learned;
    final some = [
      for (final d in all)
        if (learned.any((l) => _has(d, l))) d,
    ];
    return some.isEmpty ? all : some;
  }

  @override
  String? get topicsNote {
    final all = _topics;
    // A language without any topic words says nothing about a topic.
    final able = [
      for (final l in s.catalog.languages)
        if (all.any((d) => _has(d, l.tag))) l,
    ];
    final learned = [
      for (final l in able)
        if (s.profile.targetScripts.contains(l.trackId)) l,
    ];
    final partial = [
      for (final d in all)
        if (learned.any((l) => !_has(d, l.tag))) d,
    ];
    if (partial.isEmpty) return null;
    final names = [for (final d in partial) s.nameOf(d.name, d.id).toLowerCase()];
    final where = [
      for (final l in able)
        if (_has(partial.first, l.tag)) s.nameOf(l.names, l.tag),
    ];
    final what = names.length <= 3 ? names.join(', ') : '${names.take(2).join(', ')} and ${names.length - 2} more';
    return '$what: so far in ${where.join(', ')}';
  }

  @override
  List<InterestOption> get interests => [
    for (final d in _listed)
        InterestOption(
          id: d.id,
          label: s.nameOf(d.name, d.id).toLowerCase(),
          selected: s.profile.interests.contains(d.id),
          hobby: d.kind == 'hobby',
        ),
  ];

  /// [set] in [order]; ids [order] does not know are kept at the end.
  static List<String> _ordered(Set<String> set, List<String> order) => [
    for (final o in order)
      if (set.contains(o)) o,
    for (final o in set)
      if (!order.contains(o)) o,
  ];

  static List<String> _toggle(List<String> list, String id, bool on, List<String> order) =>
      _ordered(on ? {...list, id} : ({...list}..remove(id)), order);

  @override
  void setUnderstood(String tag, bool on) {
    final l = s.catalog.language(tag);
    if (l == null || on && !l.explains) return;
    final next = _toggle(s.profile.knownLanguages, tag, on, _understoodOrder);
    // Keep at least one language to explain things in.
    if (!next.any((t) => s.catalog.language(t) != null)) return;
    s.updateProfile(s.profile.copyWith(knownLanguages: next));
  }

  /// Deselecting a target only removes it from planning; its item states
  /// stay in storage, so re-ticking resumes where the learner left off.
  @override
  void setLearning(String tag, bool on) {
    final l = s.catalog.language(tag);
    if (l == null) return;
    s.updateProfile(s.profile.copyWith(targetScripts: _toggle(s.profile.targetScripts, l.trackId, on, _targetOrder)));
  }

  @override
  void setInterest(String id, bool selected) {
    s.updateProfile(s.profile.copyWith(interests: _toggle(s.profile.interests, id, selected, _topicOrder)));
  }
}

// ---------------------------------------------------------------- alphabets

class RealAlphabets extends _ServicesVm implements AlphabetsViewModel {
  RealAlphabets(super.s, {this.onPracticeItem});

  final void Function(String scriptId, String itemId)? onPracticeItem;

  String? _selected;
  String? _inspectedId;

  /// One page per pack of each selected target (Japanese: hiragana,
  /// katakana, kanji); the Latin tracks share a pack and have a page each.
  @override
  List<ScriptSummaryView> get scripts => [
    for (final t in s.targets)
      for (final pid in s.catalog.track(t)!.packIds) _summary(s.catalog.track(t)!, s.catalog.pack(pid)!),
  ];

  static String _pageId(Track t, content.ContentPack p) => t.sharesPack ? t.id : p.id;

  ScriptSummaryView _summary(Track t, content.ContentPack p) {
    final multi = t.packIds.length > 1;
    return ScriptSummaryView(
      id: _pageId(t, p),
      scriptCode: p.script,
      name: s.nameOf(t.sharesPack ? t.name : (multi ? p.name : p.scriptName), p.id),
      nativeName: t.sharesPack ? t.language!.ownName : (multi ? p.nativeName : p.scriptNativeName),
      direction: p.direction == content.ScriptDirection.rtl ? TextDirection.rtl : TextDirection.ltr,
      beta: s.isBeta(t.id),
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

  /// The open page: its track and pack.
  (Track, content.ContentPack)? get _page {
    final id = selectedId;
    for (final t in s.targets) {
      final track = s.catalog.track(t)!;
      for (final pid in track.packIds) {
        final p = s.catalog.pack(pid)!;
        if (_pageId(track, p) == id) return (track, p);
      }
    }
    return null;
  }

  List<content.Item> _items(Track t, content.ContentPack p) =>
      t.sharesPack ? s.catalog.itemsForScript(t.id) : s.catalog.itemsForPack(p.id);

  /// The inspected letter as the open page's language uses it.
  content.Item? _inspected(Track t) {
    final id = _inspectedId;
    if (id == null) return null;
    final it = s.catalog.item(id);
    return it == null || !t.sharesPack ? it : s.catalog.item(Catalog.trackItemId(t.id, it));
  }

  @override
  GlyphDetailView? get selectedGlyph {
    final page = _page;
    if (page == null) return null;
    final (t, p) = page;
    final it = _inspected(t);
    if (it == null) return null;
    final name = it.names[t.sharesPack ? t.language!.tag : p.lang] ?? it.names['romanized'] ?? it.names['en'] ?? it.glyph;
    return GlyphDetailView(
      id: it.id,
      glyph: it.glyph,
      scriptId: t.id,
      scriptCode: p.script,
      name: name,
      translit: it.translit ?? '',
      ipa: it.tts.ipa ?? it.sound,
      forms: it.forms,
      examples: [
        for (final ex in it.examples.take(4))
          [
            ex.text,
            if (ex.translit != null && ex.translit!.isNotEmpty) ' (${ex.translit})',
            if (s.explained(ex.meanings, track: t.id) case final m?) ' = ${m.label}',
          ].join(),
      ],
      // Notes are written in English only.
      note: it.notes.isNotEmpty && s.understood.contains('en') ? it.notes.first : null,
      state: uiState(s.knownStates[it.stateKey]?.state),
    );
  }

  @override
  void inspectGlyph(String? itemId) {
    _inspectedId = _inspectedId == itemId ? null : itemId;
    notifyListeners();
  }

  @override
  void speakInspectedGlyph() {
    final t = _page?.$1;
    if (t == null) return;
    final it = _inspected(t);
    if (it == null) return;
    s.speechScheduler.unlockFromGesture();
    final choice = s.speechScheduler.rotator.nextFor(it, extraWords: s.wordsFor(t.id));
    final text = choice?.speakText ?? letterSoundCue(it);
    unawaited(s.speechScheduler.speakText(
      text: text,
      locale: s.ttsLocaleFor(t.id),
      fallbackLocales: s.ttsFallbacksFor(t.id),
    ));
  }

  @override
  void practiceInspectedGlyph() {
    final t = _page?.$1;
    if (t == null) return;
    final it = _inspected(t);
    if (it == null) return;
    onPracticeItem?.call(t.id, t.sharesPack ? Catalog.trackItemId(t.id, it) : it.id);
  }

  @override
  List<GlyphCellView> get glyphs {
    final page = _page;
    if (page == null) return const [];
    final known = s.knownStates;
    return [
      for (final it in _items(page.$1, page.$2))
        GlyphCellView(id: it.id, glyph: it.glyph, state: uiState(known[it.stateKey]?.state), label: it.translit),
    ];
  }

  @override
  List<StyleSampleView> get styles {
    final page = _page;
    if (page == null) return const [];
    final (t, p) = page;
    final sample = _items(t, p).where((i) => i.kind != 'stroke').take(3).map((i) => i.glyph).join();
    return [
      for (final st in ScriptInfo.of(t.id).styles)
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

  @override
  HandsView? get hands {
    final page = _page;
    final hand = page == null ? null : s.secondHandOf(page.$1.id);
    if (page == null || hand == null) return null;
    final id = page.$1.id;
    final keys = _handKeys(s, id);
    return HandsView(
      first: hand.firstName,
      second: hand.name,
      sample: hand.sample,
      scriptCode: page.$2.script,
      firstFont: s.modelStyle(id).fontFamily,
      secondFont: hand.styleFor(id).fontFamily,
      choice: s.handChoice(id),
      known: keys.where((k) => s.states[k]?.state.isAcquiredOrBetter ?? false).length,
      total: keys.length,
    );
  }

  @override
  void chooseHands(HandChoice choice) {
    final id = _page?.$1.id;
    if (id != null) s.setHandChoice(id, choice);
  }
}

/// The state keys of a script's letters in its second hand.
List<String> _handKeys(AppServices s, String scriptId) {
  final spec = s.handSpec(scriptId);
  return spec == null ? const [] : [for (final k in spec.shapes.keys) spec.keyOf(k)];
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
    final sc = s.catalog.track(scriptId)!;
    return s.nameOf(sc.packIds.length > 1 ? sc.language?.names ?? sc.name : sc.name, scriptId);
  }

  Map<MasteryState, int> _counts(String scriptId) => _tally({for (final i in s.itemsFor(scriptId)) i.stateKey}, s.knownStates);

  Map<MasteryState, int> _tally(Iterable<String> keys, Map<String, learning.ItemState> states) {
    final out = <MasteryState, int>{};
    for (final key in keys) {
      final st = uiState(states[key]?.state);
      if (st != MasteryState.unseen) out[st] = (out[st] ?? 0) + 1;
    }
    return out;
  }

  @override
  List<ScriptProgressView> get scripts => [
    for (final t in s.targets) ...[
      ScriptProgressView(name: _name(t), counts: _counts(t), total: {for (final i in s.itemsFor(t)) i.stateKey}.length),
      // The second hand has a line of its own once it has started.
      if (_handKeys(s, t) case final keys when keys.any(s.states.containsKey))
        ScriptProgressView(name: '${_name(t)}, ${ScriptInfo.of(t).secondHand!.name}', counts: _tally(keys, s.states), total: keys.length),
    ],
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
      states: s.knownStates,
      baseline: s.baseline,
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
  List<BestQualityView> get bestQualities => switch (_tierScript) {
    final t? => bestQualitiesOf(s.profile.settings[RewardKeys.thermo], t),
    _ => const [],
  };

  @override
  int get sessions => s.practiceDays.length;

  @override
  FluencyView? get fluency {
    final t = _tierScript;
    if (t == null) return null;
    final f = learning.scriptFluency(
      {for (final i in s.itemsFor(t)) i.stateKey},
      s.knownStates,
      s.baseline,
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
  Attribution(work: 'Great Vibes (signature)', author: 'The Great Vibes Pro Project Authors', licence: 'SIL OFL 1.1'),
  Attribution(
    work: 'Noto Sans, Noto Sans Hebrew, Noto Sans Devanagari',
    author: 'The Noto Project Authors',
    licence: 'SIL OFL 1.1',
  ),
  Attribution(work: 'Amiri', author: 'The Amiri Project Authors', licence: 'SIL OFL 1.1'),
  Attribution(work: 'LXGW WenKai, LXGW WenKai TC', author: 'LXGW', licence: 'SIL OFL 1.1'),
  Attribution(work: 'Klee One', author: 'Fontworks Inc.', licence: 'SIL OFL 1.1'),
  Attribution(work: 'Gowun Dodum', author: 'The Gowun Dodum Project Authors (Yanghee Ryu)', licence: 'SIL OFL 1.1'),
  Attribution(work: 'Gveret Levin', author: 'The Gveret Levin Project Authors', licence: 'SIL OFL 1.1'),
  Attribution(work: 'Marck Script', author: 'Denis Masharov, Marck Fogel', licence: 'SIL OFL 1.1'),
  Attribution(
    work: 'Playwrite US Modern, Playwrite ES, Playwrite FR Moderne',
    author: 'The Playwrite Project Authors (TypeTogether)',
    licence: 'SIL OFL 1.1',
  ),
  Attribution(
    work: 'Make Me a Hanzi stroke data',
    author: 'Shaunak Kishore; Arphic Technology',
    licence: 'Arphic Public License',
  ),
  Attribution(work: 'KanjiVG stroke data', author: 'Ulrich Apel', licence: 'CC BY-SA 3.0'),
  Attribution(
    work: 'UJI Pen Characters v2 (letters by 40 people)',
    author: 'F. Prat, M. J. Castro, D. Llorens, A. Marzal, J. M. Vilar',
    licence: 'CC BY 4.0',
  ),
  Attribution(work: 'Scribbles: sentences and drawings', author: 'Escriba', licence: 'GPL-3.0-only'),
  Attribution(work: 'FLUX.2 klein 4B (made some of the pictures that were traced)', author: 'Black Forest Labs', licence: 'Apache-2.0'),
  Attribution(work: 'Flutter, Flame', author: 'Google, Blue Fire', licence: 'BSD-3 / MIT'),
];

/// The better voices of the web app and what runs them (`tool/tts/runtime.sh`);
/// the iPad app has neither.
const webVoiceAttributions = <Attribution>[
  Attribution(
    work: 'French voice: Piper "siwis", from the SIWIS French Speech Synthesis Database, datashare.is.ed.ac.uk/handle/10283/2353',
    author: 'P.-E. Honnet, A. Lazaridis, P. N. Garner, J. Yamagishi',
    licence: 'CC BY 4.0',
  ),
  Attribution(
    work: 'Arabic voice: Piper "clartts", from the Classical Arabic Text-to-Speech Corpus, clartts.com',
    author: 'A. Kulkarni, S. A. M. Shatnawi, H. Aldarmaki and others',
    licence: 'CC BY 4.0',
  ),
  Attribution(
    work: 'Russian voice: Piper "natasha", from the SOVA TTS dataset, dataset.sova.ai/SOVA-TTS/natasha',
    author: 'SOVA.ai',
    licence: 'CC BY 4.0',
  ),
  Attribution(
    work: 'Hindi voice: Piper "rasa_female", from Rasa, huggingface.co/datasets/ai4bharat/Rasa',
    author: 'AI4Bharat (Varadhan and others)',
    licence: 'CC BY 4.0',
  ),
  Attribution(
    work: 'Telugu voice: Piper "padmavathi", from IndicVoices-R, huggingface.co/datasets/ai4bharat/indicvoices_r',
    author: 'AI4Bharat; trained by PravalX',
    licence: 'CC BY 4.0',
  ),
  Attribution(
    work: 'The French, Russian, Hindi, Italian and Greek voices began as a voice from Hi-Fi TTS, openslr.org/109',
    author: 'E. Bakhturina, V. Lavrukhin, B. Ginsburg, Y. Zhang (NVIDIA)',
    licence: 'CC BY 4.0',
  ),
  Attribution(
    work: 'English, Spanish, Italian, Portuguese, Greek and Romanian voices: Piper "joe", "davefx", "paola", "cadu", "rapunzelina", "mihai", '
        'huggingface.co/rhasspy/piper-voices',
    author: 'Open Home Foundation Voice and the readers',
    licence: 'CC0',
  ),
  Attribution(
    work: 'eSpeak NG, which turns text into sounds for these voices, github.com/echogarden-project/espeak-ng',
    author: 'Jonathan Duddington, Reece H. Dunn and others; Echogarden',
    licence: 'GPL-3.0',
  ),
  Attribution(work: 'ONNX Runtime Web, which runs these voices, github.com/microsoft/onnxruntime', author: 'Microsoft', licence: 'MIT'),
];

class RealSettings extends _ServicesVm implements SettingsViewModel {
  RealSettings(super.s) {
    s.disputes.addListener(notifyListeners);
    unawaited(s.disputes.load());
  }

  @override
  void dispose() {
    s.disputes.removeListener(notifyListeners);
    super.dispose();
  }

  @override
  List<BenchRecord> get disputes => s.disputes.records;

  @override
  void removeDispute(BenchRecord r) => unawaited(s.disputes.remove(r));

  @override
  Future<bool> saveDisputes() {
    final now = s.clock();
    String two(int n) => '$n'.padLeft(2, '0');
    return saveText('escriba-pen-mine-${now.year}-${two(now.month)}-${two(now.day)}.json', s.disputes.encode(describeDevice()));
  }

  @override
  Object? setting(String key) => s.profile.settings[key];

  @override
  void setSetting(String key, Object? value) => s.setSetting(key, value);

  @override
  bool get childProfile => s.learnerProfile == learning.LearnerProfile.child;

  @override
  List<String> get learnedTracks => s.targets;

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
  String get baseline => '${s.baseline.lettersPerMinute.round()} letters/min';

  @override
  String? get storageNote => s.persistent
      ? null
      : kIsWeb
      ? "this browser won't keep my notes: practice is lost when the page closes"
      : "this device won't keep my notes: practice is lost when the app closes";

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
  void eraseAll() => s.eraseAll();

  @override
  List<Attribution> get attributions => [
    for (final a in s.catalog.attributions)
      Attribution(
        work: a.packName['en'] ?? a.packId,
        author: [for (final src in a.sources) src.name].join('; '),
        licence: a.licenses.join(', '),
      ),
    ...bundledAttributions,
    if (kIsWeb) ...webVoiceAttributions,
  ];

  List<String> _names({required bool author}) => [
    for (final l in s.catalog.languages)
      if (authorLanguages.contains(l.tag) == author) s.nameOf(l.names, l.ownName),
  ];

  @override
  List<String> get authorLanguageNames => _names(author: true);

  @override
  List<String> get betaLanguageNames => _names(author: false);
}
