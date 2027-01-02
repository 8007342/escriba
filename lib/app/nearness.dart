/// How near a track is to the languages a learner understands.
library;

import '../content/catalog.dart';
import '../learning/learning.dart' as learning;
import 'services.dart';

learning.Nearness nearnessIn(Catalog catalog, String trackId, List<String> understood) {
  final track = catalog.track(trackId), language = track?.language;
  if (track == null || language == null) return learning.Nearness.none;
  return learning.Nearness.of(language.tag, track.writingSystem, {
    for (final l in understood) l: ?catalog.language(l)?.writingSystem,
  });
}

extension NearTrack on AppServices {
  /// Children start guided in every language.
  learning.Nearness nearnessOf(String track) =>
      learnerProfile == learning.LearnerProfile.child ? learning.Nearness.none : nearnessIn(catalog, track, understood);
}

/// The letter under an accent or mark, where that is all there is to learn
/// (ά, が); Latin letters new to the learner are marked by their alphabet.
String? plainLetter(String glyph) => _plain[glyph];

final Map<String, String> _plain = {
  for (final (marked, plain) in const [
    ('άέίόύήώϊϋΐΰ', 'αειουηωιυιυ'),
    ('ёйќѓ', 'еикг'),
    ('がぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽ', 'かきくけこさしすせそたちつてとはひふへほはひふへほ'),
    ('ガギグゲゴザジズゼゾダヂヅデドバビブベボパピプペポ', 'カキクケコサシスセソタチツテトハヒフヘホハヒフヘホ'),
  ])
    for (var i = 0; i < marked.length; i++) marked[i]: plain[i],
};

/// Letters of [system] with the shape and sound they have in Cyrillic or Greek
/// too, for who reads those. (Latin is in the packs.)
bool sharesShape(String glyph, String system, Iterable<String> known) =>
    known.any((k) => _shared['$system $k']?.contains(glyph) ?? false);

const _shared = {
  'cyrl grek': 'аокмтепрфх',
  'grek cyrl': 'αοκτεπρφχ',
  'latn cyrl': 'aokmte',
  'latn grek': 'aoikte',
};
