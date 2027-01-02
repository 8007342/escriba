/// View-model interfaces between the notebook pages and the engines.
///
/// The pages only read these and call their methods; they never touch
/// storage, grading or scheduling directly. Each interface is a
/// [Listenable]: the page rebuilds when it notifies. `mock_view_models.dart`
/// implements all of them with in-memory sample data; the integration step
/// replaces them with adapters over `lib/content`, `lib/storage`,
/// `lib/grading` and `lib/learning`.
///
/// Script codes are ISO 15924 ('Latn', 'Cyrl', 'Arab', 'Hebr', 'Deva',
/// 'Hans', 'Hant', 'Jpan'); language codes are BCP 47 ('en', 'zh-Hans').
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../axolotl/first_launch.dart' show FirstLaunch;
import '../grading/teacher_note.dart' show MarkForm;
import '../bench/bench_file.dart' show BenchRecord;
import '../ink/ink_controller.dart';
import '../ink/render/ink_painters.dart' show GuideKind;
import '../ink/render/pen.dart' show PenSettings;
import '../learning/assistance.dart';
import '../learning/practice_focus.dart' show PracticeMode;
import '../notebook_ui/theme.dart' show FeedbackTone;
import '../scribbles/scribble_controller.dart' show ScribbleController;
import 'hint_sequence.dart';
import 'remarks.dart' show Remark;
import 'rewards.dart' show RewardView;
import 'script_info.dart' show HandChoice;
import 'section.dart' show PracticeLeaf;
import 'writing_size.dart' show InputClass, WritingSize;

export '../ink/ink_controller.dart' show InkController, InkEvent;
export '../ink/render/pen.dart';
export '../learning/assistance.dart' show Assistance;
export '../learning/practice_focus.dart' show PracticeMode;
export '../notebook_ui/theme.dart' show FeedbackTone;
export '../grading/teacher_note.dart' show MarkForm;
export 'hint_sequence.dart' show HintIcon, HintSequence, HintStep;
export 'rewards.dart' show RewardLevel, RewardView;
export 'script_info.dart' show HandChoice;
export 'writing_size.dart' show InputClass, WritingSize;

/// All view models the notebook needs, handed to `EscribaApp`.
class NotebookViewModels {
  const NotebookViewModels({
    required this.practice,
    required this.languages,
    required this.alphabets,
    required this.progress,
    required this.settings,
    this.hello,
  });

  /// The axolotl of the first launch (null: never comes).
  final FirstLaunch? hello;

  final PracticeViewModel practice;
  final LanguagesViewModel languages;
  final AlphabetsViewModel alphabets;
  final ProgressViewModel progress;
  final SettingsViewModel settings;
}

// ---------------------------------------------------------------- practice

/// Assistance ladder levels (practice-session spec), shown as a margin note.
/// The canonical enum is the learning engine's [Assistance].
typedef AssistanceLevel = Assistance;

extension AssistanceLabel on Assistance {
  String get label => switch (this) {
    Assistance.demo => 'watch',
    Assistance.trace => 'trace',
    Assistance.copy => 'copy',
    Assistance.coverWriteCompare => 'cover & compare',
    Assistance.recall => 'recall',
    Assistance.free => 'free writing',
  };
}

/// The glyph the learner already knows (reference script).
@immutable
class KnownGlyphView {
  const KnownGlyphView({
    required this.glyph,
    required this.scriptCode,
    required this.names,
    required this.exampleWord,
    this.nibAngle = -0.61,
    this.nibWidth = 0.075,
  });

  /// e.g. "B".
  final String glyph;
  final String scriptCode;

  /// Its name in each known language, e.g. ["B", "bé", "be"].
  final List<String> names;

  /// e.g. "banana".
  final String exampleWord;

  /// The angle of a broad pen for the known-script slot.
  final double nibAngle;

  /// The reed's width for the script, in em.
  final double nibWidth;
}

/// The glyph being learned, in exactly one target script.
@immutable
class TargetGlyphView {
  const TargetGlyphView({
    required this.glyph,
    required this.scriptCode,
    required this.scriptName,
    required this.name,
    required this.transliteration,
    required this.exampleWord,
    required this.exampleTransliteration,
    required this.exampleMeaning,
    this.meaningKey = '',
    this.askName = '',
    this.recallHint = '',
    this.direction = TextDirection.ltr,
    this.modelFontFamily,
    this.promptFont,
    this.squareCell = false,
    this.guide,
    this.beta = false,
    this.nibAngle = -0.61,
    this.nibWidth = 0.075,
  });

  /// e.g. "Б".
  final String glyph;
  final String scriptCode;

  /// Label for the writing slot, e.g. "Cyrillic".
  final String scriptName;

  /// e.g. "бэ (be)".
  final String name;

  /// e.g. "b".
  final String transliteration;

  /// e.g. "банан", "banan", "banana".
  final String exampleWord;
  final String exampleTransliteration;
  final String exampleMeaning;

  /// [exampleMeaning] in English, by which its drawing is found.
  final String meaningKey;

  /// What the question calls the script or the language, in English
  /// (empty: [scriptName]).
  final String askName;

  /// Shown while the model is hidden, beside the "?": the example word with
  /// a gap for the letter ("_ibou").
  final String recallHint;

  /// RTL for Arabic and Hebrew: the writing slot runs right to left.
  final TextDirection direction;

  /// Font of the learner's model hand (trace guide, grading reference);
  /// null = the script's default font.
  final String? modelFontFamily;

  /// Font of the glyph in the prompt (null: the script's own).
  final String? promptFont;

