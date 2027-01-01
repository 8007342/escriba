import 'assessment.dart';
import 'config.dart';
import 'geometry/geometry.dart';
import 'input.dart';
import 'latin_judge.dart';
import 'preference.dart';
import 'quality.dart';
import 'ref_strokes.dart';
import 'reference_mask.dart';
import 'stage0.dart';
import 'stroke_order.dart';
import 'style_profile.dart';

/// The pure-Dart grading pipeline over pre-rendered reference masks:
/// stage 0 (legibility) → stroke order (when reference strokes exist) →
/// stage 1 (quality) → stage 2 (preference). Stages 1 and 2 run only on
/// legible attempts and can never change the legibility verdict.
///
/// A single Latin letter gets its verdict from [LatinJudge] instead of stage 0
/// when `latin` is given (`nf-latin-letters`); stage 0 still says where the ink
/// departs from the model. `forms` are the letter in the other models, for a
/// right letter that does not fit the target.
class GradingPipeline {
  const GradingPipeline({this.config = const GradingConfig()});

  final GradingConfig config;

  Assessment run({
    required List<GradingStroke> strokes,
    required GradingFrame frame,
    required ReferenceMask target,
    List<ReferenceMask> confusables = const [],
    List<ReferenceMask> competitors = const [],
    StyleProfile? profile,
    RefGlyph? reference,
    PreferenceModel? preference,
    LatinJudge? latin,
    List<ReferenceMask> forms = const [],
  }) {
    final style = profile ?? StyleProfile.defaultFor('latn');
    final hasRef = reference != null && reference.strokes.isNotEmpty;
    // A learner who follows the stroke-order demo writes the reference
    // strokes' shape, which the style font can differ from: both count.
    final alternates = hasRef
        ? [
            ReferenceMask.fromStrokes(
              target.glyph,
              [for (final s in reference.strokes) s.median],
              frame,
              strokeWidth: target.strokeWidth,
              cellSpace: reference.isCellSpace,
            ),
          ]
        : const <ReferenceMask>[];
    final s0 = Stage0Verifier(config).assess(
      strokes,
      frame,
      target,
      confusables,
      script: style.script,
      alternates: alternates,
      competitors: competitors,
      requireDots: hasRef ? false : null,
    );
    if (latin != null && !s0.feedbackKeys.contains(FeedbackKeys.tooLittleInk)) {
      final verdict = latin.judge(
        [for (final s in strokes) [for (final p in s.points) P2(p.x, p.y)]],
        target.glyph,
        competitors: [for (final c in confusables) c.glyph, for (final c in competitors) c.glyph],
      );
      if (verdict != null) return _latin(verdict, s0, strokes, frame, [target, ...forms], style, preference);
    }
    final order = (hasRef && strokes.isNotEmpty) ? StrokeOrderMatcher(config.strokeOrder).match(strokes, frame, reference) : null;
    final flagged = order == null
        ? const <int>[]
        : [
            for (var i = 0; i < order.strokeMatches.length; i++)
              if (order.directionErrors.contains(i) || order.strokeMatches[i]?.isMatch != true) i,
          ];
    if (!s0.legible) {
      return order == null ? s0 : s0.copyWith(order: order, highlight: s0.highlight.withStrokes(flagged));
    }

    final quality = const QualityScorer().score(strokes, frame, target, style);
    final (pref, beauty) = _beauty(quality, preference);
    final feedback = <String>[
      ...?(order == null ? null : StrokeOrderMatcher.feedbackFor(order)),
      ...s0.feedbackKeys,
      ...quality.feedbackKeys,
    ];
    final unique = <String>{...feedback}.take(config.maxFeedback).toList();
    return s0.copyWith(
      feedbackKeys: unique,
      order: order,
      quality: quality,
      preference: pref,
      beauty: beauty,
      highlight: flagged.isEmpty ? null : s0.highlight.withStrokes(flagged),
    );
  }

  (double?, double) _beauty(QualityResult quality, PreferenceModel? preference) {
    final pref = preference?.probability(quality.scores);
    final a = config.preferenceBlend.clamp(0.0, 1.0);
    return (pref, pref == null ? quality.beauty : (1 - a) * quality.beauty + a * pref);
  }

  /// Whether a Latin letter that [s0] compared with the model shown was drawn
  /// after it, closely enough to need no other judge.
  static bool copiesModel(Assessment s0) => s0.legible && s0.scores.match >= LatinJudgeConfig.copied;

  /// The assessment of a Latin letter with [verdict]. [s0] is stage 0 against
  /// the first of [models], the one the learner saw: its marks are kept.
  Assessment _latin(
    LetterVerdict verdict,
    Assessment s0,
    List<GradingStroke> strokes,
    GradingFrame frame,
    List<ReferenceMask> models,
    StyleProfile style,
    PreferenceModel? preference,
  ) {
    final measures = <String, Object>{...s0.measures, 'distance': verdict.distance, 'copies': s0.scores.match, 'nearest': ?verdict.looksLike};
    if (!verdict.right && !copiesModel(s0)) {
      final keys = [
        if (verdict.looksLike != null) FeedbackKeys.confusable,
        for (final k in s0.legible ? const <String>[] : s0.feedbackKeys)
          if (k != FeedbackKeys.confusable) k,
      ];
      return Assessment(
        legible: false,
        scores: s0.scores,
        feedbackKeys: keys.isEmpty ? const [FeedbackKeys.shape] : keys.take(config.maxFeedback).toList(),
        confusedWith: verdict.looksLike,
        confusableMatches: s0.confusableMatches,
        highlight: s0.highlight,
        judge: 'elastic',
        measures: measures,
      );
    }
    final nearer = verdict.right ? verdict.looksLike : null;
    // The model it is written after: the one shown, else another it fits.
    Assessment? fit;
    var form = models.first;
    for (final m in models) {
      if (m.isEmpty) continue;
      final a = Stage0Verifier(config).assess(strokes, frame, m, const [], script: style.script);
      if (a.legible && (fit == null || !identical(form, models.first) && a.scores.match > fit.scores.match)) {
        fit = a;
        form = m;
        if (identical(m, models.first)) break;
      }
    }
    final ownShape = fit == null;
    final quality = const QualityScorer().score(strokes, frame, form, style, ownShape: ownShape);
    final (pref, beauty) = _beauty(quality, preference);
    final size = quality.scores[QualityFeature.size] ?? 0;
    return Assessment(
      legible: true,
      scores: fit?.scores ??
          Stage0Scores(
            shape: verdict.closeness,
            proportion: size,
            position: s0.scores.position,
            coverage: s0.scores.coverage,
            extraInk: s0.scores.extraInk,
            iou: s0.scores.iou,
          ),
      feedbackKeys: <String>{...?fit?.feedbackKeys, ...quality.feedbackKeys}.take(config.maxFeedback).toList(),
      confusedWith: nearer,
      confusableMatches: s0.confusableMatches,
      quality: quality,
      preference: pref,
      beauty: beauty,
      highlight: s0.highlight,
      judge: 'elastic',
      ownShape: ownShape,
      measures: measures,
    );
  }
}
