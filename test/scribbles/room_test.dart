// No drawing on a button, and a box that holds its longest word: every
// sentence at every step, on the papers of the app, with many seeds.
// SCRIBBLE_SEEDS=12 looks at more looks of each.
import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/case_reason.dart' show caseCue;
import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/other_answers.dart';
import 'package:escriba/scribbles/doodles.dart';
import 'package:escriba/scribbles/labels.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:escriba/scribbles/mulberry.dart';
import 'package:escriba/scribbles/scribble_config.dart';
import 'package:escriba/scribbles/spec.dart';
import 'package:escriba/scribbles/steps.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers.dart' show loadScriptFonts, loadUiFonts;
import 'scribble_helpers.dart';

const _seeds = int.fromEnvironment('SCRIBBLE_SEEDS', defaultValue: 1);

int signs(String t) => t.replaceAll(RegExp('[\u0591-\u05C7\u064B-\u065F]'), '').runes.length;

/// How much of its height a character must have at least; where the paper has
/// no more, nearly all of a line.
double least(String lang, String text, ScribblePage page, double height) {
  final each = switch (lang) { 'ja' || 'ko' => 0.6, 'ar' => 0.23, _ => 0.27 };
  final w = page.size.width, line = math.min(w * ScribbleConfig.boxWidest, w * (0.96 - ScribbleConfig.edge) - page.margin - page.rail.width);
  return signs(text) < 2 ? 0 : math.min(each * signs(text) * height, line * 0.6);
}

void main() {
  final library = loadShippedLibrary();
  setUpAll(() async {
    await loadUiFonts();
    await loadScriptFonts();
  });

  /// As the page of the app asks for it.
  ScribblePage paper(String name, {required String lang, Size cue = Size.zero, bool left = false, bool apart = false, List<String> also = const []}) {
    final b = testPage(name, left: left);
    return ScribblePage(
      b.size,
      margin: b.margin,
      leastBox: b.leastBox,
      leftHanded: left,
      rail: b.rail,
      keepOut: b.keepOut,
      lines: ScribbleConfig.mostLines,
      apart: apart,
      above: LabelRoom(name == 'portrait' ? 18 : 13, sounds: const {'ar', 'he', 'ja', 'ko'}.contains(lang)).above,
      foot: 44,
      floor: name == 'portrait' ? 0 : name == 'side' ? 16 : 12,
      under: b.size.height * 0.1,
      spare: name == 'ipad' ? 0.06 : 0.16,
      pictures: true,
      also: also,
      cue: cue,
    );
  }

  for (final lang in scribbleLangs) {
    test('$lang: buttons are free, and every box holds its longest word', () {
      final listed = File('assets/scribbles/$lang.also.json');
      final others = listed.existsSync() ? OtherAnswers.parse(listed.readAsStringSync()) : const OtherAnswers();
      final wrong = <String>[];
      var pages = 0, plain = 0, plainPhone = 0, side = 0;
      for (final (i, s) in withSteps(loadShippedSentences(lang), const ['en', 'es']).indexed) {
        // The phone has the least room, so it is always among them.
        for (var n = 0; n < 2 * _seeds; n++) {
            final name = n.isOdd ? 'phone' : const ['ipad', 'portrait', 'side'][(i + n ~/ 2) % 3];
            final apart = (i + n ~/ 2).isOdd;
            // Another word that is right too: a listed one, or one longer than the one asked for.
            final real = [for (final o in others.of(s)) o.text];
            final also = real.isNotEmpty ? real : (i + n) % 3 == 0 && s.task == ScribbleTask.word ? [s.answer + s.answer.substring(0, (s.answer.length / 2.5).ceil())] : const <String>[];
            final page = paper(name, lang: lang, cue: caseCue(s.answer) == null || s.isWhole ? Size.zero : const Size(118, 15), left: (i ~/ 2 + n) % 3 == 0, apart: apart, also: also);
            final bare = compose(s, library, page, hash32([i, n]));
            final spec = sprinkle(bare, s, library, page: page);
            final what = '${s.id} $name ${spec.template}';
            if (name != 'side') pages++;
            if (spec.template == 'plain' && name != 'side') plain++;
            if (spec.template == 'plain' && name == 'phone') plainPhone++;
            final b = spec.buttons!;
            if (!(Offset.zero & page.size).inflate(1).contains(b.bounds.topLeft) || !(Offset.zero & page.size).inflate(1).contains(b.bounds.bottomRight)) wrong.add('$what: buttons off the paper');
            for (final x in spec.parts) {
              if ((x is SpecDrawing || x is SpecInk) && b.hits(x.place)) wrong.add('$what: ${x.toJson().take(2)} on the buttons');
              if (x is SpecText && b.grow(-4).hits(x.place.grow(-0.5, -x.place.size.height * 0.16))) wrong.add('$what: "${x.text}" on the buttons');
            }
            if (spec.cue case final q?) {
              for (final x in spec.parts) {
                if (x is! SpecSketch && q.grow(-1).hits(x is SpecText ? x.place.grow(-0.5, -x.place.size.height * 0.16) : x.place)) wrong.add('$what: ${x.toJson().take(2)} on the word about capitals');
              }
              if (!(Offset.zero & page.size).contains(q.bounds.bottomRight)) wrong.add('$what: the word about capitals off the paper');
            } else if (!page.cue.isEmpty && name != 'side') {
              wrong.add('$what: no place for the word about capitals');
            }
            if (math.max(b.bounds.bottom, spec.foot?.bounds.bottom ?? 0) > page.size.height - page.floor + 0.5) wrong.add('$what: a button on the floor');
            // A phone on its side: a page for every sentence, the buttons free
            // and off the floor; a long text may lie under the corner.
            if (name == 'side') {
              side++;
              continue;
            }
            for (final k in page.keepOut) {
              if (b.hits(Turned.rect(k))) wrong.add('$what: buttons under the corner');
            }
            for (final c in spec.cells.isEmpty ? [(place: spec.box, text: also.fold(s.answer, (a, b) => b.length > a.length ? b : a))] : spec.cells) {
              final must = least(lang, c.text, page, math.max(page.size.width * ScribbleConfig.boxHeight, page.leastBox)) * (spec.stacked ? 0.6 : 1);
              if (c.place.size.width < must - 0.5) wrong.add('$what: ${c.place.size.width.round()} of ${must.round()} for "${c.text}"');
            }
          }
        }
      // ignore: avoid_print
      print('$lang: $pages pages, $plain plain, $plainPhone of them on the phone; $side on its side');
      expect(wrong, isEmpty, reason: '${wrong.length} of $pages:\n${wrong.take(20).join('\n')}');
      expect(plain / pages, lessThan(0.13));
    });
  }
}
