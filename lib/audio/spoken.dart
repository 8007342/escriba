/// Which part of a text the voice is saying now.
library;

import 'package:flutter/foundation.dart';

/// [start] to [end] (UTF-16 offsets, end excluded) of [text], the text of the
/// request being spoken. [certain] is false when the place is worked out from
/// the time gone by and not told by the voice.
@immutable
class SpokenRange {
  const SpokenRange(this.text, this.start, this.end, {this.certain = true});

  final String text;
  final int start;
  final int end;
  final bool certain;

  @override
  bool operator ==(Object other) =>
      other is SpokenRange && other.text == text && other.start == start && other.end == end && other.certain == certain;

  @override
  int get hashCode => Object.hash(text, start, end, certain);
}
