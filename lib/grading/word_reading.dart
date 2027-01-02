part of 'word_grader.dart';

/// How much [strokes] look like [target] and not like its [rivals], a few at a
/// time, and no further than [limits] can still be met.
Future<Likeness> likenessTo(
  Look look,
  GradingPipeline pipeline,
  ReadingLimits limits, {
  required List<GradingStroke> strokes,
  required GradingFrame frame,
  required ReferenceMask target,
  required Iterable<String> rivals,
  required Future<ReferenceMask> Function(String) draw,
  StyleProfile? profile,
  RefGlyph? reference,
}) async {
  Likeness against(List<ReferenceMask> some) => Likeness.of(WordGrader._strict(pipeline.run(
    strokes: strokes,
    frame: frame,
    target: target,
    confusables: some,
    profile: profile,
    reference: reference,
  )));
  var l = against(const []);
  await look.rest();
  final left = rivals.toList();
  for (var i = 0; i < left.length && l.passes(limits); i += ReadingConfig.atOnce) {
    final some = <ReferenceMask>[];
    for (final r in left.skip(i).take(ReadingConfig.atOnce)) {
      some.add(await draw(r));
      await look.rest();
    }
    l = l.and(against(some));
    await look.rest();
  }
  return l;
}

/// The reading of a word that did not pass (`r3-reading` D3): each way of
/// looking at it may find the word asked, as long as all of it is there and
/// no other word is nearer.
extension _WordReading on WordGrader {
  Future<Assessment> _read(
    Look look,
    Assessment a,
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    String? track,
  ) async {
    final loose = ReadingConfig.grading(config, script);
    if (script == 'hang' && WordGrader._characters(word).every((c) => hangulLetters(c) != null)) {
      return _readHangul(look, a, strokes, frame, word, track);
    }
    if (WordGrader.isCellWord(script)) {
      final l = await _cellsLike(look, loose, strokes, frame, word, style, styleKey, script!, track);
      if (l == null) return a;
      final b = a.copyWith(measures: {...a.measures, ...l.measures('read')});
      return l.passes(ReadingConfig.cell) ? b.asReadable : b;
    }
    // The plain verdict has read its Hebrew letters already.
    if (a.measures['read.right'] case final num right) return right > 0 ? a.asReadable : a;
    final seen = <String, Object>{};
    var reads = false;
    ({double cost, double worst, double margin, String? nearest})? v;
    if (a.measures case {'cost': final double c, 'worst': final double w, 'margin': final double m}) {
      // The plain verdict has read its letters already.
      v = (cost: c, worst: w, margin: m, nearest: a.measures['nearest'] as String?);
    } else if (script == 'latn') {
      final judge = await _latinFor(word);
      final r = await judge?.judgeInPieces(
        [for (final s in strokes) [for (final p in s.points) P2(p.x, p.y)]],
        word,
        look.rest,
        alphabet: (track == null ? null : alphabet?.call(track)) ?? WordConfig.plain,
      );
      if (r != null) v = (cost: r.cost, worst: r.worst, margin: r.margin, nearest: r.nearest);
    }
    if (v != null) {
      // One letter more than asked costs little in the judge's count.
      final longer = (v.nearest?.length ?? 0) > LatinWordJudge.lettersIn(word).length;
      reads = v.margin <= (longer ? WordConfig.rightMargin : ReadingConfig.margin) && v.cost <= WordConfig.wrongMean && v.worst <= WordConfig.wrongWorst;
      seen.addAll({'read.cost': v.cost, 'read.worstLetter': v.worst, 'read.margin': v.margin});
    }
    // What its letters say counts more than the outline of one font.
    if (v == null) {
      final l = await _outlineLike(look, loose, strokes, frame, word, style, styleKey, script, track);
      if (l != null) seen.addAll(l.measures('read'));
      reads = l != null && l.passes(ReadingConfig.word(script));
    }
    final b = a.copyWith(measures: {...a.measures, ...seen});
    return reads ? b.asReadable : b;
  }

  /// Hangul: every syllable by its letters, as the strokes are best shared out
  /// (`r4-hangul` D2).
  Future<Assessment> _readHangul(Look look, Assessment a, List<GradingStroke> strokes, GradingFrame frame, String word, String? track) async {
    final chars = WordGrader._characters(word), refs = await _references(track ?? 'hang', chars);
    final split = WordGrader._bestHangul(
      cellSplits(strokes, frame, chars.length, counts: [for (final r in refs) r?.strokes.length]),
      strokes,
      chars,
    );
    await look.rest();
    if (split == null) return a;
    HangulReading? worst;
    for (final (i, c) in chars.indexed) {
      final r = await HangulReader.readInPieces(WordGrader._lines([for (final k in split[i]) strokes[k]]), c, look.rest);
      if (r == null) return a;
      if (!r.reads) return a.copyWith(measures: {...a.measures, ...r.measures});
      if (worst == null || r.cost > worst.cost) worst = r;
    }
    return a.copyWith(measures: {...a.measures, ...worst!.measures}).asReadable;
  }

