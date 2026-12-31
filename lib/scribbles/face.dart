/// How a language is written on a scribble.
library;


import 'package:flutter/painting.dart';

import '../app/script_info.dart' show ScriptFontFamilies;
import '../notebook_ui/theme.dart';
import 'spec.dart';

class ScribbleFace {
  const ScribbleFace({
    required this.body,
    String? title,
    this.line = 1.32,
    this.scale = 1,
    this.titleScale = 1,
    this.rtl = false,
    this.dense = false,
    this.square = false,
    this.joined = false,
  }) : title = title ?? body;

  /// The face of [lang] in the hand being practised ([family]).
  factory ScribbleFace.of(String lang, {String? family}) => switch (lang) {
    'ar' => ScribbleFace(body: family ?? ScriptFontFamilies.amiri, line: 1.5, scale: 1.14, rtl: true, joined: true),
    'he' => ScribbleFace(
      body: family ?? ScriptFontFamilies.notoSansHebrew,
      scale: family == ScriptFontFamilies.gveretLevin ? 1.1 : 0.98,
      rtl: true,
    ),
    'ja' => ScribbleFace(body: family ?? ScriptFontFamilies.kleeOne, line: 1.4, scale: 0.98, dense: true, square: true),
    'ko' => ScribbleFace(body: family ?? ScriptFontFamilies.gowunDodum, line: 1.4, square: true),
    _ => ScribbleFace(body: family ?? NotebookFonts.hand, title: NotebookFonts.title, titleScale: 1.22),
  };

  /// Font families; the title's is for felt pens and pencil.
  final String body, title;

  /// Line height, and sizes against Kalam's.
  final double line, scale, titleScale;
  final bool rtl;

  /// Written without gaps between words.
  final bool dense;

  /// Every character fills a square.
  final bool square;

  /// Letters join: a gap inside a word keeps the shapes beside it.
  final bool joined;

  TextDirection get direction => rtl ? TextDirection.rtl : TextDirection.ltr;
}

TextStyle scribbleStyle(String family, double size, {Color? color, Paint? pen}) => TextStyle(
  fontFamily: family,
  fontFamilyFallback: NotebookFonts.fallback,
  fontWeight: family == NotebookFonts.title ? FontWeight.w700 : FontWeight.w400,
  fontSize: size,
  height: 1,
  color: pen == null ? color : null,
  foreground: pen,
);

TextPainter layoutText(SpecText t, {Paint? pen}) => TextPainter(
  text: TextSpan(text: t.text, style: scribbleStyle(t.family, t.size, color: t.ink, pen: pen)),
  textDirection: t.rtl ? TextDirection.rtl : TextDirection.ltr,
  maxLines: 1,
)..layout();

/// The two sides of a gap inside an Arabic word, with the joiners that keep
/// the letters beside the gap in their joined shapes.
(String, String) arabicJoins(String before, String answer, String after) {
  const lone = 'اأإآٱدذرزوؤىةء';
  bool letter(int c) => c >= 0x0621 && c <= 0x06D3 && c != 0x061F;
  int? last(String s) => s.runes.where((c) => c < 0x064B || c > 0x0652).lastOrNull;
  bool onward(int? c) => c != null && letter(c) && !lone.contains(String.fromCharCode(c));
  final first = answer.runes.firstOrNull, end = last(answer);
  final joinedIn = onward(last(before)) && first != null && letter(first) && first != 0x0621;
  final next = after.runes.firstOrNull;
  final joinedOut = onward(end) && next != null && letter(next) && next != 0x0621;
  return (joinedIn ? '$before\u200D' : before, joinedOut ? '\u200D$after' : after);
}
