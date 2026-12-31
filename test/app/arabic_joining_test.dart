import 'dart:io';

import 'package:escriba/app/adapters.dart';
import 'package:escriba/app/arabic_joining.dart';
import 'package:escriba/content/catalog.dart';
import 'package:escriba/learning/learning.dart';
import 'package:escriba/notebook/pages/practice_page.dart' show piecesSpan;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../learning/deck_pacing_test.dart' show practise;

void main() {
  late Catalog cat;
  setUpAll(() async => cat = await Catalog.load((f) => File('assets/content/$f').readAsString()));

  test('pieces break after the letters that never join forward', () {
    expect(arabicPieces('بيت'), ['بيت']);
    expect(arabicPieces('باب'), ['با', 'ب']);
    expect(arabicPieces('ورد'), ['و', 'ر', 'د']);
    expect(arabicPieces('ماء'), ['ما', 'ء']);
    expect(arabicPieces('قوس قزح'), ['قو', 'س', 'قز', 'ح']);
  });

  test('the breaks agree with the letters\' own data', () {
    for (final it in cat.itemsForScript('arab')) {
      if (it.glyph.runes.length != 1 || it.glyph == 'ى') continue;
      final joins = it.extra['connectsLeft'] == true;
      expect(arabicPieces('${it.glyph}ب').length, joins ? 1 : 2, reason: it.id);
    }
  });

  test('joined forms list only what a letter card has not taught', () {
    expect(arabicJoinedForms('ورد'), isEmpty);
    expect(arabicJoinedForms('باب'), {'ب:i', 'ا:f'});
    expect(arabicJoinedForms('بيت'), {'ب:i', 'ي:m', 'ت:f'});
  });

  test('every Arabic letter and word gets short hints that fit two lines', () {
    final letters = learningItemsFor(cat, 'arab');
    final texts = [
      for (final i in letters) cat.item(i.id)!.glyph,
      for (final w in wordEntriesFor(cat, 'arab', letters)) w.text,
    ];
    for (final t in texts) {
      final trace = arabicMovementHint(t, first: true), copy = arabicMovementHint(t, first: false);
      if (t.runes.length > 1) expect([trace, copy], everyElement(isNotNull), reason: t);
      for (final h in [?trace, ?copy]) {
        expect(h.length, lessThanOrEqualTo(90), reason: '$t: $h');
        // A digit or the line's end right after Arabic would be reordered.
        expect(h, isNot(matches(RegExp(r'[\u0621-\u06D3][^a-zA-Z\u0621-\u06D3]*([0-9]|$)'))), reason: h);
      }
    }
    expect(arabicMovementHint('باب', first: true), '2 pieces: the pen lifts after ا here, dots come last');
    expect(arabicMovementHint('بيت', first: false), contains('bumps'));
    expect(arabicMovementHint('дом', first: true), isNull);
  });

  test('a word model changes ink exactly where the pen lifts', () {
    const s = TextStyle(fontSize: 20);
    expect(piecesSpan('بيت', s).children, isNull);
    final span = piecesSpan('باب', s);
    expect(span.toPlainText(), 'باب');
    expect([for (final c in span.children!) c.toPlainText()], ['با', 'ب']);
    expect(piecesSpan('二十', s).children, isNull);
  });

  test('the path: a joined word within 20 cards, new shapes traced first', () {
    final run = practise(cat, 'arab', config: const PacingConfig(asksNewScripts: false, silentProbeAfter: 1000));
    final words = run.where((c) => c.card.isWord).toList();
    final first = run.indexWhere((c) => c.card.isWord);
    expect(first, lessThan(20));
    expect(arabicJoinedForms(run[first].text), isNotEmpty);
    final seen = <String>{}, met = <String>{};
    for (final w in words) {
      final forms = arabicJoinedForms(w.text);
      if (met.add(w.text) && !seen.containsAll(forms)) {
        // Early on every unseen shape is traced; a proven writer may skip it.
        if (met.length <= 5) expect(w.card.assistance, Assistance.trace, reason: w.text);
      }
      seen.addAll(forms);
    }
    expect(run.indexWhere((c) => arabicPieces(c.text).length == 1 && c.text.runes.length >= 3), lessThan(45));
    // The commonest short words are not left for the end any more: four days
    // of 60 cards, one in four a word while letters are left.
    met.addAll([for (final c in practise(cat, 'arab', config: const PacingConfig(asksNewScripts: false, silentProbeAfter: 1000), rounds: 8)) if (c.card.isWord) c.text]);
    expect(met.intersection({'أب', 'أم', 'أنا', 'ليل', 'لا'}), hasLength(greaterThanOrEqualTo(3)), reason: '$met');
  });
}