  /// The word seen as one shape, against every word it could be instead.
  Future<Likeness?> _outlineLike(
    Look look,
    GradingConfig loose,
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String? script,
    String? track,
  ) async {
    final t = loose.stage0For(script);
    Future<WordComparison?> as(String w) async {
      final model = await renderer.renderWord(w, style, styleKey: styleKey);
      await look.rest();
      final c = WordComparison.of(strokes, frame, model, t);
      await look.rest();
      return c;
    }

    final own = await as(word);
    if (own == null) return null;
    Likeness like(double rival) => Likeness(
      match: own.match,
      worst: own.worst,
      coverage: own.worstCoverage,
      extra: own.extraInk,
      lead: own.match - rival,
      dots: own.dots == DotVerdict.ok,
    );
    var best = 0.0;
    Future<bool> beaten(Iterable<String> words) async {
      for (final w in words) {
        final c = await as(w);
        if (c != null && c.dots == DotVerdict.ok) best = math.max(best, c.match);
        if (!like(best).passes(ReadingConfig.word(script))) return true;
      }
      return false;
    }

    if (!like(0).passes(ReadingConfig.word(script)) || await beaten(_rivalsOf(script, styleKey, word))) return like(best);
    // Any letter may stand where the word looks least like itself.
    final letters = lettersOf(word), b = own.ref.bounds!;
    final at = own.windows.reduce((a, c) => a.match <= c.match ? a : c).x;
    final share = (at - b.minX) / b.width, k = ((WordGrader._isRtl(word) ? 1 - share : share) * letters.length).floor().clamp(0, letters.length - 1);
    // Those most like the ink there, by themselves.
    final ink = own.inkAround(at, 0.4 * kWordEm);
    if (ink.isEmpty) return like(best);
    final box = letterFrame(0, 0, 100), plain = Stage0Verifier(config), strict = config.stage0For(script);
    final ranked = <(double, String)>[];
    for (final l in _alphabetOf(script, track)) {
      final model = await renderer.render(l, style, box, styleKey: styleKey);
      ranked.add((plain.compare(ink, model, strict).match, l));
      await look.rest();
    }
    ranked.sort((a, b) => b.$1.compareTo(a.$1));
    await beaten({
      for (final (_, l) in ranked.take(ReadingConfig.tried)) ...[
        ([...letters]..[k] = l).join(),
        ([...letters]..insert(k, l)).join(),
      ],
    }..remove(word));
    return like(best);
  }

  List<String> _alphabetOf(String? script, String? track) => alphabet?.call(track ?? script ?? '') ?? const [];

  /// What a character in a cell may be instead: its look-alikes and its neighbours among those taught.
  Set<String> _cellRivalsOf(String script, String? styleKey, String char, String? track) {
    final out = {..._alike(script, styleKey, char)}, c = char.runes.single;
    // A kana of the other set says the same.
    bool kana(int r) => r >= 0x3040 && r <= 0x30FF;
    final all = [
      for (final l in _alphabetOf(script, track))
        if (l.runes.single case final r when kana(r) == kana(c) && (!kana(r) || r ~/ 0x60 == c ~/ 0x60)) l,
    ];
    final at = all.indexOf(char);
    out.addAll(all.skip(math.max(0, at - 30)).take(60));
    return out..remove(char);
  }

  /// [word] with a look-alike in it, a letter left out or one written twice.
  Set<String> _rivalsOf(String? script, String? styleKey, String word) {
    final letters = lettersOf(word);
    return {
      if (script != null) ..._lookalikeWords(script, styleKey, word),
      for (var i = 0; i < letters.length; i++) ...[
        if (letters.length > 1) ([...letters]..removeAt(i)).join(),
        ([...letters]..insert(i, letters[i])).join(),
      ],
    }..remove(word);
  }

  /// The weakest character of a word in cells, by its best split.
  Future<Likeness?> _cellsLike(
    Look look,
    GradingConfig loose,
    List<GradingStroke> strokes,
    GradingFrame frame,
    String word,
    TextStyle style,
    String? styleKey,
    String script,
    String? track,
  ) async {
    final chars = WordGrader._characters(word), frames = cellFrames(frame, chars.length);
    final refs = await _references(track ?? script, chars);
    final pipeline = GradingPipeline(config: loose), profile = StyleProfile.defaultFor(script);
    Future<Likeness> like(List<List<int>> split, {required bool rivals}) async {
      Likeness? all;
      for (final (i, c) in chars.indexed) {
        final one = await likenessTo(
          look,
          pipeline,
          ReadingConfig.cell,
          strokes: [for (final k in split[i]) strokes[k]],
          frame: frames[i],
          target: await renderer.render(c, style, frames[i], styleKey: styleKey),
          rivals: rivals ? _cellRivalsOf(script, styleKey, c, track) : const {},
          draw: (o) => renderer.render(o, style, frames[i], styleKey: styleKey),
          profile: profile,
          reference: refs[i],
        );
        all = all?.and(one) ?? one;
        if (rivals && !all.passes(ReadingConfig.cell)) break;
      }
      return all!;
    }

    Likeness? best;
    var split = const <List<int>>[];
    for (final s in cellSplits(strokes, frame, chars.length, counts: [for (final r in refs) r?.strokes.length])) {
      final l = await like(s, rivals: false);
      if (best == null || l.match > best.match) {
        best = l;
        split = s;
      }
    }
    return best == null || !best.passes(ReadingConfig.cell) ? best : like(split, rivals: true);
  }
}
