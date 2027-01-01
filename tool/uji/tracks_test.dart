/// Writes the app's word lists and alphabets for `words.dart`:
///
///     flutter test --no-pub tool/uji/tracks_test.dart
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../test/grading/word_harness.dart';

void main() => test('word lists of the Latin tracks', () async {
  final catalog = await WordBench.loadCatalog();
  File('build/tracks.json')
    ..createSync(recursive: true)
    ..writeAsStringSync(jsonEncode({
      for (final t in ['en', 'it', 'pt', 'ro', 'hr'])
        if (WordBench(catalog, 'latn-$t') case final b) t: {'words': b.words, 'letters': b.letters},
    }));
});