  /// Han/kana: a square 米字格 cell with the glyph centred.
  final bool squareCell;

  /// The guidelines in the box (null: by [squareCell]).
  final GuideKind? guide;

  /// Its language has not been checked by a native writer yet.
  final bool beta;

  /// The angle of a broad pen for this hand.
  final double nibAngle;

  /// The reed's width for the script, in em.
  final double nibWidth;
}

/// How much of the known-script reference is shown in the prompt.
/// `none`: there is no such reference (the target is written in the known
/// script itself), so not even a hint is offered.
enum KnownReferenceMode { full, subtle, hidden, none }

/// Single-letter completion audio mode.
enum LetterAudioMode { words, sound, off }

/// Speech-rate presets for browser TTS.
enum SpeechRateOption { slow, normal, brisk }

/// One selected language, and whether it is practised now.
@immutable
class FocusLanguageView {
  const FocusLanguageView({required this.id, required this.name, required this.on, this.beta = false});

  final bool beta;
  final String id;
  final String name;

  /// Circled. None circled: all of them are practised.
  final bool on;
}

/// What the learner practises now, for the notes on the top edge and the
/// first rows of Quick Settings.
@immutable
class FocusView {
  const FocusView({
    this.mode = PracticeMode.mix,
    this.languages = const [],
    this.closed = const {},
    this.offersModes = true,
  });

  final PracticeMode mode;
  final List<FocusLanguageView> languages;

  /// Modes with nothing to give yet, and why ("after three letters").
  final Map<PracticeMode, String> closed;

  /// Children practise what the planner picks.
  final bool offersModes;

  bool get allLanguages => !languages.any((l) => l.on);

  /// "words · Arabic, Hebrew".
  String get line {
    final on = [for (final l in languages) if (l.on) l.name];
    final names = [for (final l in languages) l.name];
    return '${mode == PracticeMode.mix ? 'everything' : mode.name} · ${(on.isEmpty ? names : on).join(', ')}';
  }
}

/// Live state displayed on the half-unrolled Quick Settings sheet.
@immutable
class QuickSettingsView {
  const QuickSettingsView({
    required this.ttsMuted,
    required this.autoSpeakWords,
    required this.letterAudioMode,
    required this.speechRate,
    required this.autoAdvance,
    required this.autoCheck,
    required this.checkPace,
    required this.touchWriting,
    required this.calligraphyFeedback,
    this.writingSize = WritingSize.auto,
    this.pen = const PenSettings(),
  });

  /// The pen the learner writes with.
  final PenSettings pen;

  final bool ttsMuted;
  final bool autoSpeakWords;
  final LetterAudioMode letterAudioMode;
  final SpeechRateOption speechRate;
  final bool autoAdvance;
  final bool autoCheck;
  final CheckPaceOption checkPace;
  final bool touchWriting;
  final bool calligraphyFeedback;

  /// Writing size (lesson-box size); [WritingSize.auto] picks by input.
  final WritingSize writingSize;
}

/// One cross-script cognate echo filtered to languages the learner knows or studies.
@immutable
class PolyglotEchoView {
  const PolyglotEchoView({
    required this.scriptCode,
    required this.text,
    required this.translit,
    required this.label,
  });

  final String scriptCode;
  final String text;
  final String translit;
  final String label;
}

/// Mastery-gated organic card enrichment (minimal on first encounter, expands
/// organically: IPA at acquired, etymology/morphology & Polyglot Echoes at
/// mastered, usage examples & idioms at fluent).
@immutable
class CardEnrichmentView {
  const CardEnrichmentView({
    this.ipa,
    this.etymology,
    this.morphology,
    this.echoes = const [],
    this.examples = const [],
    this.idioms = const [],
  });

  final String? ipa;
  final String? etymology;
  final String? morphology;
  final List<PolyglotEchoView> echoes;
  final List<String> examples;
  final List<String> idioms;

  bool get isEmpty =>
      (ipa == null || ipa!.isEmpty) &&
      (etymology == null || etymology!.isEmpty) &&
      (morphology == null || morphology!.isEmpty) &&
      echoes.isEmpty &&
      examples.isEmpty &&
      idioms.isEmpty;
}

/// One step of a 3-word morphological word-builder mini-line.
@immutable
class MorphStepView {
  const MorphStepView({required this.text, required this.translit, required this.meaning});

  final String text;
  final String translit;
  final String meaning;
}

/// A 3-word morphological root/affix family written sequentially across a ruled line.
@immutable
class MorphMiniLineView {
  const MorphMiniLineView({
    required this.id,
    required this.title,
    required this.root,
    required this.steps,
    this.activeIndex = 0,
  });

  final String id;
  final String title;
  final String root;
  final List<MorphStepView> steps;
  final int activeIndex;
}

/// A clickable/circleable word in a reading or cloze sentence for margin lookup.
@immutable
class ReadingGlossView {
  const ReadingGlossView({
    required this.word,
    required this.speakText,
    required this.translit,
    required this.meaning,
  });

  final String word;
  final String speakText;
  final String translit;
  final String meaning;
}

/// Curated illustrated scene (e.g. Tlatoani & Macron) + progressive cloze sentence.
@immutable
class ClozeSceneView {
  const ClozeSceneView({
    required this.id,
    required this.sceneKey,
    required this.title,
    required this.sentence,
    required this.blanks,
    this.activeBlankIndex = 0,
    this.complexity = 1,
    this.meaning = '',
    this.readingWords = const [],
  });

