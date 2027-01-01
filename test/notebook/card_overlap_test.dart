// Nothing on a practice card overlaps, leaves the page or is cut off
// (r2-card D3): everything painted on the open pages is measured, over
// screens, text sizes, scripts, long contents, stages, hands and sizes.
//   --dart-define=CARD_ALL=true runs every combination (some minutes).
//   --dart-define=CARD_FAULTS=true prints every fault instead of the first.
import 'dart:math' as math;

import 'package:escriba/app/practice_controller.dart';
import 'package:escriba/app/script_info.dart';
import 'package:escriba/app/services.dart' show SettingKeys;
import 'package:escriba/app/view_models.dart';
import 'package:escriba/ink/model.dart' show InkPointerKind, InkSample;
import 'package:escriba/learning/learning.dart' as learning;
import 'package:escriba/notebook/pages/practice_page.dart';
import 'package:escriba/notebook_ui/notebook_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../app/app_helpers.dart';
import '../helpers.dart' show finishFlip, loadScriptFonts, loadUiFonts;

/// Screens with the safe areas iPads and phones have there (left, top, right,
/// bottom).
const screens = [
  // As the iPad simulator gives them.
  (Size(1180, 820), EdgeInsets.only(top: 10, bottom: 20)),
  (Size(820, 1180), EdgeInsets.only(top: 32, bottom: 20)),
  (Size(1194, 834), EdgeInsets.only(top: 24, bottom: 20)),
  (Size(834, 1194), EdgeInsets.only(top: 24, bottom: 20)),
  (Size(1024, 1366), EdgeInsets.only(top: 24, bottom: 20)),
  (Size(1366, 1024), EdgeInsets.only(top: 24, bottom: 20)),
  (Size(1080, 810), EdgeInsets.only(top: 20)),
  // The site in Safari, below the address bar.
  (Size(1180, 746), EdgeInsets.only(bottom: 20)),
  (Size(820, 1106), EdgeInsets.only(bottom: 20)),
  // Half a screen and a third, beside another app.
  (Size(656, 944), EdgeInsets.only(top: 24, bottom: 20)),
  (Size(590, 820), EdgeInsets.only(top: 24, bottom: 20)),
  (Size(375, 820), EdgeInsets.only(top: 24, bottom: 20)),
  (Size(390, 844), EdgeInsets.only(top: 47, bottom: 34)),
];

enum Stage { copy, cover, memory, helped, good, wrong, untidy, compare }


class Painted {
  Painted(this.what, this.rect, {this.text = false, this.tap = false, this.size});
  final String what;
  final Rect rect;
  final bool text, tap;

  /// The size the letters have on the screen.
  final double? size;

  @override
  String toString() => '$what ${rect.left.round()},${rect.top.round()},${rect.right.round()},${rect.bottom.round()}';
}

Rect _global(RenderObject o, Rect r) => MatrixUtils.transformRect(o.getTransformTo(null), r);

/// What is painted under [root], and the texts that are cut off.
(List<Painted>, List<String>) painted(RenderObject root) {
  final out = <Painted>[], cut = <String>[];
  void visit(RenderObject o, Rect clip) {
    if (o is RenderOpacity && o.opacity == 0 || o is RenderAnimatedOpacity && o.opacity.value == 0) return;
    if (o is RenderOffstage && o.offstage) return;
    if (o is RenderClipRect || o is RenderViewportBase) {
      // A long page scrolls: what is below its end is not lost.
      final at = _global(o, Offset.zero & (o as RenderBox).size);
      clip = clip.intersect(at);
    }
    if (o is RenderParagraph) {
      final said = o.text.toPlainText().trim();
      if (said.isNotEmpty) {
        final wide = o.getMaxIntrinsicWidth(double.infinity) > o.size.width + 1;
        if (o.didExceedMaxLines || wide && !o.softWrap) cut.add('"$said" is cut off');
        final size = o.text.style!.fontSize!;
        final k = _global(o, const Rect.fromLTWH(0, 0, 100, 100)).width / 100;
        final tp = TextPainter(
          text: o.text,
          textDirection: o.textDirection,
          textAlign: o.textAlign,
          textScaler: o.textScaler,
          strutStyle: o.strutStyle,
          maxLines: o.maxLines,
        )..layout(minWidth: o.size.width, maxWidth: o.softWrap ? o.size.width : double.infinity);
        final (:up, :down) = arabicReach(said) ?? (up: RegExp('[\\u0900-\\uD7FF]').hasMatch(said) ? 0.86 : 0.74, down: RegExp(r'[gjpqyçфруд,()]').hasMatch(said) ? 0.2 : 0.02);
        final px = o.textScaler.scale(size);
        for (final l in tp.computeLineMetrics()) {
          final g = _global(o, Rect.fromLTRB(l.left, l.baseline - up * px, l.left + l.width, l.baseline + down * px));
          final seen = g.intersect(clip);
          if (seen.width > 0 && seen.height > 0 && g.bottom > clip.bottom + 3) cut.add('"$said" is cut in half by the page\'s end');
          if (seen.width > 0 && seen.height > 0) out.add(Painted('"$said"', seen, text: true, size: px * k));
        }
        tp.dispose();
      }
    }
    o.visitChildren((c) => visit(c, clip));
  }

  visit(root, Rect.largest);
  return (out, cut);
}

