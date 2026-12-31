/// What the grader knows about a second hand of a script (cursive next to
/// block or print). Pure data, keyed by the hand's id, which is also the
/// style key of its attempts.
library;

/// A second hand: whether its letters join, and the letters that look alike
/// in it (those of the first hand are in the content packs).
class HandGrading {
  const HandGrading({required this.joined, required this.alike, this.joinedStretch = 0});

  final bool joined;

  /// How well every stretch of a word whose letters join must fit: with the
  /// joins drawn, a word follows its model closely, and one wrong letter
  /// hides in the average. Measured on simulated hands: the strictest value
  /// that loses no more right words than print does.
  final double joinedStretch;

  /// Sets of letters that resemble each other in this hand.
  final List<String> alike;

  List<String> lookalikesOf(String letter) => {
    for (final set in alike)
      if (set.contains(letter)) ...set.split(''),
  }.where((o) => o != letter).toList();
}

/// Look-alikes: `docs/research/writing-hands/measured.md`.
const handGrading = <String, HandGrading>{
  'hebr-cursive': HandGrading(
    joined: false,
    alike: ['יוןז', 'רכב', 'דר', 'סם', 'גז', 'חתה', 'עצ'],
  ),
  'latn-cursive': HandGrading(
    joined: true,
    joinedStretch: 0.68,
    alike: ['gyq', 'lt', 'ao', 'un', 'æœ', 'rv', 'hk', 'bl'],
  ),
  'cyrl-cursive': HandGrading(
    joined: true,
    joinedStretch: 0.76,
    alike: ['ишщцлмтпнй', 'аоеёсяэюь', 'гзчтпэ', 'вбдыьъюфя', 'руздчц', 'жхкн', 'ъьыбв', 'уцдзр'],
  ),
};