  final String id;
  final String sceneKey;
  final String title;
  final String sentence;
  final List<String> blanks;
  final int activeBlankIndex;
  final int complexity;
  final String meaning;
  final List<ReadingGlossView> readingWords;
}

/// One cell in a continuous ruled-line fluency strip (3–5 glyphs or 2–4 words).
@immutable
class FluencyStripCellView {
  const FluencyStripCellView({
    required this.index,
    required this.target,
    this.passed,
  });

  final int index;
  final String target;
  final bool? passed;
}

/// Continuous ruled-line fluency strip with hybrid spatial-boundary instant
/// commit and a compact batch summary at line end.
@immutable
class FluencyStripView {
  const FluencyStripView({
    required this.title,
    required this.cells,
    required this.activeIndex,
    this.direction = TextDirection.ltr,
    this.batchSummary,
  });

  final String title;
  final List<FluencyStripCellView> cells;
  final int activeIndex;
  final TextDirection direction;
  final String? batchSummary;
}

/// One prompt card.
/// The hand a card asks for, on the label line of the writing slot.
@immutable
class HandTagView {
  const HandTagView({
    required this.name,
    required this.otherName,
    required this.sample,
    required this.fontFamily,
    this.twinFont,
    this.twinGlyph = '',
    this.twinName = '',
    this.changed = false,
    this.second = false,
  });

  /// The script's second hand, not its first.
  final bool second;

  /// "cursive", and what a tap changes to ("print").
  final String name, otherName;

  /// Letters written in this hand: never the one being asked.
  final String sample;
  final String fontFamily;

  /// A letter new in this hand, or a word just read: the shape already
  /// known, shown beside it, and the name of its hand.
  final String? twinFont;
  final String twinGlyph, twinName;

  /// The card before asked for the other hand.
  final bool changed;
}

@immutable
class PromptCardView {
  const PromptCardView({
    required this.known,
    required this.target,
    required this.level,
    this.hand,
    this.isReading = false,
    this.knownScriptName = 'Latin',
    this.isWord = false,
    this.isProbe = false,
    this.isClaim = false,
    this.isDictation = false,
    this.hidesTransliteration = false,
    this.showKnownSlot = false,
    this.knownReference = KnownReferenceMode.full,
    this.enrichment,
    this.morphLine,
    this.clozeScene,
    this.fluencyStrip,
    this.movementHint,
  });

  final KnownGlyphView known;
  final TargetGlyphView target;
  final AssistanceLevel level;
  final String knownScriptName;

  /// Which hand the card asks for (null: only one hand is learned).
  final HandTagView? hand;

  /// The prompt is drawn in the hand to be read ([TargetGlyphView.promptFont])
  /// and written in the known one; its sound and meaning stay hidden.
  final bool isReading;

  /// A word card: [target] holds the word (its `glyph`), [known] its
  /// sound in Latin letters.
  final bool isWord;

  /// A placement or probe-first card: written unaided, with "I don't know
  /// this one" offered.
  final bool isProbe;

  /// The learner said "I know this": the page waits for them and does not
  /// give the model away after a pause.
  final bool isClaim;

  /// Audio-only dictation recall card: plays spoken word/sound on show, hides
  /// both target glyph and transliteration, and offers replay + meaning gloss.
  final bool isDictation;

  /// True on `meaningToWrite` and `dictation` cards: hides Latin transliteration
  /// so the learner recalls target orthography directly from meaning or sound.
  final bool hidesTransliteration;

  /// False after baseline calibration: collapses the ungraded known-script
  /// writing slot so the writing area belongs to the target script.
  final bool showKnownSlot;

  /// Progressive fading of the known-script prompt reference (`full` while
  /// new/learning, `subtle` when acquired, `hidden` when mastered/fluent).
  final KnownReferenceMode knownReference;

  /// Mastery-gated organic card enrichment (null on new/learning cards).
  final CardEnrichmentView? enrichment;

  /// Active 3-word morphological word-builder mini-line, if any.
  final MorphMiniLineView? morphLine;

  /// Active illustrated Tlatoani & Macron cloze scene prompt, if any.
  final ClozeSceneView? clozeScene;

  /// Active continuous ruled-line fluency/burst strip, if any.
  final FluencyStripView? fluencyStrip;

  /// How the hand moves in this letter or word, in one line, shown under the
  /// box until the attempt is checked (joined scripts, trace and copy).
  final String? movementHint;

  /// Recall: the target is written from its name, sound and meaning, so
  /// the page hides its model until the attempt is checked.
  bool get hidesModel => level == AssistanceLevel.recall || isDictation || hidesTransliteration;
}

/// The end of a round of practice, with the handwritten "another round"
/// box.
@immutable
class RoundEndView {
  const RoundEndView({
    required this.cards,
    required this.learned,
    required this.words,
    this.learnedGlyphs = const [],
    this.waiting = const [],
  });

  /// Cards written this round.
  final int cards;

  /// Letters acquired this round (placed ones included).
  final int learned;

  /// Words written this round.
  final int words;

  /// The letters learned this round, with their script codes.
  final List<(String, String)> learnedGlyphs;

  /// What the chosen mode and languages left out, e.g. "14 reviews in
  /// Cyrillic".
  final List<String> waiting;
}

/// One target script on the run's first page: where the learner started.
@immutable
class RunScriptSettingView {
  const RunScriptSettingView({
    required this.id,
    required this.name,
    required this.scriptCode,
    this.placement = '',
  });

  final String id;
  final String name;
  final String scriptCode;

  /// Where placement put them, e.g. "finding your level" or "placed past
  /// 2 letter groups".
  final String placement;
}

