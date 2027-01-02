/// The numbers of Scribbles (`nf-scribbles`), as shares of the page's width
/// unless it says otherwise.
library;

abstract final class ScribbleConfig {
  /// The writing box: its height, its widest, and in degrees its largest turn.
  static const boxHeight = 0.2, boxWidest = 0.8, boxTurn = 8.0;

  /// The box of one letter inside a word: its width against its height by the
  /// script's face (square ones are smaller instead), and the band around it
  /// whose ink is read, against [readBand] for words.
  static const letterWide = 0.72, letterWideJoined = 0.9, letterSquare = 0.86, letterBand = 0.045, readBand = 0.1;

  /// Text sizes.
  static const leastText = 0.045, mostText = 0.105;

  /// Free paper: at the page's edges, and around a line of text (of its height).
  static const edge = 0.02, aroundText = 0.04;

  /// How much of itself a drawing may lay over another.
  static const adornmentOver = 0.25, mainOver = 0.15;

  /// The most ink on the paper that is neither text nor box, by the drawings'
  /// weight.
  static const mostInk = 0.18;

  /// Templates not shown again at once.
  static const recentTemplates = 5;

  /// How long a sentence rests before it comes back with another word missing,
  /// and before the same word is asked again: unanswered, or answered. Until
  /// then the topic's neighbours fill in, and then every other topic.
  static const apart = Duration(days: 3), restsOpen = Duration(days: 21), restsDone = Duration(days: 28);

  /// What was shown less than this ago comes only when there is nothing else.
  static const session = Duration(hours: 4);

  /// A beginner's share of single letters (the Mix gives words a quarter), the
  /// chance of a short word from which none are left (the Mix's own limit for
  /// more words, `PacingConfig.probeFirstChance`), and where they thin out.
  static const mostLetters = 0.75, surely = 0.6, maybe = 0.45;

  /// Points for a single character passed, unaided or with its model, and from
  /// how many on a language asks for words alone: two or three characters. So
  /// do [wordsRead] words read.
  static const singlesPassed = 6, wordsRead = 3;
  static int pointsFor({required bool unaided}) => unaided ? 3 : 2;

  /// The longest word for who got there ahead of the estimate (square
  /// characters: one less), one letter more for every [longerAfter] words
  /// read, and what each letter above it costs.
  static const firstWord = 3, longerAfter = 3, tooLong = 3.0;

  /// The largest shares of several words and of whole sentences, and how much
  /// harder each word more makes it.
  static const mostSeveral = 0.4, mostSentences = 0.5, anotherWord = 0.12;

  /// Whole sentences come by level only after this many answers of a word or
  /// more were read at the first or second try; [refusals] refused in a row
  /// bring back several words for [rest] scribbles.
  static const readBefore = 5, refusals = 2, rest = 12;

  /// The least letter height (em, in px) for a whole sentence in its box.
  static const leastWriting = 28.0;

  /// With fewer sentences than this in the steps asked for, the nearest step
  /// helps out.
  static const fewest = 4;

  /// The chance of success the next one should have.
  static const aim = 0.65;

  /// The least a page stays after a "woah!", from the verdict on: the share
  /// icon comes a little later and has its 6 s (`ShareScribble.stays`).
  static const woahStays = Duration(seconds: 7);

  /// How long a scribble comes back the same after a restart.
  static const sameFor = Duration(minutes: 30);
}
