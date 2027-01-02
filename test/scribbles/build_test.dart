import 'dart:convert';
import 'dart:io';

import 'package:escriba/scribbles/library.dart';
import 'package:flutter_test/flutter_test.dart';

import 'scribble_helpers.dart';

const _content = 'docs/research/scribbles/content', _library = 'docs/research/scribbles/library';

/// `tool/scribbles/build.lua`: what it lets pass and what it leaves out.
void main() {
  ProcessResult build(List<String> args) => Process.runSync('lua', ['tool/scribbles/build.lua', ...args]);
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('scribbles'));
  tearDown(() => dir.deleteSync(recursive: true));

  final base =
      jsonDecode(
            File('$_content/en.jsonl').readAsLinesSync().firstWhere((l) => l.contains('"en.people_family.2"')),
          )
          as Map<String, Object?>
        ..remove('gaps');

  /// Runs the build on English sentences [lines] and gives its report.
  String report(List<Object?> lines, {String? library, List<String> more = const []}) {
    final content = Directory('${dir.path}/content')..createSync();
    File('$_content/concepts.json').copySync('${content.path}/concepts.json');
    File('$_content/words-en.jsonl').copySync('${content.path}/words-en.jsonl');
    File('${content.path}/en.jsonl').writeAsStringSync(lines.map((l) => l is String ? l : jsonEncode(l)).join('\n'));
    final out = Directory('${dir.path}/out')..createSync();
    File('assets/scribbles/templates.json').copySync('${out.path}/templates.json');
    File('assets/content/domains.json').copySync('${dir.path}/domains.json');
    final r = build([
      ...['--content', content.path, '--library', library ?? _library, '--out', out.path],
      ...['--domains', '${dir.path}/domains.json', '--ids', '${dir.path}/ids', ...more],
    ]);
    return '${r.exitCode}\n${r.stdout}${r.stderr}';
  }

  test('what ships is what the writers and the artist last gave', () {
    final r = build(['--check']);
    expect(r.exitCode, 0, reason: 'run: lua tool/scribbles/build.lua\n${r.stdout}${r.stderr}');
  });

  test('a bad sentence is left out and named, a good one passes', () {
    final bad = <String, Map<String, Object?>>{
      '0 blanks': {'text': 'No gap here. He is my brother.'},
      '2 blanks': {'text': 'He {} my {}!'},
      'the answer is empty': {'answer': ''},
      "'cars' is not known": {'topics': ['people_family', 'cars']},
      "the kind 'rant'": {'kind': 'rant'},
      "the mood 'sad'": {'mood': 'sad'},
      'the level is not': {'level': 6},
      'the gloss has no fr': {'gloss': {'es': 'Hola'}},
      '2 to 5 context words': {'words': [(base['words']! as List).first]},
      'no related sentence': {'related': null},
      'the related sentence gives': {
        'related': {'text': 'Your uncle is here.', 'es': 'a', 'fr': 'b'},
      },
      "the text gives 'uncle'": {'text': 'Uncle Bob is my {}!'},
      "the title gives 'uncle'": {'title': 'My uncle'},
      "is not taught": {'item': 'people_family.astronaut'},
      "is not written 'uncle'": {'item': 'latin.s'},
      'both drawn and avoided': {
        'draw': {'tags': ['cat'], 'avoid': ['cat']},
      },
      'not in the fonts of the page: 猫': {'title': '猫'},
      'beta must be false': {'beta': true},
      'a fact without check': {'kind': 'fact', 'check': null},
      'a single letter is asked for': {'blank': 'letter'},
      'the gap is not a whole word': {'text': 'He is my half-un{}.', 'answer': 'cle'},
      'the id is used twice': {'id': 'en.people_family.2'},
      'the id is not en.people_family': {'id': 'en.food.99'},
    };
    var n = 100;
    final text = report([
      base,
      for (final e in bad.values) {...base, 'id': 'en.people_family.${n++}', ...e},
      '{broken',
    ]);
    expect(text, startsWith('0\n'), reason: 'one bad line does not stop a release');
    for (final e in bad.keys) {
      expect(text, contains(e));
    }
    expect(text, contains('not a JSON object'));
    expect(text, contains('left out (${bad.length + 1})'));
    expect(report([{...base, 'level': 9}], more: ['--strict']), startsWith('1\n'));
  });

  test('further gaps and further files keep every number', () {
    final gaps = {...base, 'gaps': [{'id': 'b', 'answer': 'father'}]};
    final text = '${base['text']}'.replaceFirst('{}', '${base['answer']}');
    final word = RegExp(r'\p{L}{4,}', unicode: true).allMatches(text).map((m) => m[0]!).firstWhere((w) => w != base['answer']);
    gaps['gaps'] = [{'id': 'b', 'answer': word, 'level': 3}];
    Map<String, Object?> at(int n, [Map<String, Object?> more = const {}]) => {...gaps, 'id': 'en.people_family.$n', ...more};
    String ids(String name) => File('${dir.path}/ids/$name.txt').readAsStringSync();
    report([for (var i = 1; i <= 45; i++) at(i)]);
    expect(ids('en.gaps').split('\n').take(2), ['en.people_family.1b', 'en.people_family.2b']);
    final before = (ids('en'), ids('en.gaps'));
    File('${dir.path}/content/en.more.jsonl').writeAsStringSync([at(101), at(3), at(50)].map(jsonEncode).join('\n'));
    final r = report([at(46), for (var i = 1; i <= 45; i++) at(i)]);
    expect(r, contains('the id is used twice, also in en.jsonl'));
    expect(r, contains('the ids of a further file begin at .101'));
    expect(ids('en'), '${before.$1}en.people_family.46\nen.people_family.101\n');
    expect(ids('en.gaps'), '${before.$2}en.people_family.46b\nen.people_family.101b\n');
    for (final (bad, why) in [
      ({'id': 'b', 'answer': 'zebra'}, 'does not stand in the text'),
      ({'id': 'a', 'answer': word}, 'is not named b to z'),
      ({'id': 'b', 'answer': word.substring(1)}, 'does not stand in the text as a whole word'),
      ({'id': 'b', 'answer': '${base['answer']}'}, 'is the first one again'),
    ]) {
      expect(report([at(47, {'gaps': [bad]})]), contains(why));
    }
    // A released number that moved stops the build.
    File('${dir.path}/ids/released.txt').writeAsStringSync('en 2 12345\n');
    expect(report([at(1)]), startsWith('2\n'));
  });

  test('a drawing of the answer is ruled out by itself', () {
    final cat = {
      ...base,
      'id': 'en.animals.1', 'topics': ['animals'], 'answer': 'cat', 'item': 'animals.cat', //
      'text': 'It says meow. It is a {}.', 'draw': {'tags': ['box', 'duck'], 'avoid': <String>[]},
    };
    // Enough of them for the language to be written.
    report([for (var i = 1; i <= 45; i++) {...cat, 'id': 'en.animals.$i'}]);
    final row = ((jsonDecode(File('${dir.path}/out/en.json').readAsStringSync()) as Map)['sentences'] as List).first as List;
    final library = loadShippedLibrary();
    final avoid = (row.last as List).cast<String>().toSet();
    expect(avoid, contains('cat'));
    for (final a in library.art.where((a) => a.id.contains('cat') && a.role == 'main')) {
      expect(a.shows(avoid), isTrue, reason: a.id);
    }
  });

  test('a drawing that cannot be read is left out and named', () {
    final lib = Directory('${dir.path}/library')..createSync();
    final art = <Map<String, Object?>>[];
    void add(String id, String svg, [Map<String, Object?> more = const {}]) {
      File('${lib.path}/$id.svg').writeAsStringSync('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 50">$svg</svg>');
      art.add({'id': id, 'file': '$id.svg', 'tags': ['box'], 'licence': 'GPL-3.0-only', 'source': 'test', ...more});
    }

    add('good', '<path d="M0 0L100 0L100 50Z"/>');
    add('words', '<text x="1" y="2">hi</text>');
    add('photo', '<image href="x.png"/>');
    add('untagged', '<path d="M0 0L9 9"/>', {'tags': <String>[]});
    add('unlicensed', '<path d="M0 0L9 9"/>', {'licence': null});
    File('${lib.path}/art.json').writeAsStringSync(jsonEncode({'art': art}));
    final text = report([base], library: lib.path);
    expect(text, contains('drawings: 1, '));
    for (final id in ['words', 'photo', 'untagged', 'unlicensed']) {
      expect(text, contains('drawing $id'));
    }
    expect(text, allOf(contains('text'), contains('no tags'), contains('no licence')));
    final packed = ScribbleLibrary.parse(
      art: File('${dir.path}/out/art.json').readAsStringSync(),
      templates: readScribbles('templates.json'),
      lines: File('${dir.path}/out/art.bin').readAsBytesSync(),
    );
    final a = packed.art.single;
    expect(a.aspect, 2);
    final b = packed.layers('good').single.path.getBounds();
    expect((b.width / a.width, b.height / a.height), (1, 1));
  });
}