/// The practice run's first page: its settings (practice-session "Run
/// start page").
@immutable
class RunSettingsView {
  const RunSettingsView({
    required this.scripts,
    required this.roundCards,
    required this.round,
    required this.cards,
    required this.autoCheck,
    required this.checkPace,
    this.focus = '',
  });

  /// The scripts this run practises.
  final List<RunScriptSettingView> scripts;

  /// What is practised, e.g. "words · Arabic" ([FocusView.line]).
  final String focus;

  /// Cards per round.
  final int roundCards;

  /// The round in progress (1-based).
  final int round;

  /// Cards written in this run so far (every round).
  final int cards;

  final bool autoCheck;
  final CheckPaceOption checkPace;
}

/// Kinds of card on the run overview.
enum CardKind { letters, words, reviews, newLetters }

/// One row of the run overview: a script or a kind of card.
@immutable
class RunTallyView {
  const RunTallyView({
    required this.label,
    required this.cards,
    this.checked = 0,
    this.legible = 0,
    this.pace,
    this.scriptId,
    this.scriptCode,
    this.kind,
  });

  final String label;

  /// Cards written (checked or not).
  final int cards;

  /// Cards checked, and how many of them were legible.
  final int checked;
  final int legible;

  /// Median time ÷ expected time of the checked cards (null: none timed).
  final double? pace;

  /// Set on a script row.
  final String? scriptId;
  final String? scriptCode;

  /// Set on a kind row.
  final CardKind? kind;

  /// Legible share of the checked cards (null: none checked).
  double? get accuracy => checked == 0 ? null : legible / checked;
}

/// The run so far (practice-session "Run overview and preferences").
@immutable
class RunOverviewView {
  const RunOverviewView({
    required this.round,
    required this.total,
    required this.scripts,
    required this.kinds,
    this.focus = '',
    this.hard = 0,
    this.hardWritten = 0,
  });

  final int round;

  /// Hard cards of the run, and how many were legible at the first try.
  final int hard, hardWritten;

  /// What is practised ([FocusView.line]).
  final String focus;

  /// Every card of the run.
  final RunTallyView total;

  /// Per script, in target order.
  final List<RunTallyView> scripts;

  /// Per kind: letters, words, reviews, new letters (a card can be a
  /// letter and a review).
  final List<RunTallyView> kinds;
}

/// One teacher's note with its tone (pen colour).
@immutable
class FeedbackNote {
  const FeedbackNote(this.text, this.tone);

  final String text;
  final FeedbackTone tone;

  @override
  bool operator ==(Object other) => other is FeedbackNote && other.text == text && other.tone == tone;

  @override
  int get hashCode => Object.hash(text, tone);

  @override
  String toString() => '$text (${tone.name})';
}

/// One mark of the teacher on the ink, in the writing slot's coordinates.
@immutable
class InkMark {
  const InkMark(this.form, this.points, {required this.tone, this.radius = 0, this.main = true, this.strokes = const {}});

  final MarkForm form;
  final List<Offset> points;
  final FeedbackTone tone;

  /// Of a [MarkForm.ring] around a single point.
  final double radius;

  /// The place the sentence is about; the others are drawn fainter.
  final bool main;

  /// The checked strokes it lies on, by their place in the ink (empty: none).
  final Set<int> strokes;
}

/// The marks on a checked attempt, in the writing slot's coordinates
/// (practice-session spec, "Error highlight"): the learner's own ink stays as
/// written; the teacher marks it.
@immutable
class InkHighlightView {
  const InkHighlightView({
    this.marks = const [],
    this.model = const [],
    this.modelGlyph,
    this.modelTransform,
    this.ownShape = false,
    this.spelling = false,
  });

  /// Right but for a big or a small letter: the model shows how it is spelt.
  final bool spelling;

  /// The places the teacher's sentence is about: red, yellow or green.
  final List<InkMark> marks;

  /// The model's centrelines placed on the ink (used when there is no
  /// [modelGlyph] placement, e.g. reference strokes).
  final List<List<Offset>> model;

  /// The model glyph, drawn in the style font as laid out in the lesson
  /// frame and mapped by [modelTransform] onto the ink.
  final String? modelGlyph;

  /// `(sx, kx, sy, dx, dy)`: x' = sx·x + kx·y + dx, y' = sy·y + dy.
  final (double, double, double, double, double)? modelTransform;

  /// Only [marks], without the model.
  InkHighlightView only(List<InkMark> marks) => InkHighlightView(marks: marks, ownShape: ownShape);

  /// Only the model, where the sentence is not about a place.
  InkHighlightView get withoutMarks =>
      InkHighlightView(model: model, modelGlyph: modelGlyph, modelTransform: modelTransform, ownShape: ownShape, spelling: spelling);

  /// A right letter unlike the model: the model is laid over it only when the
  /// learner asks.
  final bool ownShape;

  bool get hasMarks => marks.isNotEmpty;
  bool get hasModel => modelGlyph != null && modelTransform != null || model.isNotEmpty;
}

/// What is offered after several refusals in a row: never forced.
enum FeedbackHelp {
  /// To write over the model once.
  writeOver,

  /// To go on: the letter is let go for now and comes back later.
  letGo,
}

