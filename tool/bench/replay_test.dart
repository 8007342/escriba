/// Grades recordings of the pen bench again and prints what comes out
/// (docs/pen-bench.md). Run it with `tool/bench/replay.sh`.
library;

import 'dart:io';
import 'dart:math' as math;

import 'package:escriba/app/adapters.dart' show LookalikeIndex;
import 'package:escriba/app/script_info.dart' show installScriptFonts;
import 'package:escriba/bench/bench_file.dart';
import 'package:escriba/bench/bench_reader.dart';
import 'package:escriba/bench/bench_tasks.dart';
import 'package:escriba/content/catalog.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/helpers.dart' show loadScriptFonts, loadUiFonts;
import '../uji/print_words.dart' show Slip, askedFor;

typedef _Row = ({BenchRecord r, String file, BenchReading now, Map<Slip, String> wrong});

String _pct(Iterable<String> answers, String a) =>
    answers.isEmpty ? '    -' : (100 * answers.where((x) => x == a).length / answers.length).toStringAsFixed(0).padLeft(4);

void main() {
  final files = [
    for (final p in const String.fromEnvironment('PEN_FILES').split(':'))
      if (p.isNotEmpty) File(p),
  ];

  testWidgets('the recordings, read again', skip: files.isEmpty, (tester) async {
    await tester.runAsync(() async {
      await loadUiFonts();
      await loadScriptFonts();
      installScriptFonts();
      final catalog = await Catalog.load((f) => File('assets/content/$f').readAsString());
      final s = await benchServices(catalog);
      await s.handFontsLoaded();
      final alphabet = LookalikeIndex(catalog).alphabetOf;
      final rows = <_Row>[];
      final out = StringBuffer();
      for (final f in files) {
        final file = BenchFile.parse(f.readAsStringSync()), name = f.uri.pathSegments.last;
        final d = file.device;
        int mid(List<num> v) => v.isEmpty ? 0 : (v..sort())[v.length ~/ 2].round();
        out
          ..writeln('\n$name: ${file.records.length} things, app ${d['app']}')
          ..writeln('  ${d['userAgent']}')
          ..writeln('  screen ${d['screen']} at ${d['pixelRatio']}, secure ${d['secure']}; '
              'pen ${{for (final r in file.records) ...?r.input['pointerTypes'] as List?}.join(' ')}, '
              '${mid([for (final r in file.records) ?r.input['samplesPerSecond'] as num?])} points a second, '
              'pressure in ${file.records.where((r) => r.input['pressureVaries'] == true).length}, '
              'tilt in ${file.records.where((r) => r.input['hasTilt'] == true).length}');
        for (final (i, r) in file.records.indexed) {
          if (r.said == null || !r.strokes.any((k) => !k.cancelled)) continue;
          // The right ones are also taken for words they are not.
          final wrong = <Slip, String>{};
          if (r.said == Said.right && r.isWord) {
            final words = [for (final t in [...shortList, ...longList]) if (t.track == r.track && t.text.length > 1) t.text];
            for (final MapEntry(key: slip, value: asked) in askedFor(r.asked, words, alphabet(r.track), math.Random(i)).entries) {
              if (slip != Slip.right) wrong[slip] = answerOf((await readBench(s, r, as: asked)).a);
            }
          }
          rows.add((r: r, file: name, now: await readBench(s, r), wrong: wrong));
        }
      }

      out.writeln('\nasked        said   then    now     reads         size  cost worst ahead  dist  outl  seen as     hand');
      for (final x in rows) {
        final a = x.now.a, m = a.measures;
        String n(String k, [int d = 2]) => (m[k] is num ? (m[k]! as num).toStringAsFixed(d) : '').padLeft(5);
        final then = '${x.r.result['answer'] ?? '-'}', now = answerOf(a);
        out.writeln('${x.r.asked.padRight(12)} ${x.r.said!.name.padRight(6)} ${then.padRight(7)} ${now.padRight(7)}${then == now ? ' ' : '*'}'
            '${'${m['nearest'] ?? ''}'.padRight(13)} ${n('size')} ${n('cost')} ${n('worst', 1)} ${n('margin')} ${n('distance')} ${n('outline')}  '
            '${x.now.estimate.completeness.name.padRight(11)} ${a.otherHand ?? ''}');
      }

      out.writeln('\nin %            n | right: accepted unsure refused (then accepted) | wrong, accepted | taken for: ${Slip.values.skip(1).map((e) => e.name).join(' ')}');
      void line(String name, bool Function(_Row) f) {
        final some = rows.where(f), right = some.where((x) => x.r.said == Said.right);
        if (some.isEmpty) return;
        final now = [for (final x in right) answerOf(x.now.a)];
        out.writeln('${name.padRight(14)} ${'${some.length}'.padLeft(3)} | ${_pct(now, 'right')} ${_pct(now, 'unsure')} ${_pct(now, 'wrong')}  '
            '(${_pct([for (final x in right) '${x.r.result['answer']}'], 'right')}) | '
            '${_pct([for (final x in some) if (x.r.said == Said.wrong) answerOf(x.now.a)], 'right')} | '
            '${[for (final s in Slip.values.skip(1)) _pct([for (final x in right) ?x.wrong[s]], 'right')].join(' ')}');
      }

      double size(_Row x) => (x.now.a.measures['size'] as num?)?.toDouble() ?? 1;
      line('all', (x) => true);
      line('words', (x) => x.r.isWord);
      line('  Spanish', (x) => x.r.isWord && x.r.track == 'latn-es');
      line('  English', (x) => x.r.isWord && x.r.track == 'latn-en');
      line('  with marks', (x) => x.r.isWord && RegExp('[ñáéíóúü¿¡]').hasMatch(x.r.asked));
      int lifts(_Row x) => x.r.strokes.where((k) => !k.cancelled).length;
      line('  print', (x) => x.r.isWord && lifts(x) >= 0.8 * x.r.asked.length);
      line('  run on', (x) => x.r.isWord && lifts(x) < 0.8 * x.r.asked.length);
      line('letters', (x) => !x.r.isWord);
      line('under half', (x) => size(x) < 0.5);
      line('half to 80%', (x) => size(x) >= 0.5 && size(x) < 0.8);
      line('80% and more', (x) => size(x) >= 0.8);
      if (files.length > 1) {
        for (final f in files) {
          line(f.uri.pathSegments.last.replaceAll(RegExp(r'^escriba-pen-|-\d{4}-.*$'), ''), (x) => x.file == f.uri.pathSegments.last);
        }
      }
      File(const String.fromEnvironment('PEN_OUT')).writeAsStringSync('$out');
    });
  }, timeout: const Timeout(Duration(minutes: 20)));
}
