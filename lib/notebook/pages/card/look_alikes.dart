/// Letters that look like a Latin letter and are read otherwise. The card
/// says so while the letter is in sight, never when it is asked from memory.
library;

/// The Latin letter [glyph] is taken for, or null. Letters that look and
/// sound the same (Cyrillic а, Greek ο) are not listed.
String? falseTwinOf(String glyph) => _twins[glyph];

const _twins = {
  // Cyrillic
  'в': 'B', 'н': 'H', 'р': 'p', 'с': 'c', 'у': 'y', 'х': 'x', 'и': 'u', 'п': 'n', 'г': 'r', 'ѕ': 's', 'ь': 'b',
  // Greek
  'ρ': 'p', 'ν': 'v', 'η': 'n', 'ή': 'n', 'υ': 'u', 'ύ': 'u', 'χ': 'x', 'ω': 'w', 'ώ': 'w', 'γ': 'y', 'σ': 'o',
  // Hebrew
  'ס': 'O', 'ם': 'O', 'ו': 'l', 'ן': 'l', 'ח': 'n', 'ט': 'u', 'ש': 'w', 'ע': 'y',
  // Arabic
  'ه': 'o', 'ا': 'l', 'ل': 'J', 'و': 'g',
  // Hangul
  'ㅇ': 'O', 'ㅣ': 'l', 'ㄴ': 'L', 'ㄷ': 'C', 'ㅌ': 'E', 'ㅋ': 'F',
  // Kana
  'し': 'J', 'レ': 'L', 'エ': 'H', 'ノ': 'J', 'ん': 'h',
};