/// Feedback on the last attempt (immediate-feedback requirement). Every
/// item has a [FeedbackTone]: red mistakes, amber maybes, green good,
/// blue excellent.
@immutable
class AttemptFeedbackView {
  const AttemptFeedbackView({
    required this.legible,
    this.hints = const [],
    this.paceRatio,
    this.paceNote,
    FeedbackTone? verdictTone,
    FeedbackTone? paceTone,
    this.highlight,
    this.spokenGloss,
    this.untidy = false,
    this.compare = false,
    this.lead,
    this.help,
    this.remark,
    this.kept = false,
  }) : verdictTone = verdictTone ?? (legible ? FeedbackTone.good : FeedbackTone.problem),
       paceTone = paceTone ?? FeedbackTone.good;

  /// Verdict; slow but legible attempts are legible.
  final bool legible;

  /// Known, but written so that it could be missed: an amber tick, neither
  /// right nor wrong.
  final bool untidy;

  /// Tone of the verdict mark and word: problem (✗ "not yet"), good
  /// (✓ "good!") or excellent (✓ with a star, "excellent!").
  final FeedbackTone verdictTone;

  /// At most two short notes, e.g. "start stroke 2 at the top" (problem) or
  /// "easy to read" (good).
  final List<FeedbackNote> hints;

  /// Attempt time ÷ expected time, e.g. 1.4.
  final double? paceRatio;

  /// e.g. "speed comes with practice".
  final String? paceNote;

  /// Tone of the pace ratio and note: quick is excellent, slow is a maybe.
  final FeedbackTone paceTone;

  /// Where the attempt went wrong, marked on the ink, and the model placed
  /// on it (null: nothing to show).
  final InkHighlightView? highlight;

  /// Subtle inline pencil gloss for the rotating sample word played on a
  /// legible single-letter completion (e.g. `بيت · bayt · house`).
  final String? spokenGloss;

  /// No verdict: the learner compares the ink with the model laid over it.
  final bool compare;

  /// Green words before the sentence of a refusal: a step that is right now.
  final FeedbackNote? lead;

  /// What is offered after several refusals (null: nothing).
  final FeedbackHelp? help;

  /// A remark about the script that helps with this fault.
  final Remark? remark;

  /// Of the check before, while the attempt is open again: only its sentence
  /// and its marks, fainter.
  final bool kept;

  /// What of this stays on the page while the learner rewrites: the sentence
  /// and the marks whose strokes are still there. [gone]: the checked strokes
  /// that are not; [empty]: no ink is left, so that no mark has a place. Null:
  /// it asked for nothing.
  AttemptFeedbackView? whileRewriting({Set<int> gone = const {}, bool empty = false}) {
    final say = hints.where((h) => h.tone == FeedbackTone.problem || h.tone == FeedbackTone.maybe).firstOrNull;
    if (say == null || compare || help == FeedbackHelp.letGo) return null;
    final marks = [
      if (!empty)
        for (final m in highlight?.marks ?? const <InkMark>[])
          if (m.tone != FeedbackTone.good && !m.strokes.any(gone.contains)) m,
    ];
    return AttemptFeedbackView(
      legible: legible,
      hints: [say],
      verdictTone: verdictTone,
      untidy: untidy,
      kept: true,
      highlight: marks.isEmpty ? null : highlight!.only(marks),
    );
  }

  /// The model is shown unasked: the answer was not right, or right but for a
  /// big or a small letter.
  bool get showsModel => !kept && (!legible || (highlight?.spelling ?? false));

  AttemptFeedbackView withHighlight(InkHighlightView? h) => AttemptFeedbackView(
    legible: legible,
    hints: hints,
    paceRatio: paceRatio,
    paceNote: paceNote,
    verdictTone: verdictTone,
    paceTone: paceTone,
    highlight: h,
    untidy: untidy,
    spokenGloss: spokenGloss,
    compare: compare,
    lead: lead,
    help: help,
    remark: remark,
    kept: kept,
  );

  AttemptFeedbackView withHints(List<FeedbackNote> notes) => AttemptFeedbackView(
    legible: legible,
    hints: notes,
    paceRatio: paceRatio,
    paceNote: paceNote,
    verdictTone: verdictTone,
    paceTone: paceTone,
    highlight: highlight,
    spokenGloss: spokenGloss,
    untidy: untidy,
    compare: compare,
  );

  AttemptFeedbackView withSpokenGloss(String? gloss) => AttemptFeedbackView(
    legible: legible,
    hints: hints,
    paceRatio: paceRatio,
    paceNote: paceNote,
    verdictTone: verdictTone,
    paceTone: paceTone,
    highlight: highlight,
    spokenGloss: gloss,
    untidy: untidy,
    compare: compare,
    lead: lead,
    help: help,
    remark: remark,
    kept: kept,
  );

  /// The verdict word in the verdict's tone.
  String get verdictWord => switch (verdictTone) {
    _ when compare => 'compare it with the model',
    FeedbackTone.excellent => 'excellent!',
    _ when legible => 'good!',
    FeedbackTone.maybe => 'almost',
    _ => 'not yet',
  };
}

/// A style the target glyph can be shown in, with the learner's vote.
@immutable
class StyleSampleView {
  const StyleSampleView({
    required this.id,
    required this.name,
    required this.sample,
    required this.scriptCode,
    this.fontFamily,
    this.vote,
  });

  final String id;
  final String name;

  /// Text to render in the style (glyph or word).
  final String sample;
  final String scriptCode;

  /// Font family for the style's exemplar (null = [scriptCode]'s default).
  final String? fontFamily;

  /// true = thumbs up, false = thumbs down, null = no vote.
  final bool? vote;
}

/// The two writing slots of a card.
enum PracticeSlot { known, target }

/// A pending automatic check: the check tick's pencil arc fills from
/// [since] over [wait] (practice-session spec, "Check tick as check now").
@immutable
class AutoCheckView {
  const AutoCheckView({required this.since, required this.wait, this.held = false});

