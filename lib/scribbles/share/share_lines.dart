/// The funny lines to post with a picture (`nf-share-scribble` D4).
library;

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import 'postcard.dart' show appAddress;

class ShareLines {
  ShareLines(this._lines, {math.Random? random}) : _random = random ?? math.Random();

  factory ShareLines.parse(String json, {math.Random? random}) => ShareLines({
    for (final e in (jsonDecode(json) as Map).entries) e.key as String: (e.value as List).cast<String>(),
  }, random: random);

  static const asset = 'assets/content/share_lines.json';

  static ShareLines? _shipped;

  /// The lines that ship. One shuffle for as long as the app runs.
  static Future<ShareLines> load({AssetBundle? bundle}) async =>
      _shipped ??= ShareLines.parse(await (bundle ?? rootBundle).loadString(asset));

  final Map<String, List<String>> _lines;
  final math.Random _random;
  final Map<String, List<String>> _left = {};
  String? _last;

  /// The first of [wanted] that has lines, else English.
  String languageOf(Iterable<String> wanted) => wanted.where(_lines.containsKey).firstOrNull ?? 'en';

  /// Another line in [lang]: each once before any comes again, and never the
  /// same twice running.
  String next(String lang) {
    final left = _left[lang] ??= [];
    if (left.isEmpty) {
      left.addAll([..._lines[lang]!]..shuffle(_random));
      if (left.length > 1 && left.last == _last) left.insert(0, left.removeLast());
    }
    return _last = left.removeLast();
  }
}

/// What goes with the picture: [line], and the address on its own line.
String shareText(String line) => '$line\n$appAddress';
