import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../app/rewards.dart' show RewardLevel, RewardView;
import '../../../notebook_ui/notebook_ui.dart';

/// The praise of [reward], which has a note: green and as large as the other
/// notes for a good attempt, large and royal blue for a woah.
Widget praiseText(RuleMetrics m, RewardView reward) {
  final woah = reward.level == RewardLevel.woah;
  final code = reward.scriptCode ?? 'Latn';
  final rtl = code == 'Arab' || code == 'Hebr';
  return Text(
    reward.note!,
    key: Key(woah ? 'praise-woah' : 'praise-good'),
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
    maxLines: 1,
    softWrap: false,
    style: HandStyles.body(m, color: woah ? FeedbackInk.blue : FeedbackInk.green).copyWith(
      // Caveat is the hand for Cyrillic.
      fontFamily: code == 'Cyrl' ? NotebookFonts.title : fontFamilyFor(code),
      fontSize: m.bodySize * (woah ? 1.6 : 1) * (code == 'Cyrl' ? 1.15 : 1),
    ),
  );
}

/// The [note] of a woah, askew and underlined twice.
class WoahNote extends StatelessWidget {
  const WoahNote(this.note, {super.key});

  final Widget note;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(2, m.lineSpacing * 0.1, 8, m.lineSpacing * 0.22),
      child: Transform.rotate(
        angle: -2 * math.pi / 180,
        child: CustomPaint(
          foregroundPainter: SketchPainter(
            build: (s) {
              final hand = Hand.of('woah');
              final second = Rect.fromLTWH(s.width * 0.08, 0, s.width * 0.86, s.height + 4);
              return hand.underline(Offset.zero & s, amp: 1)..addPath(hand.underline(second, amp: 1), Offset.zero);
            },
            color: FeedbackInk.blue,
            width: 1.8,
            repaintKey: 'woah',
          ),
          child: note,
        ),
      ),
    );
  }
}

/// The [note] of a woah askew across both lines of the notes strip,
/// underlined twice, with [under] (its gloss and the notes) small below it.
class WoahPraise extends StatelessWidget {
  const WoahPraise({super.key, required this.note, required this.under});

  final Widget note, under;

  @override
  Widget build(BuildContext context) {
    final m = RulesScope.of(context);
    return SizedBox(
      height: m.lineSpacing * 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: WoahNote(note),
            ),
          ),
          SizedBox(height: m.smallSize * 1.15, child: under),
        ],
      ),
    );
  }
}
