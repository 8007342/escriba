/// Where the numbers of `WordConfig` come from:
///
///     dart run tool/uji/words.dart ujipenchars2.txt places|nets|write
///     dart run tool/uji/words.dart ujipenchars2.txt [words a language]
///
/// `places` prints the heights of the letters, `nets` trains five nets, each
/// without a fifth of the writers, `write` writes the files of the app and
/// the held-out capitals; with a number it prints the table the limits are
/// read off (it needs `nets`, and the word lists `tracks_test.dart` writes).
///
/// Only the 40 writers of the templates are read, each judged without their
/// own letters. The 20 held-out writers are for `print_words_test.dart` alone.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'package:escriba/grading/elastic.dart';
import 'package:escriba/grading/geometry/geometry.dart';
import 'package:escriba/grading/latin_judge.dart';
import 'package:escriba/grading/latin_marks.dart';
import 'package:escriba/grading/latin_word.dart';
import 'package:escriba/grading/letter_net.dart';

import 'import.dart' show inksOf;
import 'print_words.dart';
import 'train.dart';
import 'uji.dart';

/// The letters of the second file: capitals, signs in words, and letters that
/// are neither a to z nor one of them with a mark.
const more = "ABCDEFGHIJKLMNOPQRSTUVWXYZ'-đßœæ";

Map<String, List<ElasticInk>> moreInksOf(Iterable<UjiSample> samples) {
  final out = {for (final r in more.runes) String.fromCharCode(r): <ElasticInk>[]};
  for (final s in [...samples, ...composed(samples)]) {
    if (out[s.char] case final all? when s.session == 1 || !'ABCDEFGHIJKLMNOPQRSTUVWXYZ'.contains(s.char)) all.add(prepareElastic(s.strokes)!);
  }
  return out;
}

/// Top and bottom of each letter over the line in heights of an x, with how
/// much people differ once each has a line and a size of their own.
Map<String, List<double>> placesOf(Iterable<UjiSample> samples) {
  final seen = <(String, int), Map<String, (double, double)>>{};
  for (final s in [...samples, ...composed(samples)]) {
    var ink = s.strokes, char = s.char;
    if (char == 'i') {
      ink = splitMark(ink)?.body ?? ink;
      char = LatinJudge.dotless;
    }
    if (char == 'j') ink = splitMark(ink)?.body ?? ink;
    if (!'abcdefghjklmnopqrstuvwxyz${LatinJudge.dotless}$more'.contains(char)) continue;
    final b = Bounds.of(ink.expand((l) => l))!;
    (seen[(s.writer, s.session)] ??= {})[char] = ((12.7 - b.minY) / 5.2, (12.7 - b.maxY) / 5.2);
  }
  final mean = <String, (double, double)>{};
  double middle(List<double> v) => (v..sort())[v.length ~/ 2];
  final chars = {for (final s in seen.values) ...s.keys};
  final own = {for (final k in seen.keys) k: (1.0, 0.0)};
  final off = <String, List<List<double>>>{};
  for (var again = 0; again < 6; again++) {
    for (final c in chars) {
      List<double> of(double Function((double, double)) f) => [
        for (final e in seen.entries)
          if (e.value[c] case final v?) (f(v) - own[e.key]!.$2) / own[e.key]!.$1,
      ];
      mean[c] = (middle(of((v) => v.$1)), middle(of((v) => v.$2)));
    }
    for (final e in seen.entries) {
      var n = 0.0, sx = 0.0, sy = 0.0, xx = 0.0, xy = 0.0;
      for (final l in e.value.entries.where((l) => l.key.toLowerCase() == l.key && !"'-".contains(l.key))) {
        for (final (x, y) in [(mean[l.key]!.$1, l.value.$1), (mean[l.key]!.$2, l.value.$2)]) {
          n++;
          sx += x;
          sy += y;
          xx += x * x;
          xy += x * y;
        }
      }
      final k = (n * xy - sx * sy) / (n * xx - sx * sx);
      own[e.key] = (k, (sy - k * sx) / n);
    }
  }
  for (final e in seen.entries) {
    for (final l in e.value.entries) {
      final (k, y) = own[e.key]!;
      ((off[l.key] ??= [[], []])[0]).add((l.value.$1 - y) / k - mean[l.key]!.$1);
      off[l.key]![1].add((l.value.$2 - y) / k - mean[l.key]!.$2);
    }
  }
  // Uneven letters of a word come on top of what one box shows.
  double spread(List<double> v) => math.sqrt(math.pow(1.48 * middle([for (final x in v) x.abs()]), 2) + 0.07 * 0.07);
  return {for (final c in chars.toList()..sort()) c: [mean[c]!.$1, spread(off[c]![0]), mean[c]!.$2, spread(off[c]![1])]};
}

