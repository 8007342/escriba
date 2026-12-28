/// What the grader knows about a second hand of a script (cursive next to
/// block or print). Pure data, keyed by the hand's id, which is also the
/// style key of its attempts.
library;

/// A second hand: whether its letters join, and the letters that look alike
/// in it (those of the first hand are in the content packs).
class HandGrading {
  const HandGrading({required this.joined, required this.alike});

  final bool joined;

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
  'cyrl-cursive': HandGrading(
    joined: true,
    alike: ['ишщцлмтпнй', 'аоеёсяэюь', 'гзчтпэ', 'вбдыьъюфя', 'руздчц', 'жхкн', 'ъьыбв', 'уцдзр'],
  ),
};