  final DateTime since;
  final Duration wait;

  /// A hovering pen holds the check (the arc stops filling).
  final bool held;

  @override
  bool operator ==(Object other) =>
      other is AutoCheckView && other.since == since && other.wait == wait && other.held == held;

  @override
  int get hashCode => Object.hash(since, wait, held);
}

/// Trace-level stroke-order hint: the expected next stroke, highlighted
/// after two strokes in a row matched none (practice-session spec,
/// "Silent while writing").
@immutable
class StrokeHintView {
  const StrokeHintView({required this.glyph, required this.index, required this.median, this.cellSpace = false});

  final String glyph;
  final int index;

  /// The stroke's centreline in the 0..1 reference box.
  final List<Offset> median;

  /// True when [median] is in 0..1 of the full cell (e.g. Hangul) rather than the em square.
  final bool cellSpace;
}

/// Reference strokes of the target glyph for the stroke-order demo:
/// centrelines in a 0..1 box (y down), in writing order.
@immutable
class StrokeDemoView {
  const StrokeDemoView({required this.glyph, required this.strokes, this.cellSpace = false, this.beta = false, this.charStarts = const []});

  /// Index of each character's first stroke (`[0]` for a letter; empty: not
  /// known, read as one character).
  final List<int> charStarts;

  /// The order of the strokes rests on thin evidence.
  final bool beta;

  final String glyph;
  final List<List<Offset>> strokes;

  /// True when [strokes] are in 0..1 of the full cell (e.g. Hangul) rather than the em square.
  final bool cellSpace;
}

/// What the layers of a writing box read (`slot_layers.dart`), on a card and
/// on a scribble.
abstract interface class WritingBoxView implements Listenable {
  /// The help in the writing box. It notifies by itself.
  HintSequence get hint;

  /// Stroke data for the demo animation, when the target glyph has some.
  StrokeDemoView? get demo;

  /// What the checked attempt earned (null: nothing, or not checked).
  RewardView? get reward;

  /// The warm edge around the box is lit.
  bool get fire;
}

abstract interface class PracticeViewModel implements WritingBoxView {
  /// The page of Scribbles, with its own box and its own records (null: none
  /// here).
  ScribbleController? get scribbles;

  /// The page of Practice to open on, and remembering it.
  PracticeLeaf get openLeaf;
  void noteLeaf(PracticeLeaf leaf);

  /// A stored setting by its key in `Profile.settings`, for features with
  /// settings of their own (`scribble.next`, ...). Null: never set.
  Object? setting(String key);
  void setSetting(String key, Object? value);

  bool get cardShown;

  /// "Across languages": the next card is a word of another language that
  /// means the same as this one.
  bool get canGoAcross;
  void goAcross();

  /// What is practised now, and changing it. The open card stays when it was
  /// written on; nothing is graded or lost.
  FocusView get focus;
  void setMode(PracticeMode mode);
  void toggleLanguage(String scriptId);
  void allLanguages();

  /// Ink of a writing slot.
  InkController inkFor(PracticeSlot slot);

  /// The sentence and the marks of the check before, while the attempt is open
  /// again (null: none, or there is a [feedback]).
  AttemptFeedbackView? get keptFeedback;

  /// A remark about the script, on the first card it is true of.
  Remark? get remark;

  /// Starts again with the whole model in the box and its strokes shown.
  void writeOver();

  /// "But I wrote it right!": whether it is offered for the open refusal, and
  /// whether the learner said so. [dispute] keeps the writing on this device
  /// and changes nothing else.
  bool get canDispute;
  bool get disputed;
  void dispute();

  /// True during `coverWriteCompare` once the learner begins writing so
  /// the model hides until checked.
  bool get cwcCovered;

  /// True after the learner taps "hint" on a card whose known-script reference is hidden.
  bool get hintRevealed;

  /// Whether the card offers "I know this" and "not now" (its item is not
  /// acquired yet).
  bool get canSkip;

  /// "I know this": the card becomes one recall. Written legibly, the item
  /// counts as known; otherwise it is learned as usual.
  void claimKnown();

  /// "Not now": another card; this item stays away for the session.
  void notNow();

  /// Whether a tap on the hand tag asks this card in the other hand.
  bool get canSwitchHand;

  /// Asks the open card in the other hand. Nothing is recorded, and what is
  /// already written stays.
  void switchHand();

  /// On a card to read: "I can't read it". Shows the answer.
  void cannotRead();

  /// Reveals the known-script hint for the current card.
  void revealHint();

  /// Cancels any pending auto-advance (e.g. when inspecting model or rating).
  void cancelAutoAdvance();

  /// Plays pronunciation audio for the current target letter/word/dictation.
  void speakPrompt();

  /// Plays pronunciation audio for the current prompt's example word.
  void speakExample();

  /// Active margin gloss triggered by circling/tapping an unfamiliar word in a reading sentence.
  ReadingGlossView? get activeMarginGloss;

  /// Pronounces [word] and opens a compact handwritten margin gloss without leaving the page.
  void lookupReadingWord(String word);

  /// Dismisses the active margin gloss.
  void dismissMarginGloss();

  /// Live snapshot for the Quick Settings sheet.
  QuickSettingsView get quickSettings;

  void setTtsMuted(bool value);
  void setAutoSpeakWords(bool value);
  void setLetterAudioMode(LetterAudioMode mode);
  void setSpeechRate(SpeechRateOption rate);
  void setAutoAdvance(bool value);
  void setAutoCheck(bool value);
  void setCheckPace(CheckPaceOption pace);
  void setTouchWriting(bool value);
  void setCalligraphyFeedback(bool value);
  void setWritingSize(WritingSize size);
  void setPen(PenSettings pen);