void main() {
  const all = bool.fromEnvironment('CARD_ALL'), report = bool.fromEnvironment('CARD_FAULTS');
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
    await testCatalog();
  });

  /// The faults of the card now on the screen.
  List<String> faults(WidgetTester tester, Size screen, EdgeInsets safe) {
    final out = <String>[];
    final spread = find.byKey(const Key('page-right')).evaluate().isNotEmpty;
    for (final id in spread ? ['page-left', 'page-right'] : ['page-single']) {
      final page = find.byKey(Key(id));
      final at = tester.getRect(page);
      if (!Rect.fromLTRB(safe.left, safe.top, screen.width - safe.right, screen.height - safe.bottom).inflate(0.5).contains(at.bottomRight - const Offset(0.1, 0.1))) {
        out.add('$id $at leaves the screen');
      }
      Finder on(Finder f) => find.descendant(of: page, matching: f);
      final (texts, cut) = painted(tester.renderObject(page));
      out.addAll(cut);
      final things = <Painted>[...texts];
      void add(String what, Finder f, {bool tap = false, double less = 0}) {
        for (final e in on(f).evaluate()) {
          final r = tester.getRect(find.byWidget(e.widget));
          if (!r.isEmpty) things.add(Painted(what, r.deflate(less * r.width), tap: tap));
        }
      }

      for (final key in ['practice-check', 'practice-next', 'ink-reset', 'practice-clear-trace', 'practice-hint', 'practice-model', 'ink-bring-back']) {
        add(key, find.byKey(Key(key)), tap: true);
      }
      add('mark', find.byType(PenMark), less: 0.12);
      add('thumb', find.byType(ThumbDoodle), less: 0.08);
      add('swash', find.byKey(const Key('spot-swash')));
      final slot = on(find.byType(PracticeSlotView));
      for (final e in slot.evaluate()) {
        final view = e.widget as PracticeSlotView;
        things.add(Painted('box', view.place.box.shift(tester.getTopLeft(find.byWidget(view)) - view.place.surface.topLeft)));
      }
      // The coloured tabs lie over the page's edge. Those for a left hand
      // only shine through the red margin.

      for (final e in find.byType(MarkerTab).evaluate()) {
        final r = tester.getRect(find.byWidget(e.widget));
        if (r.center.dx > at.right) things.add(Painted('tab', r, tap: true));
      }

      final m = RulesScope.of(tester.element(page.evaluate().isEmpty ? page : on(find.byType(RuledSheet)).first));
      final margin = at.left + m.marginX;
      bool made(Painted a, Painted b) {
        final pair = {a.what, b.what};
        if (pair.contains('swash')) {
          final t = a.what == 'swash' ? b : a;
          return t.text && a.rect.inflate(2).overlaps(t.rect);
        }
        if (pair.containsAll(['mark', 'box']) || pair.containsAll(['"←"', 'box'])) return true;
        if (pair.contains('"beta"')) return true;
        // Parts of one text.
        return a.what == b.what && a.text;
      }

      final strip = on(find.byKey(const Key('feedback')));
      final feedback = strip.evaluate().isEmpty ? null : tester.getRect(strip);
      for (final (i, a) in things.indexed) {
        if (a.what == 'tab') continue;
        if (a.rect.left < at.left - 1 || a.rect.right > at.right + 1 || a.rect.top < at.top - 1 || a.rect.bottom > at.bottom + 1) {
          if (!(id != 'page-right' && a.rect.top > at.bottom - 60)) out.add('$a leaves $id ${at.right.round()},${at.bottom.round()}');
        }
        // How the note is fitted is TeacherNoteStrip's own test.
        final note = feedback != null && feedback.overlaps(a.rect);
        if (a.size != null && a.size! < 8 && !note) out.add('$a is only ${a.size!.toStringAsFixed(1)} px');
        if (a.text && a.rect.left < margin - 2 && a.rect.right > margin + 2) out.add('$a crosses the red margin at ${margin.round()}');
        for (final b in things.skip(i + 1)) {
          final x = a.rect.intersect(b.rect);
          if (x.width > 2 && x.height > 2 && !made(a, b)) out.add('$a lies on $b');
        }
      }
      // The word stays on its own swash.
      final swash = things.where((t) => t.what == 'swash').firstOrNull;
      final spot = on(find.byKey(const Key('write-spot')));
      if (swash != null && spot.evaluate().isNotEmpty) {
        final (words, _) = painted(tester.renderObject(spot));
        for (final t in words.where((t) => t.what != '"write"' && t.what != '"read"')) {
          if (t.rect.left < swash.rect.left - 2 || t.rect.right > swash.rect.right + 2) out.add('$t runs over its swash ${swash.rect}');
        }
      }
    }
    return out.toSet().toList();
  }

  /// The items of a script most likely to be too long.
  List<(String, bool)> longest(PracticeController p, String script) {
    final s = p.s;
    final letters = s.itemsFor(script), words = s.wordsFor(script);
    final items = <(String, bool)>{};
    void pick(List<String> ids, bool word, int Function(String id) length) {
      if (ids.isNotEmpty) items.add((ids.reduce((a, b) => length(b) > length(a) ? b : a), word));
    }

    int len(String? x) => x?.length ?? 0;
    final ids = [for (final i in letters) i.id];
    pick(ids, false, (id) => len([...?s.catalog.item(id)?.names.values].fold<String>('', (a, b) => b.length > a.length ? b : a)));
    pick(ids, false, (id) => len(s.catalog.item(id)?.glyph));
    pick(ids, false, (id) => s.catalog.item(id)!.examples.fold(0, (a, w) => math.max(a, '$w'.length)));
    pick(ids, false, (id) => len(s.catalog.item(id)?.translit));
    pick([for (final w in words) w.item.id], true, (id) => len(s.wordEntry(id)?.text));
    pick([for (final w in words) w.item.id], true, (id) => len(s.wordEntry(id)?.meanings['en']));
    pick([for (final w in words) w.item.id], true, (id) => len(s.wordEntry(id)?.translit));
    return items.toList();
  }

  learning.Assistance levelOf(Stage s) => switch (s) {
    Stage.copy || Stage.wrong => learning.Assistance.copy,
    Stage.cover => learning.Assistance.coverWriteCompare,
    _ => learning.Assistance.recall,
  };

  for (final (scale, bold) in [(1.0, false), (1.0, true), (1.12, false), (1.24, false), (1.35, true)]) {
    testWidgets('text at $scale${bold ? ', bold' : ''}', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      if (bold) {
        tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(boldText: true);
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      }
      final tracks = [for (final t in (await testCatalog()).tracks) t.id];
      final grader = FakeGrader();
      final found = <String, int>{};
      var states = 0;
      final dice = math.Random((scale * 100).round() + const int.fromEnvironment('CARD_SEED'));
      for (final script in tracks) {
        final s = await testServices(grader: grader, profile: calibratedProfile(targets: [script]));
        if (s.targets.isEmpty) continue;
        // Some learners write the letter they know first.
        await s.setSetting(SettingKeys.showKnownSlot, tracks.indexOf(script) % 4 == 3);
        final p = (await pumpReal(tester, screens.first.$1, s)).practice as PracticeController..setAutoAdvance(false);
        for (final (id, word) in longest(p, script)) {
          for (final (screen, safe) in screens) {
            for (final stage in Stage.values) {
              if (!all && dice.nextInt(20) != 0) continue;
              for (final (hand, size) in all
                  ? [for (final h in [false, true]) for (final w in WritingSize.values) (h, w)]
                  : [(dice.nextBool(), WritingSize.values[dice.nextInt(4)])]) {
                states++;
                tester.view
                  ..physicalSize = screen
                  ..padding = FakeViewPadding(left: safe.left, top: safe.top, right: safe.right, bottom: safe.bottom);
                p
                  ..setPen(PenSettings(leftHanded: hand))
                  ..setWritingSize(size);
                final second = ScriptInfo.of(script).secondHand?.id;
                final kind = dice.nextInt(8);
                final key = word ? s.wordEntry(id)!.item.stateKey : s.itemsFor(script).firstWhere((i) => i.id == id).stateKey;
                s.saveState(learning.ItemState(key: key, progress: learning.MasteryProgress(state: kind.isEven ? learning.MasteryState.mastered : learning.MasteryState.learning)));
                p.present(learning.Card(
                  itemId: id,
                  script: script,
                  assistance: levelOf(stage),
                  isNew: false,
                  isReview: false,
                  isWord: word,
                  facet: learning.CardFacet.values[dice.nextInt(learning.CardFacet.values.length)],
                  purpose: kind == 1 ? learning.CardPurpose.claim : learning.CardPurpose.ladder,
                  hand: kind == 2 || kind == 3 ? second : null,
                  reads: kind == 4 ? second : null,
                ));
                await tester.pump(const Duration(milliseconds: 20));
                await tester.pump(const Duration(milliseconds: 200));
                if (stage == Stage.helped) p.hint.tap();
                if (stage.index >= Stage.good.index) {
                  grader
                    ..legible = stage == Stage.good || stage == Stage.untidy
                    ..judge = stage == Stage.compare ? 'eye' : null
                    ..feedbackKeys = ['grading.baseline', 'grading.shape'];
                  final slot = find.byKey(const Key('slot-target')).evaluate().isEmpty ? const Key('slot-target-rtl') : const Key('slot-target');
                  await writeStroke(tester, strokeIn(tester, slot), start: Duration.zero, ms: 100);
                  await p.submitAttempt();
                }
                for (var i = 0; i < 3; i++) {
                  await tester.pump(const Duration(milliseconds: 150));
                }
                final where = '$script $id ${stage.name} $screen${hand ? ' left' : ''} ${size.name}';
                final error = tester.takeException();
                final wrong = [if (error != null) '$error'.split('\n').first, ...faults(tester, screen, safe)];
                // Turned while it lies open.
                if (wrong.isEmpty && states % 4 == 0) {
                  tester.view.physicalSize = screen.flipped;
                  await tester.pump();
                  await tester.pump(const Duration(milliseconds: 300));
                  wrong.addAll([for (final f in faults(tester, screen.flipped, safe)) if (screen.shortestSide >= 500) 'turned: $f']);
                }
                for (final w in wrong) {
                  final kind = w.replaceAll(RegExp(r'-?\d+(\.\d+)?'), '').replaceAll(RegExp('"[^"]*"'), 'T');
                  if (report && (found[kind] ?? 0) < 6) debugPrint('$where: $w');
                  found[kind] = (found[kind] ?? 0) + 1;
                }
                if (!report) expect(wrong, isEmpty, reason: where);
              }
            }
          }
        }
        await tester.pumpWidget(const SizedBox());
        s.dispose();
      }
      if (report) {
        debugPrint('$states states');
        for (final e in (found.entries.toList()..sort((a, b) => b.value - a.value))) {
          debugPrint('${e.value} × ${e.key}');
        }
      }
      expect(states, greaterThan(400));
    }, timeout: const Timeout(Duration(minutes: 30)));
  }

  testWidgets('after rubbing out, and back from another tab', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['arab', 'cyrl']));
    final p = (await pumpReal(tester, screens.first.$1, s)).practice as PracticeController
      ..setAutoAdvance(false)
      ..setAutoCheck(false);
    final ink = p.inkFor(PracticeSlot.target);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final scale in [1.0, 1.35]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      for (final (screen, safe) in screens) {
        for (final left in [false, true]) {
          for (final (script, word) in [('arab', true), ('cyrl', false)]) {
            tester.view
              ..physicalSize = screen
              ..padding = FakeViewPadding(left: safe.left, top: safe.top, right: safe.right, bottom: safe.bottom);
            p
              ..setPen(PenSettings(leftHanded: left))
              ..present(learning.Card(
                itemId: word ? s.wordsFor(script).first.item.id : s.itemsFor(script).first.id,
                script: script,
                assistance: learning.Assistance.recall,
                isNew: false,
                isReview: false,
                isWord: word,
              ));
            await tester.pump(const Duration(milliseconds: 300));
            final f = ink.frame!;
            void stroke(List<Offset> at, int t) {
              for (final (i, q) in at.indexed) {
                final sample = InkSample(x: f.centerX + q.dx * f.unit, y: f.baselineY + q.dy * f.unit, tMicros: t + i * 20000);
                i == 0 ? ink.beginStroke(InkPointerKind.pen, sample) : ink.addSample(sample);
              }
              ink.endStroke();
            }

            stroke(const [Offset(-0.2, -0.3), Offset(0, -0.3), Offset(0.2, -0.3)], 0);
            stroke([for (var i = 0; i <= 24; i++) Offset(-0.15 + i * 0.012, (i ~/ 2).isEven ? -0.55 : -0.05)], 1000000);
            await tester.pump(const Duration(milliseconds: 300));
            final where = '$script $screen $scale${left ? ' left' : ''}';
            expect(find.byKey(const Key('ink-bring-back')), findsOneWidget, reason: where);
            expect(faults(tester, screen, safe), isEmpty, reason: '$where, rubbed out');
            for (final tab in ['tab-settings', 'tab-practice']) {
              await tester.tap(find.byKey(Key(tab)));
              await finishFlip(tester);
            }
            await tester.pump(const Duration(milliseconds: 300));
            expect(tester.takeException(), isNull, reason: where);
            expect(faults(tester, screen, safe), isEmpty, reason: '$where, back from another tab');
          }
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });

  testWidgets('strips, word families and scenes', (tester) async {
    final s = await testServices(profile: calibratedProfile(targets: const ['arab', 'cyrl']));
    final p = (await pumpReal(tester, screens.first.$1, s)).practice as PracticeController..setAutoAdvance(false);
    final enrichment = s.catalog.enrichment;
    final cards = <String, VoidCallback>{
      'strip': () => p.presentFluencyStrip('cyrl', const ['ж', 'щ', 'ю', 'ф', 'ж']),
      for (final (i, l) in enrichment.morphLines.indexed) 'morph $i': () => p.presentMorphLine(l, stepIndex: l.words.length - 1),
      for (final (i, c) in enrichment.clozeScenes.indexed) 'scene $i': () => p.presentClozeScene(c),
    };
    for (final scale in [1.0, 1.12, 1.24, 1.35]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final (screen, safe) in screens) {
        tester.view
          ..physicalSize = screen
          ..padding = FakeViewPadding(left: safe.left, top: safe.top, right: safe.right, bottom: safe.bottom);
        for (final MapEntry(key: name, value: show) in cards.entries) {
          show();
          await tester.pump(const Duration(milliseconds: 20));
          await tester.pump(const Duration(milliseconds: 200));
          final error = tester.takeException();
          // These left pages are longer than a low window and scroll.
          final wrong = [
            if (error != null) '$error'.split('\n').first,
            ...faults(tester, screen, safe).where((f) => !f.endsWith("cut in half by the page's end")),
          ];
          if (report) {
            for (final w in wrong) {
              debugPrint('$name $screen $scale: $w');
            }
          } else {
            expect(wrong, isEmpty, reason: '$name $screen $scale');
          }
        }
      }
    }
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