typedef Row = ({String writer, String track, String written, Slip slip, bool twice, String asked, int touching, WordVerdict? v, int micros});

/// Writes [each] words of every track in [tracks] by every one of [hands] and
/// asks for them and their slips.
List<Row> rowsOf(LatinWordJudge judge, String writer, Hand hand, Map<String, ({List<String> words, List<String> letters})> tracks, int each, int seed) {
  final r = math.Random(seed);
  final out = <Row>[];
  for (final MapEntry(key: track, value: (:words, :letters)) in tracks.entries) {
    // As many short words as long ones.
    final by = <int, List<String>>{};
    for (final w in words) {
      (by[w.length] ??= []).add(w);
    }
    final lengths = by.keys.toList()..sort();
    for (var n = 0, tries = 0; n < each && tries < 20 * each; tries++) {
      final some = by[lengths[r.nextInt(lengths.length)]]!, word = some[r.nextInt(some.length)];
      final ink = printWord(word, writer, hand, r);
      if (ink == null) continue;
      n++;
      void ask(PrintWord ink, String asked, Slip slip, {bool twice = false}) {
        final clock = Stopwatch()..start();
        final v = judge.judge(ink.strokes, asked, alphabet: letters);
        out.add((writer: writer, track: track, written: ink.word, slip: slip, twice: twice, asked: asked, touching: ink.touching, v: v, micros: clock.elapsedMicroseconds));
      }

      for (final e in askedFor(word, words, letters, r).entries) {
        ask(ink, e.value, e.key);
      }
      final again = printWord(doubled(word, r), writer, hand, r);
      if (again != null) ask(again, word, Slip.doubled, twice: true);
    }
  }
  return out;
}

String table(List<Row> rows) {
  String pct(Iterable<Row> of, bool Function(WordAnswer?) f) {
    final n = of.length;
    return n == 0 ? '    -' : (100 * of.where((r) => f(r.v?.answer)).length / n).toStringAsFixed(1).padLeft(5);
  }

  final out = StringBuffer('letters     n | right unsure refused | alike random dropped doubled accent another accepted\n');
  void line(String name, List<Row> of) {
    Iterable<Row> slip(Slip s) => of.where((r) => r.slip == s);
    bool yes(WordAnswer? a) => a == WordAnswer.right;
    out.writeln('${name.padRight(8)}${slip(Slip.right).length.toString().padLeft(5)} | ${pct(slip(Slip.right), yes)} ${pct(slip(Slip.right), (a) => a == WordAnswer.unsure)}  ${pct(slip(Slip.right), (a) => a == WordAnswer.wrong || a == null)}  | '
        '${[for (final s in Slip.values.skip(1)) pct(slip(s), yes)].join('  ')}');
  }

  for (var n = 2; n <= 10; n++) {
    line('$n', [for (final r in rows) if (r.written.length - (r.twice ? 1 : 0) == n) r]);
  }
  line('all', rows);
  line('lifted', [for (final r in rows) if (r.touching == 0) r]);
  line('touching', [for (final r in rows) if (r.touching > 0) r]);
  for (final t in {for (final r in rows) r.track}) {
    line(t, [for (final r in rows) if (r.track == t) r]);
  }
  final times = [for (final r in rows) r.micros]..sort();
  out.writeln('ms a verdict: median ${(times[times.length ~/ 2] / 1000).toStringAsFixed(1)}, 95% ${(times[times.length * 95 ~/ 100] / 1000).toStringAsFixed(1)}, most ${(times.last / 1000).toStringAsFixed(1)}');
  return out.toString();
}