  /// What the learner last wrote with on this device (null: not yet seen):
  /// a finger is [InputClass.coarse], a stylus or mouse [InputClass.fine].
  InputClass? get observedInput;

  /// Grading in progress.
  bool get busy;

  /// A pending automatic check (null: none pending).
  AutoCheckView? get autoCheck;

  /// The trace-level stroke-order hint, when one is shown.
  StrokeHintView? get strokeHint;

  /// The learner's thumbs on the graded attempt (null = none).
  bool? get rating;
  void rate(bool? up);

  /// The current card, or null when the session is over / not started.
  PromptCardView? get card;

  /// Feedback on the last submitted attempt for [card], if any.
  AttemptFeedbackView? get feedback;

  /// Cards done / planned in this session (for the page footer tally).
  int get done;
  int get planned;

  /// Grades what is written in the slots (the ink module provides it).
  void submit();

  /// Moves to the next card.
  void next();

  /// Votes on how the target glyph looks in a style (thumbs up/down).
  void vote(String styleId, bool? up);

  /// Non-null at the end of a round: the page offers "another round".
  RoundEndView? get roundEnd;

  /// Starts the next round (never "nothing due": there is always more).
  void anotherRound();

  /// Wipe this attempt without changing the card or awarding a grade.
  void resetInk();

  /// [resetInk], and the grey shape is in the box to write over: help, as
  /// when the eye shows the whole model.
  void startOverShape();

  /// Styles of the current target script.
  List<StyleSampleView> get styles;

  /// The run's first page: its settings.
  RunSettingsView get runSettings;

  /// The run so far.
  RunOverviewView get runOverview;

  /// Starts the run over (a new session: round 1, an empty tally). Only
  /// called after "start over" was crossed out *and* "yes, really" ticked.
  /// Progress (learned letters, reviews) is kept.
  void restartRun();

  /// Whether the current card is on screen; while it is not, an automatic
  /// check waits (the card keeps its ink).
  void setCardShown(bool shown);
}

// --------------------------------------------------------------- languages

/// One row of the languages table.
@immutable
class LanguageRow {
  const LanguageRow({
    required this.tag,
    required this.ownName,
    required this.name,
    required this.scriptCode,
    this.direction = TextDirection.ltr,
    this.understood = false,
    this.learning = false,
    this.canUnderstand = true,
    this.beta = false,
    this.note,
  });

  /// BCP 47 tag ('en', 'zh-Hans').
  final String tag;

  /// The language's name in itself ("Русский", "简体中文").
  final String ownName;

  /// Its name in the first language the learner understands.
  final String name;

  /// Script of [ownName], ISO 15924.
  final String scriptCode;
  final TextDirection direction;
  final bool understood;
  final bool learning;

  /// Whether "I understand" can be ticked here; [note] says why not.
  final bool canUnderstand;

  /// Not yet checked by somebody who writes the language.
  final bool beta;
  final String? note;
}

@immutable
class InterestOption {
  const InterestOption({required this.id, required this.label, required this.selected, this.hobby = false});

  final String id;
  final String label;
  final bool selected;
  final bool hobby;
}

abstract interface class LanguagesViewModel implements Listenable {
  /// The table "I understand | Language | I'm learning", in a fixed order.
  List<LanguageRow> get rows;

  /// Topic domains (generic and hobby) that a language being learned has.
  List<InterestOption> get interests;

  /// Which topics exist so far in some languages only (null: none).
  String? get topicsNote;

  /// Explanations come in the languages understood. One always stays ticked.
  void setUnderstood(String tag, bool on);

  /// Unticking pauses the language: its progress is kept.
  void setLearning(String tag, bool on);

  /// Ticks "I'm learning" on every language not understood yet.
  void learnAllLanguages();
  void selectAllTopics();
  void setInterest(String id, bool selected);
}

// --------------------------------------------------------------- alphabets

/// Mastery states (mastery-pacing spec). [unseen] = not introduced yet.
enum MasteryState { unseen, learning, acquired, mastered, fluent }

@immutable
class GlyphCellView {
  const GlyphCellView({required this.id, required this.glyph, required this.state, this.label});

  final String id;
  final String glyph;
  final MasteryState state;

  /// Transliteration under the cell, e.g. "b".
  final String? label;
}

@immutable
class ScriptSummaryView {
  const ScriptSummaryView({
    required this.scriptCode,
    required this.id,
    required this.name,
    required this.nativeName,
    this.direction = TextDirection.ltr,
    this.beta = false,
  });

  final bool beta;

  /// Target key ('ru', 'ar', 'zh-Hans', 'ja-hira', ...).
  final String id;
  final String scriptCode;
  final String name;
  final String nativeName;
  final TextDirection direction;
}

@immutable
class GlyphDetailView {
  const GlyphDetailView({
    required this.id,
    required this.glyph,
    required this.scriptId,
    required this.scriptCode,
    required this.name,
    required this.translit,
    this.ipa,
    this.forms = const {},
    this.examples = const [],
    this.note,
    required this.state,
  });

  final String id;
  final String glyph;
  final String scriptId;
  final String scriptCode;
  final String name;
  final String translit;
  final String? ipa;
  final Map<String, String> forms;
  final List<String> examples;
  final String? note;
  final MasteryState state;
}

abstract interface class AlphabetsViewModel implements Listenable {
  /// Scripts the learner is learning.
  List<ScriptSummaryView> get scripts;

