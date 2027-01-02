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

  /// An answer this much longer than its line is still written on one. A line
  /// of several is this high against a box of one, and two boxes stand this
  /// far apart (in heights).
  static const squeeze = 1.5, lineOfMany = 0.84, betweenBoxes = 0.26;

  /// The most lines of a box, and until how many answers of a word or more
  /// were read each of several words has its own.
  static const mostLines = 3, apartUntil = 8;

  /// A sentence made from another (`steps.dart`) has its number and this much
  /// more.
  static const stepsApart = 4096;

  /// Paper lower than this has room for the plainest page only.
  static const lowPaper = 320.0;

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

  /// The chance of a word from which longer answers come as a rule (the Mix's
  /// own limit for more words, `PacingConfig.probeFirstChance`), and from
  /// which they begin to.
  static const surely = 0.6, maybe = 0.45;

  /// The longest word for who is ahead of the estimate (square characters: one
  /// less), one letter more for every [longerAfter] words read, and what each
  /// letter above it costs. [writerWord]: for who writes these letters, and as
  /// much longer as the language is near ([nearWord]).
  static const firstWord = 3, longerAfter = 3, tooLong = 3.0;
  static const writerWord = 5, nearWord = 2;

  /// What a letter the learner has not met costs, and a word not yet written
  /// on a card (`r4-pace` D8).
  static const unmetLetter = 5.0, unmetWord = 8.0;

  /// What a word already written on a card is worth to who writes the
  /// alphabet: its next meeting is in a sentence (`r4-pace` D14).
  static const fromCards = 1.5;

  /// Of letters all met a word may be this much longer.
  static const metLonger = 2;

  /// A word of letters all met still has its model for who begins, until so
  /// many words were read; and a letter counts as met after so many words.
  static const modelFor = 12, metAfter = 2;

  /// Who writes these letters gets several words after this many read, and
  /// whole sentences after this many, whatever the estimate; at these shares
  /// of the most.
  static const severalAfter = 3, sentencesAfter = 6, early = 0.5;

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