/// The words of `build/tracks.json` (word lists of the app) the limits may be
/// chosen on: not Spanish or French, and of English every other word.
Map<String, ({List<String> words, List<String> letters})> choosing() {
  final all = jsonDecode(File('build/tracks.json').readAsStringSync()) as Map;
  return {
    for (final t in ['en', 'it', 'pt', 'ro', 'hr'])
      t: (
        words: [for (final (i, w) in (all[t]['words'] as List).cast<String>().indexed) if ((t != 'en' || i.isEven) && !w.contains(' ')) w, if (t == 'it' || t == 'en') ..._long],
        letters: (all[t]['letters'] as List).cast<String>(),
      ),
  };
}

const _long = ['calendar', 'elephant', 'mountain', 'umbrella', 'breakfast', 'chocolate', 'telephone', 'butterfly', 'strawberry', 'basketball', 'helicopter', 'watermelon', "don't", 'Straße', 'groß', 'Zucker'];

Future<void> main(List<String> args) async {
  final samples = [for (final s in readUji(args[0])) if (!s.heldOut) s];
  if (args.contains('places')) {
    final places = placesOf(samples);
    places.forEach((c, v) => stdout.writeln('    ${jsonEncode(c).replaceAll('"', c == "'" ? '"' : "'")}: (${v.map((x) => x.toStringAsFixed(2)).join(', ')}),'));
    return;
  }
  if (args.contains('write')) {
    File('assets/grading/latn-uji-words.bin').writeAsBytesSync(LatinJudge.encode(moreInksOf(samples)));
    File('assets/grading/latn-net.bin').writeAsBytesSync(train(samples).encode());
    // Held out: capitals and signs, and what letters are put together from.
    final held = [
      for (final s in readUji(args[0]))
        if (s.heldOut && s.char.length == 1 && "ABCDEFGHIJKLMNOPQRSTUVWXYZ'-3(".contains(s.char))
          jsonEncode({
            'char': s.char,
            'writer': s.writer,
            'session': s.session,
            'strokes': [
              for (final l in s.strokes)
                [for (final (i, p) in l.indexed) if (i.isEven || i == l.length - 1) ...[(p.x * 100).round(), (p.y * 100).round()]],
            ],
          }),
    ];
    File('test/grading/data/uji/held_out_more.json').writeAsStringSync('[\n${held.join(',\n')}\n]\n');
    return;
  }
  if (args.contains('nets')) {
    // Five nets, each trained without a fifth of the writers.
    final writers = {for (final s in samples) s.writer}.toList();
    Directory('build/nets').createSync(recursive: true);
    await Future.wait([
      for (var f = 0; f < 5; f++)
        Isolate.run(() {
          final net = train([for (final s in samples) if (writers.indexOf(s.writer) % 5 != f) s]);
          File('build/nets/$f.bin').writeAsBytesSync(net.encode());
        }),
    ]);
    return;
  }
  final each = args.length > 1 ? int.parse(args[1]) : 4;
  final writers = {for (final s in samples) s.writer}.toList();
  final rows = <Row>[];
  const side = 10;
  final path = args[0];
  for (var i = 0; i < writers.length; i += side) {
    for (final r in await Future.wait([for (final (k, w) in writers.skip(i).take(side).indexed) _run(path, w, each, i + k)])) {
      rows.addAll(r);
    }
  }
  stdout.writeln(table(rows));
  if (args.length > 2) {
    File(args[2]).writeAsStringSync([
      for (final r in rows) [r.writer, r.track, r.written, r.slip.name, r.asked, r.touching, r.v?.answer.name, r.v?.cost.toStringAsFixed(3), r.v?.worst.toStringAsFixed(3), r.v?.margin.toStringAsFixed(3), r.v?.nearest, r.micros].join('\t'),
    ].join('\n'));
  }
}

Future<List<Row>> _run(String path, String writer, int each, int seed) => Isolate.run(() {
  final samples = [for (final s in readUji(path)) if (!s.heldOut) s];
  final others = [for (final s in samples) if (s.writer != writer) s];
  LatinJudge judge(Map<String, List<ElasticInk>> inks) => LatinJudge.parse(LatinJudge.encode(inks).buffer.asByteData());
  final words = LatinWordJudge(judge(inksOf(others)), judge(moreInksOf(others)), LetterNet.parse(File('build/nets/${seed % 5}.bin').readAsBytesSync().buffer.asByteData()));
  return rowsOf(words, writer, handsOf([for (final s in samples) if (s.writer == writer) s])[writer]!, choosing(), each, 1000 + seed);
});
