import 'dart:io';

import 'package:escriba/scribbles/compose.dart';
import 'package:escriba/scribbles/library.dart';
import 'package:escriba/scribbles/model.dart';
import 'package:flutter/widgets.dart';

const scribbleLangs = ['en', 'es', 'fr', 'ar', 'ja', 'he', 'ko'];

String readScribbles(String name) => File('assets/scribbles/$name').readAsStringSync();

/// The library and the sentences as they ship.
ScribbleLibrary loadShippedLibrary() => ScribbleLibrary.parse(
  art: readScribbles('art.json'),
  templates: readScribbles('templates.json'),
  lines: File('assets/scribbles/art.bin').readAsBytesSync(),
);

List<ScribbleSentence> loadShippedSentences(String lang) => parseSentences(readScribbles('$lang.json'));

/// The help in the language [within], by the number of the sentence.
Map<int, ScribbleHelp> loadShippedHelp(String lang, String within) => parseHelp(readScribbles('$lang.$within.json'), loadShippedSentences(lang));

/// The pages a scribble is laid out on, with what the app keeps for itself.
ScribblePage testPage(String name, {bool left = false}) => switch (name) {
  'ipad' => ScribblePage(const Size(524, 748), margin: 74, leastBox: 96, leftHanded: left, rail: const Size(44, 132), keepOut: const [Rect.fromLTWH(416, 684, 108, 64)]),
  'portrait' => ScribblePage(const Size(730, 990), margin: 80, leastBox: 96, leftHanded: left, rail: const Size(44, 132), keepOut: const [Rect.fromLTWH(622, 926, 108, 64)]),
  // A phone on its side.
  'side' => ScribblePage(const Size(367, 254), margin: 57, leastBox: 96, leftHanded: left, rail: const Size(44, 132), keepOut: const [Rect.fromLTWH(261, 208, 106, 46)]),
  'phone' => ScribblePage(const Size(337, 580), margin: 40, leastBox: 96, leftHanded: left, rail: const Size(44, 132), keepOut: const [Rect.fromLTWH(237, 524, 100, 56)]),
  _ => const ScribblePage(Size(1080, 1350), margin: 90, keepOut: [Rect.fromLTWH(0, 1190, 1080, 160)]),
};