  /// The script whose page is open.
  String get selectedId;
  void select(String id);

  /// Glyphs of the selected script, in teaching order.
  List<GlyphCellView> get glyphs;

  /// Currently tapped/inspected glyph detail (null: none open).
  GlyphDetailView? get selectedGlyph;
  void inspectGlyph(String? itemId);
  void speakInspectedGlyph();
  void practiceInspectedGlyph();

  /// Styles of the selected script with the learner's votes.
  List<StyleSampleView> get styles;
  void vote(String styleId, bool? up);

  /// The two hands of the selected script (null: it is learned in one).
  HandsView? get hands;
  void chooseHands(HandChoice choice);
}

/// A script's two hands, and which of them the cards show.
@immutable
class HandsView {
  const HandsView({
    required this.first,
    required this.second,
    required this.sample,
    required this.scriptCode,
    required this.firstFont,
    required this.secondFont,
    required this.choice,
    required this.known,
    required this.total,
  });

  final String first, second, sample, scriptCode, firstFont, secondFont;
  final HandChoice choice;

  /// Letters known in the second hand, of [total].
  final int known, total;
}

// ---------------------------------------------------------------- progress

@immutable
class ScriptProgressView {
  const ScriptProgressView({required this.name, required this.counts, required this.total});

  final String name;

  /// Items per state (unseen not needed).
  final Map<MasteryState, int> counts;
  final int total;
}

@immutable
class TierView {
  const TierView({required this.number, required this.name, required this.unlocked, required this.done, this.hint});

  final int number;
  final String name;
  final bool unlocked;
  final bool done;

  /// For locked tiers: what unlocks it, e.g. "50% of your speed".
  final String? hint;
}

/// A quality of the learner's writing at its best (`nf-ink-and-bling` D8).
@immutable
class BestQualityView {
  const BestQualityView({required this.feature, required this.value});

  /// A `QualityFeature`, or "match" or "order".
  final String feature;

  /// 0..1 (null: this pen does not measure it).
  final double? value;
}

abstract interface class ProgressViewModel implements Listenable {
  /// For the thermometer, in its order (empty: nothing measured yet).
  List<BestQualityView> get bestQualities;

  List<ScriptProgressView> get scripts;

  /// Tier map of the selected target script.
  List<TierView> get tiers;
  String get tierScriptName;

  /// Practice days so far (tally marks).
  int get sessions;

  /// Accuracy and speed of the tier script's recent recalls (null: none).
  FluencyView? get fluency;
}

/// Accuracy and speed shown separately, with proficiency as the headline
/// (practice-session spec, "Proficiency display").
@immutable
class FluencyView {
  const FluencyView({
    required this.accuracy,
    required this.speed,
    required this.proficiency,
    required this.lettersPerMinute,
    required this.relative,
    required this.speedCounts,
  });

  /// Mean accuracy A, 0..1.
  final double accuracy;

  /// Median speed score S, 0..1 (null: no timed attempts yet).
  final double? speed;

  /// Mean proficiency P, 0..1.
  final double proficiency;

  /// Correct letters per minute.
  final double lettersPerMinute;

  /// Share of the learner's baseline speed.
  final double relative;

  /// False when accuracy is below 85% (speed is not credited).
  final bool speedCounts;
}

// ---------------------------------------------------------------- settings

/// Checking pace choices (waits × 0.7 / 1.0 / 1.5).
enum CheckPaceOption { quick, normal, patient }

@immutable
class Attribution {
  const Attribution({required this.work, required this.author, required this.licence});

  final String work;
  final String author;
  final String licence;
}

abstract interface class SettingsViewModel implements Listenable {
  /// See [PracticeViewModel.setting].
  Object? setting(String key);
  void setSetting(String key, Object? value);

  /// The profile is a child's.
  bool get childProfile;

  /// The tracks being learned ('arab', 'latn-es', ...).
  List<String> get learnedTracks;

  /// Accept finger/touch writing (not just a stylus).
  bool get touchWriting;
  set touchWriting(bool v);

  /// Optional calligraphy feedback (does not affect mastery).
  bool get calligraphyFeedback;
  set calligraphyFeedback(bool v);

  /// Grade automatically when a letter looks finished.
  bool get autoCheck;
  set autoCheck(bool v);

  /// How long automatic checks wait.
  CheckPaceOption get checkPace;
  set checkPace(CheckPaceOption v);

  /// The learner's pace, found out as they write, e.g. "38 letters/min".
  String get baseline;

  /// Strictly local-only personal-hand prototype adaptation.
  bool get localAdaptation;
  set localAdaptation(bool v);

  /// True on Web when `beforeinstallprompt` has fired and the PWA can be installed.
  bool get canInstallPwa;

  /// Triggers the browser's PWA install prompt.
  Future<void> installPwa();

  /// Writing the learner said was right all the same, the newest first: on
  /// this device only.
  List<BenchRecord> get disputes;
  void removeDispute(BenchRecord r);

  /// Gives all of it to the learner as a file on this device (false: it could
  /// not). Nothing is sent.
  Future<bool> saveDisputes();

  /// Margin note when nothing is stored (IndexedDB unavailable).
  String? get storageNote;

  /// Erases all local data. Only called after the learner crossed the
  /// item out *and* ticked "yes, really".
  void eraseAll();

  List<Attribution> get attributions;

  /// Names of the languages the author reads natively, and of the others,
  /// whose texts no native reader has checked.
  List<String> get authorLanguageNames;
  List<String> get betaLanguageNames;
}
