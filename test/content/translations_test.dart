// What the check of our translations found, kept found (tool/i18n). No model
// is asked here: a person decided, and this holds what was decided.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

typedef Meaning = ({String en, String es, String fr, String at});

void main() {
  final all = <Meaning>[];
  void walk(Object? v, String at) {
    if (v is List) {
      for (final e in v) {
        walk(e, at);
      }
    } else if (v is Map) {
      if (v['en'] is String && v['es'] is String && v['fr'] is String) {
        all.add((en: v['en'], es: v['es'], fr: v['fr'], at: '$at ${v['en']}'));
      }
      for (final e in v.values) {
        walk(e, v['id'] is String ? '$at ${v['id']}' : at);
      }
    }
  }

  setUpAll(() {
    for (final f in Directory('assets/content').listSync(recursive: true).whereType<File>()) {
      if (f.path.endsWith('.json')) walk(jsonDecode(f.readAsStringSync()), f.uri.pathSegments.last);
    }
  });

  test('a word with two senses says which one is meant', () {
    // The word alone, and how it is written when it has a note.
    const es = {'cometa', 'plazo', 'sobre'};
    const fr = {'délai', 'son', 'tableau', 'mars', 'Mars', 'lettre', 'fille', 'pièce', 'carte'};
    const en = {'wave', 'cell', 'match', 'stitch', 'file', 'bank'};
    expect(all.length, greaterThan(1000));
    for (final m in all) {
      expect(es, isNot(contains(m.es)), reason: m.at);
      expect(fr, isNot(contains(m.fr)), reason: m.at);
      expect(en, isNot(contains(m.en)), reason: m.at);
    }
  });

  test('mistakes that were corrected stay corrected', () {
    for (final m in all) {
      expect(m.es, isNot(contains('madrugada')), reason: m.at);
      expect(m.es, isNot('caracola'), reason: m.at);
      if (m.en.startsWith('morning')) expect(m.es, startsWith('mañana'), reason: m.at);
      if (m.en == 'daytime') expect(m.es, isNot('de día'), reason: m.at);
    }
  });

  test('no word that is harmless in one country and rude in another', () {
    // Spanish: coger, concha alone, capullo, ... French: chatte, gosse.
    final es = RegExp(r'(?<![\p{L}])(cog(er|e|es|en|emos|ido|ida|ió|í)|coj(o|a|as|an)|conchas?(?! de mar)|capullos?|pollas?|pijas?|cajetas?|pinches?|culos?|mierda|coños?|vergas?)(?![\p{L}])', unicode: true, caseSensitive: false);
    final fr = RegExp(r'(?<![\p{L}])(chattes?|gosses?|merde|foufounes?)(?![\p{L}])', unicode: true, caseSensitive: false);
    for (final m in all) {
      expect(es.stringMatch(m.es), isNull, reason: m.at);
      expect(fr.stringMatch(m.fr), isNull, reason: m.at);
    }
    for (final f in Directory('assets/scribbles').listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      final own = name.startsWith('es.');
      // Each file as its lines: a sentence with all that explains it. Korean
      // romanized ("pija", pizza) is no Spanish.
      if (!name.endsWith('.json') || name == 'ko.json') continue;
      for (final line in f.readAsLinesSync()) {
        if (own || name.endsWith('.es.json') || name.split('.').length == 2) {
          expect(es.stringMatch(line), isNull, reason: '$name: $line');
        }
        if (!name.startsWith('es.en')) expect(fr.stringMatch(line), isNull, reason: '$name: $line');
      }
    }
  });

  test('a note keeps to one pair of brackets behind the word', () {
    for (final m in all) {
      for (final s in [m.en, m.es, m.fr]) {
        expect('('.allMatches(s).length, ')'.allMatches(s).length, reason: '${m.at}: $s');
        expect(s.trim(), s, reason: m.at);
        expect(s, isNot(contains('  ')), reason: m.at);
      }
    }
  });
}
